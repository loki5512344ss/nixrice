{ lib, ... }: {
  imports = [
    ./hardware-configuration.nix
    ./boot.nix
    ./nvidia.nix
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

  networking.hostName = "nixrice-real";
  networking.useDHCP = true;
  services.displayManager.autoLogin.enable = lib.mkForce false;
  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "en_US.UTF-8";

  users.users.loki = {
    isNormalUser = true;
    extraGroups = [ "wheel" "audio" "networkmanager" ];
    initialPassword = "nixos";
  };

  # Bootloader lives in ./boot.nix (bootstrap.sh rewrites it on install).
  console.keyMap = "us";
  system.stateVersion = "26.05";
}
