#!/usr/bin/env bash
# Saves a strip of 5 frames (centre-2 .. centre+2) with their frame numbers printed on them, for an agent to look at.
# Usage: strip.sh video.mp4 centre_frame out.jpg [width_per_frame=320]
set -euo pipefail
v="$1"; c="$2"; out="$3"; w="${4:-320}"; a=$((c-2)); b=$((c+2))
ffmpeg -loglevel error -y -i "$v" -vf "drawtext=text='%{n}':x=8:y=8:fontsize=44:fontcolor=yellow:box=1:boxcolor=black,select='between(n\,$a\,$b)',scale=$w:-1,tile=5x1" -frames:v 1 -q:v 4 "$out"
