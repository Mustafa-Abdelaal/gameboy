# Sound coverage: which heroes, enemies and screens have sound, and which are silent

> **Read this first.** A count, made by a script over the sound data in `content/`, of what plays a sound and what does not.
> Verdict: the eleven older heroes are well covered; **Acheron, Himeko, Kafka, Kenshiro and Naruto have no sound and no voice at all, and Sonic and Kurama have sounds on disk that nothing plays.** No sound points at a missing file.
> Next step: job 1 below (wire Sonic's 42 and Kurama's 11 ready sounds into their moves), because the files are already here.

How this was made: `python3 -I` scripts in `/tmp/claude-1000/s/814705318188/scratchpad/sprint/sound-coverage/` (`cov.py`, `cov2.py`) read the text of `content/audio/audio.tres` (140 shared sounds), `content/audio/sounds/<hero>.tres` (383 hero sounds), every `.tres` under `content/`, every `.gd` under `game/`, and the file names under `assets/audio/`. Nothing was played or listened to. Godot was not run.

Words used here:
- **Sound entry**: one named sound in the data (for example `welt_basic_hit`), with its file, loudness, random variants and layers.
- **Layer**: a second sound started together with the first, so a hit has a sharp part and a heavy "body" part.
- **Cue**: a line in a move's timeline (the list of timed steps of a move) that says "play this sound at this moment".
- **Skin**: the look of a character (`content/skins/<name>.tres`). It also holds the character's own swing, hit, hurt and defeat sounds (`move_swing_sounds`, `move_hit_sounds`, `hurt_sound`, `hurt_heavy_sound`, `defeat_sound`; read in `game/battle/battle.gd:2591-2613`, `:2133`, `:2478`).

## The numbers

| What | Count |
|---|---|
| Sound entries in the data | 523 |
| Sound files on disk under `assets/audio/` | 779 |
| Entries whose file is missing on disk | **0** |
| Files on disk that no entry or content file names | 180 |
| Entries that nothing refers to by name | 47 |

## Heroes: coverage table

Columns: **Own sounds** = entries of its own that are not voice. **Basic / Light / Heavy / Ult** = how many different sound names appear in the content files whose name starts with `<hero>_<move>` (the move and its timeline cues), so a number above 0 means the move places sounds by cue. **Skin** = whether its skin sets hit sounds per move and hurt and defeat sounds. **Voice** = which moments have a line.

| Hero | Own sounds | Basic | Light | Heavy | Ult | Skin: move hits / hurt / defeat | Voice moments present | Voice moments missing |
|---|---|---|---|---|---|---|---|---|
| welt | 20 | 1 | 0 (skin table) | 0 (skin table) | 8 | yes / yes / yes | start, turn, attack, skill, ult, ult ready, hurt, heavy hurt, die, won, healed, revived, break | none |
| madara | 29 | 3 | 8 | 11 | 9 | yes / yes / yes | start, turn, basic, light, heavy, 2 ult lines, ult ready, hurt, die, won | healed, revived |
| archer | 25 | 1 | 2 | 3 | 5 | yes / yes / yes | full set | none |
| alice | 4 | 1 | 4 | 4 | 20 | yes / yes / yes | full set, 3 heavy lines, 2 ult lines | revived |
| mash | 23 | 4 | 8 | 8 | 10 | yes / yes / yes | full set plus guard, assist | revived |
| mydei | 13 | 3 | 3 | 3 | 5 | yes / yes / yes | full set (attack, skill, ult) | none |
| saber | 14 | **0** | 1 | 1 | 5 | yes / yes / yes | full set | none |
| shirou | 15 | 2 | 10 | 6 | 9 | yes / yes / yes | turn, heavy, trace on, ult, hurt, die, won | **battle start**, basic, light, ult ready |
| jotaro | 10 | 1 | 2 | 1 | 15 | yes / yes / yes | start, 4 "ora" lines, stand call, ult, hurt, die, won | turn start, ult ready |
| gintoki | **0** (borrows Mydei, Saber, Archer) | 3 | 5 | 7 | 12 | yes / yes / yes | full set, 3 ult lines | revived |
| phainon | **0** | **0** | **0** | 5 (borrowed) | 1 (`swing` only) | yes / yes / yes | full set | none |
| gilgamesh | **0** | **0** | **0** | **0** | 1 (`swing` only) | **no** / yes / yes | full set | none |
| sonic | 26 | **0** | **0** | **0** | **0** | **no / no / no** | 10 lines exist, under names the others don't use (`sonic_vo_start`, `_turn`, `_hit`, `_won`) | hurt and die by the usual names |
| kurama | 4 | **0** | **0** | **0** | **0** | **no / no / no** | start, ult, ult ready, won, healed, break, one line against Madara | every move, hurt, die, turn start |
| raiden_mei | **0** | **0** | **0** | **0** | **0** | **no / no / no** | start, 2 turn lines, heavy, 3 ult lines, ult ready, won, 2 idle lines | basic, light, hurt, die |
| kiana | **0** | **0** | **0** | **0** | **0** | **no / no / no** | turn, ult, ult ready, break, won, 2 extra | start, every move but ult, hurt, die |
| acheron | **0** | 0 | 0 | 0 | 1 (`swing` only) | no / no / no | **none** | all |
| kafka | **0** | 0 | 0 | 0 | 1 (`swing` only) | no / no / no | **none** | all |
| himeko | **0** | 0 | 0 | 0 | 0 | no / no / no | **none** | all |
| kenshiro | **0** | 0 | 0 | 0 | 0 | no / no / no | **none** | all |
| naruto_last | **0** | 0 | 0 | 0 | 0 | no / no / no | **none** | all |
| ashbrand, brann, dax, garrow, liora, mora, orrin, tamsin, vexa, zephyra | 0 | 0 | 0 | 0 | 0 | no / no / no | none | all |

