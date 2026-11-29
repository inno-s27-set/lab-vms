#!/usr/bin/env bash
# Run as student through the lab's generated SSH configuration.
set -euo pipefail
image=busybox:1.37.0
network=lab-acceptance-smoke
server=lab-acceptance-http
context=$(mktemp -d)
cleanup() {
  docker rm -f "$server" >/dev/null 2>&1 || true
  docker network rm "$network" >/dev/null 2>&1 || true
  rm -rf "$context"
}
trap cleanup EXIT
printf '%s\n' 'SMOKE pull and ARM64 execution'
docker pull "$image"
docker image inspect "$image" --format '{{.Architecture}} {{json .RepoDigests}}'
test "$(docker run --rm "$image" uname -m)" = aarch64
printf '%s\n' 'SMOKE default bridge outbound DNS and HTTP'
docker run --rm "$image" wget -T 30 -qO- http://example.com | grep 'Example Domain'
printf '%s\n' 'SMOKE user bridge service DNS and published guest port'
docker network create "$network"
docker run -d --name "$server" --network "$network" --network-alias smoke-server \
  -p 18081:8080 "$image" sh -c \
  'mkdir -p /www; printf "bridge-ok\n" > /www/index.html; exec httpd -f -p 8080 -h /www'
docker run --rm --network "$network" "$image" wget -T 30 -qO- http://smoke-server:8080 | grep -x bridge-ok
curl --fail --max-time 30 http://127.0.0.1:18081 | grep -x bridge-ok
printf '%s\n' 'SMOKE image build with RUN and COPY'
printf 'FROM %s\nRUN uname -m > /built-arch\nCOPY marker /marker\nCMD ["cat", "/marker"]\n' "$image" > "$context/Dockerfile"
printf 'build-ok\n' > "$context/marker"
docker build -t lab-acceptance-smoke:local "$context"
docker run --rm lab-acceptance-smoke:local | grep -x build-ok
docker run --rm lab-acceptance-smoke:local cat /built-arch | grep -x aarch64
printf '%s\n' 'SMOKE PASSED'
