{
  pkgs,
  nixosConfig,
  nixpkgsPath,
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
        ".env"
        ".venv"
        "__pycache__"
        ".pytest_cache"
      ]);
  };
  image = pkgs.callPackage (nixpkgsPath + "/nixos/lib/make-ext4-fs.nix") {
    storePaths = [
      nixosConfig.system.build.toplevel
      nixosConfig.system.build.labInit
    ];
    volumeLabel = "kwroot";
    populateImageCommands = ''
      mkdir -p ./files/{bin,sbin,etc,root,home,dev,proc,sys,run,tmp,data,usr/lib}
      ln -s ${pkgs.bash}/bin/sh ./files/bin/sh
      ln -s ${nixosConfig.system.build.labInit} ./files/sbin/init
      printf 'nixoslab\n' > ./files/usr/lib/kw-distro
      printf '%s\n' '${builtins.baseNameOf nixosConfig.system.build.toplevel}' > ./files/usr/lib/kw-image
    '';
  };
  # Maintainers add a host-native Go runtime with maintainer/prepare.mjs after
  # copying this image/source bundle to a writable directory.
  bundle = pkgs.runCommand "unkernel-nixos-lab" { } ''
    mkdir -p "$out/assets"
    cp -r ${source}/. "$out/"
    chmod -R u+w "$out"
    cp ${image} "$out/assets/root.ext4"
  '';
in
{
  inherit image bundle;
}
