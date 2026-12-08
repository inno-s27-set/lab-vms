lib:
lib.fileset.toSource {
  root = ../.;
  fileset = lib.fileset.unions [
    ../flake.nix
    ../flake.lock
    ../configuration.nix
    ../student.nix
    ../student-shell.nix
    ../student-rebuild.nix
    ./guest.nix
    ./source.nix
    ../vscode/default.nix
    ../vscode/catalog.nix
    ../vscode/extensions.nix
    ../vscode/preload.nix
    ../hyperv/disko.nix
    ../hyperv/pilot.nix
    ../hyperv/system.nix
    (lib.fileset.fileFilter (file: file.hasExt "nix") ../qemu)
    (lib.fileset.fileFilter (file: file.hasExt "nix") ../unkernel)
    ../unkernel/guest/crun.sh
    ../unkernel/guest/provision-ssh.sh
  ];
}
