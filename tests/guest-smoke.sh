# Run over SSH by smoke.py.
set -eu

target=$1
expected_arch=$2
previous_boot_id=$3
checkout=$4
expected_commit=$5

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

boot_id=$(cat /proc/sys/kernel/random/boot_id) || fail 'could not read the boot ID'
if [ "$boot_id" = "$previous_boot_id" ]; then
    printf 'FAIL: guest is still on boot %s\n' "$boot_id" >&2
    exit 75 # Let the host runner wait for the new boot.
fi
printf 'Boot ID: %s\n' "$boot_id"

uid=$(id -u) || fail 'could not identify the SSH account'
[ "$uid" -ne 0 ] || fail 'connect as the student account'
account=$(id -un) || fail 'could not read the SSH account name'
printf 'SSH account: %s\n' "$account"

arch=$(uname -m) || fail 'could not determine guest architecture'
[ "$arch" = "$expected_arch" ] || fail "expected architecture $expected_arch, got $arch"
cpus=$(getconf _NPROCESSORS_ONLN) || fail 'could not count online vCPUs'
[ "$cpus" = 4 ] || fail "expected 4 online vCPUs, got $cpus"
printf 'Architecture: %s, online vCPUs: %s\n' "$arch" "$cpus"

mounts=$(findmnt --raw --noheadings --output FSTYPE,TARGET) || fail 'could not inspect guest mounts'
shared_mounts=$(printf '%s\n' "$mounts" | awk '
    $1 ~ /^(9p|virtiofs|vboxsf|vmhgfs|fuse[.]vmhgfs-fuse|prl_fs|fuse[.]prl_fsd)$/ { print }
')
[ -z "$shared_mounts" ] || fail "host-sharing filesystem detected:
$shared_mounts"
printf '%s\n' 'Guest mounts: no recognized host-sharing filesystems'

failed_units=$(systemctl --failed --no-legend --plain --no-pager) || fail 'could not query systemd'
[ -z "$failed_units" ] || fail "failed systemd units:
$failed_units"
printf '%s\n' 'Systemd: no failed system units'

git --version || fail 'Git is unavailable'
python3 --version || fail 'Python is unavailable'
uv --version || fail 'uv is unavailable'
docker_info=$(docker info --format '{{println .DefaultRuntime}}{{range .SecurityOptions}}{{println .}}{{end}}') ||
    fail 'the student account could not query Docker'
if [ "$target" = unkernel ]; then
    runtime=$(printf '%s\n' "$docker_info" | head -n 1)
    [ "$runtime" = lab-crun ] || fail "expected Docker default runtime lab-crun, got $runtime"
    printf '%s\n' 'Docker: lab-crun default runtime'
else
    printf '%s\n' "$docker_info" | grep -qx 'name=rootless' || fail 'Docker did not report rootless mode'
    printf '%s\n' 'Docker: rootless'
fi
docker compose version || fail 'Docker Compose is unavailable'

if [ -n "$checkout" ]; then
    cd "$HOME" || fail 'could not enter the student home'
    # The path prefix is empty at the root of a worktree.
    worktree=$(git -C "$checkout" rev-parse --is-inside-work-tree --show-prefix) ||
        fail "could not inspect checkout $checkout"
    [ "$worktree" = true ] || fail "expected the root of a Git checkout at $checkout"
    commit=$(git -C "$checkout" rev-parse --verify 'HEAD^{commit}') || fail "could not read HEAD in $checkout"
    printf 'Checkout commit: %s\n' "$commit"
    if [ -n "$expected_commit" ] && [ "$expected_commit" != "$commit" ]; then
        fail "expected checkout commit $expected_commit, got $commit"
    fi
fi

printf '%s\n' 'PASS: VM smoke checks'
