# The injected Go runtime session calls this as root. Input contains
# the public key and instance-local demonstration credentials, never a private key.
test "$(id -u)" = 0
mountpoint -q /data
systemctl is-active --quiet lab-storage.service
payload=$(cat)
key=$(jq -er '.publicKey | select(test("^ssh-ed25519 [A-Za-z0-9+/=]+$"))' <<< "$payload")
database_password=$(jq -er '.databasePassword | select(test("^[a-f0-9]{48}$"))' <<< "$payload")
observe_password=$(jq -er '.observePassword | select(test("^Lab[a-f0-9]{48}!$"))' <<< "$payload")
umask 077
printf '%s\n' "$key" > /data/lab/authorized_keys/student.tmp
chmod 0644 /data/lab/authorized_keys/student.tmp
mv /data/lab/authorized_keys/student.tmp /data/lab/authorized_keys/student
if [ ! -e /home/student/lab ]; then
  install -d -o student -g students -m 0750 /home/student
  cp -rL --no-preserve=mode /etc/lab/example/. /home/student/lab
  chown -R student:students /home/student/lab
fi
if [ ! -e /home/student/lab/.env ]; then
  printf 'POSTGRES_PASSWORD=%s\nZO_ROOT_USER_EMAIL=student@lab.invalid\nZO_ROOT_USER_PASSWORD=%s\n' \
    "$database_password" "$observe_password" > /home/student/lab/.env
  chown student:students /home/student/lab/.env
fi
cat /data/lab/ssh/ssh_host_ed25519_key.pub
