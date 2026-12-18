# Shared by tools/screenshot.sh and tools/capture_clip.sh (sourced, not run).
# capture_run <project_root> "<extra engine args>" <args after -- ...>
# Runs the Linux Godot invisibly: xvfb-run (virtual 1920x1080 screen) + Forward+ on lavapipe.

capture_run() {
  local root="$1" engine_args="$2"; shift 2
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
  xvfb-run -a -s "-screen 0 1920x1080x24" "$bin" --path "$root" --resolution ${CAPTURE_RES:-1920x1080} $engine_args "$@" \
    2> >(grep -v "freedreno\|libasound\|libpulse\|audio drivers failed\|audio_driver.cpp" >&2)
}
