#!/usr/bin/env bash
# Turns a Movie Maker AVI into what an AI can read cheaply (scratch tool from result 24):
#   <out>_sheet.png  16 frames, 4x4, 480 px each, time stamp in each cell (one 1920x1080 image)
#   <out>_audio.txt  loudness every 100 ms (RMS dB), so "the hit sound starts at 1.1 s" can be
#                    checked against the frame with the impact flash
# usage: movie_to_sheet.sh <movie.avi> <out_prefix> [frames_per_second_to_sample=2]
set -euo pipefail
IN="$1"; OUT="$2"; FPS="${3:-2}"
ffmpeg -y -loglevel error -i "$IN" -vf "fps=$FPS,scale=480:-1,drawtext=text='%{eif\:t*1000\:d} ms':x=6:y=6:fontsize=26:fontcolor=yellow:box=1:boxcolor=black,tile=4x4" -frames:v 1 "${OUT}_sheet.png"
ffmpeg -hide_banner -nostats -i "$IN" -vn \
  -af "asetnsamples=n=4800:p=0,astats=metadata=1:reset=1,ametadata=print:key=lavfi.astats.Overall.RMS_level:file=-" \
  -f null - 2>/dev/null | grep -o 'RMS_level=.*' | cut -d= -f2 \
  | awk '{printf "%.1f s  %6.1f dB\n", (NR-1)/10, $1}' > "${OUT}_audio.txt"
echo "wrote ${OUT}_sheet.png and ${OUT}_audio.txt"