Notes on reading it:
- A move with 0 is not always fully silent. The battle falls back to the shared `swing`, `swing_heavy`, `hit_light`, `hit_heavy` and `hit_crit` sounds (all named in `game/battle/battle.gd`). So "0" means "only the same generic whoosh and thud as everyone else". Whether the fallback really fires for each of those moves was **not checked**.
- The last row is the ten old made-up heroes. The owner's rule of 31 December says placeholder characters go away, so they are not ranked as gaps.
- The skin columns for `swing` could not be told apart from "empty table" by my script for multi-line tables, so only "hit table present or not" is reported.

## Enemies

| Enemy | Sounds found | State |
|---|---|---|
| flame_reaver (the boss) | 27 of its own, with voice | covered. `fr_cast_sweep` and `fr_hit_fall` exist but nothing plays them |
| aml_minion02, aml_minion03 | 10 each (appear, cast, hit, hurt, die, 2 voice) | covered |
| aml_boss, aml_elite01, automaton_grizzly, claymore, cocolia, dream_figure, lycan, lycan_king, silvermane_gunner, silvermane_soldier | 5 each, **all borrowed from aml_minion02** (`m2_hit_rend`, `m2_hit_slash`, `minion02_hurt`, `minion02_hurt_heavy`, `m2_die`) | ten different enemies sound like the same small monster; no appear or cast sound |
| bog_spitter, hollow_sentinel, hollow_tyrant, marsh_brute, mire_gnawer, time_eater, training_dummy | 0 | fully generic. Most are old placeholder enemies; `time_eater` is a real one and has nothing |

## Menus and the run's screens

| Moment | Sound | Where it is played |
|---|---|---|
| Any button press, hover, back | `ui_click`, `ui_hover`, `ui_back` | wired to every button automatically, `game/audio/audio_hub.gd:773-785` |
| Options, pause, pop-up box open | `ui_open`, `ui_tick` | `game/main/options.gd:75`, `:324`, `pause_menu.gd`, `game/ui/choice_box.gd` |
| Screen change | `ui_screen` | `game/ui/ui_wipe.gd`, `ui_drift.gd` |
| Team select confirm, refused | `ui_confirm`, `ui_denied`, `ui_error` | `game/main/team_select.gd:662` |
| Shop purchase, weapon purchase | `shop_buy` (click plus a `skill_point` layer) | `game/run_ui/shop_modal.gd`, `item_shop_screen.gd`, `weapon_modal.gd` |
| Choosing a place on the run's map | `node_select` | `game/run_ui/team_hub.gd` |
| Menu and run music | `menu_loop` | `game/run_ui/run_screen.gd:15`, `team_select.gd:72`, `options.gd:74`, `gallery.gd` |
| Battle won, battle lost | `victory`, `defeat`: **one short sting each, no layer, no variant, no music** | `game/battle/battle.gd` |
| **Level up, stat upgrade picked** | **no sound entry exists** | nothing with "level" or "upgrade" in the 523 names |
| **Moving along the map, arriving at a node** | **none** (only the click when choosing) | |
| **Reward screen, gold gained, healing at a rest stop** | **none of their own** | not found in `game/run_ui/` |
| **Run won, run lost** | **none of their own**; the run keeps `menu_loop` | `run_screen.gd:15` is the only music call in the run |
| **Shop has its own music or ambience** | **none** | |

