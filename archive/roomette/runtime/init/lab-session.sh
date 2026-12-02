#!/bin/sh
set -eu
export PATH=/run/current-system/sw/bin:/run/wrappers/bin:/usr/bin:/bin
exec >/dev/hvc0 2>&1
fail() {
  echo 'Lab provisioning failed; requesting clean poweroff.'
  systemctl --failed --no-legend --plain
  systemctl poweroff --no-block
}
trap fail EXIT
# The token and credentials travel only over this VM's private gateway listener.
# Credential responses are kept in root-only /run files and never printed.
umask 077
token=$(cat /run/kw-lower/lab-token)
control=http://192.168.127.1:17777
request() {
  curl --silent --show-error --fail --connect-timeout 5 --max-time 30 \
    -H "Authorization: Bearer $token" "$@"
}
request "$control/instance" > /run/lab-instance.json
lab-provision < /run/lab-instance.json > /run/lab-host-key
rm /run/lab-instance.json
lab-ready
request --data-binary @/run/lab-host-key "$control/ready"
while :; do
  if command=$(request "$control/command"); then
    if [ "$command" = poweroff ]; then break; fi
  fi
  sleep 1
done
trap - EXIT
systemctl poweroff --no-block
