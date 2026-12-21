import asyncio
import logging
import os
import time
from contextlib import asynccontextmanager

import httpx
import psycopg
from fastapi import Depends, FastAPI
from psycopg.rows import dict_row
from pydantic import BaseModel, Field

logger = logging.getLogger("uvicorn.error")

REVISION = "first"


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
                auth=(
                    os.environ["OPENOBSERVE_EMAIL"],
                    os.environ["OPENOBSERVE_PASSWORD"],
                ),
                json=[event],
            )
            response.raise_for_status()
        logger.info("OpenObserve delivered record_id=%s", record["id"])
    except Exception as error:
        logger.warning(
            "OpenObserve delivery failed record_id=%s error=%s",
            record["id"],
            type(error).__name__,
        )


@app.get("/health")
async def health(connection=Depends(database)):
    await connection.execute("SELECT 1")
    return {"status": "ok"}


@app.get("/api")
async def revision():
    return REVISION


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