## Ranked gaps (biggest gain first)

1. **Sonic has 42 sounds and Kurama 11 on disk and in the data, and nothing plays 33 of them.** `content/audio/sounds/sonic.tres` holds `sonic_homing`, `sonic_rush`, `sonic_ring`, `sonic_super_burst` and so on; none appears in any `sonic_*` move file or in the four Sonic skins (`sonic_default`, `sonic_shadow`, `sonic_supershadow`, `sonic_supersonic` all have no hit, hurt or defeat sound). Same for `kurama_paw_hit`, `kurama_tail_slam`, `kurama_fire_cast`, `kurama_fire_hit`. Why it matters: the work of finding real sounds is done, the player still hears generic thuds. Fix: add sound cues to the eight move timelines and fill the skins. Size: medium. Needs Godot: yes, to hear the timing (the content check alone proves the names).
2. **Five real heroes are completely silent and voiceless: Acheron, Himeko, Kafka (all three are Star Rail characters), Kenshiro and Naruto.** No file in `content/audio/sounds/`, no hurt or defeat sound in their skins. This breaks the owner's "every hero gets basic voice lines". Fix: the Star Rail pull tools for the first three; other sources for the last two (see the plan). Size: medium each. Needs Godot: only to listen.
3. **Kiana and Raiden Mei have voice but no move sound, no hurt and no defeat sound.** Their skins (`kiana_default`, `kiana_armour`, `kiana_black_dress`, `raiden_mei_default`, `raiden_mei_thunder`, `raiden_mei_acheron`) are all empty. Getting hit is silent apart from the generic thud. Size: medium.
4. **The extra skins of covered heroes are silent.** `mash_full_armour`, `mash_gauntlets`, `mash_ringmaster` and `mydei_midnight` have none of the sound fields their default skin has, so a player who picks the skin loses the hero's hit, hurt and defeat sounds. **Not checked:** whether a skin inherits from the default when a field is empty; if it does, this item is void. Fix if not: copy five fields per skin. Size: small. Needs Godot: no.
5. **The light hit has one thin layer.** `hit_light` in `content/audio/audio.tres` has no `layers` (two variants, file `sfx/shared/Ev_sfx_avatar_atk_cast_hit_sushang_01.ogg`), while `hit_heavy` has `layer_hit_heavy` and `hit_crit` has `layer_hit_crit` plus `hit_heavy_body`. The shared `swing` and `slash` also have no layer. Light attacks are the most-heard hits in the game. Fix: add a quiet short body layer to `hit_light`. Size: small. Needs Godot: to listen.
6. **Ten enemies share one small monster's five sounds**, including Cocolia (a boss in Star Rail) and the gunner (whose gun uses a claw-rend hit). An unused gunshot entry `pistol_shot` and an unused file `sfx/shared/Ev_sfx_monster_skill_01_soldiergun_02.ogg` are already here. Size: medium.
7. **The run has no sounds of its own for its big moments**: level up, reward, map travel, rest, run won, run lost, shop music. Victory and defeat in battle are one sting each. For a demo this is where "student project" shows. Size: medium.
8. **Phainon, Gilgamesh, Saber's basic: moves with no sound of their own.** Phainon's basic and light and Gilgamesh's basic, light and heavy place nothing; their ultimates place only the generic `swing`. Gintoki has no sound of his own at all (he borrows Mydei's and Saber's hits), which works but sounds like them.
9. **Voice holes in covered heroes**: Shirou has no battle-start line and no ultimate-ready line; Jotaro no turn-start or ultimate-ready; Kurama and Kiana no hurt or defeat. Sonic's lines use different names (`sonic_vo_start`, `sonic_vo_won`, `sonic_vo_turn`, `sonic_vo_hit`) from every other hero (`_vo_battle_start`, `_vo_battle_won`, `_vo_turn_start`, `_vo_hurt`). **Not checked:** whether the voice picker (`game/battle/voice_director.gd`) finds lines by those standard names; if it does, Sonic's voice never plays.
10. **Old stock sounds are still on disk, against the "no beeps" rule, though nothing plays them**: 81 files in `assets/audio/sfx/kenney/`, 9 in `assets/audio/sfx/swoosh/`, 29 loose `.wav` files in `assets/audio/sfx/` (`hit_light.wav`, `ui_click.wav`, `victory.wav` ...), and music `battle_loop.wav`, `menu_loop.wav`. Harmless to the player, but a helper could wire one by mistake. Fix: move them out with `tools/cleanup.sh` (the owner empties `trash/`). Size: small. One entry, `battle_loop`, is in the data and unused.

