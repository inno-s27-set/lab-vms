{ lib, pkgs, ... }:

{
  imports = [ ./vscode.nix ];

  users.users.student = {
    isNormalUser = true;
    shell = pkgs.zsh;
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
    python313
    unzip
    uv
    wget
  ];
}
