# What is inside the Fate/Grand Order Lancer file

Looked at on 31 December 2026. File: `inbox/lancer_fgo/300100` (5.6 MB, a Unity pack, which is the Unity game engine's own packed file type).

## Verdict

**Yes for the moves, the spear and a paper-doll body. No for a body that matches our Star Rail heroes.**

- Everything needed for a working fighter is in this one file: body, skeleton, textures, spear, and 19 animation clips.
- **The body is flat.** It is made of painted cut-out pieces hung on a skeleton, about 12 cm thick on a 1.6 m figure. It looks good from the one side the game shows and thin from anywhere else.
- **Detail is far lower than Star Rail.** About 1,000 triangles against tens of thousands. A triangle is the small flat face that 3D shapes are built from.
- My pick (unchanged from `lancer-sources.md`): use the Star Rail body and take these clips as the moves. Moving a clip onto another skeleton (called retargeting) will need hand fixing, and more than usual: these clips swap and squash flat pieces to fake turning, and that does not carry over to a solid body.

## Words used here

- **Mesh:** one 3D surface, made of triangles.
- **Texture:** the picture painted onto a mesh.
- **Skeleton and bone:** the hidden sticks inside a model that move it.
- **Clip:** one saved movement.

## Meshes

The three bodies are his three outfits (the game calls the upgrade steps "ascensions").

| Mesh | What it is | Triangles | Points | Bones that move it |
|---|---|---|---|---|
| `body_level_1` | First outfit: blue suit, shoulder armour | 1,078 | 1,251 | 129 |
| `body_level_2` | Second outfit: bare chest | 993 | 1,204 | 123 |
| `body_level_3` | Third outfit: dark blue suit | 1,059 | 1,224 | 129 |
| `weapon_level_1_2_3` | The red spear, Gae Bolg, shared by all three | 524 | 486 | 1 |

## Textures

| Texture | Size | What is on it |
|---|---|---|
| `300100` | 2048 x 2048 pixels | One sheet for everything: all three outfits, spare hands, face bits and the spear |

The texture is as big as a Star Rail one, but it is shared by three outfits, so each gets much less of it. There are no extra shading pictures (Star Rail heroes have several).

## Skeleton

- **325 bone objects**, of which **169 actually move the body** (129 per outfit, with overlap). Many of the rest are helpers.
- It carries several spare arms and hands that the clips shrink to nothing or bring out as needed. A plain "rest pose" view of the file therefore shows a clutter of parts. Play a clip first.
- The clips' bone names match the model: 374 of 375 entries in the standing clip were found.

## Animation clips

All run at 30 pictures a second. The names are the game's own. **The meanings are my reading of Fate/Grand Order's naming; I did not watch the clips move.** "Hit" is the moment the file says the blow lands, in seconds from the start.

| Clip | Likely meaning | Length (s) | Hit (s) |
|---|---|---|---|
| `wait` | Standing idle | 5.17 | |
| `attack_a` | "Arts" attack (one of the game's three attack cards) | 1.70 | 0.47, 0.90 |
| `attack_b` | "Buster" (strong) attack, with a jump | 1.97 | 1.57 |
| `attack_b02` | Second strong attack | 2.13 | 1.50 |
| `attack_q` | "Quick" attack | 1.40 | 1.37 |
| `attack_q02` | Second quick attack | 2.30 | 1.03, 2.20 |
| `attack_q03` | Third quick attack | 1.93 | 0.77, 1.80 |
| `attack_ex` | "Extra" finishing attack | 2.13 | 1.33 |
| `attack_gen` | Another single-hit attack | 1.57 | 1.43 |
| `spell` | Using a skill | 2.20 | 1.63 |
| `spell_loop` | Holding the skill pose | 1.97 | |
| `treasureArms1_a` | Part 1 of the big move (Noble Phantasm) | 0.93 | |
| `treasureArms2_a` | Part 2 of the big move | 0.47 | |
| `treasureArms3_a` | Part 3 of the big move | 1.33 | |
| `damage_01` | Getting hit | 0.53 | |
| `step_front` | Dash forward | 0.77 | |
| `step_back` | Dash back | 0.77 | |
| `eye_open` | Face swap: eyes open (one picture) | 0.03 | |
| `eye_close` | Face swap: eyes closed (one picture) | 0.03 | |

`TextAsset/fbxevent.txt` lists the start, hit and end moments of every clip. That is useful for timing our moves.

**Missing:** a defeat (death) clip, the big move's camera work and glowing effects, sounds, and voices.

## How he compares with a Star Rail hero

| | This file | Star Rail hero |
|---|---|---|
| Shape | Flat cut-outs, side view only | Solid 3D, any angle |
| Triangles, body | about 1,000 | tens of thousands |
| Textures | one 2048 sheet for three outfits | several 2048 pictures for one outfit |
| Attack clips | yes, a full set | yes for playable heroes, none for Lancer's Star Rail version |

## Where the pieces are

In `inbox/lancer_fgo/open/all/`:

- `Animator/chr.fbx`: skeleton with all four meshes (FBX is a common 3D file type). `model.fbx` is nearly the same.
- `Mesh/`: the four meshes on their own.
- `Texture2D/300100.png`: the texture sheet.
- `AnimationClip/`: the 19 clips, as Unity text files. They are **not** inside the FBX.
- `TextAsset/fbxevent.txt`: the timing list.

Got out with the AnimeStudio export program already on the PC (game setting "Normal"). 29 items came out; one failed, the game's own drawing program (a "shader"), which Godot could not use anyway.

## Picture

`reports/morning/2026-12-31-day/lancer_fgo/lancer_fgo_body.png`: the three outfits standing (first frame of the `wait` clip), seen from the side the game shows, then the first outfit turned part way to show how flat it is.
