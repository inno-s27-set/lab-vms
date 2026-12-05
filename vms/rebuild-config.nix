lib:
lib.fileset.toSource {
  root = ./.;
  fileset = lib.fileset.unions [
    ./flake.nix
    ./flake.lock
    ./configuration.nix
    ./nixpkgs-from-lock.nix
    ./guest-rebuild.nix
    ./rebuild-config.nix
    ./student.nix
    ./student-rebuild.nix
    ./vscode.nix
    ./vscode-catalog.nix
    ./vscode-extensions.nix
    ./vscode-preload.nix
    (lib.fileset.fileFilter (file: file.hasExt "nix") ./qemu)
    (lib.fileset.fileFilter (file: file.hasExt "nix") ./unkernel)
    ./unkernel/guest/crun.sh
    ./unkernel/guest/provision-ssh.sh
  ];
}
