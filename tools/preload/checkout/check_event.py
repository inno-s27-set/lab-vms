"""Poll OpenObserve for one record.created event (standard library only)."""

import base64
import json
import sys
import time
from datetime import datetime, timedelta, timezone
from pathlib import Path
from urllib.request import Request, urlopen

record_id = int(sys.argv[1])
message = sys.argv[2]
values = dict(
    line.split("=", 1) for line in Path(".env").read_text().splitlines() if line
)
credentials = f"{values['ZO_ROOT_USER_EMAIL']}:{values['ZO_ROOT_USER_PASSWORD']}"
authorization = "Basic " + base64.b64encode(credentials.encode()).decode()
begin = int(
    (datetime.now(timezone.utc) - timedelta(minutes=10)).timestamp() * 1_000_000
)
query = {
    "query": {
        "sql": f'SELECT * FROM "lab" WHERE record_id = {record_id}',
        "start_time": begin,
        "end_time": time.time_ns() // 1_000,
        "from": 0,
        "size": 10,
    }
}
deadline = time.monotonic() + 180
while time.monotonic() < deadline:
    try:
        request = Request(
            "http://127.0.0.1:5080/api/default/_search",
            json.dumps(query).encode(),
            {"Content-Type": "application/json", "Authorization": authorization},
        )
        with urlopen(request, timeout=5) as response:
            hits = json.load(response)["hits"]
        if any(
            hit.get("event") == "record.created"
            and hit.get("record_id") == record_id
            and hit.get("message") == message
            for hit in hits
        ):
            print(f"Verified OpenObserve record.created for record {record_id}")
            break
    except OSError:
        pass
    time.sleep(2)
else:
    sys.exit(f"OpenObserve event for record {record_id} not found")
