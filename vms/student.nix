{ lib, pkgs, ... }:

{
  imports = [
    ./student-shell.nix
    ./vscode
  ];

  users.users.student = {
    isNormalUser = true;
    hashedPassword = "!";
    linger = true;
  };

  services.openssh = {
    enable = lib.mkDefault true;
    settings = {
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
