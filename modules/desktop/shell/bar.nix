# ashell status bar for the niri session.
# nixpkgs ships ashell 0.12.1 (same as upstream latest). The config goes
# through home-manager's xdg.configFile because the HM ashell module may lag
# behind the raw config format.
{ pkgs, ... }: {
  environment.systemPackages = [ pkgs.ashell ];

  # Autostart with the session: niri's systemd integration binds
  # graphical-session.target. (Plan had this as a spawn-at-startup in the
  # niri config for Task 4; the unit here already covers it.)
  systemd.user.services.ashell = {
    description = "ashell status bar";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.ashell}/bin/ashell";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };

  # The config.toml is owned by the theme module (modules/themes): matugen
  # renders it from the wallpaper palette. Nothing to configure here.
  # (Initial config.toml appears after the first `wallpaper` run; until then
  # ashell runs on defaults.)
}
