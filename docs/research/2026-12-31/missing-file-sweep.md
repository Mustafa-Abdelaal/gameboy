# Names that point at nothing

> **Read this first**
> No file in the game itself names a missing file, so this check found no missing model, sound or crash to expect tonight.
> You could still meet two things: Acheron and Kafka have no small picture, and Sonic's two Shadow looks cannot be picked.

Checked on 31 December 2026 by reading files only. Godot (the program that runs the game) was not started, so this page does not prove the game runs without errors. The main copy of the project moved while the check ran; the file-path check was run again afterwards with the same result.

## Words used here

- **`res://` path**: a file's address, starting at the project's top folder.
- **`uid://` code**: a unique id Godot gives a file, so it can still be found after it moves.
- **`.import` file**: a small note Godot writes beside a model, picture or sound, saying how it read it.
- **Skin (or look)**: one outfit a hero or enemy can wear.
- **Branch**: a separate copy of the work that has not been added to the main copy yet. Adding it is called joining.
- **Bone map**: a list saying which bone of one character's skeleton matches which bone of another's. It is used when copying movements across.

## What was checked and came out clean

| Check | Result |
|---|---|
| `res://` paths in the game's data, scenes, code and pictures folders | none missing |
| `uid://` codes | none unknown |
| Models, pictures and sounds with no `.import` file | none |
| Files that are used but not saved in git (the project's history) | none |
| Sounds, camera moves, effects, props and stage sets asked for by name | none missing |
| Mouth movements for voice lines | every one has its sound file |
| Borrowed moves shared between heroes | all 84 found |
| The same checks as if the branch removing the stand-in heroes and enemies had joined (`work/helper-11`) | still clean |

## What you could meet

| Where it is named | What is missing | What you would notice (guess) | Fix |
|---|---|---|---|
| Acheron and Kafka, in menus, the run and battle | No small picture: none in `assets/icons/`, and their normal skin names no portrait | A coloured square with a letter in place of a face | Add a square picture for each, and a portrait in each skin file |
| `content/characters/sonic.tres` | Not a missing file: the Shadow and Super Shadow skins exist, but Sonic's list of skins leaves them out | Only two Sonic looks can be picked | Add both to the list, after the Sonic branch (`work/helper-14`) joins |

The Sonic list never held the two Shadow skins in the project's history. The note saved when they were made calls them "two of his skins", so leaving them out looks like a slip. I did not find a reason written down.

## Leftovers you will not notice

| Where it is named | What is missing | What you would notice (guess) | Fix |
|---|---|---|---|
| The skin files of 10 enemies (listed below the table) | 21 move names for moves those enemies do not have | Nothing: the enemy never uses them | Remove the unused lines |
| `pipeline/<hero>/clips.json` for 15 heroes and enemies | Bone maps in `reports/port_pack/`, a folder git does not save | Nothing in play. Copying those movements in again would stop with an error | Rebuild them in a saved folder |
| `pipeline/flame_reaver/reimport_clips.gd` | Its source files in `reports/port_pack/flame_reaver/` | Nothing in play | Same as above |
| `pipeline/alice/work/shared/` (two lists and one `.import`) | A scratch model called `welt__Ani_Skill01.glb` | Nothing | None needed |
| 15 more `.import` files in `pipeline/` work folders (Gintoki and Kenshiro) | The pictures and models they describe | Nothing | None needed |

- **The 10 enemies:** `aml_boss`, `aml_elite01`, `automaton_grizzly`, `claymore`, `cocolia`, `dream_figure`, `lycan`, `lycan_king`, `silvermane_gunner`, `silvermane_soldier`.
- **The 15 bone maps:** Acheron, `aml_boss`, `aml_elite01`, Archer, `automaton_grizzly`, `claymore`, `cocolia`, `dream_figure`, Kafka, `lycan`, `lycan_king`, Madara, `silvermane_gunner`, `silvermane_soldier`, Welt.
- **Bone maps and your rule:** you asked that nothing belonging to the game is left out of git. These were left out, and they are no longer on this computer's copy.

The script also reports a few names that are fine: deliberate fake paths inside tests, sentences that only look like paths, and Kurama's standing movement (stored as `Kurama_Idle-loop`, and Godot drops the `-loop`). The stand-in heroes' missing pistol stance goes away when their removal branch joins.

## Files nothing names

These may be leftovers. This is a list only.

| File in `content/` | Note |
|---|---|
| `presentation/fx_schedules/welt_ultimate_smear.tres` | A timing list for a visual effect |
| `moves/shirou_heavy.tres` | His heavy attack is now two other moves |
| `moves/aml_minion02_light.tres`, `aml_minion02_ultimate.tres`, `aml_minion03_light.tres`, `aml_minion03_ultimate.tres` | Enemy moves |
| `moves/flame_reaver_ultimate.tres` | Enemy move |
| `skins/star_platinum_default.tres` | Belongs to Jotaro's companion, so it may be used another way |
| `skins/sonic_shadow.tres`, `sonic_supershadow.tres` | See "What you could meet" |
| `presentation/props/gintoki_jump.tscn`, `gintoki_parfait.tscn`, `gintoki_scooter.tscn` | Props (objects shown during a move) that look built but never added to Gintoki's moves |
| `kurama_ball_black.tscn`, `kurama_ball_gold.tscn` (in `presentation/`) | Only a preview tool uses them; Kurama cannot be played |

## What could not be checked

- **Paths built while the game runs** from a hero or move name. The ones the player reaches were checked by feeding in the names from the data: hero pictures, banner pictures, shared moves, effects, cameras, props, stage sets and voice files. A hero with no file in `assets/icons/` or no own list of movement names is normal, because the game has a fallback.
- **Paths built by developer tools and tests** from words typed on the command line. These were not checked.
- **Movement names inside models** were compared where the file could be read without Godot.
- **Whether a file that exists is any good.** A damaged or wrong model passes this check.
- **Work still on other branches** was left out: Shirou's heavy effects, Raiden Shogun, Himeko, Jingliu, Archer's light attack, the Kiana rename, the animation tools, Raiden Mei, Shisui, the Storm plans, Sonic and Kenshiro, and one test. Run the script again after they join.

## Ready rows for the work list

| Item | State | Who | Notes |
|---|---|---|---|
| MF1 Small pictures for Acheron and Kafka | READY | Sonnet | Square `assets/icons/<hero>.png`, plus `portrait` and `portrait_face` in each default skin. No ready picture in `assets/icons/hsr/heroes/`, so one has to be made or fetched |
| MF2 Let Sonic's Shadow looks be picked | READY | Sonnet | Add to `skins` in `content/characters/sonic.tres` after `work/helper-14` joins; check both skins load and show a picture |
| MF3 Remove unused move names from enemy skins | READY | Sonnet | 21 names in 10 files, in `move_anims` and `move_hit_sounds` |
| MF4 Rebuild the lost bone maps in a saved folder | READY | Sonnet | Point each `clips.json` at the new folder; include Flame Reaver's reimport script |
| MF5 Decide on the unused content files | READY | Sonnet | Start with the three Gintoki props: wire them in or set them aside |

## Running the check again

The scripts are in a temporary folder that a restart can clear.

- `python3 -I /tmp/claude-1000/s/814705318188/scratchpad/dangling/sweep.py` (paths, codes, `.import` files; `--templates` lists the built paths)
- `python3 -I /tmp/claude-1000/s/814705318188/scratchpad/dangling/ids.py` (things asked for by name)
- `python3 -I /tmp/claude-1000/s/814705318188/scratchpad/dangling/extra.py` (voice mouth lists and shared moves)

Add `--after work/helper-11` to the first two to pretend that branch has joined. Each takes a few minutes.
