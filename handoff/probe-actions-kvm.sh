#!/usr/bin/env bash
set -euo pipefail

architecture=$(uname -m)
printf 'Runner architecture: %s\n' "$architecture"
test "$architecture" = "$BUILD_ARCH"
nix --version
df -h / /nix
if [[ ! -c /dev/kvm ]]; then
  echo '::error::This runner has no /dev/kvm character device.'
  exit 1
fi
stat /dev/kvm

nix build --impure --no-write-lock-file --no-link -L --builders '' --expr "$(cat <<'NIX'
  let
    flake = builtins.getFlake ("path:" + toString ./vms);
    pkgs = flake.inputs.nixpkgs.legacyPackages.${builtins.currentSystem};
    qemu = import (pkgs.path + "/nixos/lib/qemu-common.nix") {
      inherit (pkgs) lib stdenv;
    };
    vm = pkgs.vmTools.override {
      customQemu = qemu.qemuBinaryWith {
        qemuPkg = pkgs.buildPackages.qemu_kvm;
        forceAccel = true;
      };
    };
    run = builtins.getEnv "GITHUB_RUN_ID";
    attempt = builtins.getEnv "GITHUB_RUN_ATTEMPT";
  in
    vm.runInLinuxVM (pkgs.runCommand "course-kvm-${run}-${attempt}" {} "echo ok > $out")
NIX
)"
