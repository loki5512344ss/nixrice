{ ... }: {
  imports = [
    ./hardware-configuration.nix
    ../../modules/desktop/session/niri.nix
    ../../modules/desktop/session/sddm.nix
    ../../modules/desktop/shell/bar.nix
    ../../modules/desktop/shell/launcher.nix
    ../../modules/desktop/security/lock.nix
    ../../modules/desktop/security/portals.nix
    ../../modules/desktop/security/polkit.nix
    ../../modules/themes
    ../../modules/themes/gc.nix
    ../../modules/programs
    ../../modules/home
  ];
  networking.hostName = "nixrice-vm";
  networking.useDHCP = true;
  networking.firewall.enable = false;   # VM: allow ssh hostfwd etc.
  # ssh for debugging from the host (build-vm forwards 2222 -> 22)
  services.openssh.enable = true;
  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "en_US.UTF-8";

  users.users.loki = {
    isNormalUser = true;
    extraGroups = [ "wheel" "video" "audio" "networkmanager" ];
    initialPassword = "nixos";
  };

  boot.loader.grub.device = "nodev";
  # serial console for debugging (qemu -serial captures it)
  boot.kernelParams = [ "console=ttyS0" ];
  console.keyMap = "us";

  system.stateVersion = "26.05";
}
