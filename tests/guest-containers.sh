#!/usr/bin/env bash
# Run on a dedicated guest over SSH. smoke.py passes the expected uname -m.
set -euo pipefail

expected_arch=${1:?usage: guest-containers.sh x86_64|aarch64}
image=busybox:1.37.0
suffix=$$
network=lab-smoke-$suffix
name=lab-smoke-http-$suffix
tag=lab-smoke:$suffix
port=$((18081 + RANDOM % 1000))
context=$(mktemp -d)
cleanup() {
  docker rm -f "$name" >/dev/null 2>&1 || true
  docker network rm "$network" >/dev/null 2>&1 || true
  docker image rm "$tag" >/dev/null 2>&1 || true
  rm -rf "$context"
}
trap cleanup EXIT

printf '%s\n' 'SMOKE pull and native execution'
docker pull "$image"
docker image inspect "$image" --format '{{.Architecture}} {{json .RepoDigests}}'
test "$(docker run --rm "$image" uname -m)" = "$expected_arch"
printf '%s\n' 'SMOKE default bridge outbound DNS and HTTP'
docker run --rm "$image" wget -T 30 -qO- http://example.com | grep 'Example Domain'
printf '%s\n' 'SMOKE user bridge service DNS and published guest port'
docker network create "$network"
docker run -d --name "$name" --network "$network" --network-alias smoke-server \
  -p "$port:8080" "$image" sh -c \
  'mkdir -p /www; printf "bridge-ok\n" > /www/index.html; exec httpd -f -p 8080 -h /www'
docker run --rm --network "$network" "$image" wget -T 30 -qO- http://smoke-server:8080 | grep -x bridge-ok
curl --fail --max-time 30 "http://127.0.0.1:$port" | grep -x bridge-ok
printf '%s\n' 'SMOKE image build with RUN and COPY'
printf 'FROM %s\nRUN uname -m > /built-arch\nCOPY marker /marker\nCMD ["cat", "/marker"]\n' "$image" > "$context/Dockerfile"
printf 'build-ok\n' > "$context/marker"
docker build -t "$tag" "$context"
docker run --rm "$tag" | grep -x build-ok
docker run --rm "$tag" cat /built-arch | grep -x "$expected_arch"
printf '%s\n' 'PASS: guest container checks'
