# Lockscreen layer: swaylock-effects (installs the `swaylock` binary) and
# hypridle as the idle daemon.
{ pkgs, ... }: {
  # Lets swaylock authenticate the user against shadow.
  security.pam.services.swaylock = { };

  # NixOS module: hypridle systemd user service, wanted by
  # graphical-session.target (started by the niri session).
  services.hypridle.enable = true;

  environment.systemPackages = with pkgs; [ swaylock-effects ];

  home-manager.users.loki.xdg.configFile."hypr/hypridle.conf".text = ''
    general {
      # swaylock-effects installs the `swaylock` binary.
      lock_cmd = pidof swaylock || swaylock
      before_sleep_cmd = swaylock
      after_sleep_cmd = niri msg action power-on-monitors
      ignore_dbus_inhibit = false
    }

    # Blank the screens, then lock.
    listener {
      timeout = 600
      on-timeout = niri msg action power-off-monitors
      on-resume = niri msg action power-on-monitors
    }

    listener {
      timeout = 900
      on-timeout = swaylock
    }
  '';
}
