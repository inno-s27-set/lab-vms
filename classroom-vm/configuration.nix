{
  lib,
  pkgs,
  ...
}:
let
  example = lib.cleanSourceWith {
    src = ../lab/example;
    filter =
      path: type:
      !(builtins.elem (builtins.baseNameOf path) [
        ".env"
        ".venv"
        "__pycache__"
        ".pytest_cache"
      ]);
  };
  labInit = pkgs.writeShellApplication {
    name = "lab-init";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.openssl
    ];
    text = ''
      if [ "$(id -un)" != student ]; then
        echo "Run lab-init as student." >&2
        exit 1
      fi
      if [ -e "$HOME/lab" ] || [ -L "$HOME/lab" ]; then
        echo "$HOME/lab already exists."
        exit 0
      fi
      umask 077
      project=$(mktemp -d "$HOME/.lab.XXXXXX")
      trap 'rm -rf -- "$project"' EXIT
      cp -rL ${example}/. "$project"
      chmod -R u+rwX "$project"
      install -m 0600 ${./compose.override.yaml} "$project/compose.override.yaml"
      install -m 0600 ${./extensions.json} "$project/.vscode/extensions.json"
      database_password=$(openssl rand -hex 24)
      observe_password=$(openssl rand -hex 24)
      printf 'POSTGRES_PASSWORD=%s\nZO_ROOT_USER_EMAIL=student@lab.invalid\nZO_ROOT_USER_PASSWORD=Lab%s!\n' \
        "$database_password" "$observe_password" > "$project/.env"
      mv -T --no-clobber "$project" "$HOME/lab"
      echo "Project ready at $HOME/lab"
    '';
  };
in
{
  imports = [ ./vscode-extensions.nix ];

  system.stateVersion = "26.11";
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking = {
    # Let NoCloud own /etc/hostname across boots and NixOS activations.
    hostName = "";
    useDHCP = true;
    nftables.enable = true;
    firewall.enable = true;
  };

  users = {
    mutableUsers = false;
    # SSH authorization arrives from IT at first boot; console passwords stay locked.
    allowNoPasswordLogin = true;
    users.student = {
      isNormalUser = true;
      uid = 1000;
      shell = pkgs.zsh;
      hashedPassword = "!";
      linger = true;
    };
    users.lab-admin = {
      isNormalUser = true;
      hashedPassword = "!";
    };
  };
  security.sudo.extraRules = [
    {
      users = [ "lab-admin" ];
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  services.openssh = {
    enable = true;
    openFirewall = true;
    authorizedKeysFiles = lib.mkForce [ "/etc/classroom/authorized_keys/%u" ];
    hostKeys = [
      {
        path = "/etc/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];
    settings = {
      AllowUsers = [
        "student"
        "lab-admin"
      ];
      AuthenticationMethods = "publickey";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowAgentForwarding = false;
      AllowTcpForwarding = "local";
      AllowStreamLocalForwarding = "local";
      X11Forwarding = false;
    };
  };
  services.fail2ban = {
    enable = true;
    jails.sshd.settings.enabled = true;
  };
  systemd.services.sshd-keygen.serviceConfig.StandardOutput = "journal+console";

  # IT's NoCloud seed supplies only instance metadata and root-owned login keys.
  # NixOS manages the users and generates the VM's own host key.
  services.cloud-init = {
    enable = true;
    settings = {
      datasource_list = [
        "NoCloud"
        "None"
      ];
      network.config = "disabled";
      users = [ ];
      disable_root = true;
      cloud_init_modules = [
        "write-files"
        "set_hostname"
        "update_hostname"
      ];
      cloud_config_modules = [ ];
      cloud_final_modules = [ ];
    };
  };

  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
  };
  # Only the student has a daemon. Stopping SSH sessions leaves Compose running.
  systemd.user.services.docker.unitConfig.ConditionUser = lib.mkForce "student";

  programs = {
    zsh.enable = true;
    starship.enable = true;
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc.lib
        zlib
        openssl
        icu
        libuuid
      ];
    };
  };
  environment.systemPackages = with pkgs; [
    curl
    docker-compose
    git
    gnutar
    gzip
    jq
    labInit
    python313
    unzip
    uv
    wget
  ];
}
