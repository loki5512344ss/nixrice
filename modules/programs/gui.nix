# Graphical applications: file manager, office, viewers, messengers, themes.
# Terminal tools -> cli.nix, toolchains -> dev.nix.
{ pkgs, ... }:
let
  custom = import ../../packages { inherit pkgs; };
in {
  environment.systemPackages = with pkgs; [
    # --- music streaming (not in nixpkgs, ./packages)
    custom.spotifast

    # --- files / documents
    kdePackages.dolphin
    libreoffice-fresh
    zathura
    gnome-disk-utility
    qalculate-gtk

    # --- viewers / players
    imv
    mpv
    qpwgraph
    pavucontrol

    # --- screen capture
    gpu-screen-recorder
    gpu-screen-recorder-ui

    # --- browsers / messengers
    firefox           # the only browser (decision #36)
    ayugram-desktop   # Telegram mod
    vesktop           # temporary until Discord Phoenix (decision #19)
    bitwarden-desktop
    ente-auth

    # --- network GUI
    networkmanagerapplet   # provides nm-connection-editor

    # --- android
    scrcpy

    # --- creative / games (GUI)
    blockbench
    libresprite
    prismlauncher
    r2modman

    # --- editors (GUI)
    zed-editor      # code editor (Rust/GPUI, нативный)

    # --- desktop utilities
    nwg-look
    xwayland-satellite

    # --- themes: single set per role (rule: no clones)
    adw-gtk3
    bibata-cursors
    papirus-icon-theme
    qt6Packages.qt6ct
  ];
}
