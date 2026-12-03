# SDDM display manager (Wayland) with sddm-astronaut theme.
# VM host: autologin straight into niri. On the real host override with
# services.displayManager.autoLogin.enable = lib.mkForce false;
{ pkgs, ... }: {
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    package = pkgs.kdePackages.sddm;
    theme = "sddm-astronaut";
    extraPackages = with pkgs.kdePackages; [ qtsvg qt5compat qtdeclarative qtmultimedia ];
  };
  services.displayManager.autoLogin = { enable = true; user = "loki"; };  # vm-хост only
}
