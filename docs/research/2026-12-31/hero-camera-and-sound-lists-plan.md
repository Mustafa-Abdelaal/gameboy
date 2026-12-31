# Each hero's own list of camera moves and sounds (queue row F9): build plan

> **Read this first:** the sound half is already built (28 December: one sound file per hero); only one hero entry is still in the shared file.
> The work is the camera half: move 55 entries out of the shared camera list into one small file per hero. The battle scene's code does not change.

## Words used here

- **Camera move:** a short recorded path for the camera (a swing round, a face close-up). One `.tres` file each.
- **Camera shot:** one still framing the camera glides to.
- **Camera rig:** the shared file that lists every shot and move by name, `content/presentation/camera/camera_rig.tres`.
- **Timeline:** a move's beat sheet. Each line on it (a **cue**) says "at this frame, do this", for example play camera move `welt_light`.
- **Resource / `.tres`:** a Godot data file, and the script that says which fields it has.
- **Validator:** `tools/validate_content.gd`, the check that reads all data and reports mistakes.

The queue row names `content/presentation/camera_rig.tres`; the real path has `camera/` in it.

## 1. How a camera move and a sound are picked today

All names are data. The code only reads them.

**Which timeline plays**

- A hero's own timeline is linked from his skin (`game/content_types/skin_data.gd:141-147`); otherwise the default for that kind of move (`game/content/content_registry.gd:262-272`).
- Timelines are one file per hero and move already (`content/presentation/timelines/<hero>_<move>.tres`).

**Camera**

- A `camera_shot` cue names a shot (`game/battle/cue_player.gd:669-670`). A `camera_move` cue names a move (`cue_player.gd:671-672`), looked up with `rig.move(name)` (`cue_player.gd:1427-1435`). An unknown name warns once and is skipped.
- The lookup is one line: `moves.get(move_name)` (`game/content_types/camera_rig.gd:115-117`).
- The rig is reached through the battle's look settings (`game/content_types/battle_presentation_config.gd:56`, handed over at `game/battle/battle.gd:1186`).
- The rig also names the moves for battle moments: wave, boss, stagger, victory, opening (`camera_rig.gd:70-84`, played at `battle.gd:1299,1369,2042,2246,3676` and `game/battle/battle_entry.gd:82`).
- A recorded Star Rail ultimate camera (**camera track**) is already per hero: linked from the skin (`skin_data.gd:108`, played at `cue_player.gd:1406-1414`).
- **Shared by all:** all shots and all moves are listed in the one rig file (shots from line 108, moves from line 120). The move files are separate; only the list is shared. A new move adds two lines to it (the file link and the name), so two helpers adding moves collide.

**Sounds**

- A `sfx` cue names a sound key; with no name, the attack style's hit sound plays (`cue_player.gd:657-661`).
- A hero's swing, hit, voice and hurt sounds are keys on his skin (`skin_data.gd:119-133`). Hero music is `changed_theme` on the character file (`game/content_types/character_data.gd:57`).
- The list behind the keys is **already split**: `content/audio/audio.tres` (shared, with all settings) plus `content/audio/sounds/<hero>.tres` (`game/content_types/audio_map.gd:3-9`), joined by `content_registry.gd:202-203` and `_list`/`joined` (`content_registry.gd:285-310`).
- The validator already rejects a key starting `<hero>_` in the shared file (`game/content/content_validator.gd:763-798`).
- Split in commit `1c08a9bb` (28 December). The row's "31 changes in a week" is mostly from before that or shared sounds.
- **Left over:** `theme_emiya`, Shirou's music, sits in the shared file (`audio.tres:656`, used by `content/characters/shirou.tres:36`). The check misses it because the key does not start with `shirou_`.

## 2. Hero ids, move names, camera names and sound names written in code

Searched `game/**/*.gd` for quoted hero names and quoted sound and shot names. There is no `game/presentation/` folder.

**Hero ids or hero files**

| Where | What |
|---|---|
| `game/battle/shader_warmup.gd:15` | `madara` and his fire wave scene, loaded before the fight |
| `game/battle/madara_fire_tsunami.gd:12-23` | the file paths of Madara's fire effect |
| `game/battle/battle.gd:1070-1072` | nine hero ids for the `--fullsquad` test option |
| `game/main/main_menu.gd:415` | `welt` as the practice room hero |
| `game/dev/*.gd` (test benches, developers only) | default hero: `changed_look_bench.gd:23`, `cloth_bench.gd:31`, `companion_bench.gd:27`, `fire_bench.gd:40,184`, `trace_bench.gd:22`, `fighter_fx_bench.gd:51-52`, `set_bench.gd:20` |

