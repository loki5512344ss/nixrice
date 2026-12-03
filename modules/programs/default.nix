# Software stack entry point: services + system-level programs.
# Packages live in cli.nix (terminal), gui.nix (graphical), dev.nix (toolchains).
# Inventory with verdicts: docs/SOFTWARE.md
{ pkgs, ... }:
let
  custom = import ../../packages { inherit pkgs; };
in {
  imports = [
    ./cli.nix
    ./gui.nix
    ./dev.nix
  ];

  # --- audio: pipewire is the single sound stack (no pulseaudio/alsa services)
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
    wireplumber.enable = true;
  };

  # --- gaming: steam (module pulls lib32), gamemode, minecraft, mod manager
  programs.steam = {
    enable = true;
    dedicatedServer.openFirewall = false;
    remotePlay.openFirewall = false;
  };
  programs.gamemode.enable = true;

  # --- containers: podman rootless (docker alias for compat)
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  # --- network services
  services.tailscale.enable = true;
  services.fwupd.enable = true;
  services.power-profiles-daemon.enable = true;   # the only power mechanism (№53)

  # --- android: adb/fastboot (scrcpy + tools); udev rules are built into
  # systemd nowadays (android-udev-rules was removed upstream)

  # --- firmware + fs tools that the system itself needs
  environment.systemPackages = with pkgs; [
    btrfs-progs
    dosfstools
    exfatprogs
    mtools
    ntfs3g
    sof-firmware
    zram-generator
  ];
  zramSwap.enable = true;

  # --- fonts: exactly 4 (+liberation), no zoo (SOFTWARE.md)
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    noto-fonts-color-emoji
    noto-fonts-cjk-sans # CJK: китайские/японские/корейские иероглифы
    material-symbols
    liberation_ttf
    custom.readex-pro
  ];
}
