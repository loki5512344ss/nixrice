{ ... }: {
  # Generated on the target machine with:
  #   sudo nixos-generate-config --root /mnt
  # Replace these placeholders with the generated UUIDs before installation.
  fileSystems."/" = {
    device = "/dev/disk/by-uuid/REPLACE-WITH-ROOT-UUID";
    fsType = "btrfs";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/REPLACE-WITH-BOOT-UUID";
    fsType = "vfat";
  };

  # Configure swap only if a swap partition is created; generated config provides
  # its UUID and any required resume settings.
  # swapDevices = [ { device = "/dev/disk/by-uuid/<SWAP-UUID>"; } ];
}
