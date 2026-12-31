# Shared by tools/screenshot.sh and tools/capture_clip.sh (sourced, not run).
# capture_run <project_root> "<extra engine args>" <args after -- ...>
# Runs the Linux Godot invisibly: xvfb-run (virtual 1920x1080 screen) + Forward+ on lavapipe.
# Every run gets the user arg --capture, so the game keeps the 3D picture at 100% (WindowFit.apply_sharp_at_start).
# CAPTURE_GPU=1: the Windows Godot films with the graphics card instead, on a second Windows desktop that is never shown.
# FILM_SIZE=small: a FILM is 960x540 (a still is not touched), for films only the video judge or a broken-things check looks at.
#   tools/move_video*.sh also film 30 pictures a second then. On the graphics card anti-aliasing (edge smoothing) drops to 2x.
# A FILM refuses to run on the processor (no CAPTURE_GPU=1) unless ALLOW_SOFTWARE_FILM=1: one such film needs 5.7 to 7.5 GB.

# Where the graphics-card route keeps its copies of the project. C: is the fast drive (an SSD), F: the slow hard disk.
# CAPTURE_GPU_DIR=<folder> overrides both.
CAPTURE_GPU_SSD=/mnt/c/Caches/gameboy-gpu
CAPTURE_GPU_HDD=/mnt/f/Caches/gameboy-gpu
CAPTURE_SSD_MIN_GB=15      # free space C: needs before a work folder gets a NEW copy there (one copy is 3.5 to 8 GB)
CAPTURE_SSD_KEEP_GB=2      # a copy already on C: stays there down to this much (an update sends only changed files)
# A film waits while the disk is stuck. The figure is "full avg10" of /proc/pressure/io: how much of the last 10 seconds
# (in percent) every program that wanted the disk stood waiting for it. The wait counts against the film's time limit in
# tools/heavy.sh (6 minutes for a still), so keep CAPTURE_STALL_WAIT well under that.
CAPTURE_STALL_LIMIT="${CAPTURE_STALL_LIMIT:-60}"
CAPTURE_STALL_WAIT="${CAPTURE_STALL_WAIT:-180}"   # seconds; then the film starts anyway, with a warning

# The folder that holds the copy of the work folder named $1.
capture_gpu_dir() {
  if [[ -n "${CAPTURE_GPU_DIR:-}" ]]; then echo "$CAPTURE_GPU_DIR"; return; fi
  local free need=$CAPTURE_SSD_MIN_GB
  [[ -d "$CAPTURE_GPU_SSD/$1" ]] && need=$CAPTURE_SSD_KEEP_GB
  free="$(df -BG --output=avail /mnt/c 2>/dev/null | tail -n 1 | tr -dc 0-9)"
  if [[ -n "$free" && $free -ge $need ]]; then echo "$CAPTURE_GPU_SSD"; else echo "$CAPTURE_GPU_HDD"; fi
}

_capture_stall() { awk '/^full/{sub("avg10=","",$2); print int($2)}' "${CAPTURE_IO_PRESSURE:-/proc/pressure/io}" 2>/dev/null; }

_capture_wait_for_disk() {
  local now start=$SECONDS
  now="$(_capture_stall)"
  [[ -n "$now" && $now -gt $CAPTURE_STALL_LIMIT ]] || return 0
  echo "capture: the disk is stuck (stall $now, limit $CAPTURE_STALL_LIMIT); waiting up to $CAPTURE_STALL_WAIT s" >&2
  while [[ -n "$now" && $now -gt $CAPTURE_STALL_LIMIT ]]; do
    if (( SECONDS - start >= CAPTURE_STALL_WAIT )); then
      echo "capture: WARNING: the disk is still stuck (stall $now) after $((SECONDS - start)) s; filming anyway, it may be very slow" >&2
      return 0
    fi
    sleep 5
    now="$(_capture_stall)"
  done
  echo "capture: the disk is free enough (stall ${now:-unknown}) after $((SECONDS - start)) s" >&2
}

# True when the engine and game args record many pictures (a film), not one still or a sheet of models.
_capture_is_film() {
  # tools/anim/sheet.gd takes a --clip= too (which animation to draw), and writes still sheets only
  local clip=" --clip="
  [[ " $* " == *" res://tools/anim/sheet.gd "* ]] && clip=" --write-movie "
  [[ " $* " == *" --write-movie "* || " $* " == *"$clip"* || " $* " == *" --watch="* || " $* " == *" --movie="* || "$*" == *film_script_tmp.gd* ]]
}

