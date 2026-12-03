#!/usr/bin/env fish
# Screen recording toggle: start/stop wf-recorder (SIGINT finalizes the file).
# (Ported from the owner's record-toggle.sh; the output lookup now parses
# `niri msg focused-output`'s `Output "make model serial" (NAME)` line —
# the old awk '{print $2}' grabbed the quoted make/model, not the name.)

if pgrep -x wf-recorder >/dev/null 2>&1
    pkill -INT -x wf-recorder
    exit 0
end

set -l dir "$HOME/Videos/Recordings"
mkdir -p "$dir"
set -l file "$dir/recording_"(date +%Y-%m-%d_%H-%M-%S)".mp4"

set -l line (niri msg focused-output 2>/dev/null | head -1)
set -l output (string match -r '\(([^)]+)\)$' -- $line | tail -1)

if test -n "$output"
    nohup wf-recorder --output "$output" --file "$file" >/dev/null 2>&1 &
else
    nohup wf-recorder --file "$file" >/dev/null 2>&1 &
end
