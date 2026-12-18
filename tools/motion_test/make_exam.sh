#!/usr/bin/env bash
# Renders the ten exam clips (about 2.5 minutes each, two at a time, finished ones are skipped) and turns them into small mp4 files.
# Needs an ffmpeg: FFMPEG=/path/to/ffmpeg (the PC has none; imageio-ffmpeg from pip carries one).
# Usage: FFMPEG=... tools/motion_test/make_exam.sh
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FFMPEG="${FFMPEG:?set FFMPEG to an ffmpeg binary}"
RAW="${RAW:-/tmp/motion_exam_raw}"; mkdir -p "$RAW"
CAPTURE_MIRROR=on "$HERE/../capture_mirror.sh" >/dev/null
export CAPTURE_MIRROR=keep CAPTURE_RES=960x540
# name hero move fault extra-args
JOBS=(
"clip_01 mydei basic snap"
"clip_02 mydei light slide --seconds=2.5"
"clip_03 saber basic arm"
"clip_04 mydei basic nohome"
"clip_05 archer basic coat"
"clip_06 welt light wrist"
"clip_07 mydei basic none"
"clip_08 welt light none"
"clip_09 saber basic none"
"clip_10 archer basic none"
)
run_one() {
  read -r name hero move fault extra <<<"$1"
  [[ -s "$HERE/$name.mp4" ]] && { echo "done $name"; return 0; }
  "$HERE/render_clip.sh" "$RAW/$name.avi" "$hero" "$move" "$fault" $extra >"$RAW/$name.log" 2>&1 || { echo "FAILED $name"; return 1; }
  "$FFMPEG" -loglevel error -y -i "$RAW/$name.avi" -c:v libx264 -crf 30 -pix_fmt yuv420p -an "$HERE/$name.mp4" && echo "done $name"
}
export -f run_one; export HERE FFMPEG RAW
printf '%s\n' "${JOBS[@]}" | xargs -P "${PARALLEL:-2}" -I{} bash -c 'run_one "{}"'
