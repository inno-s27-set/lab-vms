#!/usr/bin/env bash
# Temporary maintainer build helper. The handler is removed when Nix exits.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
  printf '%s\n' 'Run: sudo bash /tmp/unkernel-lab-build-arm.sh /path/to/nix-build-checkout'
  exit 0
fi
if (( EUID != 0 )); then
  printf '%s\n' 'This temporary ARM binfmt registration requires sudo in your terminal.' >&2
  exit 1
fi

qemu=/nix/store/wgff5amcgv1c1626ip9baz1fwszdlm8a-qemu-user-static-x86_64-unknown-linux-musl-10.2.4/bin/qemu-aarch64
nix_cli=/nix/store/adc7nrf7in0r4p520fr9jcfbl4bkh82s-determinate-nix-3.21.8/bin/nix
repository=${1:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)/nix-config}
registry=/proc/sys/fs/binfmt_misc
entry=$registry/unkernel-lab-arm64

if [[ ! -x $qemu || ! -x $nix_cli ]]; then
  printf 'Missing executable: QEMU=%s Nix=%s\n' "$qemu" "$nix_cli" >&2
  exit 1
fi
case $(file --brief "$qemu") in
  *'statically linked'*|*'static-pie linked'*) ;;
  *) printf '%s\n' 'The binfmt interpreter must be static.' >&2; exit 1 ;;
esac
if [[ ! -f $registry/status ]] || [[ $(< "$registry/status") != enabled ]]; then
  printf '%s\n' 'binfmt_misc must already be mounted and enabled.' >&2
  exit 1
fi
if [[ -e $entry ]]; then
  printf '%s\n' 'A lab ARM handler already exists; inspect it before retrying.' >&2
  exit 1
fi

registered=false
cleanup() {
  if [[ $registered == true && -e $entry ]]; then
    printf '%s\n' -1 > "$entry"
    printf '%s\n' 'Removed temporary lab ARM handler.'
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# ARM64 ELF magic/mask from the pinned nixpkgs nixos/lib/binfmt-magics.nix.
# F keeps the static interpreter available inside Nix build sandboxes.
magic='\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\xb7\x00'
mask='\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\x00\xff\xfe\xff\xff\xff'
printf '%s\n' ":unkernel-lab-arm64:M::$magic:$mask:$qemu:F" > "$registry/register"
registered=true
printf '%s\n' 'Registered temporary lab ARM handler; starting Nix image build.'
cd "$repository"
"$nix_cli" build --file lib/lab-build.nix bundle \
  --arg nixpkgsPath /tmp/unkernel-lab-nixpkgs \
  --extra-platforms aarch64-linux --out-link /tmp/unkernel-lab-bundle
