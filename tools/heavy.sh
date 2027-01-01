#!/usr/bin/env bash
# heavy.sh <command...>: runs one heavy command (Godot, Blender, captures) when it fits in memory. Shared by several sessions.
# Follows "Memory on the owner's Windows PC" in ~/.claude/CLAUDE.md: two pools, what the command needs plus 1000 MB free,
# starts about a minute apart, nothing new while the machine struggles, one full test run always allowed.
#   captures that film a copy of the project (screenshot, capture_clip, watch, ...)  WSL pool, 4200 MB; may run beside a test run of the same folder
#   face_sheet, style_compare, tools/anim/sheet.sh (stills, Linux Godot)             WSL pool, 4200 MB; sheet.sh and style_compare alone in the folder
#   verify.sh, test.sh without a path                                               Windows pool, 7000 MB (Linux Godot: WSL pool, FULL_LINUX_MB); alone in the folder
#   an import (Godot reading in new models, pictures, scripts), Linux Godot          WSL pool, IMPORT_MB; alone in the folder
#   Blender                                                                          Windows one: both pools, 2000 MB; Linux one: WSL pool, BLENDER_MB; alone in the folder
#   anything else                                                                    both pools, OTHER_MB; alone in the folder
# HEAVY_POOL=wsl|win|both, HEAVY_MB=<n> override the guess; HEAVY_ALONE=0 for read-only commands; HEAVY_WAIT=<seconds>. Waits up to 9 minutes; exit 75 = still busy, try later.
# Exit 77 = refused: the full check was started from a helper's work folder (~/gameboy-work/...). Trying again does not help.
# `heavy.sh --who` lists what runs, `heavy.sh --plan <command...>` says what it would need and starts nothing.
#   the same films, and the fx benches, with CAPTURE_GPU=1 (graphics card, Windows)   Windows pool, GPU_MB; one at a time on the whole PC
# A film that runs too long is stopped (exit 124): a still after 6 minutes, a film made by its own script after 10, any other film after 20. HEAVY_MAX=<seconds> changes it.
# Films: one at a time per project copy; with CAPTURE_MIRROR_DIR=<own folder> they run beside other sessions' films.
# A graphics-card film's copy of the project is brought up to date BEFORE the job takes the one film place (see "copy first" below).
# tools/capture_watch.sh is the film inside `tools/anim/move.sh <id> build`; `move.sh <id> watch` and `tools/ult/ult.sh <id> watch` are films themselves.
# Waiting is first come, first served per folder; export HEAVY_SINCE=$(date +%s) once so retries keep their place.
# Several test files in one call (tools/test.sh res://a.gd res://b.gd) are one job with one Godot start: TESTS_MAX_MB on Linux.
# While a job runs, tools/heavy_watch.sh (the watchdog) looks at the memory every 2 seconds. When Linux is nearly out, it stops the
# newest heavy job: that heavy.sh says STOPPED and ends with exit 76. Try it again later, alone. HEAVY_WATCH_MB=<n> changes the limit (900).
# What each job really used goes to ~/.cache/gameboy-heavy-peaks.tsv; use it to correct the numbers in this file.
# Its last three columns: when the job asked for a turn (this call, not HEAVY_SINCE), how many seconds it waited before it started, and the command
# (its first 300 letters, on one line). A job that gave up waiting is there too: exit 75, a dash for both memory numbers. Lines from before 31 Dec 2026, and lines from older copies of this script, end earlier. HEAVY_LOG_DIR=<folder> moves it.
# Swap (disk space Linux uses when memory is full) counts too: with under 1000 MB of it left, a Linux job must find 1000 MB more.
# While a big game from tools/heavy_games.txt runs on Windows, films on the graphics card and all Windows jobs wait. Linux jobs start
# only at GAME_JOB_MB or less (one test file, the content check, Blender; never an import), one at a time, and leave Windows GAME_HOST_MB. HEAVY_GAMES_FILE=<file> uses another list.
# Windows gets HEAVY_WIN_LIMIT seconds (8) to answer a question, and its free memory is asked again only after HEAVY_WIN_KEEP seconds (5).
# A stalled disk: while programs wait for the disk more than HEAVY_IO_MAX percent of the time (80; `some avg10` in /proc/pressure/io), a new job
# waits for as long as another job of this line runs. HEAVY_IO_PRESSURE=<file> reads the number from another file.
# Replace this file with mv, never edit it in place.
# The waiting line lives in /dev/shm (a folder held in memory) on purpose: a restart empties it, so no dead job can hold a place.
# Process numbers are used again and again, so tickets and job notes also hold the start time of their process.
S="${HEAVY_QUEUE_DIR:-/dev/shm/gameboy-queue}"; mkdir -p "$S/jobs"
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; logs="${HEAVY_LOG_DIR:-$HOME/.cache}"; meminfo="${HEAVY_MEMINFO:-/proc/meminfo}"
WIN_LIMIT=${HEAVY_WIN_LIMIT:-8}; WIN_KEEP=${HEAVY_WIN_KEEP:-5}
IO_MAX=${HEAVY_IO_MAX:-80}   # on 1 Jan 2027, with two jobs running as usual: half of the samples under 56, 9 of 10 under 65, the highest 74
# started=<start time of process $1>; alive <process> <start time>: is it still that same process?
start_of() { local l="" f; started=""; { read -r -d '' l < "/proc/$1/stat"; } 2>/dev/null; [ -n "$l" ] || return 1; f=(${l##*) }); [ "${f[0]}" != Z ] || return 1; started=${f[19]}; }
alive() { [ -n "$2" ] && start_of "$1" && [ "$started" = "$2" ]; }
start_of $$; me="$$.$started"
asked=$(printf '%(%F %T)T' -1); asked_s=$(date +%s)   # for the list of measured peaks: how long the job waited
[ $# -gt 0 ] || { echo "usage: heavy.sh <command...>" >&2; exit 2; }
running() { pgrep -af 'Godot_v4|blender\.exe' | grep -v 'heavy\.sh' | grep -vE '^[0-9]+ ([^ ]*/)?(ba|z)?sh |xvfb-run' ; }
[ "$1" = --who ] && { running | cut -c1-200; exit 0; }
plan=0; [ "$1" = --plan ] && { plan=1; shift; }
here="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
# The full check (tools/verify.sh, or tools/test.sh with no path) is refused in a helper's work folder. On 31 Dec 2026 one stood in line there
# for memory that never came free, and nine younger jobs stood still behind it for half an hour. The main folder may still run it.
# tools/test_parallel.py (the program behind the full test run) and tools/test.sh with the whole tests folder as a path are the same thing.
said="$*"; line="$said"; q=$'"\''; nl=$'\n'
# tools/test.sh takes a path without res:// too: write it with res://, so that everything below sees chosen files
case "$line" in *test.sh*) line=${line//"$here/"/}; for c in " " '"' "'"; do line=${line//"${c}./tests/"/"${c}tests/"}; line=${line//"${c}tests/"/"${c}res://tests/"}; done ;; esac
before="(^|[[:space:]/;&|($q])"; after="([[:space:];&|)<>$q]|\$)"
no_path="[[:blank:]]*[$q]*[[:blank:]]*([0-9]*[;&|)<>$nl]|\$)"   # nothing after it. A quote counts as the end only when no path follows
all_of_it="[$q]?[[:blank:]]([^;&|$nl]*[[:blank:]$q])?(res://(tests/?)?|(\\./)?tests)$after"
full_check="${before}((verify\\.sh|test_parallel\\.py)$after|test\\.sh($no_path|$all_of_it))"
is_full=0; [[ "$line" =~ $full_check ]] && is_full=1
case "$is_full$here/" in 1"$HOME"/gameboy-work/*)
  echo "REFUSED: no full check in a helper's work folder ($here), because it needs most of the PC's memory and holds up every other helper. Run tools/test.sh with the res:// test files you changed; the coordinator runs the full check in the main folder." >&2; exit 77 ;; esac
# These numbers were set again on 31 Dec 2026 from that day's measured peaks (docs/research/2026-12-31/workflow-audit.md, "Right-sized memory
# asks"): most jobs used more than they asked for, and the watchdog had to stop 27 of them.
IMPORT_MB=2500     # an import on the Linux Godot: 9 of 10 stayed under 2489 MB, the biggest took 3102 (it was 2100)
CONTENT_MB=2800    # the content check: half stayed under 2303 MB, 9 of 10 under 3042 (it was 1900; the game grew)
FULL_LINUX_MB=5500 # the full check on the Linux Godot: 4500 to 4990 MB, one reached 6633 (it was 7000, which never came free)
BLENDER_MB=1700    # the Linux Blender: 9 of 10 stayed under 1702 MB (it was 2000)
OTHER_MB=3000      # anything not named here, mostly helpers' own scripts: half stayed under 2486 MB, 9 of 10 under 4258 (it was 2000)
CHECK_MB=2400   # one test file asks this. Also what a --headless check or test file grows to: 95 of 100 stayed under 2424 MB on 30 Dec 2026 (since noon), most needed 2100 to 2300
                # (it was 2000, from 27 Dec; the game grew). The empty smoke test alone takes 2285: nearly all of it is loading the game.
TEST_FILE_MB=50    # each further file in one tools/test.sh call, on the Windows Godot. Measured 31 Dec 2026: 1 file 2365 MB, 3 files 2358, the 8 biggest battle files 2483
TESTS_MAX_MB=3100  # and never more than this. On the Linux Godot several files ask this at once: 9 of 10 calls stayed under 3197 MB (it was at most 2700)
PART_MB=2700       # one part of a full test run (tools/test_parallel.py): 2200 to 2350 MB each
GPU_MB=2100   # one graphics-card film: 1360 to 2051 MB of Windows memory (golden battle), measured 27 Dec 2026; its 1.9 GB on the card is not counted
pool=both; mb=2000; linux_mb=""; alone=1; full=0; film=0; other=0
case "$is_full$line" in
  1*|*verify.sh*) pool=win; mb=7000; full=1 ;;
  *test.sh*test_battle_scene*) pool=win; mb=2100 ;;
  *test.sh*test_content_registry*) pool=win; mb=2000 ;;   # loads every hero and effect once
  *test.sh*res://*) pool=win; mb=2500 ;;
  *test.sh*) pool=win; mb=7000; full=1 ;;
  *face_sheet*) pool=wsl; mb=4200; alone=0 ;;   # only reads the project: may run beside a test run or import of the same folder
  *style_compare*|*anim/sheet.sh*) pool=wsl; mb=4200 ;;   # a sheet draws stills on the processor: one held 4004 MB on 31 Dec 2026
  *menu_film*battle.tscn*) pool=wsl; mb=7000; alone=0; film=1 ;;   # a menu film of a battle peaked at 7457 MB, 30 Dec 2026
  *cloth_film*--table*) pool=wsl; mb=2000 ;;   # no picture, only numbers
  *capture_clip*|*screenshot.sh*|*move_strip*|*move_frames*|*move_video*|*cloth_film*|*pipeline_probe*|*check_pose_cover*|*"move.sh "*" watch"*|*"ult.sh "*" watch"*|*capture_watch.sh*) pool=wsl; mb=4200; alone=0; film=1 ;;
  *) other=1 ;;
esac
# a command that also builds or imports is not a plain capture
case "$line" in *" build "*|*import*|*blender*) [ $full = 1 ] || { pool=both; alone=1; film=0; [ $mb -lt 2700 ] || { linux_mb=$mb; mb=2700; }; } ;; esac
# With the Linux Godot (every worktree of tools/worktree.sh uses it) tests, checks and imports use WSL memory.
# Blender is the Windows one (tools/blender/run_blender.sh picks it by itself) unless the command names the Linux one or BLENDER_BIN does.
linux_blender=0
case "$line" in
  *.exe*) ;;   # a Windows program is named
  *blender-linux/blender*) linux_blender=1 ;;
  *blender*|*pipeline.sh*) case "${BLENDER_BIN:-}" in ""|*.exe) ;; *) [ -x "$BLENDER_BIN" ] && linux_blender=1 ;; esac ;;
esac
to_wsl() { [ $pool = wsl ] || { pool=wsl; mb=${linux_mb:-$mb}; linux_mb=""; }; }
case "${GODOT_BIN:-}" in *linux*) case "$line" in *blender*|*pipeline.sh*) [ $linux_blender = 0 ] || to_wsl ;; *) to_wsl ;; esac ;; esac
# the Linux Blender started directly and a sheet of stills need no Windows memory, whichever Godot is set
case "$1" in *blender-linux/blender|*anim/sheet.sh) to_wsl ;; esac
[ $full = 1 ] && [ $pool = wsl ] && mb=$FULL_LINUX_MB
# Not named above. Blender on Windows keeps its 2000 (only the Linux one was measured); a script that starts Godot or a build beside Blender counts as "other".
[ $other = 1 ] && case "$line" in
  *blender*godot*|*godot*blender*|*blender*" build "*|*" build "*blender*) mb=$OTHER_MB ;;
  *blender*|*pipeline.sh*) [ $pool = wsl ] && mb=$BLENDER_MB ;;
  *) mb=$OTHER_MB ;;
esac
# One test file or the content check.
check=0
[ $full = 1 ] || { { [ $pool = wsl ] || [ $other = 1 ]; } && case "$line" in *test_battle_scene*|*test_content_registry*) [ $pool = wsl ] && mb=$CHECK_MB ;; *validate_content.gd*) mb=$CONTENT_MB; check=1 ;; *test.sh*res://*) mb=$CHECK_MB ;; esac; }
# Several test files or folders in one tools/test.sh call. A folder counts as one, as it always did.
tests=0; [ $full = 1 ] || case "$line" in *test.sh*res://*) t=${line//res:/}; tests=$(((${#line} - ${#t}) / 4)) ;; esac
[ $tests -gt 1 ] && [ $pool = wsl ] && mb=$TESTS_MAX_MB
[ $tests -gt 1 ] && { mb=$((mb + (tests - 1) * TEST_FILE_MB)); [ $mb -gt $TESTS_MAX_MB ] && mb=$TESTS_MAX_MB; }
import=0; imports=0; [ $full = 1 ] || case "$line" in *"godot.sh import"*|*" --import"*|*make_icons.sh*) import=1 ;; esac
[ $import = 0 ] || imports=1   # imports: also the commands below, that import on the way
# an import together with something bigger in one command keeps the bigger number
[ $import = 1 ] && { [ $pool = wsl ] || [ $other = 1 ]; } && case "$other$check$line" in
  10*blender*|0*|11*) [ $mb -ge $IMPORT_MB ] || mb=$IMPORT_MB ;;
  *) mb=$IMPORT_MB ;;
esac
# these bring a model into the game and run an import on the way
case "${GODOT_BIN:-}" in *linux*) case "$line" in *pipeline.sh*|*toon_setup.py*|*weapon_setup.py*|*style_fit.py*) imports=1; if [ $pool = both ]; then linux_mb=$IMPORT_MB; else mb=$IMPORT_MB; fi ;; esac ;; esac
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
case "$line" in *capture_clip_script.sh*) [ $film = 1 ] && max=600 ;; esac
max=${HEAVY_MAX:-$max}
# How long nobody else may start after this job. A film copies the project before its Godot shows up, so it needs the full minute.
# A small Linux check is running within seconds, and wsl_growing counts what it still has to grow (27 Dec 2026: 22 jobs stood in line behind this).
settle=60; [ $pool = wsl ] && [ $film = 0 ] && [ $check = 1 ] && [ $mb = $CONTENT_MB ] && settle=15   # only the content check asks this
# Since 30 Dec 2026 tools/test.sh with files too: about 250 of them a day each held the line for a minute. Only when it is started directly: in someone's own
# script a film or Blender may come first, and wsl_growing does not see those (such "other" jobs reached 4482 MB).
case "$1" in tools/test.sh|./tools/test.sh|"$here"/tools/test.sh) [ $pool = wsl ] && [ $tests -gt 0 ] && [ -z "${HEAVY_MB:-}" ] && settle=15 ;; esac
[ -n "${HEAVY_POOL:-}" ] && pool=$HEAVY_POOL
[ -n "${HEAVY_MB:-}" ] && { mb=$HEAVY_MB; linux_mb=""; }
# HEAVY_ALONE=0: for a command that only READS the project (one test file, a check script): it may run beside
# another job of the same folder. Never for import, verify, pipeline or anything that writes.
[ -n "${HEAVY_ALONE:-}" ] && alone=$HEAVY_ALONE
# What the Linux Godots that already run still have to grow (each one is counted as FULL_MB when loaded), whoever started them.
# Without this, films that were still loading looked small, too many were let in, and WSL died twice on 25 Dec 2026.
FULL_MB=4200   # a film: 2.7 GB of its own plus 1.4 GB shared, measured 4204 MB on 25 Dec 2026
GAME_JOB_MB=2800    # while a big game runs, no Linux job that asks more than this starts: the content check still may
GAME_HOST_MB=2000   # the same, while a big game runs
HOST_MB=500     # Windows must have this much free when a Linux job starts (WSL lives in Windows memory)
BATTLE_TEST_MB=2450   # tests/integration/test_battle_scene.gd alone, at most 2411 MB on 30 Dec 2026 (it was 2100)
REGISTRY_TEST_MB=2400   # tests/integration/test_content_registry.gd alone, at most 2304 MB on 30 Dec 2026 (it was 2000)
# These, CHECK_MB and IMPORT_MB say how far a running one still grows, so they must not be too low now that the next job may start 15 seconds later.
# Several test files in one Godot are seen by their " -a " words; the parts of a full test run too (2200 to 2350 MB each).
wsl_growing() { ps -eo rss,comm,args | awk -v full=$FULL_MB -v big=$BATTLE_TEST_MB -v all=$REGISTRY_TEST_MB -v small=$CHECK_MB -v imp=$IMPORT_MB -v content=$CONTENT_MB -v part=$PART_MB -v most=$TESTS_MAX_MB '$2 ~ /^Godot_v4/ && /linux/ {n=gsub(/ -a /, " -a "); g=(/ --import( |$)/ ? imp : n>1 ? (/ -rd / ? part : most) : /validate_content/ ? content : /test_battle_scene/ ? big : /test_content_registry/ ? all : / --headless/ ? small : full)-$1/1024; if (g>0) s+=g} END {print int(s)}'; }
films_running() { ps -eo comm,args | awk '$1 ~ /^Godot_v4/ && /linux/ && !/ --headless/ {n++} END {print n+0}'; }
wsl_free() { echo $(( $(awk '/^MemAvailable:/{print int($2/1024)}' "$meminfo") - $(wsl_growing) )); }   # may go below zero
swap_extra() { awk '/^SwapFree:/{print ($2 < 1000*1024 ? 1000 : 0)}' "$meminfo"; }
# Asks Windows something: prints what the program answers, or nothing when it takes longer than WIN_LIMIT seconds. The guard asks while it holds
# the lock that every other job needs, so one question without an end would stop them all. The answer goes into a file and not through a pipe,
# and the program gets none of our locks (6 to 9): a part of it that outlives the stop can then neither keep us waiting nor keep a lock taken.
ask_windows() {
  local out="$S/answer.$BASHPID" code=0
  timeout -k 1 "$WIN_LIMIT" "$@" > "$out" 2>/dev/null </dev/null 6>&- 7>&- 8>&- 9>&- || code=$?
  case $code in 124|137) ;; *) cat "$out" ;; esac
  rm -f "$out"
}
fresh() { local age=$(($(date +%s) - ${1:-0})); [ $age -ge 0 ] && [ $age -lt "$2" ]; }   # was this written (at second $1) less than $2 seconds ago?
# The big game that runs on Windows now, or nothing. Asking Windows takes half a second, so the answer is kept for 20 seconds.
# No answer in time: what Windows said last still counts. A game it saw then is taken to run on, which is the careful side. When it saw none,
# this says "no game": a made-up game would stop every film, and the question about free memory still holds jobs back.
game() {
  local t="" g="" all; { read -r t g < "$S/game"; } 2>/dev/null
  if ! fresh "$t" 20; then
    all=$(ask_windows tasklist.exe /FO CSV /NH)
    [ -n "$all" ] && g=$(printf '%s\n' "$all" | awk -F'"' -v list="${HEAVY_GAMES_FILE:-$tools/heavy_games.txt}" '
      BEGIN {while ((getline l < list) > 0) {gsub(/[ \t\r]/, "", l); if (l != "" && l !~ /^#/) want[tolower(l) ".exe"] = l}}
      !hit && (tolower($2) in want) {hit = want[tolower($2)]} END {print hit}')
    printf '%(%s)T %s\n' -1 "$g" > "$S/game.$$" && mv -f "$S/game.$$" "$S/game"   # the time now: the question may have taken a while
  fi
  echo "$g"
}
jobs_running() {   # how many jobs of this queue run now; with "linux": only those that use Linux memory
  local j p s pool n=0
  for j in "$S"/jobs/*.job; do IFS=. read -r p s pool _ <<< "${j##*/}"; [ "${1:-}$pool" != linuxwin ] && alive "$p" "$s" && n=$((n + 1)); done
  echo $n
}
linux_jobs() { jobs_running linux; }
# Free Windows memory in MB, or nothing when Windows did not say in time. Nothing means "not known", never "plenty": a Windows job waits, and a
# Linux job starts only when no other Linux job of the line runs (one at a time, so a silent Windows cannot stop the line for good).
# The answer, also "not known", is used again for WIN_KEEP seconds, so that six waiting jobs do not each start PowerShell.
win_free() {
  local t="" f=""; { read -r t f < "$S/winfree"; } 2>/dev/null
  if ! fresh "$t" "$WIN_KEEP"; then
    f=$(ask_windows powershell.exe -NoProfile -Command "[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1024)" | tr -dc '0-9')
    printf '%(%s)T %s\n' -1 "$f" > "$S/winfree.$$" && mv -f "$S/winfree.$$" "$S/winfree"
  fi
  echo "$f"
}
if [ $plan = 1 ]; then echo "pool=$pool needs=${mb}+1000 MB${linux_mb:+ (on Windows; $linux_mb+1000 MB on Linux)} alone_in_folder=$alone full_test_run=$full; free now (minus what running Godots still grow): WSL $(wsl_free) MB, Windows $(win_free) MB"
  [ $pool != win ] && [ "$(swap_extra)" -gt 0 ] && echo "swap is nearly full: needs 1000 MB more"
  g=$(game)
  if [ -n "$g" ]; then
    if [ $pool != wsl ] || [ $imports = 1 ] || [ "${linux_mb:-$mb}" -gt $GAME_JOB_MB ]; then echo "the game $g runs on Windows: this waits until it is closed"
    else echo "the game $g runs on Windows: this may start, one at a time, with $GAME_HOST_MB MB free on Windows"; fi
  fi
  exit 0
fi
# the kind of job, for the list of measured peaks
what=other
case "$line" in
  *verify.sh*) what=verify ;; *test.sh*res://*res://*) what=several_tests ;; *test_battle_scene*) what=test_battle_scene ;; *test_content_registry*) what=test_content_registry ;;
  *test.sh*res://*) what=one_test ;; *test.sh*) what=all_tests ;; *validate_content*) what=validate_content ;;
  *face_sheet*) what=face_sheet ;; *style_compare*) what=style_compare ;; *anim/sheet.sh*) what=sheet ;; *blender*) what=blender ;;
