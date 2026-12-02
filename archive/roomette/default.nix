{ nixpkgsPath ? import ((import ./nix/unkernel-source.nix) + "/nix/pinned-nixpkgs.nix") }:
let
  unkernelSource = import ./nix/unkernel-source.nix;
  vm = import (unkernelSource + "/nix/build-image.nix") {
    inherit nixpkgsPath;
    provisionScript = ./guest/provision.sh;
    readinessCheck = "test -w /home/student/lab";
    modules = [
      ({ lib, ... }: {
        environment.etc."lab/example".source = lib.cleanSourceWith {
          src = ./example;
          filter =
            path: type:
            !(builtins.elem (builtins.baseNameOf path) [
              ".env"
              ".venv"
              "__pycache__"
              ".pytest_cache"
            ]);
        };
      })
    ];
  };
in
vm // {
  bundle = import ./nix/bundle.nix {
    pkgs = vm.system.pkgs;
    inherit (vm) image;
    inherit unkernelSource;
  };
}
