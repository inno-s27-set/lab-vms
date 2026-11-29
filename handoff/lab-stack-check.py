"""Run from the guest project after Compose is healthy; retains test records."""
import base64
from datetime import datetime
import hashlib
import json
import subprocess
import sys
import time
import urllib.request
from urllib.error import HTTPError
from pathlib import Path

values = dict(line.split("=", 1) for line in Path(".env").read_text().splitlines() if line)
authorization = "Basic " + base64.b64encode(
    (values["ZO_ROOT_USER_EMAIL"] + ":" + values["ZO_ROOT_USER_PASSWORD"]).encode()
).decode()


def compose(*args):
    return subprocess.check_output(["docker", "compose", *args], text=True)


def request(path, payload=None, observe=False):
    data = None if payload is None else json.dumps(payload).encode()
    headers = {"Content-Type": "application/json"}
    if observe:
        headers["Authorization"] = authorization
    req = urllib.request.Request("http://127.0.0.1:" + ("5080" if observe else "80") + path,
        data=data, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=15) as response:
            status, body = response.status, json.load(response)
    except HTTPError as error:
        raise RuntimeError(f"{path}: HTTP {error.code}: {error.read().decode()[:1000]}") from error
    return status, body


def health(observe=False):
    for attempt in range(120):
        try:
            assert request("/healthz" if observe else "/health", observe=observe)[1]["status"] == "ok"
            return
        except Exception:
            if attempt == 119:
                raise
            time.sleep(2)


def event(record):
    for attempt in range(60):
        _, result = request("/api/default/_search", {"query": {
            "sql": 'SELECT * FROM "lab" WHERE message = ' + "'" + record["message"].replace("'", "''") + "'",
            "start_time": int(datetime.fromisoformat(record["created_at"]).timestamp() * 1_000_000) - 60_000_000,
            "end_time": time.time_ns() // 1000,
            "from": 0, "size": 100}}, observe=True)
        if any(hit.get("message") == record["message"] and hit.get("event") == "record.created"
               and hit.get("record_id") == record["id"]
               for hit in result.get("hits", [])):
            return
        if attempt == 59:
            raise AssertionError("Application event absent from OpenObserve")
        time.sleep(2)


def create(message):
    status, record = request("/records", {"message": message})
    assert status == 201 and record["message"] == message, (status, record)
    return record


def has_records(records):
    _, rows = request("/records")
    for record in records:
        assert record in rows, ("Missing database record", record)


def snapshot():
    image_ids = sorted(set(compose("images", "-q").split()))
    return {
        "images": image_ids,
        "source": hashlib.sha256(Path("app/main.py").read_bytes()).hexdigest(),
        "registration": Path("/nix/var/nix/.lab-registered").read_text(),
        "registration_mtime_ns": Path("/nix/var/nix/.lab-registered").stat().st_mtime_ns,
    }


health()
health(observe=True)
state_file = Path(".acceptance-state.json")
if "--restart-check" in sys.argv or "--capture" in sys.argv:
    state = json.loads(state_file.read_text())
    has_records(state["records"])
    for record in state["delivered"]:
        event(record)
    if "--capture" in sys.argv:
        # Establish the restart baseline after intentional image/editor changes.
        assert snapshot()["images"] == state["snapshot"]["images"], "Images changed"
        state["snapshot"] = snapshot()
        state_file.write_text(json.dumps(state, indent=2) + "\n")
        print("STACK baseline captured after intentional image/editor changes", flush=True)
    else:
        assert snapshot() == state["snapshot"], "Images, edited source or Nix registration changed"
        print("STACK PERSISTENCE PASSED: records, events, images, edited source and guarded Nix registration", flush=True)
else:
    marker = "full-stack-" + str(time.time_ns())
    first = create(marker)
    has_records([first])
    event(first)
    print("STACK create/list and application event passed", first["id"], flush=True)
    compose("stop", "openobserve")
    offline = create(marker + "-observe-offline")
    has_records([first, offline])
    assert f'OpenObserve delivery failed record_id={offline["id"]}' in compose("logs", "--no-color", "app")
    print("STACK logging outage preserves database success and emits warning", offline["id"], flush=True)
    compose("start", "openobserve")
    health(observe=True)
    recovered = create(marker + "-observe-recovered")
    event(recovered)
    print("STACK OpenObserve recovery passed", recovered["id"], flush=True)
    for service in ("caddy", "app"):
        before = {name: compose("ps", "-q", name).strip()
                  for name in ("caddy", "app", "postgres", "openobserve") if name != service}
        compose("restart", service)
        health()
        has_records([first, offline, recovered])
        after = {name: compose("ps", "-q", name).strip() for name in before}
        assert before == after, "Unrelated service containers changed"
        print("STACK service recovery passed", service, flush=True)
    with Path("app/main.py").open("a") as source:
        source.write("\n# " + marker + " persistent edit\n")
    time.sleep(3)
    health()
    state_file.write_text(json.dumps({"records": [first, offline, recovered],
        "delivered": [first, recovered], "snapshot": snapshot()}, indent=2) + "\n")
    print("STACK PASSED; persistence baseline saved", flush=True)
