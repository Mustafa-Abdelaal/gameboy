# Late sounds: the first full list (31 December 2026)

> **Read this first.** 32 sound files get loud later than 0.05 seconds; the worst are the boss's wheel-cast sound, one Welt basic swing take and the known heavy swing take `danheng_01`.
> Most late ones are *swings* (the whoosh of an attack, started when the move starts), not the hit itself: your ears decide whether those matter.
> Nothing is changed or blocked. Run it again with `python3 -I tools/check_sound_onsets.py`.

**How to read it.** *Late by* is how long after the wanted moment the sound gets loud. "Loud" means the first moment it reaches 25% of the loudest point in that same file.
A *take* is one of several recordings of the same sound; the game picks one at random. *Hit* means the sound is meant to be heard as the blow lands; *swing* means the whoosh before it.
A *layer* is a second sound played on top of the first. A *cue* is one line in a move's script, such as "play this sound now"; for a swing cued before the hit, that head start is already taken off.
Names like `alice_basic` are move names. A swing with no cue is counted from its own start, so it may still be heard before the blow lands.
The limit and the 25% are in `content/presentation/sound_check.tres`. Voice lines are not checked.

| Late by (seconds) | Sound file | Sound name (take) | Kind | Where it plays late |
|---|---|---|---|---|
| 0.51 | `Ev_sfx_monster_skill02_w4_fireprowler_00_01.wav` | `fr_cast_wheel` (1 of 2) | swing | flame_reaver_light |
| 0.44 | `Ev_sfx_monster_skill02_w4_fireprowler_00_02.wav` | `fr_cast_wheel` (2 of 2) | swing | flame_reaver_light |
| 0.39 | `Ev_sfx_avatar_atk_cast_welt_02.wav` | `welt_basic_swing` (2 of 2) | swing | welt_basic |
| 0.36 | `Ev_sfx_avatar_skill_cast_danheng_01.ogg` | `swing_heavy` (3 of 3) | swing | start of slash heavy moves without an own swing, gintoki_heavy, phainon_heavy, gintoki_heavy (0.07 s before the hit), jotaro_heavy (0.13 s before the hit) and 9 more |
| 0.27 | `Ev_sfx_monster_skill_01_soldiergun_02.ogg` | `pistol_shot` (1 of 1) | hit | every gun-style hit without an own sound |
| 0.23 | `Ev_sfx_avatar_atk_cast_sushang_01.ogg` | `swing` (1 of 3) | swing | start of slash basic and light moves without an own swing, alice_basic, alice_light, gintoki_basic, archer_light (0.10 s before the hit) and 4 more |
| 0.22 | `Ev_sfx_avatar_atk_cast_serval_01.ogg` | `enemy_spit` (1 of 1) | hit | every spit-style hit without an own sound |
| 0.20 | `Ev_sfx_avatar_skill_maze_welt_01.wav` | `welt_skill_maze` (1 of 1) | swing | welt_heavy |
| 0.19 | `Ev_sfx_monster_skill_01_aml_minion02_01.wav` | `m2_cast_slash` (1 of 1) | swing | aml_minion02_basic, aml_minion02_light |
| 0.17 | `Ev_sfx_monster_skill_02_aml_minion02_01.wav` | `m2_cast_rend` (1 of 1) | swing | aml_minion02_heavy, aml_minion02_special, aml_minion02_ultimate |
| 0.17 | `Ev_sfx_monster_skill_02_aml_minion03_04.wav` | `m3_cast_warp` (1 of 1) | swing | aml_minion03_heavy, aml_minion03_special, aml_minion03_ultimate |
| 0.16 | `Ev_sfx_avatar_ultra_skill_cast_welt_01.wav` | `welt_ult_cast` (1 of 1) | swing | alice_ultimate, welt_ultimate |
| 0.16 | `Ev_sfx_avatar_atk_cast_welt_01.wav` | `welt_basic_swing` (1 of 2) | swing | welt_basic |
| 0.15 | `Ev_sfx_avatar_atk_cast_danheng_01.ogg` | `swing` (3 of 3) | swing | start of slash basic and light moves without an own swing, alice_basic, alice_light, gintoki_basic, archer_light (0.10 s before the hit) and 3 more |
| 0.15 | `Ev_sfx_monster_skill_01_aml_minion03_01.wav` | `m3_cast_pulse` (1 of 1) | swing | aml_minion03_basic, aml_minion03_light |
| 0.12 | `Ev_sfx_avatar_atk_cast_sushang_02.ogg` | `swing` (2 of 3) | swing | start of slash basic and light moves without an own swing, alice_basic, alice_light, gintoki_basic |
| 0.11 | `nuns1_hugebtl.ogg` | `madara_layer_deep_1` (1 of 1) | hit | madara_heavy |
| 0.11 | `Ev_sfx_avatar_atk_maze_welt_01.wav` | `welt_maze_swing` (1 of 3) | swing | welt_heavy |
| 0.10 | `Ev_sfx_avatar_atk_maze_welt_02.wav` | `welt_maze_swing` (2 of 3) | swing | welt_heavy |
| 0.10 | `Ev_sfx_avatar_saber_Skill01_02.ogg` | `slash` (2 of 3) | hit | every slash-style hit without an own sound |
| 0.10 | `Ev_sfx_avatar_skill_cast_welt_01.wav` | `welt_skill_swing` (1 of 2) | swing | welt_light |
| 0.09 | `Ev_sfx_avatar_saber_Skill01_01.ogg` | `saber_layer_light_slash` (1 of 1) | hit | gintoki_light |
| 0.08 | `Ev_sfx_avatar_atk_maze_welt_03.wav` | `welt_maze_swing` (3 of 3) | swing | welt_heavy |
| 0.08 | `light_rumble.ogg` | `madara_light_rumble` (1 of 1) | hit | madara_heavy |
| 0.08 | `Ev_sfx_monster_skill05_pre_w4_fireprowler_00_01.wav` | `fr_cast_fall` (1 of 2) | swing | flame_reaver_heavy, flame_reaver_drop |
| 0.06 | `Ev_sfx_monster_skill04_w4_fireprowler_00_01.wav` | `fr_cast_hour` (1 of 2) | swing | flame_reaver_ultimate |
| 0.06 | `Ev_sfx_monster_skill01_w4_fireprowler_00_02.wav` | `fr_cast_reap` (2 of 2) | swing | flame_reaver_basic |
| 0.06 | `Ev_sfx_boss_hit_w2_xuanlu_01_common_03.ogg` | `layer_enemy_stomp` (1 of 1) | hit | every slam-style hit without an own sound, every stomp-style hit without an own sound, madara_heavy |
| 0.06 | `Ev_sfx_monster_skill05_attack_w4_fireprowler_01_03.wav` | `fr_hit_slam` (1 of 2) | hit | flame_reaver_heavy, flame_reaver_drop |
| 0.06 | `Ev_sfx_avatar_skill_cast_welt_02.wav` | `welt_skill_swing` (2 of 2) | swing | welt_light |
| 0.06 | `Ev_sfx_monster_skill04_w4_fireprowler_00_02.wav` | `fr_cast_hour` (2 of 2) | swing | flame_reaver_ultimate |
| 0.05 | `Ev_sfx_avatar_atk_cast_danheng_02.ogg` | `slash` (3 of 3) | hit | every slash-style hit without an own sound |

