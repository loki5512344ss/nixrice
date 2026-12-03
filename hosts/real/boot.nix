{ ... }: {
  # Placeholder: overwritten by bootstrap.sh on the target machine
  # (UEFI: nodev + ESP, BIOS: the NVMe device). Safe default is no bootloader.
  boot.loader.grub.enable = false;
  boot.loader.efi.canTouchEfiVariables = false;
}
