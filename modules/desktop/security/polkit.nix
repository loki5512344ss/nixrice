# Polkit authentication agent for the niri session.
# The plan had a spawn-at-startup in the niri config (Task 4); the systemd
# user unit here already covers it and autostarts with the session.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [ kdePackages.polkit-kde-agent-1 ];

  systemd.user.services.polkit-kde-agent = {
    description = "KDE Polkit authentication agent";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };
}
