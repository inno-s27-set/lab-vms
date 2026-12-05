{
  config,
  pkgs,
  rebuildSource,
}:
let
  system = config.system.build.toplevel;
  closure = pkgs.closureInfo { rootPaths = [ system ]; };
  inherit (config.image) baseName;
  efiArch = if pkgs.stdenv.hostPlatform.isAarch64 then "aa64" else "x64";
  bootLoader = "${config.systemd.package}/lib/systemd/boot/efi/systemd-boot${efiArch}.efi";
in
pkgs.runCommand "${baseName}-offline-image"
  {
    nativeBuildInputs = with pkgs; [
      config.nix.package.out
      config.system.build.nixos-install
      dosfstools
      e2fsprogs.bin
      fakeroot
      jq
      mtools
      qemu-utils
      systemd.out
      util-linux
    ];
  }
  ''
    root="$PWD/root"
    esp="$PWD/esp"
    mkdir -p "$root/etc" "$esp/loader/entries" "$esp/EFI/nixos"
    cp -R ${rebuildSource} "$root/etc/nixos"
    chmod -R u+w "$root/etc/nixos"

    # Install the closure, Nix database and generation 1 without a chroot.
    export NIX_REMOTE=local
    export NIX_STATE_DIR="$TMPDIR/nix-state"
    nix-store --load-db < ${closure}/registration
    # nixos-install checks traversal permissions on the staging root's parents.
    chmod 0755 "$TMPDIR"
    nixos-install --root "$root" --system ${system} \
      --no-bootloader --no-root-passwd --no-channel-copy --substituters ""

    install -D -m 0644 ${bootLoader} "$esp/EFI/systemd/systemd-boot${efiArch}.efi"
    install -D -m 0644 ${bootLoader} "$esp/EFI/BOOT/BOOT${pkgs.lib.toUpper efiArch}.EFI"

    # Seed one boot entry. NixOS manages the ESP from the first rebuild onward.
    bootSpec=${system}/boot.json
    bootField() {
      jq -er ".\"org.nixos.bootspec.v1\" | $1" "$bootSpec"
    }
    cp -L "$(bootField .kernel)" "$esp/EFI/nixos/kernel.efi"
    cp -L "$(bootField .initrd)" "$esp/EFI/nixos/initrd.efi"
    bootOptions=$(bootField '(["init=" + .init] + .kernelParams) | join(" ")')
    cat > "$esp/loader/entries/nixos-offline.conf" <<EOF
    title NixOS generation 1
    linux /EFI/nixos/kernel.efi
    initrd /EFI/nixos/initrd.efi
    options $bootOptions
    EOF
    printf 'default nixos-offline.conf\ntimeout 0\n' > "$esp/loader/loader.conf"

    espSize=512M
    truncate -s "$espSize" esp.raw
    mkfs.vfat -F 32 -n ESP esp.raw
    mcopy -s -i esp.raw "$esp/EFI" "$esp/loader" ::/

    # Allow for ext4 metadata. The guest grows the filesystem to fill the partition.
    stagingMiB=$(du -sm "$root" | cut -f1)
    rootMiB=$((stagingMiB + stagingMiB / 4 + 256))
    truncate -s "$rootMiB"M root.raw
    # Translate staging ownership to root without a user namespace.
    fakeroot mkfs.ext4 -q -L nixos -d "$root" root.raw

    mkdir repart.d
    cat > repart.d/10-esp.conf <<EOF
    [Partition]
    Type=esp
    Label=ESP
    SizeMinBytes=$espSize
    SizeMaxBytes=$espSize
    CopyBlocks=$PWD/esp.raw
    EOF
    cat > repart.d/20-root.conf <<EOF
    [Partition]
    Type=root
    Label=nixos
    CopyBlocks=$PWD/root.raw
    EOF
    systemd-repart --dry-run=no --empty=create --size=${toString config.virtualisation.diskSize}M \
      --definitions="$PWD/repart.d" disk.raw

    mkdir -p "$out"
    qemu-img convert -f raw -O qcow2 -c disk.raw "$out/${baseName}.qcow2"
  ''
