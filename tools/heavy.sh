#!/usr/bin/env bash
# heavy.sh <command...>: runs one heavy command (Godot, Blender, captures) when it fits in memory. Shared by several sessions.
# Follows "Memory on the owner's Windows PC" in ~/.claude/CLAUDE.md: two pools, what the command needs plus 1000 MB free,
# starts about a minute apart, nothing new while the machine struggles, one full test run always allowed.
#   captures that film a copy of the project (screenshot, capture_clip, watch, ...)  WSL pool, 4200 MB; may run beside a test run of the same folder
#   face_sheet, style_compare (Linux Godot in the folder itself)                     WSL pool, 4200 MB; alone in the folder
#   verify.sh, test.sh without a path                                               Windows pool, 7000 MB; alone in the folder
#   anything else                                                                    both pools, 2000 MB; alone in the folder
# HEAVY_POOL=wsl|win|both, HEAVY_MB=<n> override the guess; HEAVY_ALONE=0 for read-only commands; HEAVY_WAIT=<seconds>. Waits up to 9 minutes; exit 75 = still busy, try later.
# `heavy.sh --who` lists what runs, `heavy.sh --plan <command...>` says what it would need and starts nothing.
#   the same films, and the fx benches, with CAPTURE_GPU=1 (graphics card, Windows)   Windows pool, GPU_MB; one at a time on the whole PC
# A film that runs too long is stopped (exit 124): a still after 6 minutes, any other film after 20. HEAVY_MAX=<seconds> changes it.
# Films: one at a time per project copy; with CAPTURE_MIRROR_DIR=<own folder> they run beside other sessions' films.
# Waiting is first come, first served per folder; export HEAVY_SINCE=$(date +%s) once so retries keep their place.
# Replace this file with mv, never edit it in place.
# The waiting line lives in /tmp on purpose: a restart empties it, so no dead job can hold a place.
S="${HEAVY_QUEUE_DIR:-/tmp/gameboy-queue}"; mkdir -p "$S"
[ $# -gt 0 ] || { echo "usage: heavy.sh <command...>" >&2; exit 2; }
running() { pgrep -af 'Godot_v4|blender\.exe' | grep -v 'heavy\.sh' | grep -vE '^[0-9]+ ([^ ]*/)?(ba|z)?sh |xvfb-run' ; }
[ "$1" = --who ] && { running | cut -c1-200; exit 0; }
plan=0; [ "$1" = --plan ] && { plan=1; shift; }
here="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
GPU_MB=2100   # one graphics-card film: 1360 to 2051 MB of Windows memory (golden battle), measured 27 Dec 2026; its 1.9 GB on the card is not counted
line="$*"; pool=both; mb=2000; linux_mb=""; alone=1; full=0; film=0
case "$line" in
  *verify.sh*) pool=win; mb=7000; full=1 ;;
  *test.sh*test_battle_scene*) pool=win; mb=2100 ;;
  *test.sh*test_content_registry*) pool=win; mb=2000 ;;   # loads every hero and effect once
  *test.sh*res://*) pool=win; mb=2500 ;;
  *test.sh*) pool=win; mb=7000; full=1 ;;
  *face_sheet*) pool=wsl; mb=4200; alone=0 ;;   # only reads the project: may run beside a test run or import of the same folder
  *style_compare*) pool=wsl; mb=4200 ;;
  *capture_clip*|*screenshot.sh*|*move_strip*|*move_frames*|*move_video*|*pipeline_probe*|*check_pose_cover*|*"move.sh "*" watch"*) pool=wsl; mb=4200; alone=0; film=1 ;;
