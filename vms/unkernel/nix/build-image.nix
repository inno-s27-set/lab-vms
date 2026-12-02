{
  nixpkgsPath,
  modules,
  provisionScript,
  readinessCheck,
}:
let
  system = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    system = "aarch64-linux";
    specialArgs = { inherit provisionScript readinessCheck; };
    modules = [ ./configuration.nix ] ++ modules;
  };
  image = system.pkgs.callPackage (nixpkgsPath + "/nixos/lib/make-ext4-fs.nix") {
    storePaths = [
      system.config.system.build.toplevel
      system.config.system.build.labInit
    ];
    volumeLabel = "kwroot";
    populateImageCommands = ''
      mkdir -p ./files/{bin,sbin,etc,root,home,dev,proc,sys,run,tmp,data,usr/lib}
      ln -s ${system.pkgs.bash}/bin/sh ./files/bin/sh
      ln -s ${system.config.system.build.labInit} ./files/sbin/init
      printf 'nixoslab\n' > ./files/usr/lib/kw-distro
      printf '%s\n' '${builtins.baseNameOf system.config.system.build.toplevel}' > ./files/usr/lib/kw-image
    '';
  };
in
{
  inherit image system;
}
