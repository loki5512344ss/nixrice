# Aggregator for user (home-manager) modules. Each child sets
# home-manager.users.<user> and/or NixOS-level user options.
{ ... }: {
  imports = [ ./fish.nix ];
  home-manager.users.loki.home.stateVersion = "26.05";
}
