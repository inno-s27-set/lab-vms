set -euo pipefail
cd project
revision=$1
if [[ $revision == first ]]; then
  umask 077
  {
    printf 'POSTGRES_PASSWORD=Aa7%s\n' "$(cat /proc/sys/kernel/random/uuid)"
    printf 'ZO_ROOT_USER_EMAIL=student@example.org\n'
    printf 'ZO_ROOT_USER_PASSWORD=Lab%s%s!\n' "$(cat /proc/sys/kernel/random/uuid)" "$(cat /proc/sys/kernel/random/uuid)"
  } >.env
else
  docker compose down
  sed -i s/first/second/g main.py
fi

docker compose build
docker compose up --no-build --pull never --wait --wait-timeout 240
docker compose exec -T app python -c \
  'import fastapi, httpx, psycopg, uvicorn; print("project dependencies import")' </dev/null
for attempt in {1..90}; do
  if [[ $(curl -fs --max-time 3 localhost:8080/api) == "\"$revision\"" ]] &&
    curl -fs --max-time 3 localhost:8081/misc/ping >/dev/null &&
    curl -fs --max-time 3 localhost:5080/healthz >/dev/null; then
    break
  fi
  if [[ $attempt == 90 ]]; then
    docker compose ps
    exit 1
  fi
  sleep 2
done
record=$(curl -fs --max-time 5 -X POST localhost:8080/records \
  -H 'Content-Type: application/json' -d "{\"message\": \"$revision-record\"}")
record_id=$(python3 -c 'import json,sys; print(json.loads(sys.stdin.read())["id"])' <<<"$record")
python3 check_event.py "$record_id" "$revision-record"
if [[ $revision == first ]]; then
  echo "$record_id" >.first-record-id
else
  test "$(docker compose exec -T postgres \
    psql -U student -d lab -v ON_ERROR_STOP=1 -Atc \
    "select count(*) from records where id = $(cat .first-record-id)" </dev/null)" = 1
fi
echo "Verified $revision deployment, dependencies, PostgreSQL record, pgAdmin and OpenObserve event"
