#!/usr/bin/env bash
# Alice's stun start, stun loop and recovery, made from Saber's Star Rail clips (helper-8, 2026-12-30).
# Run from the repo folder: tools/heavy.sh pipeline/alice/stun/build.sh
set -euo pipefail
work=pipeline/alice/work/shared
mkdir -p "$work"
one() { # <saber clip> <alice clip name> [extra import options]
  local glb="$work/saber__$1.glb"
  tools/godot.sh headless --script res://tools/anim/export_clip.gd -- --model=res://assets/characters/saber/saber_model.tscn \
    --lib=res://assets/characters/saber/saber_imported.res --clip="$1" --out="res://$glb"
  local src="$1" name="$2"; shift 2
  tools/anim/import_clip.sh alice "$glb" --name "$name" --library imported \
    --anim "$src" --source-profile saber --fit-body --fingers "$@"
}
one Ani_State_Stun Shared_saber_stagger_start --no-root-motion
one Ani_State_Stun_Loop Shared_saber_stagger_loop --loop --no-root-motion
one Ani_State_Stun_Recover Shared_saber_stagger_recover --no-root-motion
tools/godot.sh headless --script res://pipeline/alice/stun/finish.gd