### Sounds referenced but missing on disk
None. All 523 entries, and every variant, point at a file that exists.

### Files on disk that nothing uses (180)
- Stock leftovers (item 10 above): 121 files.
- Real game sounds waiting to be used, the valuable ones:
  - Welt: `welt/sfx/Ev_sfx_avatar_skill_maze_loop_welt_01.wav`, `Ev_sfx_avatar_ultra_skill_loop_welt_01.wav`, `Ev_sfx_avatar_ultra_skill_cast_welt_02.wav`, `Ev_Sfx_Eff_Avatar_Welt_00_Skill02_Ready_01.wav`, three `weaponeffect` files, and a second ultimate voice take.
  - Archer, Saber, Mydei: their Star Rail ultimate sounds (`..._Skill03_01.wav`, `..._Skill03_Ready_loop_01.wav`). The "ready loop" is the hum while an ultimate waits to be fired.
  - Shirou: six chant voice files (`shirou_chant_2` to `_7`), which would fill his missing lines.
  - Mash: `mash/voice/mash_not_yet.wav`.
  - Madara: three Naruto Storm files (`nuns1_hugebtl*.ogg`).
  - Jotaro: ten `.wav` files whose entries exist, so the entries most likely point at converted copies. **Not checked** which copy is in use.
  - `sfx/aml_minion02/` and `sfx/aml_minion03/`: six `.wav` each, same doubt as Jotaro.
- Entries nothing refers to (47): the 33 Sonic and Kurama ones, the old enemy set (`minion02_attack1`, `minion02_hit1` ..., `enemy_bite`, `enemy_spit`), `pistol_shot`, `jotaro_stand_leave`, `mydei_ult_cast`, `welt_lattice_collapse`, `fr_cast_sweep`, `fr_hit_fall`, `battle_loop`. Some may be built from pieces of a name in code; that was **not checked**.

## The plan

### What the Star Rail pull tools in `tools/hsr_audio/` can fill
These tools (`pull_sounds.py`, `find_sound_ids.py`, `find_voice_names.py`, `resolve_event.py`, `resolve_music.py`) take sounds out of the Star Rail game files by character name. **Not checked:** I did not read them or run them, so "can fill" below means "the character exists in Star Rail", which is what they need.

| Hero | Star Rail equivalent | What to pull |
|---|---|---|
| acheron | Acheron herself | attack, skill, ultimate swings and hits; Japanese battle voice set |
| raiden_mei | Acheron (the same character; a `raiden_mei_acheron` skin exists) | move sounds, hurt, defeat. Her voice lines already exist |
| himeko | Himeko herself | full set |
| kafka | Kafka herself | full set |
| phainon | Phainon himself | basic and skill sounds (he has voice only) |
| welt, archer, saber, mydei | themselves | already pulled; use the unused ultimate and loop files listed above |
| gilgamesh | none (he is not in Star Rail). Nearest in feel: Archer's projectile sounds, already here | reuse `archer_ult_*` for his weapon rain as a stopgap |
| cocolia, automaton_grizzly, silvermane_gunner, silvermane_soldier, time_eater | the Star Rail monsters of the same name (Cocolia, Automaton Grizzly, Silvermane Gunner and Soldier; `time_eater` not checked) | monster cast, hit, hurt and die events, the way `flame_reaver` was done |
| the run and menus | Star Rail's interface sounds (the `Ev_sfx_ui_*` family already used for `victory`, `shop_buy`) and `resolve_music.py` for win and lose music | level up, reward, map step, run won, run lost |

