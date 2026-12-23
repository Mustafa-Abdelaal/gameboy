# D01 scripts

Scratch scripts for `../D01-hair-and-cloth-motion.md`. They read the game's models and cloth data; they change nothing in the game.

How they were run (2026-12-23): a scratch Godot 4.8 project outside the repo, holding copies of `assets/characters/<id>/` (welt, saber, mydei, phainon, archer), `content/presentation/*_cloth.tres` and `game/content_types/skirt_physics_data.gd`, with these `.gd` files in `res://d01/`. Run with `godot --headless --script res://d01/<name>.gd -- <args>`. The `.py` files read the JSON or binary output (Python 3 with numpy).

| File | What it does |
|---|---|
| `inventory.gd`, `chains.gd`, `chainlen.gd` | Which clips key which hair and cloth bones; chain lists; segment lengths and today's settings |
| `rig.gd`, `rigfeat.py` | Test rig: one chain on a made-up body; swing, calm, droop, upside-down |
| `fit.gd` | Welt's keyed chains against springs with many settings (config JSON: groups, colliders, clips, grid; optional `hang_clip`, `dump`, `bin`) |
| `rank.py`, `perclip.py`, `a06feat.py`, `match.py`, `features.py`, `spikes.py` | Read `fit.gd` output: error, swing size, timing, pops |
| `real.gd`, `realsum.py`, `realsum2.py` | The heroes with their own clips: today's cloth against variants (stiffness from K, speed cap, centre bone, drag, colliders, driven skirt roots, per-frame trace) |
| `bodypops.gd` | How far body bones turn and the head moves in one frame, per clip |
| `restcheck.gd` | Chains with a joint inside a collider in the bind pose |
| `guide.gd` | Welt: fading the spring's influence out so keyed cloth shows again |
