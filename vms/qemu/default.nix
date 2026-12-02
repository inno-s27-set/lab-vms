{
  nixpkgsPath ? import ./pinned-nixpkgs.nix,
  vscodePreload ? null,
}:
let
  system = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    system = "x86_64-linux";
    modules = [ ./system.nix ]
    ++ (if vscodePreload == null then [ ] else [ (import ./vscode-preload.nix vscodePreload) ]);
  };
  inherit (system) config pkgs;
  inherit (pkgs) lib;
  configurationFiles = import ../rebuild-config.nix {
    inherit pkgs;
    module = "qemu/system.nix";
    files = [
      ../student.nix
      ./configuration.nix
      ./system.nix
      ./vscode-catalog.nix
      ./vscode-extensions.nix
    ];
  };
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
        source = configurationFiles;
        target = "/etc/nixos";
        mode = "Du=rwx,Dgo=rx,Fu=rw,Fgo=r";
      }
      {
        source = import ./vscode-catalog.nix;
        target = "/etc/nixos/qemu/vscode-catalog";
      }
    ] ++ lib.optional (vscodePreload != null) config.system.build.labVscodePreload;
  };
}
