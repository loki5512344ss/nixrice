# fuzzel application launcher. Super+D binding lands with the niri config
# (Task 4); here we only ship the binary and a placeholder config.
{ pkgs, ... }: {
  environment.systemPackages = [ pkgs.fuzzel ];

  home-manager.users.loki.xdg.configFile."fuzzel/fuzzel.ini".text = ''
    # Defaults for now; font and palette follow with the theming task.
    [main]
  '';
}
