# Real sounds in place of the fake ones

Made by `tools/hsr_audio/real_sounds.py` (edit the list there, not this file).
A "fake" sound is one built by a script (`tools/make_*_sounds.py`, `pipeline/jotaro/make_sounds.py`) or a
free stock beep from `sfx/kenney/`. The entries are the sound list in `content/audio/audio.tres`.
Wiring them in is a separate job (queue item S2); nothing in the game plays them yet.

The Star Rail picks were made mostly from the game's own event names and lengths, the Naruto, JoJo and
glass/bell picks from an AI (Gemini) listening. Nobody has judged them by ear in the game.

Missing: `pistol_reload`. The Star Rail event that fits (the soldier gun's stagger recovery) has no sound in
the installed game, and no other real reload sound was collected.

| Group | Entries | Replaced | Missing |
|---|---|---|---|
| Menus and battle screen | 19 | 19 | 0 |
| Alice | 3 | 3 | 0 |
| Archer | 10 | 10 | 0 |
| Jotaro | 10 | 10 | 0 |
| Madara | 21 | 21 | 0 |
| Mydei | 16 | 16 | 0 |
| Saber | 13 | 13 | 0 |
| Welt | 4 | 4 | 0 |
| Enemies | 21 | 21 | 0 |
| Shared combat | 40 | 39 | 1 |
| All | 150 | 149 | 1 |

## Menus and battle screen

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `ui_click` | any button in menus and battle | `sfx/ui/Ev_sfx_ui_global_common_click_01.ogg` | Star Rail `Ev_sfx_ui_global_common_click_01` |
| `ui_hover` | pointer or cursor moves onto a button | `sfx/ui/Ev_sfx_ui_common_gamepad_focus_transfer_01.ogg` | Star Rail `Ev_sfx_ui_common_gamepad_focus_transfer_01` |
| `ui_back` | back and close buttons | `sfx/ui/Ev_sfx_ui_click_common_cancel_01.ogg` | Star Rail `Ev_sfx_ui_click_common_cancel_01` |
| `ui_confirm` | confirm buttons | `sfx/ui/Ev_sfx_ui_click_common_confirm_01.ogg` | Star Rail `Ev_sfx_ui_click_common_confirm_01` |
| `ui_error` | something that cannot be done | `sfx/ui/Ev_sfx_ui_maze_warning_01.ogg` | Star Rail `Ev_sfx_ui_maze_warning_01` |
| `ui_denied` | battle: skill that cannot be used now | `sfx/ui/Ev_sfx_ui_click_common_unselect_01.ogg` | Star Rail `Ev_sfx_ui_click_common_unselect_01` |
| `ui_select` | battle: picking a target or skill | `sfx/ui/Ev_sfx_ui_click_common_select_01.ogg` | Star Rail `Ev_sfx_ui_click_common_select_01` |
| `ui_tick` | battle and options: sliders, cursor steps | `sfx/ui/Ev_sfx_ui_click_common_slider_plus_01.ogg` | Star Rail `Ev_sfx_ui_click_common_slider_plus_01` |
| `ui_open` | a window opens (options, pause, chooser) | `sfx/ui/Ev_sfx_ui_common_popup_open_01.ogg` | Star Rail `Ev_sfx_ui_common_popup_open_01` |
| `ui_screen` | the wipe between screens | `sfx/ui/Ev_sfx_ui_common_gamepad_scene_open_01.ogg` | Star Rail `Ev_sfx_ui_common_gamepad_scene_open_01` |
| `node_select` | run map: picking a place | `sfx/ui/Ev_sfx_ui_common_gamepad_item_select_01.ogg` | Star Rail `Ev_sfx_ui_common_gamepad_item_select_01` |
| `shop_buy` | shop: buying | `sfx/ui/Ev_sfx_common_unlock_01.ogg` | Star Rail `Ev_sfx_common_unlock_01` |
| `swap` | battle: swapping hero | `sfx/ui/Ev_sfx_ui_common_gamepad_roulette_select_01.ogg` | Star Rail `Ev_sfx_ui_common_gamepad_roulette_select_01` |
| `turn_start` | battle: a turn starts | `sfx/ui/Ev_sfx_combat_common_mode_check_start_01.ogg` | Star Rail `Ev_sfx_combat_common_mode_check_start_01` |
| `wave_start` | battle: a wave starts | `sfx/ui/Ev_sfx_ui_combat_start_01.ogg` | Star Rail `Ev_sfx_ui_combat_start_01` |
| `skill_point` | battle: skill point gained | `sfx/ui/Ev_sfx_ui_common_word_click_01.ogg` | Star Rail `Ev_sfx_ui_common_word_click_01` |
| `victory` | battle won | `sfx/ui/Ev_sfx_ui_combat_win_01.ogg` | Star Rail `Ev_sfx_ui_combat_win_01` |
| `defeat` | battle lost | `sfx/ui/Ev_sfx_ui_combat_lose_01.ogg` | Star Rail `Ev_sfx_ui_combat_lose_01` |
| `ult_ready` | battle: an ultimate becomes ready | `sfx/ui/Ev_sfx_ui_click_battlePass_lightCone_select_01.ogg` | Star Rail `Ev_sfx_ui_click_battlePass_lightCone_select_01` |

## Alice

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `alice_boop` | Alice's skill: soft ping | `alice/sfx/Ev_sfx_ui_feedback_phoneMessage_receiveMessage_01.ogg` | Star Rail `Ev_sfx_ui_feedback_phoneMessage_receiveMessage_01` |
| `alice_lockon` | Alice marks a target | `sfx/ui/Ev_sfx_ui_click_battlePass_lightCone_select_01.ogg` | Star Rail `Ev_sfx_ui_click_battlePass_lightCone_select_01` |
| `alice_stamp` | Alice's stamp lands | `alice/sfx/Ev_sfx_avatar_skill_cast_hit_clara_03.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_clara_03` |

## Archer

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `archer_light_hit` | Archer light attack lands | `archer/sfx/Ev_sfx_avatar_archer_Skill01_Hit_01.ogg` | Star Rail `Ev_sfx_avatar_archer_Skill01_Hit_01` |
| `archer_heavy_hit` | Archer heavy attack lands | `archer/sfx/Ev_sfx_avatar_archer_Skill01_Hit_04.ogg` | Star Rail `Ev_sfx_avatar_archer_Skill01_Hit_04` |
| `archer_layer_heavy_metal` | metal ring on the heavy hit | `archer/sfx/Ev_sfx_avatar_saber_Skill02_Hit_01.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill02_Hit_01` |
| `archer_ult_draw` | Archer ultimate: the bow is drawn | `archer/sfx/Ev_sfx_avatar_archer_Skill01_01.ogg` | Star Rail `Ev_sfx_avatar_archer_Skill01_01` |
| `archer_ult_pierce` | ultimate: the arrow pierces | `archer/sfx/Ev_sfx_avatar_archer_Skill02_01.ogg` | Star Rail `Ev_sfx_avatar_archer_Skill02_01` |
| `archer_layer_pierce` | crack on the pierce | `archer/sfx/Ev_sfx_avatar_archer_Skill01_Hit_05.ogg` | Star Rail `Ev_sfx_avatar_archer_Skill01_Hit_05` |
| `archer_ult_hit` | ultimate: final hit | `archer/sfx/Ev_sfx_avatar_archer_Skill01_Hit_06.ogg` | Star Rail `Ev_sfx_avatar_archer_Skill01_Hit_06` |
| `archer_ult_converge` | ultimate: blades close in | `archer/sfx/Ev_sfx_avatar_archer_Skill02_02.ogg` | Star Rail `Ev_sfx_avatar_archer_Skill02_02` |
| `archer_layer_ult_deep` | ultimate: long deep roll under the final blow | `saber/sfx/Ev_sfx_avatar_ultra_skill_hit_seele_02.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_seele_02` |
| `archer_layer_ult_thump_1` | ultimate: low thump under each blade of wave 1 | `welt/sfx/Ev_sfx_avatar_ultra_skill_hit_welt_04.wav` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_welt_04` |
| `archer_layer_ult_thump_2` | ultimate: deeper thump under wave 2 | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_luka_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_luka_01` |
| `archer_layer_ult_thump_3` | ultimate: deepest thump under wave 3 | `mydei/sfx/Ev_sfx_boss_hit_w2_xuanlu_01_common_01.ogg` | Star Rail `Ev_sfx_boss_hit_w2_xuanlu_01_common_01` |
| `archer_layer_ult_strike_3` | ultimate: dry strike on wave 3 | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_sushang_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_sushang_01` |
| `archer_layer_ult_close` | ultimate: the same dry strike, louder, on the final blow | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_sushang_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_sushang_01` |
| `archer_layer_ult_floor` | ultimate: the ground hit under the final blow | `welt/sfx/Ev_sfx_avatar_ultra_skill_hit_welt_09.wav` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_welt_09` |
| `archer_ult_mark` | ultimate: target marked | `sfx/ui/Ev_sfx_ui_click_battlePass_lightCone_select_01.ogg` | Star Rail `Ev_sfx_ui_click_battlePass_lightCone_select_01` |
| `archer_layer_mark_glass` | glassy tick on the mark | `archer/sfx/Ev_sfx_avatar_skill_cast_hit_yanqing_01.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_yanqing_01` |

## Jotaro

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `jotaro_stand_appear` | Star Platinum appears | `jotaro/sfx/hftf_wmbM_263.ogg` | JoJo Heritage for the Future `wmbM_263` |
| `jotaro_stand_leave` | Star Platinum leaves | `jotaro/sfx/hftf_wmbM_274.ogg` | JoJo Heritage for the Future `wmbM_274` |
| `jotaro_punch_1` | punch, light | `jotaro/sfx/hftf_wmbM_280.ogg` | JoJo Heritage for the Future `wmbM_280` |
| `jotaro_punch_2` | punch, medium | `jotaro/sfx/hftf_wmbM_160.ogg` | JoJo Heritage for the Future `wmbM_160` |
| `jotaro_punch_3` | punch, heavy | `jotaro/sfx/hftf_wmbM_231.ogg` | JoJo Heritage for the Future `wmbM_231` |
| `jotaro_arm_move` | arm swings | `jotaro/sfx/hftf_wmbM_290.ogg` | JoJo Heritage for the Future `wmbM_290` |
| `jotaro_time_stop_build` | time stop begins | `jotaro/sfx/hftf_Uu_Z_001.ogg` | JoJo Heritage for the Future `Uu_Z_001` |
| `jotaro_time_stop_hit` | punch inside stopped time | `jotaro/sfx/hftf_YG7z_014.ogg` | JoJo Heritage for the Future `YG7z_014` |
| `jotaro_stopped_world_tone` | low drone while time is stopped | `jotaro/sfx/hftf_YG7z_009.ogg` | JoJo Heritage for the Future `YG7z_009` |
| `jotaro_time_resume` | time starts again | `jotaro/sfx/hftf_Uu_Z_002.ogg` | JoJo Heritage for the Future `Uu_Z_002` |

## Madara

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `madara_ult_dark` | ultimate: the light goes, the rock's shadow | `madara/sfx/ult_dark.ogg` | Naruto Storm 1 `hugebtl` 21, battle 63, slowed down and mixed (`pipeline/madara/ultimate/make_sounds.py`) |
| `madara_ult_sink` | ultimate: a rock sinks out of the clouds (rock 1) | `madara/sfx/ult_sink.ogg` | Naruto Storm 1 `hugebtl` 5, battle 63, battle 12, slowed down and mixed (`pipeline/madara/ultimate/make_sounds.py`) |
| `madara_ult_close` | ultimate: rock 2 comes, stops dead just before the two touch | `madara/sfx/ult_close.ogg` | Naruto Storm 1 `battle` 63, 12, slowed down and mixed (`pipeline/madara/ultimate/make_sounds.py`) |
| `madara_ult_land` | ultimate: rock 1 grinds into the field; again when the two rocks touch | `madara/sfx/ult_land.ogg` | Naruto Storm 1 `hugebtl` 5, battle 125, 127, 63, slowed down and mixed (`pipeline/madara/ultimate/make_sounds.py`) |
| `madara_ult_touch` | ultimate: the last gap closes | `madara/sfx/ult_touch.ogg` | Naruto Storm 1 `hugebtl` 31, battle 127, slowed down and mixed (`pipeline/madara/ultimate/make_sounds.py`) |
| `madara_ult_crash` | ultimate: rock 2 breaks rock 1 (the loudest) | `madara/sfx/ult_crash.ogg` | Naruto Storm 1 `hugebtl` 17, 21, 3, 5, battle 125, 127, 63, slowed down and mixed (`pipeline/madara/ultimate/make_sounds.py`) |
| `madara_ult_crumbs` | ultimate: stones and dust fall | `madara/sfx/ult_crumbs.ogg` | Naruto Storm 1 `hugebtl` 5, battle 127, slowed down and mixed (`pipeline/madara/ultimate/make_sounds.py`) |
| `madara_susanoo_rise` | ultimate: Susanoo rises | `madara/sfx/nuns1_hugebtl_21.ogg` | Naruto Storm 1 `hugebtl (21)` |
| `madara_layer_rise_stone` | stone breaking under the rise | `madara/sfx/nuns1_battle_127.ogg` | Naruto Storm 1 `battle (127)` |
| `madara_blade_flare` | ultimate: the blade flares | `madara/sfx/nuns1_hugebtl_27.ogg` | Naruto Storm 1 `hugebtl (27)` |
| `madara_blade_1` | ultimate: first blade | `madara/sfx/nuns1_hugebtl_31.ogg` | Naruto Storm 1 `hugebtl (31)` |
| `madara_blade_2` | ultimate: second blade | `madara/sfx/nuns1_hugebtl_6.ogg` | Naruto Storm 1 `hugebtl (6)` |
| `madara_blade_3` | ultimate: third blade | `madara/sfx/nuns1_hugebtl_3.ogg` | Naruto Storm 1 `hugebtl (3)` |
| `madara_layer_boom_1` | boom under blade 1 | `madara/sfx/nuns1_battle_125.ogg` | Naruto Storm 1 `battle (125)` |
| `madara_layer_boom_2` | boom under blade 2 | `madara/sfx/nuns1_battle_87.ogg` | Naruto Storm 1 `battle (87)` |
| `madara_layer_boom_3` | boom under blade 3 | `madara/sfx/nuns1_hugebtl_17.ogg` | Naruto Storm 1 `hugebtl (17)` |
| `madara_layer_deep_1` | low boom under blade 1 | `madara/sfx/nuns1_hugebtl.ogg` | Naruto Storm 1 `hugebtl` |
| `madara_layer_deep_2` | low boom under blade 2 | `madara/sfx/nuns1_battle_12.ogg` | Naruto Storm 1 `battle (12)` |
| `madara_rocks_fall` | rocks fall back | `madara/sfx/nuns1_hugebtl_5.ogg`<br>`madara/sfx/nuns1_battle_63.ogg` | Naruto Storm 1 `hugebtl (5)`<br>Naruto Storm 1 `battle (63)` |
| `fr_cast_sweep` | Madara light attack: fiery sweep | `madara/sfx/nuns1_hugebtl_7.ogg` | Naruto Storm 1 `hugebtl (7)` |
| `fr_hit_fall` | Madara light attack: heavy fire hit | `madara/sfx/nuns1_hugebtl_32.ogg` | Naruto Storm 1 `hugebtl (32)` |

## Mydei

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `mydei_light_hit` | Mydei light attack lands | `mydei/sfx/Ev_sfx_avatar_mydeimos_Skill01_Hit_01.ogg` | Star Rail `Ev_sfx_avatar_mydeimos_Skill01_Hit_01` |
| `mydei_heavy_hit` | Mydei heavy attack lands | `mydei/sfx/Ev_sfx_avatar_mydeimos_Skill02_Hit_01.ogg` | Star Rail `Ev_sfx_avatar_mydeimos_Skill02_Hit_01` |
| `mydei_layer_heavy_stone` | stone under the heavy hit | `mydei/sfx/Ev_sfx_avatar_skill_cast_hit_clara_01.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_clara_01` |
| `mydei_ult_hit` | ultimate: blows land | `mydei/sfx/Ev_sfx_avatar_mydeimos_Skill01_Hit_02.ogg` | Star Rail `Ev_sfx_avatar_mydeimos_Skill01_Hit_02` |
| `mydei_ult_heat` | ultimate: heat builds | `mydei/sfx/Ev_sfx_avatar_mydeimos_Skill02_01.ogg` | Star Rail `Ev_sfx_avatar_mydeimos_Skill02_01` |
| `mydei_layer_heat_rise` | heat swelling | `mydei/sfx/Ev_sfx_avatar_mydeimos_Skill02_02.ogg` | Star Rail `Ev_sfx_avatar_mydeimos_Skill02_02` |
| `mydei_ult_plates` | ultimate: armour plates | `mydei/sfx/Ev_sfx_avatar_mydeimos_Skill01_01.ogg` | Star Rail `Ev_sfx_avatar_mydeimos_Skill01_01` |
| `mydei_layer_plate_b` | second plate | `mydei/sfx/Ev_sfx_avatar_mydeimos_Skill01_02.ogg` | Star Rail `Ev_sfx_avatar_mydeimos_Skill01_02` |
| `mydei_layer_plate_c` | third plate | `mydei/sfx/Ev_sfx_boss_hit_w2_xuanlu_01_common_02.ogg` | Star Rail `Ev_sfx_boss_hit_w2_xuanlu_01_common_02` |
| `mydei_ult_press` | ultimate: the press down | `mydei/sfx/Ev_sfx_avatar_skill_cast_clara_01.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_clara_01` |
| `mydei_ult_quake` | ultimate: ground quake | `mydei/sfx/Ev_sfx_boss_hit_w2_xuanlu_01_common_01.ogg` | Star Rail `Ev_sfx_boss_hit_w2_xuanlu_01_common_01` |
| `mydei_layer_quake_blast` | blast under the quake | `mydei/sfx/Ev_sfx_avatar_ultra_skill_hit_welt_08.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_welt_08` |
| `knuckle_crack` | Mydei basic: knuckles crack | `mydei/sfx/Ev_sfx_avatar_turn_begin_luka_01.ogg` | Star Rail `Ev_sfx_avatar_turn_begin_luka_01` |
| `layer_knuckle_b` | second crack | `mydei/sfx/Ev_sfx_avatar_turn_begin_luka_02.ogg` | Star Rail `Ev_sfx_avatar_turn_begin_luka_02` |
| `layer_knuckle_c` | third crack | `mydei/sfx/Ev_sfx_avatar_turn_begin_luka_03.ogg` | Star Rail `Ev_sfx_avatar_turn_begin_luka_03` |
| `layer_knuckle_d` | fourth crack | `mydei/sfx/Ev_sfx_avatar_turn_begin_luka_04.ogg` | Star Rail `Ev_sfx_avatar_turn_begin_luka_04` |

## Saber

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `saber_light_hit` | Saber light attack lands | `saber/sfx/Ev_sfx_avatar_saber_Skill01_Hit_01.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill01_Hit_01` |
| `saber_layer_light_slash` | slash on the light hit | `saber/sfx/Ev_sfx_avatar_saber_Skill01_01.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill01_01` |
| `saber_heavy_hit` | Saber heavy attack lands | `archer/sfx/Ev_sfx_avatar_saber_Skill02_Hit_01.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill02_Hit_01` |
| `saber_layer_heavy_metal` | metal on the heavy hit | `saber/sfx/Ev_sfx_avatar_saber_Skill02_Hit_02.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill02_Hit_02` |
| `saber_ult_hit` | ultimate: hit | `saber/sfx/Ev_sfx_avatar_saber_Skill02_Hit_03.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill02_Hit_03` |
| `saber_ult_gather` | ultimate: light gathers | `saber/sfx/Ev_sfx_avatar_saber_Skill02_01.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill02_01` |
| `saber_layer_gather_tone` | tone under the gather | `saber/sfx/Ev_sfx_avatar_saber_Skill02_02.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill02_02` |
| `saber_ult_crescents` | ultimate: crescent slashes | `saber/sfx/Ev_sfx_avatar_saber_Skill01_02.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill01_02` |
| `saber_layer_cres_b` | second crescent | `saber/sfx/Ev_sfx_avatar_saber_Skill01_Hit_05.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill01_Hit_05` |
| `saber_layer_cres_c` | third crescent | `saber/sfx/Ev_sfx_avatar_saber_Skill01_Hit_06.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill01_Hit_06` |
| `saber_ult_eye` | ultimate: eye flash | `sfx/ui/Ev_sfx_ui_click_battlePass_lightCone_select_01.ogg` | Star Rail `Ev_sfx_ui_click_battlePass_lightCone_select_01` |
| `saber_ult_scatter` | ultimate: the light scatters | `saber/sfx/Ev_sfx_avatar_saber_Skill01_Hit_07.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill01_Hit_07` |
| `saber_layer_scatter_blast` | blast under the scatter | `saber/sfx/Ev_sfx_avatar_ultra_skill_hit_seele_02.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_seele_02` |

## Welt

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `welt_lattice_gather` | Welt ultimate: the lattice gathers | `welt/sfx/Ev_sfx_avatar_skill_cast_welt_01.wav` | Star Rail, already in the game |
| `welt_lattice_rise` | lattice rises | `welt/sfx/Ev_sfx_avatar_atk_cast_welt_02.wav` | Star Rail, already in the game |
| `welt_lattice_collapse` | lattice collapses | `welt/sfx/Ev_sfx_avatar_skill_cast_welt_02.wav` | Star Rail, already in the game |
| `welt_lattice_break` | lattice breaks | `welt/sfx/Ev_sfx_avatar_ultra_skill_hit_welt_07.wav` | Star Rail, already in the game |

## Enemies

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `enemy_bite` | enemy bite attack | `sfx/enemies/Ev_sfx_avatar_atk_cast_hit_serval_01.ogg`<br>`sfx/enemies/Ev_sfx_avatar_atk_cast_hit_serval_02.ogg`<br>`sfx/enemies/Ev_sfx_avatar_atk_cast_hit_serval_03.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_serval_01`<br>Star Rail `Ev_sfx_avatar_atk_cast_hit_serval_02`<br>Star Rail `Ev_sfx_avatar_atk_cast_hit_serval_03` |
| `layer_enemy_bite` | bite body | `sfx/enemies/Ev_sfx_avatar_atk_cast_hit_serval_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_serval_01` |
| `enemy_spit` | enemy spit attack | `sfx/enemies/Ev_sfx_avatar_atk_cast_serval_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_serval_01` |
| `enemy_stomp` | enemy stomp; also under Madara's blades and Mydei's quake | `mydei/sfx/Ev_sfx_boss_hit_w2_xuanlu_01_common_01.ogg`<br>`sfx/enemies/Ev_sfx_boss_hit_w2_xuanlu_01_common_02.ogg`<br>`sfx/enemies/Ev_sfx_boss_hit_w2_xuanlu_01_common_03.ogg` | Star Rail `Ev_sfx_boss_hit_w2_xuanlu_01_common_01`<br>Star Rail `Ev_sfx_boss_hit_w2_xuanlu_01_common_02`<br>Star Rail `Ev_sfx_boss_hit_w2_xuanlu_01_common_03` |
| `layer_enemy_stomp` | stomp body | `sfx/enemies/Ev_sfx_boss_hit_w2_xuanlu_01_common_03.ogg` | Star Rail `Ev_sfx_boss_hit_w2_xuanlu_01_common_03` |
| `enemy_growl` | enemy growls | `sfx/enemies/Ev_sfx_monster_appear_aml_elite01_01.ogg` | Star Rail `Ev_sfx_monster_appear_aml_elite01_01` |
| `enemy_defeat` | enemy dies | `sfx/enemies/Ev_sfx_monster_die_aml_minion01_black_01.ogg`<br>`sfx/enemies/Ev_sfx_monster_die_aml_minion01_white_01.ogg` | Star Rail `Ev_sfx_monster_die_aml_minion01_black_01`<br>Star Rail `Ev_sfx_monster_die_aml_minion01_white_01` |
| `layer_enemy_defeat` | death body | `sfx/enemies/Ev_sfx_monster_die_aml_minion01_black_02.ogg` | Star Rail `Ev_sfx_monster_die_aml_minion01_black_02` |
| `boss_arrive` | the boss arrives | `sfx/enemies/Ev_sfx_monster_appear_aml_elite01_01_short40.ogg` | Star Rail `Ev_sfx_monster_appear_aml_elite01_01` |
| `m2_cast_slash` | minion 2: slash cast | `sfx/enemies/Ev_sfx_monster_skill_01_aml_minion02_01.wav` | Star Rail, already in the game |
| `m2_cast_rend` | minion 2: rend cast | `sfx/enemies/Ev_sfx_monster_skill_02_aml_minion02_01.wav` | Star Rail, already in the game |
| `m2_hit_slash` | minion 2: slash lands | `sfx/enemies/Ev_sfx_monster_skill_01_hit_aml_minion02_01.wav` | Star Rail, already in the game |
| `m2_hit_rend` | minion 2: rend lands | `sfx/enemies/Ev_sfx_monster_skill_02_hit_aml_minion02_01.wav` | Star Rail, already in the game |
| `m2_appear` | minion 2 appears | `sfx/enemies/Ev_sfx_monster_appear_aml_minion02_01.ogg` | Star Rail `Ev_sfx_monster_appear_aml_minion02_01` |
| `m2_die` | minion 2 dies | `sfx/enemies/Ev_sfx_monster_die_aml_minion02_01.wav` | Star Rail, already in the game |
| `m3_cast_pulse` | minion 3: pulse cast | `sfx/enemies/Ev_sfx_monster_skill_01_aml_minion03_01.wav` | Star Rail, already in the game |
| `m3_cast_warp` | minion 3: warp cast | `sfx/enemies/Ev_sfx_monster_skill_02_aml_minion03_04.wav` | Star Rail, already in the game |
| `m3_hit_pulse` | minion 3: pulse lands | `sfx/enemies/Ev_sfx_monster_skill_01_hit_aml_minion03_01.wav` | Star Rail, already in the game |
| `m3_hit_warp` | minion 3: warp lands | `sfx/enemies/Ev_sfx_monster_skill_01_hit_aml_minion03_04.wav` | Star Rail, already in the game |
| `m3_appear` | minion 3 appears | `sfx/enemies/Ev_sfx_monster_appear_aml_minion03_01.ogg` | Star Rail `Ev_sfx_monster_appear_aml_minion03_01` |
| `m3_die` | minion 3 dies | `sfx/enemies/Ev_sfx_monster_die_aml_minion03_01.wav` | Star Rail, already in the game |

## Shared combat

| Entry | Where it plays | Real sound (under `assets/audio/`) | From |
|---|---|---|---|
| `hit_light` | light hit, every unit without its own | `sfx/shared/Ev_sfx_avatar_saber_Skill01_Hit_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_saber_Skill01_Hit_02.ogg`<br>`sfx/shared/Ev_sfx_avatar_saber_Skill01_Hit_03.ogg`<br>`sfx/shared/Ev_sfx_avatar_atk_cast_hit_sushang_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_atk_cast_hit_sushang_02.ogg`<br>`sfx/shared/Ev_sfx_avatar_atk_cast_hit_sushang_03.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill01_Hit_01`<br>Star Rail `Ev_sfx_avatar_saber_Skill01_Hit_02`<br>Star Rail `Ev_sfx_avatar_saber_Skill01_Hit_03`<br>Star Rail `Ev_sfx_avatar_atk_cast_hit_sushang_01`<br>Star Rail `Ev_sfx_avatar_atk_cast_hit_sushang_02`<br>Star Rail `Ev_sfx_avatar_atk_cast_hit_sushang_03` |
| `hit_heavy` | heavy hit | `archer/sfx/Ev_sfx_avatar_saber_Skill02_Hit_01.ogg`<br>`saber/sfx/Ev_sfx_avatar_saber_Skill02_Hit_02.ogg`<br>`saber/sfx/Ev_sfx_avatar_saber_Skill02_Hit_03.ogg`<br>`sfx/shared/Ev_sfx_avatar_mydeimos_Skill02_Hit_01.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill02_Hit_01`<br>Star Rail `Ev_sfx_avatar_saber_Skill02_Hit_02`<br>Star Rail `Ev_sfx_avatar_saber_Skill02_Hit_03`<br>Star Rail `Ev_sfx_avatar_mydeimos_Skill02_Hit_01` |
| `hit_heavy_body` | body thud (Gintoki, Mash, layers) | `mydei/sfx/Ev_sfx_avatar_skill_cast_hit_clara_01.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_clara_01` |
| `layer_hit_heavy` | thud layer | `sfx/shared/Ev_sfx_avatar_skill_cast_hit_clara_02.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_clara_02` |
| `hit_crit` | critical hit | `archer/sfx/Ev_sfx_avatar_skill_cast_hit_yanqing_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_hit_yanqing_02.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_hit_yanqing_03.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_yanqing_01`<br>Star Rail `Ev_sfx_avatar_skill_cast_hit_yanqing_02`<br>Star Rail `Ev_sfx_avatar_skill_cast_hit_yanqing_03` |
| `layer_hit_crit` | crit sparkle layer | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_02.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_mar7th_02` |
| `hit_shield` | hit on a shield (also Mash) | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_02.ogg`<br>`sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_03.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_mar7th_01`<br>Star Rail `Ev_sfx_avatar_atk_cast_hit_mar7th_02`<br>Star Rail `Ev_sfx_avatar_atk_cast_hit_mar7th_03` |
| `buff_up` | a unit is strengthened | `sfx/shared/Ev_sfx_avatar_skill_cast_bronya_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_bronya_02.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_bronya_01`<br>Star Rail `Ev_sfx_avatar_skill_cast_bronya_02` |
| `debuff_down` | a unit is weakened | `sfx/shared/Ev_sfx_avatar_skill_cast_pela_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_pela_02.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_pela_01`<br>Star Rail `Ev_sfx_avatar_skill_cast_pela_02` |
| `status_apply` | a status is put on a unit | `sfx/shared/Ev_sfx_avatar_skill_cast_hit_silverwolf_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_hit_silverwolf_02.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_silverwolf_01`<br>Star Rail `Ev_sfx_avatar_skill_cast_hit_silverwolf_02` |
| `heal` | healing | `sfx/shared/Ev_sfx_avatar_skill_cast_natasha_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_natasha_02.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_natasha_01`<br>Star Rail `Ev_sfx_avatar_skill_cast_natasha_02` |
| `layer_heal` | heal shimmer | `sfx/shared/Ev_sfx_avatar_skill_cast_hit_tingyun_02.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_tingyun_02` |
| `bleed_tick` | bleed damage ticks | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_luka_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_luka_01` |
| `swing` | light weapon swing | `sfx/shared/Ev_sfx_avatar_atk_cast_sushang_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_atk_cast_sushang_02.ogg`<br>`sfx/shared/Ev_sfx_avatar_atk_cast_danheng_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_sushang_01`<br>Star Rail `Ev_sfx_avatar_atk_cast_sushang_02`<br>Star Rail `Ev_sfx_avatar_atk_cast_danheng_01` |
| `swing_heavy` | heavy swing (also Gintoki) | `sfx/shared/Ev_sfx_avatar_skill_cast_clara_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_clara_02.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_danheng_01.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_clara_01`<br>Star Rail `Ev_sfx_avatar_skill_cast_clara_02`<br>Star Rail `Ev_sfx_avatar_skill_cast_danheng_01` |
| `slash` | blade slash effect | `sfx/shared/Ev_sfx_avatar_saber_Skill01_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_saber_Skill01_02.ogg`<br>`sfx/shared/Ev_sfx_avatar_atk_cast_danheng_02.ogg` | Star Rail `Ev_sfx_avatar_saber_Skill01_01`<br>Star Rail `Ev_sfx_avatar_saber_Skill01_02`<br>Star Rail `Ev_sfx_avatar_atk_cast_danheng_02` |
| `pistol_shot` | gun shot | `sfx/shared/Ev_sfx_monster_skill_01_soldiergun_02.ogg` | Star Rail `Ev_sfx_monster_skill_01_soldiergun_02` |
| `pistol_reload` | gun reload | MISSING | - |
| `hero_defeat` | a hero falls | `sfx/shared/Ev_sfx_avatar_Die_natasha_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_Die_arlan_01.ogg` | Star Rail `Ev_sfx_avatar_Die_natasha_01`<br>Star Rail `Ev_sfx_avatar_Die_arlan_01` |
| `layer_hero_defeat` | fall body | `sfx/shared/Ev_sfx_avatar_Die_arlan_02.ogg` | Star Rail `Ev_sfx_avatar_Die_arlan_02` |
| `ultimate_charge` | any ultimate winds up | `sfx/shared/Ev_sfx_avatar_ultra_skill_cast_asta_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_ultra_skill_cast_natasha_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_ultra_skill_cast_asta_02.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_cast_asta_01`<br>Star Rail `Ev_sfx_avatar_ultra_skill_cast_natasha_01`<br>Star Rail `Ev_sfx_avatar_ultra_skill_cast_asta_02` |
| `layer_ultimate_charge` | wind-up layer | `sfx/shared/Ev_sfx_avatar_ultra_skill_cast_natasha_02.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_cast_natasha_02` |
| `ultimate_blast` | any ultimate lands | `sfx/shared/Ev_sfx_avatar_ultra_skill_hit_danheng_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_ultra_skill_hit_welt_07.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_danheng_01`<br>Star Rail `Ev_sfx_avatar_ultra_skill_hit_welt_07` |
| `layer_ultimate_blast` | blast layer (also Gintoki, Madara) | `sfx/shared/Ev_sfx_avatar_ultra_skill_hit_seele_01.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_seele_01` |
| `glass_001` | glass tinkle (buff, screen change) | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_03.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_mar7th_03` |
| `boss_break` | the boss's guard shatters | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_01_short15.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_hit_yanqing_02_short15.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_mar7th_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_mar7th_01`<br>Star Rail `Ev_sfx_avatar_skill_cast_hit_yanqing_02`<br>Star Rail `Ev_sfx_avatar_skill_cast_mar7th_01` |
| `layers_break` | the screen shatters between scenes | `sfx/shared/Ev_sfx_avatar_skill_cast_mar7th_01.ogg`<br>`sfx/shared/Ev_sfx_avatar_skill_cast_hit_yanqing_03_short15.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_mar7th_01`<br>Star Rail `Ev_sfx_avatar_skill_cast_hit_yanqing_03` |
| `break_layer_crit` | crack under a break | `sfx/shared/Ev_sfx_avatar_skill_cast_hit_yanqing_02.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_yanqing_02` |
| `break_layer_blast` | blast under a break | `mydei/sfx/Ev_sfx_avatar_ultra_skill_hit_welt_08.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_welt_08` |
| `layer_lattice_hum` | low hum (ultimates of Welt, Madara) | `welt/sfx/Ev_sfx_avatar_ultra_skill_loop_welt_01.wav` | Star Rail, already in the game |
| `layer_lattice_ring_a` | ringing layer a | `sfx/shared/Ev_sfx_avatar_skill_cast_hit_tingyun_01.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_tingyun_01` |
| `layer_lattice_ring_b` | ringing layer b | `sfx/shared/Ev_sfx_avatar_skill_cast_hit_tingyun_03.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_tingyun_03` |
| `layer_lattice_bell_a` | bell, low | `sfx/shared/Ev_sfx_avatar_skill_cast_fuxuan_01.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_fuxuan_01` |
| `layer_lattice_bell_b` | bell, middle | `sfx/shared/Ev_sfx_avatar_skill_cast_fuxuan_02.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_fuxuan_02` |
| `layer_lattice_bell_c` | bell, high | `sfx/shared/Ev_sfx_avatar_atk_cast_fuxuan_02.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_fuxuan_02` |
| `layer_lattice_suck` | inward suck | `sfx/shared/Ev_sfx_avatar_atk_cast_seele_01.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_seele_01` |
| `layer_lattice_glass_a` | glass burst a | `archer/sfx/Ev_sfx_avatar_skill_cast_hit_yanqing_01.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_yanqing_01` |
| `layer_lattice_glass_b` | glass burst b | `sfx/shared/Ev_sfx_avatar_atk_cast_hit_mar7th_01_short12.ogg` | Star Rail `Ev_sfx_avatar_atk_cast_hit_mar7th_01` |
| `layer_lattice_thud` | heavy thud | `sfx/shared/Ev_sfx_avatar_ultra_skill_hit_welt_07.ogg` | Star Rail `Ev_sfx_avatar_ultra_skill_hit_welt_07` |
| `layer_lattice_chime` | chime tail | `sfx/shared/Ev_sfx_avatar_skill_cast_hit_tingyun_02_short20.ogg` | Star Rail `Ev_sfx_avatar_skill_cast_hit_tingyun_02` |
