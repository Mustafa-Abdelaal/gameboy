# Result 29: the Flame Reaver (`W4_FireProwler_00`), looked at before it goes in the game

Made 2026-12-18. Later the same day he went into the game (slice P14, see "In the game" at the end); the text below is the first look, before that. Picture: `model.png` (four views: left side, front, right side, back; rest pose, plain colour map only, no toon shader, so it looks flatter and greyer than in Star Rail). One strip per clip: `strips/<clip name>.png` (8 stills spread evenly from the first to the last frame, left to right, camera fixed at the model's front-right).

## What it is

A tall, hooded figure in a long dark ragged cloak, with spiked silver-grey armour over a dark blue-grey body and a purple glow under the hood. It floats a little above the floor. It is **not visibly fire-coloured** in these plain textures (the fire is probably effects the game adds on top: 40-odd fire effect textures exist for it, and the toon ramp maps are in the export). The weapon is a long staff, with a separate crescent-moon ring and a staff piece that hang loose in the rest pose (in play they are moved by the clips). It matches "prowler / reaver": a reaper-like figure, so no need to fall back to Cocolia.

Counts: 4 mesh parts (Body, Cloak, two weapon pieces), 460 bone tracks per clip. The export also holds a second, "Mobius" model and a lower-detail copy (`_Lod1`), not looked at.

## What came out (raw files, NOT in the repo)

Folder `C:\Users\Mustafa\Downloads\hsr\fireprowler\` (1.3 GB): `model/` (3 FBX), `textures/` (9 PNG: body colour, light map, warm and cool ramp, weapon colour and light map, three material tables), `anim/` (39 `.anim` text clips). Blocks used: `f23f45a2...`, `621a9b0c...`, `c7e99ce8...` (model and clips), `9402470c...` (textures). The model block gave the FBX directly; the clips were turned into one glb with `tools/anim/unity_anim_to_glb.py --strip-prefix '^Monster_.+?_(?=Ani_)' --skip-bones Main`, the model with `tools/blender/convert_to_glb.py`, both in a scratch folder (nothing under `pipeline/`).

## Clips

39 exported; the camera clip was skipped by the converter, so 38 strips. 36 belong to the base form (`FireProwler_00`: 2 map-walk idles, 34 battle clips, of which 20 are skills), 3 more belong to a second form (`FireProwler_01`, named `_2` below). Godot renames a clip ending in `_Loop`: `Break_Loop` appears as `Ani_Break`.

What the stills show (the fixed camera loses the figure when a move carries it off screen; I say so where it happens):

| Clip | Shows |
|---|---|
| `Ani_StandBy` | idle: floating, cloak swaying, staff held low at the right side |
| `Ani_Appear` | enters with a wide staff swing and a turn, then settles into idle |
| `Ani_Hit_HF` `_HB` `_HL` `_HR` | small flinches from front, back, left, right; `HF` is long (4.2 s) |
| `Ani_Hit_Charge` | flinch while in the charged stance |
| `Ani_Hit_Break` | stagger when its shield is broken |
| `Ani_Break_Occur`, `_Occur_Charge` | stagger into a hunched, staff-dragging pose (the broken state) |
| `Ani_Break` (`Break_Loop`) | the hunched pose held, loops |
| `Ani_Break_Recover` | rises out of the hunch back to idle |
| `Ani_Die`, `Ani_Die_Charge` | recoils with arms thrown out and cloak flaring (`Charge` is the same from the charged stance) |
| `Ani_ChangePhase` | 4.4 s: reels, cloak whips up, regains stance (phase change) |
| `Ani_MazeStandBy`, `Ani_StoryStandBy` | overworld idles, nearly identical to `StandBy` |

### The 20 skill clips

| Clip | Length | Shows |
|---|---|---|
| `Skill01` | 3.7 s | raises the staff high, sweeps the cloak, a long reaching strike that takes it out of frame to the right, then back to idle |
| `Skill01_StandBy` | 2 s | holds a leaning "ready" stance (loops) |
| `Skill01_StandStill` | 2 s | almost motionless version of that stance |
| `Skill01_StandBy_Die` | 2 s | dying out of that stance (mostly out of frame) |
| `Skill02` | 4.2 s | similar big swing in another direction, leaves the frame for the middle of the clip |
| `Skill02_StandBy` / `_StandStill` / `_StandBy_Die` | 2 / 0.8 / 2 s | same three parts for skill 2 (stance, still stance, death from it) |
| `Skill03` | 3.7 s | raises the staff overhead, gathers, then lowers it in a casting pose |
| `Skill04` | 3.9 s | arm out to the side, staff held up, then a long cloak-lifting hold |
| `Skill04_Loop` | 2.7 s | the held pose of skill 4, cloak blowing (loops) |
| `Skill04_StandStill` | 1 s | the same pose held without cloak motion |
| `Skill05_Pre` | 1.2 s | winds up with the staff, sinks low |
| `Skill05_Attack` | 3.4 s | the strike after the wind-up: lunges forward with the staff and cloak whipping, then back to idle |
| `Skill06A` | 8 s | long. The figure is off screen for the first half, then swoops in from above |
| `Skill06B` | 8 s | same pattern, ends differently (staff pointing out) |
| `Skill06C` | 8 s | same pattern again, the staff piece flies off alone first |
| `Skill08` | 5.4 s | a jump and landing: rises, swings the staff, lands in a crouch and walks back to idle |

The pictures of the three 8-second ones with a far camera are `strips/Ani_Skill06A_wide.png`, `..06B_wide`, `..06C_wide` and `Ani_Skill08_wide`. There is also `Skill06_Camera`, a camera move (not exported to a strip).

### Parts of one move

These look like pieces of one move, not separate attacks:

- **`Skill05_Pre` then `Skill05_Attack`**: wind-up, then strike. The only pair whose names say so.
- **`Skill06A`, `06B`, `06C` (+ `06_Camera`)**: three 8 s clips with the same shape and a camera clip beside them. Probably the three stages of one long cinematic move (the `A/B/C` letters and the camera clip fit an ultimate-like attack).
- **`Skill04`, `Skill04_Loop`, `Skill04_StandStill`**: one move with a hold: go in, loop, still.
- **`Skill01` or `Skill02` plus their `_StandBy`, `_StandStill`, `_StandBy_Die`**: each skill has a stance that it enters, holds (`StandBy`), freezes (`StandStill`) and loses if the boss dies in it (`_Die`). So a "skill" here may be a charge-up that the player can interrupt, followed by `Skill0N` as the release. This is a guess from names and two or three stills.
- **`Skill01_2`, `Skill01_StandBy_2`, `Skill02_2`** (second form `FireProwler_01`): not part of the base form's moves.

## Uncertain

- Which skill is which in the game was not checked (no names in the export, only clip names).
- The long skills were judged from 8 stills each with a camera that does not follow the figure; the strips with the figure off screen hide real motion.
- The `_2` clips come from the other form `W4_FireProwler_01`, and `Skill01_StandBy_2` is only 0.03 s (a single pose).
- No toon shader, effects or sounds were applied, so the fire look is unseen.

## In the game (P14)

Enemy `content/enemies/flame_reaver.tres`, listed in `content/encounters/icon_check.tres` (play it with `--encounter=icon_check`). Name, stats, move names and damage are placeholders. Same steps as `docs/pipeline/aml-minion03-journey.md`, export id `flame_reaver`, weapon toon mesh `Weapon_01` (surfaces for `Weapon_02` and `Cloak` were added by hand in the toon file). Capture: `in_battle.png`.

| Move | Clip | Hit marks (s) |
|---|---|---|
| basic | `Skill01` | 1.95, 2.933 |
| light | `Skill02` | 1.9, 2.117 |
| heavy | `Skill08` (jump and landing) | 1.5 |
| special (hits the whole party) | `Skill03` | 0.983, 2.2 |
| ultimate | `Skill04` | 1.367 |

Which attack is which is a guess. Left out: `Skill05_Pre` and `Skill05_Attack` (one move in two parts: he sinks 5 m under the floor, then drops in from 8.7 m up, which needs a hide effect we do not have), `Skill06A/B/C` (8 s cinematic, off screen half the time), the stance and hold pieces, the charged and second-form clips. The clip choice is also recorded in `pipeline/flame_reaver/manifest.json`. Hit marks come from `detect_hits.sh`, not checked by eye.

He floats on purpose: the idle holds his hips 32 cm above the standing pose, toes down (soles 11 to 19 cm up at model scale), so `content/body_profiles/flame_reaver.tres` says `floats = true`. The 138 cm first measured was a fault: Godot set the skeleton's `motion_scale` to 1.715 and multiplied hips keys that are already in metres. `"hips_in_metres": true` in the manifest switches that off at import.
