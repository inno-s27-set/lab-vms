{
  pkgs,
  image,
  unkernelSource,
}:
let
  source = pkgs.lib.cleanSourceWith {
    src = ../.;
    filter =
      path: type:
      !(builtins.elem (builtins.baseNameOf path) [
        "runtime.json"
        "checksums.json"
        "result"
        "assets"
        "node_modules"
        "instances"
        "unkernel"
        ".env"
        ".venv"
        "__pycache__"
        ".pytest_cache"
      ]);
  };
in
# Maintainers add a host-native Go runtime with maintainer/prepare.mjs after
# copying this image/source bundle to a writable directory.
pkgs.runCommand "unkernel-nixos-lab" { } ''
  mkdir -p "$out/assets" "$out/unkernel/guest"
  cp -r ${source}/. "$out/"
  cp -r ${unkernelSource + "/nix"} "$out/unkernel/nix"
  cp ${unkernelSource + "/guest/crun.sh"} "$out/unkernel/guest/crun.sh"
  chmod -R u+w "$out"
  cp ${image} "$out/assets/root.ext4"
''
