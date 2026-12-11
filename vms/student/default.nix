{ lib, pkgs, ... }:

{
  imports = [
    ./shell.nix
    ../vscode
  ];

  # Account invariants shared by every course guest. A host importing only
  # this profile can override them with its own higher-priority settings.
  users = {
    mutableUsers = lib.mkDefault false;
    allowNoPasswordLogin = lib.mkDefault true;
    users.student = {
      uid = lib.mkDefault 1000;
      isNormalUser = true;
      hashedPassword = "!";
      linger = true;
    };
  };

  services.openssh = {
    enable = lib.mkDefault true;
    settings = {
      AuthenticationMethods = lib.mkDefault "publickey";
      PasswordAuthentication = lib.mkDefault false;
      KbdInteractiveAuthentication = lib.mkDefault false;
      PermitRootLogin = lib.mkDefault "no";
      AllowAgentForwarding = lib.mkDefault false;
      X11Forwarding = lib.mkDefault false;
      AllowTcpForwarding = lib.mkDefault "local";
      AllowStreamLocalForwarding = lib.mkDefault "local";
    };
  };

  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
  };

  programs = {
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
    python313
    unzip
    uv
    wget
  ];
}
