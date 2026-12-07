#!/usr/bin/env bash
# Invoked on a disposable QEMU guest via SSH.
set -eu

phase=$1
configuration=$2
state=$HOME/ci-rebuild
profile=/nix/var/nix/profiles/system
cd "$HOME/nixos-config"

case "$phase" in
    switch)
        test -O . && test -O configuration.nix && test -w configuration.nix || exit 1
        test -z "$(git status --porcelain)" || exit 1
        test "$(git rev-list --count HEAD)" = 1 || exit 1
        cmp flake.nix /etc/nixos/flake.nix
        cmp flake.lock /etc/nixos/flake.lock
        mkdir "$state"
        readlink -f /run/booted-system > "$state/original"
        cat /proc/sys/kernel/random/boot_id > "$state/boot-id"
        printf '%s\n' '{ environment.etc."ci-rebuild-check".text = "student rebuild passed"; }' > ci-rebuild-check.nix
        sed -i '/^{$/a\  imports = [ ./ci-rebuild-check.nix ];' configuration.nix
        git add configuration.nix ci-rebuild-check.nix
        nixos-rebuild test --elevate=sudo --flake ".#$configuration"
        test "$(cat /etc/ci-rebuild-check)" = 'student rebuild passed' || exit 1
        test "$(readlink -f "$profile")" = "$(cat "$state/original")" || exit 1
        git -c user.name='CI Student' -c user.email=ci@lab.invalid commit -m 'Set the CI rebuild marker'
        git rev-parse HEAD > "$state/commit"
        nixos-rebuild switch --elevate=sudo --flake ".#$configuration"
        readlink -f "$profile" > "$state/switched"
        ! cmp -s "$state/original" "$state/switched" || exit 1
        ;;
    rollback)
        test "$(cat /proc/sys/kernel/random/boot_id)" != "$(cat "$state/boot-id")" || exit 1
        test "$(git rev-parse HEAD)" = "$(cat "$state/commit")" || exit 1
        test -z "$(git status --porcelain)" || exit 1
        test "$(readlink -f /run/booted-system)" = "$(cat "$state/switched")" || exit 1
        test "$(cat /etc/ci-rebuild-check)" = 'student rebuild passed' || exit 1
        cat /proc/sys/kernel/random/boot_id > "$state/boot-id"
        nixos-rebuild switch --rollback --elevate=sudo --flake ".#$configuration"
        test "$(readlink -f "$profile")" = "$(cat "$state/original")" || exit 1
        ;;
    verify)
        test "$(cat /proc/sys/kernel/random/boot_id)" != "$(cat "$state/boot-id")" || exit 1
        test "$(readlink -f /run/booted-system)" = "$(cat "$state/original")" || exit 1
        test ! -e /etc/ci-rebuild-check || exit 1
        test "$(git rev-parse HEAD)" = "$(cat "$state/commit")" || exit 1
        test -z "$(git status --porcelain)" || exit 1
        ;;
    *) exit 2 ;;
esac
printf 'Verified student rebuild phase %s\n' "$phase"