esac
[ $full = 1 ] && [ $what != verify ] && what=all_tests; [ $film = 1 ] && what=film; [ $gpu = 1 ] && what=film_graphics_card; [ $import = 1 ] && what=import
write_down() {   # <exit code> <peak> <lowest available> <seconds waited>: one line in the list of what each job used. New columns go at the end, so that whatever reads this list keeps working.
  local peaks="$logs/gameboy-heavy-peaks.tsv" had_columns command_text
  mkdir -p "$logs"
  [ -s "$peaks" ] || printf 'time\tkind\tfolder\tbudget_mb\tpeak_mb\tlowest_available_mb\texit\tpool\tasked\twaited_s\tcommand\n' >> "$peaks"
  read -r had_columns < "$peaks"; case "$had_columns" in time*waited_s*) ;; time*) sed -i '1s/$/\tasked\twaited_s/' "$peaks" ;; esac   # a list from before 30 Dec 2026
  case "$had_columns" in *command*) ;; time*) sed -i '1{/\tcommand/!s/$/\tcommand/}' "$peaks" ;; esac   # a list from before 31 Dec 2026
  command_text=${said:0:300}; command_text=${command_text//[$'\t\r\n']/ }
  printf '%(%F %T)T\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' -1 "$what" "$here" "${linux_mb:-$mb}" "$2" "$3" "$1" "$pool" "$asked" "$4" "$command_text" >> "$peaks"
}
# The waiting time is over and the job never started: let the others go on, say why, write it down, exit 75.
busy() { exec 7>&- 9>&-; echo "BUSY: $1"; write_down 75 - - $(($(date +%s) - asked_s)); exit 75; }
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
ticket="$qdir/$(printf '%012d' "${HEAVY_SINCE:-$(date +%s)}").$me"
trap 'rm -f "$ticket"' EXIT
first() {
  local t p b
  for t in $(ls "$qdir" 2>/dev/null | sort); do
    IFS=. read -r _ p b <<< "$t"
    if alive "$p" "$b"; then [ "$qdir/$t" = "$ticket" ]; return; fi
    rm -f "$qdir/$t"
  done
  return 0
}
exec 8>"$lock"
take_folder() {
  : > "$ticket"
  until first && flock -n 8; do
    [ "$(left)" -eq 0 ] && busy "another heavy job runs in $key${why:+; before that: $why}"
    sleep 3
  done
  rm -f "$ticket"
}
# Fair between folders too: a job that has waited FAIR seconds for memory goes before every younger job. Without this,
# small tests kept eating the memory a film was waiting for (two films waited over 25 minutes on 26 Dec 2026).
# A job that could never fit in this machine's memory holds nobody up.
# But never for longer than HOLD seconds at a stretch (on 31 Dec 2026 nine jobs stood still for half an hour behind one big one). The clock is cut
# into turns of HOLD seconds, the same for every folder: in one turn old jobs hold younger ones back, in the next one whatever fits may start past
# them, and so on. One clock for all, so that several old jobs cannot take over from each other and hold the line without a break.
# How the big job still starts one day: it keeps its place (its note below, with the time it first asked), and the holding turns keep coming back
# for as long as it waits. In a holding turn no younger Linux job starts, so memory only comes free, and most jobs end within 5 minutes. A job that
# runs longer can spoil one turn, not all of them: it ends too, and at the latest when the younger jobs run out the big one has the PC to itself.
FAIR=${HEAVY_FAIR:-480}; HOLD=${HEAVY_HOLD:-300}; since="${HEAVY_SINCE:-$(date +%s)}"; needs="$S/needs"; mkdir -p "$needs"
note="$needs/$(printf '%012d' "$since").$me.${linux_mb:-$mb}"
trap 'rm -f "$ticket" "$note"' EXIT
older_waits() {   # prints the process number of an older job that is owed the memory
  local t s p b n total; [ $(($(date +%s) / HOLD % 2)) = 0 ] || return 0   # an open turn: nobody is held back
  total=$(free -m | awk '/^Mem:/{print $2}')
  for t in $(ls "$needs" 2>/dev/null | sort); do
    IFS=. read -r s p b n <<< "$t"
    [ "$p" = $$ ] && return
    alive "$p" "$b" || { rm -f "$needs/$t"; continue; }
    s=$((10#$s)); [ "$s" -ge "$since" ] && return
    [ $(($(date +%s) - s)) -ge "$FAIR" ] || continue
    [ $((n + 1000 + extra)) -le "$total" ] || continue
    # A small job may still slip in beside a running film when the older job would fit all the same once that film ends.
    [ $(($(wsl_free) + $(films_running) * FULL_MB - ${linux_mb:-$mb})) -ge $((n + 1000 + extra)) ] && continue
    echo "$p"; return
  done
}
# Copy first. A film on the graphics card reads a copy of the project on the Windows drive (tools/capture_mirror.sh). For a work folder
# that was just made, bringing that copy up to date takes 6 to 18 minutes, and it used to happen inside the film script, while the job
# held the one film place and the card did nothing: on the night of 31 Dec 2026 the first film of 11 folders ran that long, and 4 of
# them hit their time limit. Here the job has no place in the line yet (its ticket keeps the time it asked), so the card films for
# others meanwhile, and the copy inside the film script finds next to nothing left to do. One at a time per folder, and never while
# an earlier film of the same folder still reads the copy: this lock is held until the job ends.
if [ $gpu = 1 ] && [ "${CAPTURE_MIRROR:-on}" != keep ] && [ -x "$here/tools/capture_mirror.sh" ]; then
  exec 6>"$S/copy$(echo "$here" | tr '/ ' '__').lock"
  flock -w "$(left)" 6 || busy "an earlier film of $here still runs"
  t=$(left)
  if [ "$t" -gt 0 ]; then
    CAPTURE_GPU=1 timeout "$t" "$here/tools/capture_mirror.sh" >/dev/null || echo "heavy.sh: the film's copy of the project is not up to date yet; the film script goes on with it" >&2
  fi
fi
why=""; take_folder
win=$(echo "$here" | sed -E 's#^/mnt/([a-z])/#\U\1:/#; s#/#\\#g')
while :; do
  # Films on the graphics card line up apart from the Linux jobs: they use other memory. In one line, a film that found too little
  # memory once went behind 25 Linux jobs and lost ten minutes (27 Dec 2026). Every other Windows job takes both lines.
  if [ $gpu = 1 ]; then exec 9>"$S/start_card.lock"; else exec 9>"$S/start.lock"; fi
  flock -w "$(left)" 9 || busy "others are starting"
  if [ $gpu = 0 ] && [ $pool != wsl ]; then
    exec 7>"$S/start_card.lock"
    flock -w "$(left)" 7 || busy "others are starting"
  fi
  why=""
  # someone outside this queue works in the same folder (a verify.sh, for example)
  if [ $alone = 1 ] && running | sed 's/$/ /' | grep -F -e "$here " -e "$win " >/dev/null; then why="Godot already runs in $here"; fi
  press=$(awk '/^some/{sub("avg10=","",$2); print int($2)}' "${HEAVY_PRESSURE:-/proc/pressure/memory}" 2>/dev/null); press=${press:-0}
  [ -z "$why" ] && [ "$press" -gt 10 ] && why="the machine is short of memory right now (pressure $press)"
  # Another heavy program on a stalled disk only slows all of them down. With no other job running this one starts anyway: a disk that
  # something else keeps busy can never stop the line for good.
  io=$(awk '/^some/{sub("avg10=","",$2); print int($2)}' "${HEAVY_IO_PRESSURE:-/proc/pressure/io}" 2>/dev/null); io=${io:-0}
  [ -z "$why" ] && [ "$io" -gt "$IO_MAX" ] && [ "$(jobs_running)" -gt 0 ] && why="the disk cannot keep up right now (stall $io of 100, limit $IO_MAX) and another heavy job runs"
  # these start with "Windows", so a job that waits for a game holds no younger Linux job up (see below)
  g=""; [ -z "$why" ] && g=$(game)
  if [ -n "$g" ]; then
    if [ $pool != wsl ]; then why="Windows runs a big game ($g): graphics-card films and Windows jobs wait until it is closed"
    elif [ $imports = 1 ]; then why="Windows runs a big game ($g): imports wait until it is closed"
    elif [ "${linux_mb:-$mb}" -gt $GAME_JOB_MB ]; then why="Windows runs a big game ($g): until it is closed only Linux jobs of $GAME_JOB_MB MB or less start, this needs ${linux_mb:-$mb}"
    elif [ "$(linux_jobs)" -gt 0 ]; then why="Windows runs a big game ($g): until it is closed Linux jobs run one at a time, and one runs now"; fi
  fi
  extra=0
  if [ -z "$why" ] && [ $pool != win ]; then
    f=$(wsl_free); n=${linux_mb:-$mb}; extra=$(swap_extra)
    [ "$f" -lt $((n + 1000 + extra)) ] && { why="WSL has $f MB free, this needs $n + 1000"; [ "$extra" -gt 0 ] && why="$why + 1000 more because swap is nearly full"; }
  fi
  if [ $pool != win ]; then
    [ -n "$why" ] && : > "$note"
    [ -z "$why" ] && { p=$(older_waits); [ -n "$p" ] && why="an older job (process $p) has waited long for memory and goes first"; }
  fi
  # WSL itself lives in Windows memory: a Linux job must leave Windows HOST_MB, or the whole of WSL (and every session) can go down
  if [ -z "$why" ] && [ $pool = wsl ]; then
    host=$HOST_MB; [ -n "$g" ] && host=$GAME_HOST_MB
    f=$(win_free)
    if [ -z "$f" ]; then [ "$(linux_jobs)" -gt 0 ] && why="Windows does not say how much memory is free: until it does, Linux jobs run one at a time, and one runs now"
    elif [ "$f" -lt $host ]; then why="Windows itself has only $f MB free, it needs $host${g:+ while the game $g runs}"; fi
  fi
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
    rm -f "$note" "$S/winfree"; waited=$(($(date +%s) - asked_s))
    # oom_score_adj: if Linux ever runs out of memory, it stops this job first and never a Claude session
    ( echo 900 > /proc/self/oom_score_adj 2>/dev/null; if [ "$max" -gt 0 ]; then exec timeout -k 15 "$max" "$@"; fi; exec "$@" ) 6>&- 7>&- 8>&- 9>&- &
    pid=$!
    trap 'kill $pid 2>/dev/null' INT TERM
    # Write the job down first, then start the watchdog. It ends at once when one already runs. It must not keep our locks open.
    if start_of $pid; then
      job="$S/jobs/$pid.$started.$pool"; trap 'rm -f "$ticket" "$note" "${job:?}.job" "${job:?}.peak" "${job:?}.stopped"' EXIT
      echo "$$ ${me#*.} $what in $here: ${said:0:200}" > "$job.job"
      if [ -f "$tools/heavy_watch.sh" ]; then setsid bash "$tools/heavy_watch.sh" </dev/null >/dev/null 2>&1 6>&- 7>&- 8>&- 9>&- &
      else echo "heavy.sh: $tools/heavy_watch.sh is missing, nobody watches the memory" >&2; fi
    fi
    # nobody else starts for a while ($settle seconds), or until this one ends: it has to reach its full size first
    for _ in $(seq $settle); do kill -0 $pid 2>/dev/null || break; sleep 1; done
    exec 7>&- 9>&-
    wait $pid; code=$?
    if [ -n "${job:-}" ]; then
      had=""; [ -f "$job.stopped" ] && { read -r had < "$job.stopped"; code=76; }
      # the watchdog takes this note away once every process of the job is gone; until then the folder stays ours
      [ -n "$had" ] && for _ in $(seq 15); do [ -f "$job.stopped" ] || break; sleep 1; done
      # Linux memory only: for a Windows job that says nothing, so it gets a dash. "both" shows its Linux half.
      peak=-; low=-; [ -f "$job.peak" ] && read -r peak low < "$job.peak"; [ $pool = win ] && peak=-
      write_down "$code" "$peak" "$low" "${waited:--}"
      [ -n "$had" ] && { echo "STOPPED: memory ran low ($had MB left), so this job, the newest heavy one, was stopped before Linux could freeze. Try again later, alone." >&2; exit 76; }
    fi
    [ "$max" -gt 0 ] && [ $code = 124 ] && echo "STOPPED: this film ran over $max seconds. Read its log for errors before trying again." >&2
    exit $code
  fi
  exec 7>&- 9>&-
  [ "$(left)" -eq 0 ] && busy "$why. Do light work and try again."
  # no room yet: step aside so a smaller job of this folder can go, then take the old place back
  flock -u 8; sleep 10; take_folder
done
