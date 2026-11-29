#!/bin/sh
export PATH=/run/current-system/sw/bin:/run/wrappers/bin:/usr/bin:/bin
export COMPOSE_ANSI=never
exec >/dev/hvc0 2>&1
set -e
echo GO-PROBE-START
fail() {
  status=$?
  if [ "$status" != 0 ]; then
    echo "GO-PROBE-FAILED status=$status"
    systemctl --failed --no-legend --plain
    journalctl -u docker.service --no-pager -n 30
  fi
  systemctl poweroff --no-block
}
trap fail EXIT
systemctl is-system-running --wait
uname -srm
cat /etc/os-release
printf 'PID1='; cat /proc/1/comm
findmnt /data
systemctl --failed --no-legend --plain
journalctl -u lab-control.service --no-pager -n 20
docker info --format '{{.Architecture}} {{.Driver}} {{.DockerRootDir}}'
lab-provision < /run/kw-lower/probe-instance.json
lab-ready
echo GO-PROBE-READY
cd /home/student/lab
rm -f .go-probe-stop
if docker image inspect unkernel-lab-app >/dev/null 2>&1; then
  docker compose up -d --wait --wait-timeout 300
else
  docker compose up --build -d --wait --wait-timeout 300
fi
docker compose ps
curl --fail --retry 10 --retry-delay 2 http://127.0.0.1/health
echo GO-PROBE-STACK-OK
while [ ! -e /home/student/lab/.go-probe-stop ]; do sleep 1; done
echo GO-PROBE-DONE