esac
# a command that also builds or imports is not a plain capture
case "$line" in *" build "*|*import*|*blender*) [ $full = 1 ] || { pool=both; alone=1; film=0; [ $mb -lt 2700 ] || { linux_mb=$mb; mb=2700; }; } ;; esac
# With the Linux Godot (every worktree of tools/worktree.sh uses it) tests, checks and imports use WSL memory. Blender stays a Windows program.
case "${GODOT_BIN:-}" in *linux*) case "$line" in *blender*|*pipeline.sh*) ;; *) [ $pool = wsl ] || { pool=wsl; mb=${linux_mb:-$mb}; linux_mb=""; } ;; esac ;; esac
# One small test file or the content check on the Linux Godot: 1.0 to 1.3 GB, measured 26 and 27 Dec 2026 (2500 is the Windows number).
[ $pool = wsl ] && case "$line" in *test_battle_scene*|*test_content_registry*) ;; *test.sh*res://*|*validate_content.gd*) mb=1500 ;; esac
# CAPTURE_GPU=1: Windows Godot films with the graphics card (tools/lib_capture.sh). It needs Windows memory, and the card's 6 GB take one film.
# It is the normal way to film since 27 Dec 2026 for the project's own scripts (tools/...). CAPTURE_GPU=0 films on the processor.
# Someone's own wrapper script is not switched by itself: it may start the software Godot directly.
gpu=0
if [ -z "${CAPTURE_GPU:-}" ]; then case "$1" in tools/*.sh|"$here"/tools/*.sh) CAPTURE_GPU=1 ;; *) CAPTURE_GPU=0 ;; esac; fi
export CAPTURE_GPU
if [ "$CAPTURE_GPU" = 1 ]; then
  case "$line" in *fx_bench.sh*) film=1; alone=0 ;; esac
  case "$line" in *" build "*|*import*|*blender*|*pipeline_probe*|*check_pose_cover*|*--windowed*) film=0 ;; esac
  # anything that is not such a film takes its usual route and is counted that way
  if [ $film = 1 ]; then gpu=1; pool=win; mb=$GPU_MB; linux_mb=""; else unset CAPTURE_GPU; fi
fi
# A picture that never came held the line for 45 minutes on 26 Dec 2026. The time counts from the start, not the wait.
max=0; [ $film = 1 ] && max=1200
case "$line" in *screenshot.sh*) [ $film = 1 ] && max=360 ;; esac
max=${HEAVY_MAX:-$max}
# How long nobody else may start after this job. A film copies the project before its Godot shows up, so it needs the full minute.
# A small Linux check is running within seconds, and wsl_growing counts what it still has to grow (27 Dec 2026: 22 jobs stood in line behind this).
settle=60; [ $pool = wsl ] && [ $film = 0 ] && [ $mb -le 1500 ] && settle=15
[ -n "${HEAVY_POOL:-}" ] && pool=$HEAVY_POOL
[ -n "${HEAVY_MB:-}" ] && { mb=$HEAVY_MB; linux_mb=""; }
# HEAVY_ALONE=0: for a command that only READS the project (one test file, a check script): it may run beside
# another job of the same folder. Never for import, verify, pipeline or anything that writes.
[ -n "${HEAVY_ALONE:-}" ] && alone=$HEAVY_ALONE
# What the Linux Godots that already run still have to grow (each one is counted as FULL_MB when loaded), whoever started them.
# Without this, films that were still loading looked small, too many were let in, and WSL died twice on 25 Dec 2026.
FULL_MB=4200   # a film: 2.7 GB of its own plus 1.4 GB shared, measured 4204 MB on 25 Dec 2026
HOST_MB=500     # Windows must have this much free when a Linux job starts (WSL lives in Windows memory)
CHECK_MB=1500  # a --headless check or test file, measured 1.3 GB
BATTLE_TEST_MB=2100   # tests/integration/test_battle_scene.gd alone, measured 1845 MB on 26 Dec 2026
REGISTRY_TEST_MB=2000   # tests/integration/test_content_registry.gd alone, measured 1761 MB on 26 Dec 2026
wsl_growing() { ps -eo rss,comm,args | awk -v full=$FULL_MB -v big=$BATTLE_TEST_MB -v all=$REGISTRY_TEST_MB -v small=$CHECK_MB '$2 ~ /^Godot_v4/ && /linux/ {g=(/test_battle_scene/ ? big : /test_content_registry/ ? all : / --headless/ ? small : full)-$1/1024; if (g>0) s+=g} END {print int(s)}'; }
films_running() { ps -eo comm,args | awk '$1 ~ /^Godot_v4/ && /linux/ && !/ --headless/ {n++} END {print n+0}'; }
wsl_free() { echo $(( $(free -m | awk '/^Mem:/{print $7}') - $(wsl_growing) )); }   # may go below zero
win_free() { powershell.exe -NoProfile -Command "[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1024)" 2>/dev/null </dev/null | tr -dc '0-9'; }
if [ $plan = 1 ]; then echo "pool=$pool needs=${mb}+1000 MB alone_in_folder=$alone full_test_run=$full; free now (minus what running Godots still grow): WSL $(wsl_free) MB, Windows $(win_free) MB"; exit 0; fi
end=$((SECONDS + ${HEAVY_WAIT:-540}))   # HEAVY_WAIT=<seconds>: wait longer, for a background job
left() { local t=$((end - SECONDS)); [ $t -gt 0 ] && echo $t || echo 0; }
# Which lock: a film works on a COPY of the project (tools/capture_mirror.sh), so films wait for each other per copy.
# Set CAPTURE_MIRROR_DIR=<your own folder> and your films run beside films on other copies, memory allowing.
key="$here"; kind=""
if [ $gpu = 1 ]; then key="_graphics_card"
elif [ $film = 1 ] && [ "${CAPTURE_MIRROR:-on}" != off ]; then key="${CAPTURE_MIRROR_DIR:-$HOME/.cache/gameboy-capture-mirror}"
elif [ $film = 1 ]; then alone=1
elif [ $alone != 1 ]; then kind="_films"; fi
lock="$S/folder$(echo "$key" | tr '/ ' '__')$kind.lock"
# First come, first served: every waiting job holds a ticket; the oldest ticket of a job that is still alive goes first.
# A retry loop keeps its place by setting HEAVY_SINCE once:  export HEAVY_SINCE=$(date +%s)
qdir="$lock.q"; mkdir -p "$qdir"
ticket="$qdir/$(printf '%012d' "${HEAVY_SINCE:-$(date +%s)}").$$"
trap 'rm -f "$ticket"' EXIT
first() {
  local t
  for t in $(ls "$qdir" 2>/dev/null | sort); do
    if kill -0 "${t##*.}" 2>/dev/null; then [ "$qdir/$t" = "$ticket" ]; return; fi
    rm -f "$qdir/$t"
  done
  return 0
}
exec 8>"$lock"
take_folder() {
  : > "$ticket"
  until first && flock -n 8; do
    [ "$(left)" -eq 0 ] && { echo "BUSY: another heavy job runs in $key${why:+; before that: $why}"; exit 75; }
    sleep 3
  done
  rm -f "$ticket"
}
# Fair between folders too: a job that has waited FAIR seconds for memory goes before every younger job. Without this,
# small tests kept eating the memory a film was waiting for (two films waited over 25 minutes on 26 Dec 2026).
# A job that could never fit in this machine's memory holds nobody up.
FAIR=${HEAVY_FAIR:-480}; since="${HEAVY_SINCE:-$(date +%s)}"; needs="$S/needs"; mkdir -p "$needs"
note="$needs/$(printf '%012d' "$since").$$.${linux_mb:-$mb}"
trap 'rm -f "$ticket" "$note"' EXIT
older_waits() {   # prints the process number of an older job that is owed the memory
  local t s p n total; total=$(free -m | awk '/^Mem:/{print $2}')
  for t in $(ls "$needs" 2>/dev/null | sort); do
    IFS=. read -r s p n <<< "$t"
    [ "$p" = $$ ] && return
    kill -0 "$p" 2>/dev/null || { rm -f "$needs/$t"; continue; }
    s=$((10#$s)); [ "$s" -ge "$since" ] && return
    [ $(($(date +%s) - s)) -ge "$FAIR" ] || continue
    [ $((n + 1000)) -le "$total" ] || continue
    # A small job may still slip in beside a running film when the older job would fit all the same once that film ends.
    [ $(($(wsl_free) + $(films_running) * FULL_MB - ${linux_mb:-$mb})) -ge $((n + 1000)) ] && continue
    echo "$p"; return
  done
}
why=""; take_folder
win=$(echo "$here" | sed -E 's#^/mnt/([a-z])/#\U\1:/#; s#/#\\#g')
while :; do
  # Films on the graphics card line up apart from the Linux jobs: they use other memory. In one line, a film that found too little
  # memory once went behind 25 Linux jobs and lost ten minutes (27 Dec 2026). Every other Windows job takes both lines.
  if [ $gpu = 1 ]; then exec 9>"$S/start_card.lock"; else exec 9>"$S/start.lock"; fi
  flock -w "$(left)" 9 || { echo "BUSY: others are starting"; exit 75; }
  if [ $gpu = 0 ] && [ $pool != wsl ]; then
    exec 7>"$S/start_card.lock"
    flock -w "$(left)" 7 || { echo "BUSY: others are starting"; exit 75; }
  fi
  why=""
  # someone outside this queue works in the same folder (a verify.sh, for example)
  if [ $alone = 1 ] && running | sed 's/$/ /' | grep -F -e "$here " -e "$win " >/dev/null; then why="Godot already runs in $here"; fi
  press=$(awk '/^some/{sub("avg10=","",$2); print int($2)}' /proc/pressure/memory 2>/dev/null); press=${press:-0}
  [ -z "$why" ] && [ "$press" -gt 10 ] && why="the machine is short of memory right now (pressure $press)"
  if [ -z "$why" ] && [ $pool != win ]; then f=$(wsl_free); n=${linux_mb:-$mb}; [ "$f" -lt $((n + 1000)) ] && why="WSL has $f MB free, this needs $n + 1000"; fi
  if [ $pool != win ]; then
    [ -n "$why" ] && : > "$note"
    [ -z "$why" ] && { p=$(older_waits); [ -n "$p" ] && why="an older job (process $p) has waited long for memory and goes first"; }
  fi
  # WSL itself lives in Windows memory: a Linux job must leave Windows HOST_MB, or the whole of WSL (and every session) can go down
  if [ -z "$why" ] && [ $pool = wsl ]; then f=$(win_free); [ -n "$f" ] && [ "$f" -lt $HOST_MB ] && why="Windows itself has only $f MB free, it needs $HOST_MB"; fi
  if [ -z "$why" ] && [ $pool != wsl ]; then
    f=$(win_free)
    if [ -z "$f" ]; then why="Windows does not say how much memory is free"
    elif [ "$f" -lt $((mb + 1000)) ]; then
      if [ $full = 1 ] && ! running | grep -q GdUnitCmdTool; then :; else why="Windows has $f MB free, this needs $mb + 1000"; fi
    fi
  fi
  # Waiting for Windows memory: free Linux memory does not help this job, so it holds no younger Linux job up.
  case "$why" in Windows*) rm -f "$note" ;; esac
  if [ -z "$why" ]; then
    rm -f "$note"
    # oom_score_adj: if Linux ever runs out of memory, it stops this job first and never a Claude session
    ( echo 900 > /proc/self/oom_score_adj 2>/dev/null; if [ "$max" -gt 0 ]; then exec timeout -k 15 "$max" "$@"; fi; exec "$@" ) 7>&- 8>&- 9>&- &
    pid=$!
    trap 'kill $pid 2>/dev/null' INT TERM
    # nobody else starts for a while ($settle seconds), or until this one ends: it has to reach its full size first
    for _ in $(seq $settle); do kill -0 $pid 2>/dev/null || break; sleep 1; done
    exec 7>&- 9>&-
    wait $pid; code=$?
    [ "$max" -gt 0 ] && [ $code = 124 ] && echo "STOPPED: this film ran over $max seconds. Read its log for errors before trying again." >&2
    exit $code
  fi
  exec 7>&- 9>&-
  [ "$(left)" -eq 0 ] && { echo "BUSY: $why. Do light work and try again."; exit 75; }
  # no room yet: step aside so a smaller job of this folder can go, then take the old place back
  flock -u 8; sleep 10; take_folder
done