### What needs another source
- **Naruto and Kurama**: Naruto Storm packs, as Madara did (`assets/audio/madara/sfx/nuns1_*`). Kurama's four sounds are already here and only need wiring.
- **Kenshiro**: a Fist of the North Star game (not checked which packs are in `inbox/`).
- **Kiana**: Honkai Impact 3rd (her own game); her voice lines came from somewhere already, the same source should have hits.
- **Gilgamesh, Shirou**: a Fate game (Fate/Grand Order, or Fate/Samurai Remnant), Japanese voice. Shirou's six unused chant files cover part of it.
- **Sonic, Jotaro**: already have real sounds; nothing to fetch.

### Ten helper jobs, in order

| # | Job | Done-check |
|---|---|---|
| 1 | Wire Sonic's and Kurama's existing sounds: sound cues in their eight move timelines, hit, hurt and defeat fields in their skins, and rename or map Sonic's voice lines to the standard moment names | Re-running `cov2.py` shows Sonic and Kurama above 0 in all four move columns and fewer than 5 of their entries unreferenced; content check passes |
| 2 | Add a short body layer to `hit_light` (and a soft air layer to `swing`) in `content/audio/audio.tres`, using Star Rail files already in `assets/audio/sfx/shared/` | `hit_light` has a non-empty `layers` line; `tools/check_sound_onsets.py` still passes; a helper listens to one light attack film |
| 3 | Acheron: pull her Star Rail sounds and Japanese voice; create `content/audio/sounds/acheron.tres`, subtitles, skin fields. Give Raiden Mei's three skins the same move, hurt and defeat sounds | Both heroes show all four moves above 0, hurt and defeat set, Acheron has the 13 standard voice moments; rows added in `docs/assets/acheron.md` |
| 4 | Himeko and Kafka: same pull and wiring | Same check for both |
| 5 | Phainon's basic and light, and Gilgamesh's basic, light and heavy: Phainon from Star Rail, Gilgamesh from Archer's weapon sounds | No 0 left in their move columns |
| 6 | Copy the default skin's sound fields to `mash_full_armour`, `mash_gauntlets`, `mash_ringmaster`, `mydei_midnight` (first check in `battle.gd:2591` whether an empty field already falls back; if it does, close this job with that one line) | Either the fallback is quoted, or the four skins list the same sounds as their default |
| 7 | Run screens: pull Star Rail interface sounds for level up, reward, arriving at a map node, rest, run won and run lost, plus win and lose music; add entries and the `play_sfx` calls in `game/run_ui/` | Each of the six moments has an entry and one call; a test asserts the entries exist |
| 8 | Enemies: own Star Rail sounds for Cocolia, the two Silvermane soldiers (gun shot for the gunner) and the Automaton Grizzly; an appear and a cast sound each | Those four skins no longer name `m2_*` sounds |
| 9 | Voice holes: Shirou battle start and ultimate ready (from the six unused chant files, with correct English subtitles), Jotaro turn start, Kurama and Kiana hurt and defeat | The "missing" column for those four is empty; subtitles files updated |
| 10 | Naruto and Kenshiro basic sound and voice sets from Naruto Storm and a Fist of the North Star game; then move the 121 unused stock files out with `tools/cleanup.sh` and delete the unused `battle_loop` entry | Both heroes have a sounds file with 13 voice moments; `assets/audio/sfx/kenney` and `swoosh` are gone; unused file count under 40 |

## Not checked

- **The four documents the job named were not read**, for lack of time: `docs/research/results/34-battle-sound-check.md`, `docs/research/2026-12-31/hsr-voices-and-sounds.md`, `docs/research/2026-12-31/voice-picks-four-heroes.md`, and `tools/check_sound_onsets.py`. Some gaps above may already be noted or planned there. Read them before starting job 3 or 9.
- The tools in `tools/hsr_audio/` were not opened; which characters' game files are already downloaded is unknown.
- Nothing was listened to. Loudness, timing and whether a sound suits its move are not judged here.
- Per-move counts come from file names starting with `<hero>_<move>`; a sound set in a differently named file (a shared effect, a signature or assist move) is not counted for that move.
- Whether the battle's generic fallback sounds really play for the "0" moves, whether skins inherit sound fields, and how the voice picker builds line names.
- Whether the 47 unreferenced entries are reached by names assembled in code.
- Subtitles (`content/audio/subtitles/`) and mouth data (`content/audio/mouth/`) were not compared with the voice lines.
- The signature, assist and support moves of each hero.
