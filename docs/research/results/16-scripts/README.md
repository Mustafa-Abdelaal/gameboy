# Scripts for research result 16 (enemy and creature models)

Helper scripts written for `../16-enemy-and-creature-models.md`. They are not part of the game;
the `.gdignore` file keeps Godot from importing this folder.

| File | What it does | Tested? |
|---|---|---|
| `monster_candidates.py` | Lists every Honkai: Star Rail monster model (209 on game version 4.7.0) with rank, English name, prefab path and attack states, from the public TurnBasedGameData tables. | Yes, on TurnBasedGameData commit 957e082 (2026-12-14). |
| `list_monster_assets.py` | Reads the AnimeStudio asset map on the owner's PC and lists the model, clips and textures of chosen monster folders, plus the export commands. | No: needs the game files and the map. |
| `merge_creature_clips.gd` | Builds one Godot scene from a creature `model.glb` and a folder of one-clip `.glb` files (the Mesh2Motion layout) and checks each clip moves the skeleton. | Yes, Godot 4.8 headless, Mesh2Motion spider and kaiju. |

Run `merge_creature_clips.gd` from a scratch project, not from the game project:
`godot --headless --path <scratch_project> -s merge_creature_clips.gd -- res://model.glb res://clips_dir res://out.tscn`
