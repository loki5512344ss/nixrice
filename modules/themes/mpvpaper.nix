{ pkgs, ... }:
let
  startMpvpaper = pkgs.writeShellScript "start-mpvpaper-wallpaper" ''
    set -eu
    video="$(cat "$HOME/.cache/wallpaper-current-video")"
    test -f "$video"
    exec ${pkgs.mpvpaper}/bin/mpvpaper \
      --auto-pause --auto-mode FULL --layer bottom \
      --mpv-options "no-audio hwdec=auto loop-file=inf" \
      ALL "$video"
  '';
in
{
  home-manager.users.loki = {
    home.packages = [ pkgs.mpvpaper ];

    systemd.user.services.mpvpaper = {
      Unit = {
        Description = "Video wallpaper on all Wayland outputs";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${startMpvpaper}";
        Restart = "on-failure";
      };
    };
  };
}
