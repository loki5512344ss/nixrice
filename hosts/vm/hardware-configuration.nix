{ ... }: {
  fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
  boot.initrd.kernelModules = [ "virtio_gpu" "virtio_pci" ];
}
