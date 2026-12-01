# The pinned Node launcher calls this as root over the guest control transport.
test "$(id -u)" = 0
mountpoint -q /data
systemctl is-active --quiet lab-storage.service
key=$(jq -er '.publicKey | select(test("^ssh-ed25519 [A-Za-z0-9+/=]+$"))')

if [ ! -d /home/student ]; then
  install -d -o student -g students -m 0750 /home/student
fi
umask 077
printf '%s\n' "$key" > /data/lab/authorized_keys/student.tmp
chmod 0644 /data/lab/authorized_keys/student.tmp
mv /data/lab/authorized_keys/student.tmp /data/lab/authorized_keys/student
cat /data/lab/ssh/ssh_host_ed25519_key.pub
