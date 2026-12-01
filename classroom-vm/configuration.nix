{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../course-vm/student.nix
    ./vscode-extensions.nix
  ];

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
    users.student.uid = 1000;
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

  # Only the student has a daemon. Stopping SSH sessions leaves Compose running.
  systemd.user.services.docker.unitConfig.ConditionUser = lib.mkForce "student";
}