**Camera names** (all shared shots, none is a hero's)

- `game/content_types/camera_rig.gd:9-10`: `idle`, `overview`, `actor_idle`, `target_pick`, `attack_track`, `enemy_turn`.
- `game/battle/camera_director.gd:696,702,704,715`, `game/battle/battle.gd:3737`, `game/battle/cue_player.gd:670`: the same names.

**Sound names** (all shared sounds, none is a hero's)

- `game/battle/battle.gd`: `ui_back`, `ui_confirm`, `ui_error`, `ui_denied`, `ui_click`, `ui_tick`, `ui_select` (lines 609-3219), `wave_start` 1210, `hit_shield` 1980 and 2024, `ult_ready`/`ultimate_charge` 2065, `boss_break` 2285, `hit_crit` 2289 and 2621, `hit_heavy` 2625, `hit_light` 2627.
- Menus and run screens (`game/main`, `game/run_ui`, `game/gallery`, `game/ui`): `ui_*` sounds and `menu_loop` music only.
- `game/content/content_validator.gd:845`: the sounds that must exist.

**Move names:** no hero move name is written in code. **For F9 nothing in this section needs changing**: none of it makes a new hero touch a shared camera or sound list.

## 3. What the data should look like

New file `game/content_types/hero_camera_list.gd`:

```gdscript
class_name HeroCameraList
extends Resource
## One hero's camera moves, read beside the shared rig. File: content/presentation/camera/heroes/<hero id>.tres.
@export var id: StringName                               # the hero's id
@export var moves: Dictionary[StringName, CameraMove]    # name a camera_move cue uses -> the move
```

- It holds names and links only. The numbers stay in the move files under `content/presentation/camera/moves/`, which do not move.
- No shots and no sounds in it: no hero has a shot of his own, and sounds have their file.

**Lookup**, inside `CameraRig`, so no battle code changes:

- `move(name)` looks in the shared `moves` first, then in the hero files.
- The hero files are read on first use, the way `AudioMap.load_all()` does it (`audio_map.gd:61-64`, using `ContentRegistry.list_files`).
- Keep them in a plain variable, **not** an `@export` one. The in-game tuning panel can save the rig file (`game/battle/tuning_panel.gd:481-487`), and an exported list would be written back into the shared file.
- Keep the folder in a variable (`var hero_dir := HERO_DIR`) so a test can point it somewhere else.
- Add `all_moves()` (shared plus heroes) for `validate()`.
- F9 (reload data while the game runs) makes a new rig object, so the variable starts empty again. Step 2's test proves it.

**Fallback:** a hero with no file uses the shared moves. A missing name behaves as today: a warning, and the camera stays put.

**All names form one pool.** Any hero may use any listed move. This is needed: Gintoki's ultimate uses `archer_ult_draw`, and Alice and Jotaro share `flight_follow` and `face_front`.

**What goes where**

| Hero file | Names that move into it |
|---|---|
| `welt.tres` | the 11 `welt_*` |
| `madara.tres` | the 14 `madara_*` and the 9 `susanoo_*` (his giant warrior) |
| `archer.tres` | the 6 `archer_*` |
| `mash.tres`, `jotaro.tres` | 5 `mash_*`, 4 `jotaro_*` |
| `shirou.tres` | 2 `shirou_*` |
| `alice.tres`, `gintoki.tres`, `acheron.tres`, `kafka.tres` | 1 each |

Every other name stays in the rig, including `flame_reaver_drop` (an enemy) and shared ones such as `run_side`, `face_front`, `blast_wide`.

## 4. Checks

**Validator** (`game/content/content_validator.gd`, one new function beside `_check_lists`):

- The file is named after its `id`, and the `id` is a hero.
- No empty entry.
- No name is listed twice (shared and hero, or two heroes).
- A name starting `<hero id>_` is in that hero's file, not in the rig or another hero's file.
- Each hero move passes the same checks as shared ones (keys, `return_shot`, tilt limit): change the loop at `camera_rig.gd` `validate()` to run over `all_moves()`.
- A character's `changed_theme` is a key from his own sound file (add to `_check_themes`, lines 699-712).

**Existing tests that touch this code**

- Camera: `tests/unit/battle/test_camera_move.gd`, `test_camera_attack_moves.gd`, `test_camera_framing.gd`, `test_camera_director.gd`, `test_camera_track.gd`, `test_camera_trauma.gd`, `test_wired_camera.gd`, `test_ultimate_abilities.gd`, and the `test_welt_`, `test_archer_`, `test_saber_`, `test_mydei_ultimate.gd` and `test_flame_reaver_*.gd` files.
- Sound: `tests/unit/audio/test_audio_map.gd`, `test_hero_theme.gd`, `tests/integration/test_hero_theme_battle.gd`, `test_hud_sounds.gd`.
- Both: `tests/unit/test_content_validator.gd`, `tests/integration/test_content_registry.gd`.
- Python: `tools/anim/_test/test_camera_pick.py:101,113` reads the rig file as text, `tools/ult/_test/test_ult.py:268` removes a move from it, and `tools/anim/_test/test_wire_move.py`.
- `test_camera_attack_moves.gd` reads `_rig.moves[...]` directly, but only shared names, so it should pass unchanged.

**New tests**, in `tests/unit/battle/test_hero_camera_list.gd`:

1. **Nothing lost:** a written-out list of the 55 moved names, each found by `rig.move()`, and its file is the same one as before.
2. **A new hero touches no shared file:** point `hero_dir` at a temporary folder with a made-up list; `rig.move()` finds its move although the rig file does not name it.
3. **No file, no problem:** an unknown name returns nothing.
4. **The validator says no** to a doubled name, a hero-prefixed name in the rig, a wrong file name, and a theme in the shared sound file.
5. **Reload:** after `registry.reload()` an edited hero file shows (copy the pattern at `test_content_registry.gd:92-115`).

## 5. Steps, one commit each

| # | Step | Files | Can it break the four heroes? |
|---|---|---|---|
| 1 | New resource class, `move()` and `all_moves()`, `validate()` over all. No hero files yet | `game/content_types/hero_camera_list.gd` (+ its `.uid`), `camera_rig.gd` | No: same answers as before |
| 2 | Validator rules except "prefix", plus tests 2, 3, 5 | `content_validator.gd`, new test file | No |
| 3 | Move Welt, Archer, Alice and Madara's entries; write tests 1 (for these) | 4 new files in `content/presentation/camera/heroes/`, `camera_rig.tres` | **Yes, the risky one.** A lost or mistyped name means that camera move is silently skipped |
| 4 | Teach the tools the new place | `tools/ult/ult.py:45,948-957,999-1003,1091-1100`, `tools/ult/_test/test_ult.py`, `tools/anim/_test/test_camera_pick.py` | No in play; `ult.sh wire` would otherwise write back into the shared file |
| 5 | Move the other six heroes' entries, finish test 1 | 6 new hero files, `camera_rig.tres` | No for the four |
| 6 | Turn on the "prefix" rule, with its test | `content_validator.gd`, test file | No |
| 7 | Move `theme_emiya` to Shirou's sound file, with the theme rule | `content/audio/audio.tres`, `content/audio/sounds/shirou.tres`, `content_validator.gd` | No (Shirou only) |
| 8 | Update the how-to lines | `.claude/skills/content-authoring/SKILL.md:75`, `docs/animation/fluidity.md:376`, `docs/animation/flow-and-impact.md:144`, `game/content_types/README.md` | No |

**How to do steps 3 and 5 safely**

- Do the move with a small script, not by hand: it cuts each `ext_resource` line and name line from the rig and writes them into the hero file. Commit the script in the work folder.
- A hero file needs the `camera_move.gd` script link, because the dictionary's type names it (copy the header shape of `camera_rig.tres:13-14,120`).
- `rig_with` in `ult.py:952` assumes the list already has one entry. For a new hero it must handle an empty or missing file.
- Just before committing, take newest main and check no new move was added to the rig meanwhile.

**Run at the end:** `tools/check_magic_numbers.sh`, the content check, `tools/test.sh` with the test files above (about 8 per call), and the three Python tests. No film is needed: test 1 proves each name still reaches the same move file.

## 6. Risks and open choices

**Risks**

- A lost entry is quiet in play (only a warning). Test 1 and the validator's cue check (`content_validator.gd:253-260`) catch it.
- Another helper adds a move while this is in progress: the join collides. Do step 3 early and join it quickly. Until then join hero work one hero at a time, as the row says.
- A helper with an older copy could still add a hero move to the rig. The "prefix" rule in step 6 catches it.

**Choices**

| Choice | Options | My pick and why |
|---|---|---|
| Where the hero's list lives | A new small file per hero; or a field on the character or skin file | New file. The character file holds rules, a skin would repeat the list for every outfit, and it matches how sounds and subtitles work |
| Who reads the hero files | The rig itself; or the content loader merges them and hands them to the battle | The rig. Tests and tools that load the rig directly keep working, and no battle code changes |
| Same name in two places | Shared wins silently; or an error | Error in the validator (shared wins in the game). A silent override is hard to notice |
| Move existing entries, or new heroes only | Move all; or leave old ones | Move them. Polish on Welt, Madara and Archer is what keeps editing the shared file |
| The 9 `susanoo_*` moves | Madara's file; or stay shared | Madara's file, since only he uses them. The camera picking table (`tools/anim/camera_moves.json`) names some, so step 4's test must read hero files too |
| Enemies (Flame Reaver's camera and `fr_*` sounds) | Also give enemies their own files; or leave shared | Leave. The row is about heroes; the same design can cover enemies later |
| `shader_warmup.gd:15` naming Madara | Move to data now; or leave | Leave. It is not a camera move or a sound. Worth its own small queue row |
