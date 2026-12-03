# fish login shell for loki: system side + home-manager config + session
# helper scripts (screenshot / record-toggle / wallpaper) installed on PATH.
# Scripts are installed with writers.writeFishBin so they keep their
# `#!/usr/bin/env fish` shebang (writeShellScriptBin would stamp sh over them)
# and get a fish syntax check at build time. makeWrapperArgs pins the tools
# each script needs so the binds work regardless of the session PATH.
{ pkgs, lib, ... }: {
  programs.fish.enable = true;          # nixos-сторона
  users.users.loki.shell = pkgs.fish;
  home-manager.users.loki = {
    programs.fish = {
      enable = true;
      shellAbbrs = { gst = "git status"; ll = "eza -la"; };
      interactiveShellInit = ''
        set -gx EDITOR nvim
      '';
      # update        — полный апдейт: обновить flake.lock + rebuild switch
      # update-flake  — только обновить flake.lock (инпуты), без пересборки
      functions = {
        update = {
          description = "nixrice: flake update + rebuild switch";
          body = ''
            set -l dir (set -q NIXRICE_DIR; and echo $NIXRICE_DIR; or echo /storage/nixrice)
            set -l host (string match -q '*vm*' $hostname; and echo vm; or echo real)
            nix flake update --flake $dir
            and sudo nixos-rebuild switch --flake $dir#$host
          '';
        };
        update-flake = {
          description = "nixrice: обновить только flake.lock";
          body = ''
            set -l dir (set -q NIXRICE_DIR; and echo $NIXRICE_DIR; or echo /storage/nixrice)
            nix flake update --flake $dir
          '';
        };
      };
    };
    # starship init is wired by HM itself (programs.starship.enable); the
    # manual `starship init fish | source` here was a duplicate (Task 2 review).
    programs.starship.enable = true;

    home.packages = with pkgs; [
      awww        # wallpaper daemon, spawned by niri; wallpaper.fish drives it
      matugen     # color scheme from the wallpaper
      libnotify   # notify-send for script feedback

      (writers.writeFishBin "screenshot" {
        makeWrapperArgs = [
          "--prefix" "PATH" ":" (lib.makeBinPath [ grim slurp satty wl-clipboard ])
        ];
      } (builtins.readFile ./scripts/screenshot.fish))

      (writers.writeFishBin "record-toggle" {
        makeWrapperArgs = [
          "--prefix" "PATH" ":" (lib.makeBinPath [ wf-recorder ])
        ];
      } (builtins.readFile ./scripts/record-toggle.fish))

      (writers.writeFishBin "wallpaper" {
        makeWrapperArgs = [
          "--prefix" "PATH" ":" (lib.makeBinPath [ awww matugen libnotify ])
        ];
      } (builtins.readFile ./scripts/wallpaper.fish))
    ];
  };
}