capture_run() {
  local root="$1" engine_args="$2" film=0 small=0; shift 2
  # shellcheck disable=SC2086
  _capture_is_film $engine_args "$@" && film=1
  if [[ $film == 1 && "${FILM_SIZE:-}" == small ]]; then small=1; local CAPTURE_RES="${CAPTURE_RES:-960x540}"; fi
  if [[ $film == 1 && ( "${CAPTURE_GPU:-0}" == 1 || "${ALLOW_SOFTWARE_FILM:-0}" == 1 ) ]]; then _capture_wait_for_disk; fi
  if [[ "${CAPTURE_GPU:-0}" == 1 ]]; then _capture_run_gpu "$root" "$engine_args" "$@"; return; fi
  if [[ $film == 1 && "${ALLOW_SOFTWARE_FILM:-0}" != 1 ]]; then
    echo "capture: NOT FILMED. This film would be drawn by the processor (5.7 to 7.5 GB, has crashed the PC). Run the project's own script through the queue instead: tools/heavy.sh tools/move_video.sh (or move_strip.sh, capture_clip.sh, capture_clip_script.sh ...), not a script of your own. Really needed: ALLOW_SOFTWARE_FILM=1." >&2
    return 2
  fi
  local bin="${GODOT_CAPTURE_BIN:-$HOME/.local/opt/godot/Godot_v4.8-stable_linux.x86_64}"
  if [[ ! -x "$bin" ]]; then
    echo "capture: Linux Godot not found at $bin. Download Godot_v4.8-stable_linux.x86_64.zip from" >&2
    echo "  https://github.com/godotengine/godot-builds/releases/tag/4.8-stable, unzip into ~/.local/opt/godot/," >&2
    echo "  or set GODOT_CAPTURE_BIN. (Use --windowed for the old route.)" >&2
    return 127
  fi
  if ! command -v xvfb-run >/dev/null 2>&1; then
    echo "capture: xvfb-run is not installed (needs the xvfb package)." >&2
    return 127
  fi
  # Make sure the software Vulkan driver is the one picked (no GPU in the virtual display).
  if [[ -z "${VK_ICD_FILENAMES:-}" && -f /usr/share/vulkan/icd.d/lvp_icd.json ]]; then
    export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
  fi
  # shellcheck disable=SC2086
  xvfb-run -a -s "-screen 0 1920x1080x24" "$bin" --path "$root" --resolution ${CAPTURE_RES:-1920x1080} $engine_args "$@" --capture \
    2> >(grep -v "freedreno\|libasound\|libpulse\|audio drivers failed\|audio_driver.cpp" >&2)
}

# A Linux path as the Windows Godot can open it. The file itself may not exist yet.
_capture_win_path() {
  local there="$1" rest=""
  while [[ ! -e "$there" ]]; do rest="/$(basename "$there")$rest"; there="$(dirname "$there")"; done
  echo "$(wslpath -m "$there")$rest"
}

_capture_run_gpu() {
  local root="$1" engine_args="$2"; shift 2
  local bin="${GODOT_GPU_BIN:-/mnt/f/DevTools/Godot/Godot_v4.8-stable_win64.exe}"
  if [[ ! -f "$bin" ]]; then echo "capture: Windows Godot not found at $bin (set GODOT_GPU_BIN)." >&2; return 127; fi
  # Only ever a copy made by tools/capture_mirror.sh, never the project itself.
  local base allowed; base="$(dirname "$root")"
  allowed=("$CAPTURE_GPU_SSD" "$CAPTURE_GPU_HDD"); [[ -n "${CAPTURE_GPU_DIR:-}" ]] && allowed=("$CAPTURE_GPU_DIR")
  if [[ " ${allowed[*]} " != *" $base "* ]]; then
    echo "capture: CAPTURE_GPU=1 films only a copy in ${allowed[*]}, not $root. Run this one without CAPTURE_GPU." >&2; return 2
  fi
  local here runs word; here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  runs="$base/_runs"; mkdir -p "$runs" "$base/_user"
  # Windows shrinks a window with a title bar to the space above the taskbar (1779x1001); without a border it keeps the asked size.
  printf '[display]\n\nwindow/size/borderless=true\n' > "$root/override.cfg"
  # Small films (this file is in the copy, project.godot is untouched): Godot's film recorder takes its size from the project's
  # window setting, not from --resolution, so set that too. And 2x anti-aliasing instead of the project's 4x.
  [[ "${small:-0}" == 1 ]] && printf 'window/size/window_width_override=%s\nwindow/size/window_height_override=%s\n\n[rendering]\n\nanti_aliasing/quality/msaa_3d=1\n' \
    "${CAPTURE_RES%x*}" "${CAPTURE_RES#*x}" >> "$root/override.cfg"
  local job="$runs/job_$$_$RANDOM.txt" pipe; pipe="$(mktemp -u "${TMPDIR:-/tmp}/capture_gpu.XXXXXX")"
  {
    echo "exe=$(wslpath -w "$bin")"
    echo "dir=$(wslpath -w "$root")"
    # its own user:// folder: settings, saves and shader caches of the owner's game stay untouched
    echo "appdata=$(wslpath -w "$base/_user")"
    echo "max=${CAPTURE_GPU_MAX:-900}"
    for word in --path "$(wslpath -m "$root")" --rendering-driver "${CAPTURE_GPU_DRIVER:-vulkan}" --audio-driver Dummy --disable-vsync \
        --resolution "${CAPTURE_RES:-1920x1080}" $engine_args "$@" --capture; do
      case "$word" in
        --*=/*) word="${word%%=*}=$(_capture_win_path "${word#*=}")" ;;
        /*) word="$(_capture_win_path "$word")" ;;
      esac
      echo "arg=$word"
    done
  } > "$job"
  # This shell holds the writing end of the pipe. When it dies, the pipe closes and the Windows side stops Godot.
  local hold input code; mkfifo "$pipe"; exec {hold}<>"$pipe" {input}<"$pipe"; rm -f "$pipe"
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(wslpath -w "$here/capture/hidden_desktop.ps1")" "$(wslpath -w "$job")" \
    <&"$input" {hold}>&- {input}<&-
  code=$?
  exec {hold}>&- {input}<&-
  return $code
}
