# Sourced by hero.sh and glow.sh: from here on each Godot or Blender start waits for its own turn in the heavy-job line.
# Those scripts must NOT be started through tools/heavy.sh themselves: one turn would then cover many starts and starve everyone else.
if ps -o args= -p "$(ps -o ppid= -p $$ | tr -d " ")" | grep -q "heavy\.sh"; then
  echo "Start $0 by itself, without tools/heavy.sh in front: it asks for a turn at each start." >&2; exit 2
fi
if [ -z "${REAL_GODOT:-}" ]; then
  export REAL_GODOT="${GODOT_BIN:?set GODOT_BIN}" REAL_BLENDER="${BLENDER_BIN:-$HOME/.local/opt/blender-linux/blender}"
  export GODOT_BIN="$PWD/tools/storm/line_godot.sh" BLENDER_BIN="$PWD/tools/storm/line_blender.sh"
fi
