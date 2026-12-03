# Niri: scrollable-tiling Wayland compositor (session for SDDM).
{ pkgs, ... }: {
  programs.niri.enable = true;
  # Binaries the keybinds spawn directly (session PATH): pamixer/brightnessctl
  # for the XF86 keys. xwayland-satellite: niri auto-spawns it for X11 clients
  # (since 25.08). grim/slurp/satty/wf-recorder ship inside the fish script
  # wrappers (makeWrapperArgs), not system-wide.
  environment.systemPackages = with pkgs; [
    xwayland-satellite
    pamixer
    brightnessctl
  ];
  security.polkit.enable = true;

  # Keybinds/config. Installed at niri's *system* config path
  # (/etc/niri/config.kdl, hardcoded in niri src/main.rs) rather than the user
  # path: on session start niri auto-creates ~/.config/niri/config.kdl with its
  # default config if neither file exists, which races (and then conflicts
  # with) HM activation under autologin. With the system file in place niri
  # loads it and never auto-creates; the owner can still override per-user
  # with ~/.config/niri/config.kdl.
  environment.etc."niri/config.kdl".source = ./niri-config.kdl;
}
