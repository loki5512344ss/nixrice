# XDG desktop portals for the niri session, per the niri wiki recipe.
# programs.niri already enables the portal service, the gnome portal and a
# per-desktop config.niri section; this adds the gtk portal and the common
# fallbacks so FileChooser (and other non-gnome portals) land on gtk.
{ pkgs, ... }: {
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [ xdg-desktop-portal-gnome xdg-desktop-portal-gtk ];
    configPackages = with pkgs; [ pkgs.xdg-desktop-portal-gnome pkgs.xdg-desktop-portal-gtk ];
    config.common.default = [ "gnome" "gtk" ];
    config.common."org.freedesktop.impl.portal.FileChooser" = "gtk";
  };
  services.gnome.gnome-keyring.enable = true;
}
