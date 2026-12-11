# Evaluate the final module merge, including Unkernel boot compatibility.
# This is a source check; it does not build or boot the guest.
{ lab, cloneFirst }:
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
    labTransportOnly = builtins.attrNames transportServices == lib.optional cloneFirst "lab-control";
    exerciseProvisioning = (config.environment.etc ? "lab/example") == (!cloneFirst);
    noPersonalSession =
      !(builtins.hasAttr "emulator-terminal" config.systemd.services)
      && !(builtins.hasAttr "home-manager-om" config.systemd.services)
      && !(builtins.hasAttr "om" config.users.users);
    # Parity with the QEMU student profile, now defined once as defaults
    # in the student profile; these assertions guard the evaluated values.
    # Deployment-only QEMU settings stay out: no lab-admin account, no
    # NoCloud cloud-init, no firewall/fail2ban.
    sharedStudentProfile =
      config.users.users.student.hashedPassword == "!"
      && config.users.users.student.linger == true
      && config.users.users.student.group == "users"
      && config.users.mutableUsers == false
      && config.users.allowNoPasswordLogin == true
      && builtins.elem "docker" config.users.users.student.extraGroups
      && config.documentation.enable
      && !(config.environment.variables ? LD_LIBRARY_PATH);
    opensshPolicy =
      let
        settings = config.services.openssh.settings;
      in
      (settings.AuthenticationMethods or null) == "publickey"
      && (settings.AllowAgentForwarding or null) == false
      && (settings.X11Forwarding or null) == false
      && (settings.AllowTcpForwarding or null) == "local"
      && (settings.AllowStreamLocalForwarding or null) == "local"
      && settings.PasswordAuthentication == false
      && settings.KbdInteractiveAuthentication == false
      && settings.PermitRootLogin == "no"
      && settings.AllowUsers == [ "student" ];
    studentPackages =
      let
        names = map (package: package.pname or package.name) config.environment.systemPackages;
      in
      builtins.all (name: builtins.elem name names) [
        "curl"
        "docker-compose"
        "git"
        "gnutar"
        "gzip"
        "jq"
        "python3"
        "unzip"
        "uv"
        "wget"
      ];
    dockerMode =
      config.virtualisation.docker.enable
      && !config.virtualisation.docker.rootless.enable
      && config.virtualisation.docker.daemon.settings.default-runtime == "lab-crun";
    persistentRegistration =
      builtins.length (lib.splitString "nix-store --load-db" registration) == 2
      && lib.hasInfix "if ! " registration
      && lib.hasInfix "/nix/var/nix/.lab-registered; then" registration;
    systemProfile =
      config.lab.bootFromSystemProfile == cloneFirst
      && (lib.hasInfix "nix-env --profile /nix/var/nix/profiles/system" registration) == cloneFirst
      &&
        (lib.hasInfix "ln -sfn /run/current-system /nix/var/nix/profiles/system" registration)
        != cloneFirst;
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
    # The drvPaths are recorded for information only. Discard their string
    # context so embedding this result (the flake's writeText check) does not
    # turn the guest system and image derivations into build inputs of a
    # source-only check; on a fresh store Nix then has no unregistered guest
    # drv to reject while instantiating that check.
    system = builtins.unsafeDiscardStringContext config.system.build.toplevel.drvPath;
  }
  // (
    if cloneFirst then
      { image = builtins.unsafeDiscardStringContext lab.image.drvPath; }
    else
      { bundle = builtins.unsafeDiscardStringContext lab.bundle.drvPath; }
  )
