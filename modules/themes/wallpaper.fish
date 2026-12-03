set -l img $argv[1]
if test -z "$img"
    set img (cat ~/.cache/wallpaper-current 2>/dev/null)
end
if test -z "$img" -o ! -f "$img"
    set img ~/Pictures/Wallpapers/red-moon.png
end
if not test -f "$img"
    echo "wallpaper: no such file: $img" >&2
    return 1
end

set -l ext (string lower -- (path extension "$img"))
if not contains -- "$ext" .mp4 .webm
    # Keep the existing image path/script as the single implementation.
    systemctl --user stop mpvpaper.service 2>/dev/null; or true
    command wallpaper "$img"
    return $status
end

# matugen only reads still images, so derive one first-frame poster per video.
set -l poster_dir "$HOME/.cache/wallpaper-posters"
mkdir -p "$poster_dir"; or return 1
set -l poster "$poster_dir/"(path basename "$img").png
ffmpeg -hide_banner -loglevel error -y -i "$img" -frames:v 1 "$poster"; or return 1

# Display the poster immediately behind mpvpaper while the video service starts.
awww img "$poster"; or return 1
echo "$img" > ~/.cache/wallpaper-current-video
systemctl --user restart mpvpaper.service; or return 1

matugen --prefer saturation image "$poster"
if test $status -ne 0
    notify-send -u critical "Wallpaper" "matugen failed — палитра не обновлена"
    return 1
end
echo "$img" > ~/.cache/wallpaper-current
set -l hist ~/.cache/wallpaper-history
set -l old (grep -vxF -- "$img" $hist 2>/dev/null)
printf '%s\n' "$img" $old | head -n 20 > $hist
notify-send "Wallpaper" "Set "(path basename "$img")
