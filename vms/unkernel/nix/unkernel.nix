{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.lab.bootFromSystemProfile = lib.mkEnableOption "booting the generation selected in the system profile";

  config = {
    # Unkernel mounts the root and supplies the kernel and devices before stage 2.
    boot = {
      kernel.enable = false;
      initrd.enable = false;
      loader.grub.enable = false;
      # NixOS 26.11 always writes boot metadata. Keep the older archive behavior.
      bootspec.enable = lib.mkIf (lib.versionOlder lib.trivial.release "26.11") false;
      modprobeConfig.enable = false;
    };
    fileSystems."/" = {
      device = "overlay";
      fsType = "overlay";
      options = [ "noauto" ];
    };
    system.build.installBootLoader = "${pkgs.coreutils}/bin/true";

    system.build.labInit = pkgs.writeShellScript "lab-init" ''
      # Unkernel replaces NixOS stage 1; supply its standard devtmpfs links.
      ${pkgs.coreutils}/bin/ln -sfn /proc/self/fd /dev/fd
      ${pkgs.coreutils}/bin/ln -sfn /proc/self/fd/0 /dev/stdin
      ${pkgs.coreutils}/bin/ln -sfn /proc/self/fd/1 /dev/stdout
      ${pkgs.coreutils}/bin/ln -sfn /proc/self/fd/2 /dev/stderr
      ${lib.optionalString config.lab.bootFromSystemProfile ''
        profile=/nix/var/nix/profiles/system
        if [ -x "$profile/init" ]; then
          exec "$profile/init" "$@"
        fi
      ''}exec ${config.system.build.toplevel}/init "$@"
    '';
    services.udev.enable = false;
    services.lvm.enable = false;
    services.timesyncd.enable = false;
    security.audit.enable = false;
    powerManagement.enable = false;
    # hvc0 carries boot diagnostics; students log in through SSH.
    console.enable = false;
    # This file derives limits from the stock ARM kernel, not Unkernel's kernel.
    # Keep Unkernel's ASLR defaults rather than applying incompatible limits.
    environment.etc."sysctl.d/55-nixos-aslr-entropy.conf".enable = false;
  };
}
