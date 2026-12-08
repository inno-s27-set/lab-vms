import asyncio
import logging
import os
import time
from contextlib import asynccontextmanager

import httpx
import psycopg
from fastapi import Depends, FastAPI
from fastapi.responses import HTMLResponse
from psycopg.rows import dict_row
from pydantic import BaseModel, Field

logger = logging.getLogger("uvicorn.error")


async def database():
    # libpq reads PGHOST, PGUSER, PGDATABASE, and PGPASSWORD from Compose.
    async with await psycopg.AsyncConnection.connect(
        "", row_factory=dict_row, connect_timeout=5
    ) as connection:
        yield connection


@asynccontextmanager
async def lifespan(_app):
    async for connection in database():
        await connection.execute(
            "CREATE TABLE IF NOT EXISTS records ("
            "id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, "
            "message TEXT NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now())"
        )
    # Client setup loads TLS configuration even for local HTTP. Do it once
    # at startup so the delivery deadline covers the request, not that setup.
    async with httpx.AsyncClient(timeout=1.0) as client:
        app.state.event_client = client
        yield


app = FastAPI(lifespan=lifespan)


class RecordInput(BaseModel):
    message: str = Field(min_length=1, max_length=500)


async def deliver_event(record):
    event = {
        "_timestamp": time.time_ns() // 1000,
        "event": "record.created",
        "record_id": record["id"],
        "message": record["message"],
    }
    try:
        async with asyncio.timeout(2):
            response = await app.state.event_client.post(
                os.environ["OPENOBSERVE_URL"],
                auth=(os.environ["OPENOBSERVE_EMAIL"], os.environ["OPENOBSERVE_PASSWORD"]),
                json=[event],
            )
            response.raise_for_status()
        logger.info("OpenObserve delivered record_id=%s", record["id"])
    except Exception as error:
        # The database commit has already succeeded. Diagnostics deliberately
        # omit the request URL, headers and credentials.
        logger.warning("OpenObserve delivery failed record_id=%s error=%s", record["id"], type(error).__name__)


@app.get("/health")
async def health(connection=Depends(database)):
    await connection.execute("SELECT 1")
    return {"status": "ok"}


@app.get("/records")
async def list_records(connection=Depends(database)):
    cursor = await connection.execute(
        "SELECT id, message, created_at FROM records ORDER BY id DESC LIMIT 100"
    )
    return await cursor.fetchall()


@app.post("/records", status_code=201)
async def create_record(record: RecordInput, connection=Depends(database)):
    cursor = await connection.execute(
        "INSERT INTO records (message) VALUES (%s) RETURNING id, message, created_at",
        (record.message,),
    )
    saved = await cursor.fetchone()
    await connection.commit()
    await deliver_event(saved)
    return saved


@app.get("/", response_class=HTMLResponse)
async def index():
    return """<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width"><title>Linux lab</title>
<style>body{max-width:44rem;margin:4rem auto;padding:1rem;font:18px system-ui}
input,button{font:inherit;padding:.6rem}li{margin:.7rem 0}#status{min-height:1.5em}</style>
<h1>Your Linux lab</h1><p>Write a message to PostgreSQL and send an event to OpenObserve.</p>
<form><input aria-label="Message" name="message" required maxlength="500" placeholder="Hello from my guest">
<button>Save record</button></form><p id="status" role="status"></p><ul></ul>
<p><a href="/docs">API documentation</a></p><script>
const status=document.querySelector('#status');
async function load(){const r=await fetch('/records');if(!r.ok)throw Error('Cannot load records');
const ul=document.querySelector('ul');ul.replaceChildren();for(const row of await r.json()){
const li=document.createElement('li');li.textContent=`#${row.id}: ${row.message}`;ul.append(li)}}
document.querySelector('form').onsubmit=async e=>{e.preventDefault();try{
const r=await fetch('/records',{method:'POST',headers:{'Content-Type':'application/json'},
body:JSON.stringify({message:e.target.message.value})});if(!r.ok)throw Error('Save failed');
status.textContent='Saved to PostgreSQL. Check application logs for event delivery.';await load();
}catch(error){status.textContent=error.message}};load().catch(e=>status.textContent=e.message);
</script></html>"""
