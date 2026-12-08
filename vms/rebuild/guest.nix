{
  config,
  diskoSource,
  lib,
  pkgs,
  vscodeCatalog,
  ...
}:
let
  # Use a stable store name when this same source is imported again in the guest.
  nixpkgsSource = builtins.path {
    path = pkgs.path;
    name = "source";
  };
  rebuildSource = import ./source.nix lib;
  studentHome = config.users.users.student.home;
in
{
  imports = [
    ../configuration.nix
    ../student-rebuild.nix
  ];

  _module.args.vscodeCatalog = lib.mkDefault (import ../vscode/catalog.nix);
  # Locked flake inputs can resolve from the guest store on first use.
  system.extraDependencies = [
    vscodeCatalog
    diskoSource
  ];
  nix.channel.enable = false;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.nixPath = [ "nixpkgs=${nixpkgsSource}" ];
  # Keep the nixpkgs search path in scope when sudo drops the login environment.
  nix.settings.nix-path = config.nix.nixPath;

  systemd.services.lab-nixos-config = {
    description = "Seed the student NixOS configuration repository";
    wantedBy = [ "multi-user.target" ];
    before = [ "sshd.service" ];
    # On Unkernel the preload service creates the student home on the mounted disk.
    requires = [ "lab-vscode-preload.service" ];
    after = [ "lab-vscode-preload.service" ];
    unitConfig.RequiresMountsFor = [ studentHome ];
    serviceConfig = {
      Type = "oneshot";
      User = "student";
      UMask = "0077";
    };
    environment = {
      GIT_CONFIG_GLOBAL = "/dev/null";
      GIT_CONFIG_SYSTEM = "/dev/null";
    };
    path = [
      pkgs.coreutils
      pkgs.git
    ];
    script = ''
      target=${lib.escapeShellArg "${studentHome}/nixos-config"}
      if [ -e "$target" ] || [ -L "$target" ]; then
        exit 0
      fi

      staging=$(mktemp -d "$target.XXXXXX")
      trap 'rm -rf -- "$staging"' EXIT
      cp -R ${rebuildSource}/. "$staging"
      chmod -R u+rwX "$staging"
      git -C "$staging" init --quiet --template= --initial-branch=main
      git -C "$staging" add --force -- .
      git -C "$staging" -c user.name="NixOS Course" -c user.email=course@lab.invalid \
        commit --quiet -m "Start from the course NixOS configuration"
      mv --no-clobber --no-target-directory "$staging" "$target"
    '';
  };
}
