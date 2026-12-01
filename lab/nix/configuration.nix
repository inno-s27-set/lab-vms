{
  config,
  lib,
  nodeCloneFirst,
  pkgs,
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
    text = builtins.readFile (if nodeCloneFirst then ../guest/provision-ssh.sh else ../guest/provision.sh);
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
      ${if nodeCloneFirst then ''
        systemctl is-active --quiet lab-control.service
        runuser -u student -- test -w /home/student
      '' else "test -w /home/student/lab"}
      echo "NixOS, systemd, persistent storage, Docker and SSH are ready."
    '';
  };
in
{
  imports = [ ./unkernel.nix ];
  nixpkgs.hostPlatform = "aarch64-linux";
  system.stateVersion = "26.05";
  networking = {
    hostName = "unkernel-lab";
    useDHCP = false;
    # Docker manages its bridge and NAT rules. The only host listeners are
    # the launcher's loopback forwards; this prototype is a local dev guest.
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
  documentation.enable = false;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  users.users.student = {
    isNormalUser = true;
    uid = 1000;
    group = "students";
    extraGroups = [ "docker" ];
    shell = pkgs.bashInteractive;
    initialHashedPassword = "!";
  };
  users.groups.students.gid = 1000;
  environment.systemPackages = with pkgs; [
    bashInteractive
    git
    curl
    wget
    gnutar
    gzip
    unzip
    xz
    jq
    procps
    iproute2
    util-linux
    e2fsprogs
    docker-compose
    python3
    uv
    provision
    readiness
  ];
  # ARM64 VS Code Server and native extensions use the ordinary ELF loader.
  # This is a compatibility setup; a real Remote-SSH session is an acceptance gate.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      openssl
      icu
      libuuid
    ];
  };
  environment.variables.LD_LIBRARY_PATH = lib.makeLibraryPath config.programs.nix-ld.libraries;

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
    before = [ "sysinit.target" "shutdown.target" "nix-daemon.socket" "nix-daemon.service" ];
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
      ${pkgs.coreutils}/bin/ln -sfn /run/current-system /nix/var/nix/profiles/system
    '';
  };
  virtualisation.docker = {
    enable = true;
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
      PermitRootLogin = "no";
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
  # The pinned Node kernel uses this host-only transport for VM commands.
  systemd.services.lab-control = lib.mkIf nodeCloneFirst {
    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];
    serviceConfig = {
      ExecStart = "/usr/bin/kwbox tty serve";
      Restart = "on-failure";
      Environment = "PATH=/run/current-system/sw/bin:/run/wrappers/bin:/usr/bin:/bin";
    };
  };
  environment.etc."lab/example" = lib.mkIf (!nodeCloneFirst) {
    source = lib.cleanSourceWith {
      src = ../example;
      filter =
        path: type:
        !(builtins.elem (builtins.baseNameOf path) [
          ".env"
          ".venv"
          "__pycache__"
          ".pytest_cache"
        ]);
    };
  };
}
