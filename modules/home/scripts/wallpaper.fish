#!/usr/bin/env fish
# Set the wallpaper via awww and regenerate the matugen color scheme.
# Usage: wallpaper <image>   — set wallpaper + repaint the system
#        wallpaper           — re-apply the last wallpaper (used at login)
# (awww-daemon is spawned by niri at session start.)

set -l img $argv[1]
if test -z "$img"
    # no argument: re-apply the last wallpaper (used at login)
    set img (cat ~/.cache/wallpaper-current 2>/dev/null)
end
if test -z "$img" -o ! -f "$img"
    # nothing saved yet: fall back to the bundled default
    set img ~/Pictures/Wallpapers/red-moon.png
end
if not test -f "$img"
    echo "wallpaper: no such file: $img" >&2
    exit 1
end

awww img "$img"; or exit 1
# --prefer: without it matugen needs a terminal to pick between multiple
# source colors and fails when spawned by niri (verified: real wallpapers hit
# "multiple source colors" even interactively); saturation = vivid accent.
matugen --prefer saturation image "$img"
if test $status -ne 0
    notify-send -u critical "Wallpaper" "matugen failed — палитра не обновлена"
    exit 1
end
echo "$img" > ~/.cache/wallpaper-current
# Remember the last wallpapers for nixrice-center (newest first, deduped).
set -l hist ~/.cache/wallpaper-history
set -l old (grep -vxF -- "$img" $hist 2>/dev/null)
printf '%s\n' "$img" $old | head -n 20 > $hist
notify-send "Wallpaper" "Set "(path basename "$img")
