"""Run in /home/student/lab with guest Python; never print credentials."""
import base64
import json
import sys
import time
import urllib.request
from pathlib import Path

values = dict(line.split("=", 1) for line in Path(".env").read_text().splitlines() if line)
authorization = "Basic " + base64.b64encode(
    (values["ZO_ROOT_USER_EMAIL"] + ":" + values["ZO_ROOT_USER_PASSWORD"]).encode()
).decode()


def request(path, payload=None):
    data = None if payload is None else json.dumps(payload).encode()
    req = urllib.request.Request("http://127.0.0.1:5080" + path, data=data,
        headers={"Authorization": authorization, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=10) as response:
        return json.load(response)


for attempt in range(120):
    try:
        assert request("/healthz")["status"] == "ok"
        break
    except Exception:
        if attempt == 119:
            raise
        time.sleep(2)
print("OBSERVE health passed", flush=True)
started = time.time_ns() // 1000
marker = sys.argv[1] if len(sys.argv) > 1 else "container-acceptance-" + str(started)
assert marker.startswith("container-acceptance-") and marker.removeprefix("container-acceptance-").isdigit()
if len(sys.argv) == 1:
    result = request("/api/default/lab/_json", [{"_timestamp": started,
        "event": "lab.acceptance", "message": marker}])
    assert result["status"][0]["successful"] == 1, result
    print("OBSERVE ingest passed", flush=True)
for attempt in range(60):
    result = request("/api/default/_search", {"query": {
        "sql": 'SELECT * FROM "lab" WHERE message = ' + "'" + marker + "'",
        "start_time": int(marker.removeprefix("container-acceptance-")) - 60_000_000,
        "end_time": time.time_ns() // 1000,
        "from": 0, "size": 10}})
    if any(hit.get("message") == marker for hit in result.get("hits", [])):
        break
    if attempt == 59:
        raise AssertionError("Ingested marker absent from search")
    time.sleep(2)
print("OBSERVE search passed", marker, flush=True)