## Fixed on 31 December

All 9 late hit sounds are now on time. The check lists 23 late files, all swings. A *trimmed copy* is a new `.wav` file next to the original with the quiet start cut off (`_trim` in its name; a 0.002 s fade-in stops a click). The originals are unchanged.

| Sound file | What was done | Late by before (s) | after (s) |
|---|---|---|---|
| `Ev_sfx_monster_skill_01_soldiergun_02.ogg` (every gun hit) | trimmed copy, 0.26 s cut | 0.27 | 0.005 |
| `Ev_sfx_avatar_atk_cast_serval_01.ogg` (every spit hit) | trimmed copy, 0.21 s cut | 0.22 | 0.005 |
| `nuns1_hugebtl.ogg` (Madara heavy, low boom) | trimmed copy, 0.11 s cut | 0.11 | 0.005 |
| `Ev_sfx_avatar_saber_Skill01_02.ogg` (slash hit, take 2) | trimmed copy, 0.09 s cut | 0.10 | 0.005 |
| `Ev_sfx_avatar_saber_Skill01_01.ogg` (Saber's extra slash layer, also Gintoki light) | data only: its wait of 0.05 s (`delay`) removed in `content/audio/sounds/saber.tres` | 0.09 | 0.041 |
| `light_rumble.ogg` (Madara heavy) | trimmed copy, 0.08 s cut | 0.08 | 0.006 |
| `Ev_sfx_boss_hit_w2_xuanlu_01_common_03.ogg` (stomp and slam hits) | trimmed copy, 0.05 s cut | 0.06 | 0.005 |
| `..._fireprowler_01_03.wav` (Flame Reaver slam, take 1) | trimmed copy, 0.05 s cut | 0.06 | 0.005 |
| `Ev_sfx_avatar_atk_cast_danheng_02.ogg` (slash hit, take 3) | trimmed copy, 0.05 s cut | 0.05 | 0.005 |

Worth a listen:
- Saber's light hit: the extra slash now lands together with the main hit instead of 0.05 s after it.
- The gun and spit sounds did not start with true silence but with a quiet build-up (about a fifth of a second). That build-up is gone, so they start sharper.
- If `tools/hsr_audio/real_sounds.py` or Madara's `make_sounds.py` is ever run again, check that the game data still points at the `_trim` copies.

### The five worst swings (nothing changed; for your ears)

| Swing sound | Late by (s) | Would trimming be right? |
|---|---|---|
| `fr_cast_wheel`, take 1 (Flame Reaver light) | 0.51 | No. 0.4 s of it is a wait set on purpose in the data (`delay`). If it sounds late, shorten that wait. |
| `fr_cast_wheel`, take 2 | 0.44 | No, same reason. |
| `welt_basic_swing`, take 2 | 0.39 | Probably not. It builds slowly and peaks at 0.85 s, so it seems meant to swell. Take 1 is much quicker (0.16), so if the two feel different, replacing take 2 is an option. |
| `swing_heavy`, take `danheng_01` | 0.36 | Maybe. It peaks at 1.3 s. Where a move plays it just before the blow (Gintoki and Jotaro heavy), the whoosh arrives after the hit; at the start of a long wind-up the swell may be wanted. |
| `swing`, take `sushang_01` | 0.23 | Probably yes, by about 0.15 s. It is a short whoosh, and Archer's light attack starts it only 0.10 s before the hit. |

## Part of the full check

`tools/verify.sh` (the script that runs every check) now has a `sounds` step: `python3 -I tools/check_sound_onsets.py --strict-hits`.
It fails only when a *hit* sound is late. Late swings are listed in the step's log but never fail it.
If there is no decoder (the program that opens `.ogg` sound files), it prints a line starting with `SKIPPED:` and passes.
`--strict` still fails on any late sound, swings included.
