set -euo pipefail
cd gym
revision=$1
if [[ $revision == first ]]; then
  umask 077
  printf 'PASSWORD=Aa7%s\n' "$(cat /proc/sys/kernel/random/uuid)" >.env
else
  docker compose down
  sed -i s/first/second/g main.py main.ts
fi

docker compose build
docker compose up --no-build --pull never --wait --wait-timeout 150
docker run --pull never --rm --network none gym-verify:1 /bin/python -c \
  'import sys, unittest; assert sys.version_info[:2] == (3, 13)'
for attempt in {1..90}; do
  if [[ $(curl -fs --max-time 3 localhost:8080/api) == "\"$revision\"" ]] &&
    curl -fs --max-time 3 localhost:8080/main.js | grep -q "$revision" &&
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
sql() {
  docker compose exec -T db psql -U postgres -v ON_ERROR_STOP=1 -Atc "$1"
}
if [[ $revision == first ]]; then
  sql "create table evidence (value text); insert into evidence values ('retained')"
fi
test "$(sql 'select value from evidence')" = retained
echo "Verified $revision API and frontend, admin, telemetry, Python and database row"
