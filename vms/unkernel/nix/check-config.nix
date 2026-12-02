# Evaluate the final module merge, including Unkernel boot compatibility.
# This is a source check; it does not build or boot the guest.
{ lab, nodeCloneFirst }:
let
  inherit (lab.system) config;
  inherit (lab.system.pkgs) lib;
  registration = config.systemd.services.register-nix-paths.script;
  transportServices = lib.filterAttrs (
    _: service: service.enable && service.serviceConfig.ExecStart or "" == "/usr/bin/kwbox tty serve"
  ) config.systemd.services;
  checks = {
    buildRuntime =
      config.systemd.services.docker.environment.DOCKER_BUILDKIT_RUNC_COMMAND
      == config.virtualisation.docker.daemon.settings.runtimes.lab-crun.path;
    nixosAssertions = builtins.all (assertion: assertion.assertion) config.assertions;
    labTransportOnly = builtins.attrNames transportServices == lib.optional nodeCloneFirst "lab-control";
    exerciseProvisioning = (config.environment.etc ? "lab/example") == (!nodeCloneFirst);
    noPersonalSession =
      !(builtins.hasAttr "emulator-terminal" config.systemd.services)
      && !(builtins.hasAttr "home-manager-om" config.systemd.services)
      && !(builtins.hasAttr "om" config.users.users);
    persistentRegistration =
      builtins.length (lib.splitString "nix-store --load-db" registration) == 2
      && lib.hasInfix "if ! " registration
      && lib.hasInfix "/nix/var/nix/.lab-registered; then" registration;
    systemProfile =
      config.lab.bootFromSystemProfile == nodeCloneFirst
      && (lib.hasInfix "nix-env --profile /nix/var/nix/profiles/system" registration) == nodeCloneFirst
      && (lib.hasInfix "ln -sfn /run/current-system /nix/var/nix/profiles/system" registration) != nodeCloneFirst;
    storageRequired =
      builtins.all
        (
          name:
          let
            service = config.systemd.services.${name};
          in
          builtins.elem "lab-storage.service" service.requires
          && builtins.elem "lab-storage.service" service.after
        )
        [
          "docker"
          "sshd"
          "sshd-keygen"
        ];
    vscodePreload =
      config.system.build ? labVscodePreload
      && builtins.elem "sshd.service" config.systemd.services.lab-vscode-preload.before
      && builtins.elem "home.mount" config.systemd.services.lab-vscode-preload.after;
  };
  failed = builtins.attrNames (lib.filterAttrs (_: passed: !passed) checks);
in
if failed != [ ] then
  throw "Lab configuration checks failed: ${lib.concatStringsSep ", " failed}"
else
  {
    passed = builtins.attrNames checks;
    system = config.system.build.toplevel.drvPath;
  }
  // (if nodeCloneFirst then { image = lab.image.drvPath; } else { bundle = lab.bundle.drvPath; })
