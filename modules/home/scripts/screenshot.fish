#!/usr/bin/env fish
# Screenshot via the grim -> slurp -> satty pipeline.
# Usage: screenshot [area|full]
# (Ported from the owner's bash screenshot.sh; area = slurp selection,
# empty selection / Esc = cancel.)

set -l mode "area"
if test (count $argv) -ge 1
    set mode $argv[1]
end

set -l dir "$HOME/Pictures/Screenshots"
mkdir -p "$dir"
set -l file "$dir/screenshot_"(date +%Y-%m-%d_%H-%M-%S)".png"

switch $mode
    case full
        grim - | satty \
            --filename - \
            --early-exit \
            --copy-command wl-copy \
            --output-filename "$file"
    case area
        set -l sel (slurp 2>/dev/null)
        if test -z "$sel"
            exit 0  # selection cancelled (Esc)
        end
        grim -g "$sel" - | satty \
            --filename - \
            --early-exit \
            --copy-command wl-copy \
            --output-filename "$file"
    case '*'
        echo "usage: screenshot [area|full]" >&2
        exit 1
end
