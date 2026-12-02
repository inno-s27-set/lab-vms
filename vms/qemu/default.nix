{
  nixpkgsPath ? import ./pinned-nixpkgs.nix,
  specialArgs ? { },
  vscodePreload ? null,
}:
let
  system = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    inherit specialArgs;
    system = "x86_64-linux";
    modules = [
      ./system.nix
    ]
    ++ (if vscodePreload == null then [ ] else [ (import ./vscode-preload.nix vscodePreload) ]);
  };
  inherit (system) config pkgs;
  inherit (pkgs) lib;
in
{
  inherit system;
  image = import (nixpkgsPath + "/nixos/lib/make-disk-image.nix") {
    inherit lib config pkgs;
    inherit (config.virtualisation) diskSize;
    inherit (config.image) baseName format;
    partitionTableType = "efi";
    copyChannel = false;
    contents = [
      {
        source = import ../rebuild-config.nix lib;
        target = "/etc/nixos";
        mode = "Du=rwx,Dgo=rx,Fu=rw,Fgo=r";
      }
    ]
    ++ lib.optional (vscodePreload != null) config.system.build.labVscodePreload;
  };
}
