{
  config,
  lib,
  pkgs,
  provisionScript,
  readinessCheck,
  ...
}:
let
  runtime = pkgs.writeShellApplication {
    name = "lab-crun";
    runtimeInputs = [
      pkgs.jq
      pkgs.coreutils
    ];
    text = builtins.readFile ../guest/crun.sh;
  };
  provision = pkgs.writeShellApplication {
    name = "lab-provision";
    runtimeInputs = [
      pkgs.jq
      pkgs.coreutils
      pkgs.util-linux
    ];
    text = builtins.readFile provisionScript;
  };
  readiness = pkgs.writeShellApplication {
    name = "lab-ready";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.util-linux
      pkgs.systemd
      pkgs.docker
    ];
    text = ''
      test "$(cat /proc/1/comm)" = systemd
      mountpoint -q /data
      test "$(findmnt -n -o FSTYPE /data)" = ext4
      systemctl is-active --quiet lab-storage.service docker.service sshd.service
      systemctl is-system-running --wait
      test -z "$(systemctl --failed --no-legend --plain)"
      docker info >/dev/null
      ${readinessCheck}
      echo "NixOS, systemd, persistent storage, Docker and SSH are ready."
    '';
  };
in
{
  imports = [
    ./unkernel.nix
    # The shared student profile is the QEMU guest profile: student account
    # (locked password, linger), Zsh/Starship shell, VS Code preload,
    # nix-ld libraries, student packages and SSH forwarding policy.
    # Everything below overrides only what the local Unkernel runtime needs.
    ../../student.nix
  ];
  nixpkgs.hostPlatform = "aarch64-linux";
  system.stateVersion = "26.11";
  networking = {
    hostName = "unkernel-lab";
    useDHCP = false;
    # Unkernel runs only as a local guest behind the launcher's loopback
    # SSH forward, so it carries no department firewall or fail2ban
    # deployment hardening. Docker manages its bridge and NAT rules.
    firewall.enable = false;
  };
  systemd.network = {
    enable = true;
    networks."10-unkernel" = {
      matchConfig.Name = "eth0";
      networkConfig.DHCP = "ipv4";
      linkConfig.RequiredForOnline = "routable";
    };
  };
  services.resolved.enable = true;
  # Immutable users, as on QEMU: the launcher provisions only the student's
  # authorized key, never the account itself. Console passwords stay locked;
  # login is by public key.
  users = {
    mutableUsers = false;
    allowNoPasswordLogin = true;
  };
  users.users.student = {
    uid = 1000;
    # Rootful Docker below, unlike rootless Docker on QEMU.
    extraGroups = [ "docker" ];
  };
  # Shared student packages come from student.nix. These additions are the
  # diagnostics the launcher-run guest needs (mount, disk and process tools)
  # plus the launcher's provision and readiness commands.
  environment.systemPackages = with pkgs; [
    bashInteractive
    xz
    procps
    iproute2
    util-linux
    e2fsprogs
    provision
    readiness
  ];
  # No global LD_LIBRARY_PATH, unlike the earlier prototype: the pinned
  # VS Code preload and the shared nix-ld shim resolve libraries the same
  # way they do on the QEMU ARM64 guest.

  # The matching base initramfs mounts kwdata before NixOS stage 2. Verify
  # that exact mount, rather than letting a missing disk become root storage.
  systemd.services.lab-storage = {
    description = "Verify the persistent Unkernel lab disk";
    wantedBy = [ "local-fs.target" ];
    before = [ "local-fs.target" ];
    unitConfig.DefaultDependencies = false;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    path = with pkgs; [
      util-linux
      coreutils
    ];
    script = ''
      test "$(findmnt -n -M /data -o FSTYPE)" = ext4
      test "$(findmnt -n -M /data -o SOURCE)" = /dev/wdb
      test "$(blkid -s LABEL -o value /dev/wdb)" = kwdata
      install -d -m 0755 /data/lab /data/lab/home
      install -d -m 0700 /data/lab/docker /data/lab/ssh
      install -d -m 0755 /data/lab/authorized_keys
    '';
  };
  fileSystems."/home" = {
    device = "/data/lab/home";
    fsType = "none";
    options = [
      "bind"
      "x-systemd.requires=lab-storage.service"
    ];
  };
  # Register the immutable store only when the image changes, retaining the
  # database and profile on the data disk across clean restarts.
  systemd.services.register-nix-paths = {
    description = "Register lab image store paths";
    wantedBy = [ "sysinit.target" ];
    before = [
      "sysinit.target"
      "shutdown.target"
      "nix-daemon.socket"
      "nix-daemon.service"
    ];
    after = [ "local-fs.target" ];
    conflicts = [ "shutdown.target" ];
    unitConfig.DefaultDependencies = false;
    environment.NIX_REMOTE = "local";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      if ! ${pkgs.diffutils}/bin/cmp -s /usr/lib/kw-image /nix/var/nix/.lab-registered; then
        ${config.nix.package}/bin/nix-store --load-db < /nix-path-registration
        ${pkgs.coreutils}/bin/cp /usr/lib/kw-image /nix/var/nix/.lab-registered
      fi
      ${pkgs.coreutils}/bin/mkdir -p /nix/var/nix/profiles
      ${
        if config.lab.bootFromSystemProfile then
          ''
            # The image init references the original closure for fallback boots.
            ${pkgs.coreutils}/bin/mkdir -p /nix/var/nix/gcroots
            ${pkgs.coreutils}/bin/ln -sfn "$(${pkgs.coreutils}/bin/readlink /sbin/init)" /nix/var/nix/gcroots/lab-image
            if [ ! -x /nix/var/nix/profiles/system/init ]; then
              ${config.nix.package}/bin/nix-env --profile /nix/var/nix/profiles/system \
                --set "/nix/store/$(${pkgs.coreutils}/bin/cat /usr/lib/kw-image)"
            fi
          ''
        else
          "${pkgs.coreutils}/bin/ln -sfn /run/current-system /nix/var/nix/profiles/system"
      }
    '';
  };
  virtualisation.docker = {
    enable = true;
    # student.nix enables rootless Docker for QEMU. Unkernel keeps the
    # rootful daemon: the pinned runtime requires the lab-crun adaptation
    # of the OCI spec (see the daemon settings below), and the student
    # reaches it through the docker group.
    rootless.enable = lib.mkForce false;
    rootless.setSocketVariable = lib.mkForce false;
    storageDriver = "overlay2";
    daemon.settings = {
      data-root = "/data/lab/docker";
      exec-opts = [ "native.cgroupdriver=cgroupfs" ];
      default-runtime = "lab-crun";
      runtimes.lab-crun.path = "${runtime}/bin/lab-crun";
      log-driver = "json-file";
      log-opts = {
        max-size = "5m";
        max-file = "2";
      };
      # Keep container layers on ext4; do not adopt containerd's image store.
      features.containerd-snapshotter = false;
    };
  };
  environment.etc."lab/crun-path".text = "${pkgs.crun}/bin/crun\n";
  systemd.services.docker = {
    requires = [ "lab-storage.service" ];
    after = [ "lab-storage.service" ];
    # Docker's embedded BuildKit executor selects runc independently of
    # default-runtime. Use the same OCI adaptation for Dockerfile RUN steps.
    environment.DOCKER_BUILDKIT_RUNC_COMMAND = "${runtime}/bin/lab-crun";
  };
  systemd.sockets.docker = {
    requires = [ "lab-storage.service" ];
    after = [ "lab-storage.service" ];
  };

  services.openssh = {
    enable = true;
    authorizedKeysFiles = lib.mkForce [ "/data/lab/authorized_keys/%u" ];
    hostKeys = [
      {
        path = "/data/lab/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AuthenticationMethods = "publickey";
      PermitRootLogin = "no";
      AllowAgentForwarding = false;
      X11Forwarding = false;
      LogLevel = "VERBOSE";
      AllowUsers = [ "student" ];
      AuthorizedKeysFile = "/data/lab/authorized_keys/%u";
    };
  };
  systemd.services.sshd = {
    requires = [ "lab-storage.service" ];
    after = [
      "lab-storage.service"
      "home.mount"
    ];
  };
  systemd.services.sshd-keygen = {
    requires = [ "lab-storage.service" ];
    after = [ "lab-storage.service" ];
  };
}
