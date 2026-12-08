{
  lib,
  ...
}:
{
  # The department guest is the same course VM, including the student profile,
  # the pinned VS Code preload and the student-owned rebuild checkout.
  imports = [
    ../qemu/configuration.nix
    ../rebuild/guest.nix
  ];

  # IT supplies the real hostname through the seed. Keep a usable name until
  # that seed is attached, otherwise systemd and Docker start with an empty
  # hostname.
  networking.hostName = lib.mkForce "hyperv-001";

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  # Hyper-V Gen2 puts the boot disk on the synthetic SCSI controller and the
  # adapter on the synthetic network controller. Both must be in the initrd,
  # otherwise the installed system cannot find its root filesystem.
  virtualisation.hypervGuest.enable = true;
  boot.initrd.availableKernelModules = [
    "hv_vmbus"
    "hv_storvsc"
    "hv_netvsc"
    "sd_mod"
  ];
}
