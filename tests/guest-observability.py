"""Check the course Compose stack from inside a disposable guest."""

import base64
from datetime import datetime
import json
from pathlib import Path
import sys
import time
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from uuid import uuid4


def request(port, path, expected_status, payload=None, authorization=None):
    headers = {"Content-Type": "application/json"}
    if authorization is not None:
        headers["Authorization"] = authorization
    body = None if payload is None else json.dumps(payload).encode()
    with urlopen(
        Request(f"http://127.0.0.1:{port}{path}", body, headers), timeout=5
    ) as response:
        if response.status != expected_status:
            raise RuntimeError(
                f"{path} returned HTTP {response.status}, expected {expected_status}"
            )
        return json.load(response)


def wait_for(label, condition):
    deadline = time.monotonic() + 120
    last_error = ""
    while time.monotonic() < deadline:
        try:
            if condition():
                return
        except HTTPError as error:
            if error.code in (401, 403):
                raise
            last_error = f"HTTP {error.code}"
        except (OSError, ValueError) as error:
            last_error = str(error)
        time.sleep(2)
    raise RuntimeError(f"Timed out waiting for {label}. {last_error}".rstrip())


wait_for(
    "PostgreSQL through the app",
    lambda: request(8080, "/health", 200)["status"] == "ok",
)
wait_for("OpenObserve health", lambda: request(5080, "/healthz", 200)["status"] == "ok")

record_path = Path.home() / "ci-observability-record.json"
if sys.argv[1] == "create":
    record = request(8080, "/records", 201, {"message": f"CI smoke record {uuid4()}"})
    record_path.write_text(json.dumps(record))
else:
    record = json.loads(record_path.read_text())
    if record not in request(8080, "/records", 200):
        sys.exit("The original PostgreSQL record is missing after restart")

values = dict(
    line.split("=", 1) for line in Path(".env").read_text().splitlines() if line
)
credentials = f"{values['ZO_ROOT_USER_EMAIL']}:{values['ZO_ROOT_USER_PASSWORD']}"
authorization = "Basic " + base64.b64encode(credentials.encode()).decode()
begin = (
    int(datetime.fromisoformat(record["created_at"]).timestamp() * 1_000_000)
    - 60_000_000
)


def find_event():
    query = {
        "query": {
            "sql": f'SELECT * FROM "lab" WHERE record_id = {int(record["id"])}',
            "start_time": begin,
            "end_time": time.time_ns() // 1_000,
            "from": 0,
            "size": 10,
        }
    }
    result = request(5080, "/api/default/_search", 200, query, authorization)
    return any(
        hit.get("event") == "record.created"
        and hit.get("record_id") == record["id"]
        and hit.get("message") == record["message"]
        for hit in result["hits"]
    )


wait_for(f"the original record.created event for record {record['id']}", find_event)
print(f"Verified PostgreSQL record {record['id']} and its OpenObserve event")
