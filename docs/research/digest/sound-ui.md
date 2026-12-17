# Digest: SOUND AND UI (results 21, 22, and the sound part of 03)

> **Read this first**
> The battle's sound system exists but the mix is wrong (light hits sit under the music, a crit is no louder than a heavy hit, the boss-break sound clips, nothing guards the output), and the HUD still has the plain menu look with Open Sans, rounded boxes and text smaller than 18 px. Neither is in `BUILD-ORDER.md` at all.
> Both fixes are cheap and show on every single turn: a 3-hour "mix pass" and a 5-hour "tactical HUD theme".
> One next step: do the mix pass first (item S1 below), then the HUD theme (item U1).

Written 2026-12-17 from results 21 and 22 (written 14 December), the sound part of result 03, and a check of every recommendation against the code as it is today. Nothing was run in Godot. Item codes S1, U1 and so on are defined only in this page. Words used: a **bus** is a mixer channel; **ducking** is turning the music down while something big plays; a **limiter** is a safety stop that never lets sound pass a ceiling; **LUFS** is loudness as people hear it; **dBTP** is the true peak level; a **theme** is Godot's one place for the look of every UI element.

## 1. What exists today

Checked on 2026-12-17. The audio code and audio data have not changed since commit `fc9472f` (before the results), so result 21's measurements still describe the game.

| Area | Today | Source |
|---|---|---|
| Sound entries | 59 entries in `content/audio/audio.tres`: UI (hover, click, back, confirm, error), combat (swing, slash, light/heavy/crit hits, shield hit, kill, boss break, ultimate charge and blast, buffs, heal, defeat), 3 enemy attacks, plus layered "body" entries | `content/audio/audio.tres` |
| Sound files | 161 wav/ogg under `assets/audio`: 32 own placeholders, 81 Kenney (CC0), 9 own swooshes, 18 Welt files from the game, 5 music files | `assets/audio/` |
| Which moves have their own sound | Only Welt: `welt_basic_swing/hit`, `welt_skill_swing/hit`, `welt_skill_maze`, `welt_maze_swing/hit`, `welt_ult_cast`, `welt_ult_hit` (9 variants), `welt_die`, set through the skin's `move_swing_sounds` / `move_hit_sounds`. Every other hero uses the generic swing and the light/heavy hit | `game/content_types/skin*.gd`, audio.tres |
| Music | Two CC0 loops wired: `battle_loop` (battle) and `menu_loop` (menus, team select), crossfade 1.5 s. No boss, victory, defeat or ultimate music. BPM not set on the files | `audio.tres` lines 430-440, 544-550 |
| Buses | Master, Music, SFX, UI, made in code (`_make_bus`). Music -6 dB, SFX 0, UI -4. No effects on any bus: no limiter | `audio_hub.gd:57-59`, `audio.tres:551-557` |
| Ducking | `duck_db -10`, an instant jump, and the release is a second instant jump (not a fade) | `audio_hub.gd:98-108, 131-134` |
| Speed | `BattleClock` sets `AudioServer.playback_speed_scale` to the battle speed, so 2x and slow motion change the pitch of music and sounds | `battle_clock.gd:134` |
| Voice | None. No voice bus, no lines. Nothing exported (only 5 test wavs in `Downloads/hsr/audio_test/wav_out`, plus the 36 Welt sound files already imported) | find |
| Known small bugs | `_free_player()` returns slot 0, not the oldest (`audio_hub.gd:172-176`); `volume_random_db` only lowers a sound (`audio_hub.gd:148`) | read |
| HUD | `battle_hud.tscn` plus `HudConfig` (all sizes and colours in `content/presentation/battle_hud.tres`). Look reaches nodes through code: 206 `add_theme_*_override` calls and 14 `StyleBoxFlat.new()` in `game/` (result said 202 and 13) | grep |
| HUD theme | `content/ui/ui_theme.tres` is a menu theme (rounded, gold). No battle theme, no tokens file, no custom font (everything is Open Sans) | `content/ui/` |
| HUD text size | Still many sizes under 18: card HP 15, hotkey 14, rail speed 15, small action text 15, ULT 17, confirm 16, enemy tag 15, shrink floor 13 | `battle_hud.tres:23-116` |
| Hide HUD | `hide_hud()` / `show_hud()` exist (`battle.gd:523`); nothing calls them yet (the ultimate takeover, item D03, is not built) | grep |
| Gamepad | The four ultimates are keys Q W E R only: `_add_action(..., -1)` means no pad button | `battle.gd:601` |

## 2. Build items, best gain per hour first

Sizes are agent hours. "Holds?" is the check to do before building.

| Rank | Item | In plain words | Files | Depends on | Size | Done-check | Holds? (check first) |
|---|---|---|---|---|---|---|---|
| 1 | **S1 Mix pass** | Put a limiter on Master, turn the music down, make hits step up in loudness light < heavy < crit < kill, make the duck a smooth fade, stop the music changing pitch at 2x speed, fix the two small bugs | `game/audio/audio_hub.gd`, `content/audio/audio.tres` | none | 3 | Record one `--rehearse=welt` battle on Master; about -20 LUFS, nothing above -1 dBTP; owner hears every light hit over the music | Re-measure the table in result 21 section 1.2 with its Appendix A script on today's files (nothing changed since, so expect the same) |
| 2 | **U1 Tactical HUD theme** | A tokens file (colours, sizes), a small builder script that writes a battle theme, cut-corner panels via `HudKit.panel_style` so all callers change at once, Saira font with tabular digits | `game/content_types/ui_tokens.gd`, `content/ui/tokens_battle.tres`, a builder in `tools/`, `game/battle/hud_kit.gd`, Saira + OFL file in `assets/` | none | 5-6 | Before and after captures at 1920x1080 via `tools/screenshot.sh`; `tools/verify.sh` green | Count `panel_style` callers (10 mentions today, result said 9); read `hud_kit.gd` once |
| 3 | **S2 Ultimate sound moment** | Music dips 8-10 dB from cast to impact, ultimate is the loudest thing in the fight, `boss_break` lowered 6 dB. Folds into D03 (the ultimate takeover) | `audio_hub.gd`, a `duck` cue in `cue_player.gd` | S1 | 1 (inside D03) | The ultimate is clearly louder than a crit and the music returns smoothly | Check the `duck` cue does not already exist in `cue_player.gd` |
| 4 | **U2 Text size floor** | Raise the 10 HUD sizes under 18 to 18 or more; use Godot 4.8's `resize_font_to_fit` instead of the hand-written shrink loop `HudKit.fit` | `battle_hud.tres`, `hud_kit.gd` | U1 (do together) | 3 | No text under 18 at the 1920x1080 base; no clipped names at 5 enemies | Test the card widths at the larger sizes before raising |
| 5 | **V1 Welt voice and a Voice bus** | Pull Welt's English battle voice from the game's `VoBanks` pack, add a Voice bus that ducks music, play a line on skill and ultimate | `tools/hsr_audio/resolve_event.py`, `audio_hub.gd`, skin sound tables | S1 | 2 (extract) + 3 (code and wiring) | Welt speaks on skill and ultimate; music ducks under it | The Welt voice events (`Ev_vo_avatar_atk_cast_welt` and so on) must resolve in `VoBanks*.pck`; result 03 never reached the voice pack |
| 6 | **U4 Numbers** | One `LabelSettings` file per number kind (damage, crit, heal, shield) with Saira outline; HP numbers count up | `effects_player.gd` (`animate_number`), `content/presentation/` | U1 | 3 | Numbers readable on bright effects; no sideways jitter while counting | Confirm tabular digits work with Saira (set `tnum`, integer axis tag; see section 3) |
| 7 | **D09 Move sound timeline** (already in BUILD-ORDER) | Read each move's sound events and exact times from TurnBasedGameData instead of guessing; new characters get correct whoosh/impact timing for free | `tools/hsr_audio/`, move sound tables | none | 5 | Welt's replayed sounds line up with the contact frame to within one frame (33 ms) | Only matters for characters other than Welt; for the golden stage keep Welt's existing sounds and just place them by ear |
| 8 | **S3 Victory and defeat stingers, boss music** | Stop battle music on a beat, play a short jingle (Kenney Music Jingles, CC0) | `audio.tres`, `audio_hub.gd` | S1 | 2 | Victory and defeat each end the music cleanly with a jingle | Music is not bar-cut with BPM today; plain stop and fade is fine for stingers |
| 9 | **U3 Action buttons and bars** | Skewed buttons and bars, state by fill and border width, not colour only | `action_button.gd`, `trail_bar.gd`, theme | U1 | 5 | All five button states captured; HP trail logic unchanged | Skew needs antialiasing on; check at 1080p |
| 10 | **U6 Colour plus shape** | Arrows on buff/debuff chips, shape change for "can target" vs "picked", outlined empty skill-point pips, a panel behind the wave text | `hero_card.gd`, `target_marks.gd`, `battle_hud.gd` | U1 | 4 | Deutan colour-blind simulation still tells HP green from red | Skip until the HUD shape work is done |
| 11 | **S4 Music states with `AudioStreamInteractive`** | Bar-synced switching between battle, boss phase, victory | audio files, `audio_hub.gd` | S1, music with BPM | 8-16 | The boss phase change lands on a bar line | CC0 music rarely comes bar-cut; needs listening work. Better first: try Star Rail battle music for local use (result 03 says music is state-driven in `Music*.pck`, untested) |

Nothing beyond rank 11 is worth doing before the golden stage looks finished (see section 7).

## 3. Exact detail for the top items

### S1 Mix pass

Measured (result 21, section 1.2, scratch script, not the live game): `hit_light` -19.0 LUFS max momentary (6.3 LU under the battle music), `hit_heavy` -12.1, `hit_crit` -12.7 (no louder than heavy), `ultimate_blast` -7.9, `boss_break` -9.1 with a true peak of +4.8 dBTP (it clips), `turn_start` -29.5 (17 LU under the music), battle music -12.7 max / -18.1 integrated, its own true peak +0.7 dBTP.

Bus layout (section 2.2, all judgement except the limiter):

| Bus | Effect | Level now, proposed |
|---|---|---|
| Master | `AudioEffectHardLimiter`, ceiling -1.0 dB, release 0.1 s (tested: holds -1.00 dBFS) | user slider |
| Music | none (ducked by tween) | -6 now, **-12** |
| SFX | none | 0, 0 |
| UI | none | -4 now, **0**; raise `ui_click`, `ui_hover`, `turn_start` entries 6-10 dB |
| Voice (new) | none | 0; ducks Music while a line plays |

Level changes in `audio.tres` (by ear in `--rehearse=welt`): `turn_start`, `ui_click`, `ui_hover` +8 to +10 dB, `hit_light` +3 dB, `hit_crit` +3 dB over `hit_heavy`, `boss_break` -6 dB.

Layers per tier (section 1.3, judgement; levels are against a light hit):

| Tier | Layers | Length | Level | Pitch spread |
|---|---|---|---|---|
| light | 2: whoosh (starts about 2 frames before contact) + impact | impact 80-150 ms | 0 dB | plus or minus 1 semitone (6 %) |
| heavy | 3: whoosh + impact + low body | body 200-400 ms | +3 dB | plus or minus 0.7 st |
| crit | 3-4: heavy + bright crack | crack under 100 ms | +5 dB | plus or minus 0.5 st |
| kill | 4: crit + ring-out tail | tail 0.5-1.2 s | +6 dB | plus or minus 0.5 st |
| ultimate | up to 5, spread low to high | per move | +6 dB, music -8 to -12 | none on the hero's signature layer |

Two rules: one full impact stack per contact (early hits of a multi-hit use the light stack, the last uses the tier stack); sound fires on the contact frame and is not frozen by hit-stop (already true in code). A sound up to one frame early or about three frames late is not noticed (broadcast standard BT.1359-1: more than 45 ms early or 125 ms late is noticed).

Ducking: tween the Music bus volume, not a sidechain compressor (tested: the sidechain dropped music 43 dB under a loud hit and 6 dB under a quiet one, so it pumps; the tween gave exactly 12.3 dB and returned within 1 dB in 0.52 s). Keep `duck_db` -10 and `duck_release` 0.6 in content; go down in 0.15 s, release over `duck_release`. Create the tween with `set_ignore_time_scale(true)` so slow motion and pause cannot stall the release (result 21's guess, untested). Code sketch is in result 21 Appendix C.

2x speed: set each music player's `pitch_scale = 1.0 / AudioServer.playback_speed_scale` (tested: 440 Hz stayed 440 Hz). Whether hit sounds should also stay at normal pitch is a taste call; Star Rail switches a music state at double speed instead.

Loudness target (judgement): about -20 LUFS integrated, over -24 console reference and -16 to -18 mobile; true peak at most -1 dBTP; music 10 to 12 LU under light hits. Measure by putting `AudioEffectRecord` on Master (result 21 Appendix B) and running the Appendix A script outside the repo.

### U1 HUD theme

Method (section 2.2, option C, tested on a mock HUD with two moods, not on the real HUD): a `UiTokens` resource per mood, a roughly 70-line `ThemeBuilder` that writes a Theme with type variations `HudPanel`, `HudPanelActive`, `HudAction`, `HudBar`, `HudNumber`, `HudCaption`, `HudHeading`. The full scripts are in result 22 Appendix B.

Starting token values (result 22 Appendix B): panel `(0.055, 0.07, 0.10, 0.92)`, panel_hi `(0.10, 0.13, 0.18, 0.95)`, trim `(0.62, 0.80, 0.95, 0.9)`, available (cyan) `(0.40, 0.88, 1.0)`, selected (gold) `(0.96, 0.78, 0.36)`, danger `(0.86, 0.18, 0.24)`, text `(0.94, 0.96, 1.0)`, text_dim `(0.70, 0.76, 0.86)`; cut 14 (large) and 8 (small); trim width 2 (3 when active); skew 0.25; sizes caption 18, body 22, heading 30, number 40, banner 56.

Stylebox settings: `corner_detail = 1` (straight 45-degree cuts), cut only the top-left and bottom-right corners, `skew = Vector2(0.25, 0)` for buttons and bars, `anti_aliasing` off for straight boxes and on for skewed ones (judgement, check at 1080p), content margins 14 plus the cut at the sides and 8 top and bottom. In the build, those margin numbers 14 and 8 must also become tokens.

Font: Saira (OFL, weight 100-900, has `tnum`). Use weight 600 for body and 800 with `tnum` for numbers. Gotcha: in a script `variation_opentype = {"wght": 800}` does nothing in 4.8; use `{TextServerManager.get_primary_interface().name_to_tag("wght"): 800}`. `opentype_features = {"tnum": 1}` with a string key works. Without `tnum`, Saira digits vary from 63 to 109 px wide at 40 px, so counting numbers jitter.

Rules to build in: meaning colours (HP, danger, heal, available, selected) stay the same in every mood (a boss mood that turned HP bars red looked like "everyone is dying"); gold or cyan only for what you can act on now (the art target already says so); text on bright bars gets an outline; 18 px text floor.

Contrast facts to fix inside U1/U6: empty skill-point pip is 1.8:1 against the panel (needs 3:1); wave text top right has no panel; ice trim and cyan "available" are almost identical for colour-blind players (difference 4 to 6), so "available" must also differ in brightness or shape; green against red is weak for deutan players (HP, status chips).

## 4. Out of date or in conflict (checked 2026-12-17)

- Both results are still valid in substance. Audio code and content did not change since commit `fc9472f`; the HUD still has the same problems. Counts moved a little (206 overrides, 14 `StyleBoxFlat.new`).
- **Neither item is in `BUILD-ORDER.md`.** It has D03 (music fade in the ultimate takeover), D09 and D10 (sound extraction), and no mix pass and no HUD work. Result 22 expected U1 to U4 in phase D; they need adding. Order D09 and D10 after S1, because more sounds make the clipping and the buried hits worse.
- Result 21 advises keeping Welt sounds out of a public repo, and result 22 asks to check licences on fonts and icons. Both are moot by the owner's rule (private project). Saira is OFL and ships with its licence file anyway.
- Result 21 says no voice exists and suggests own recording or ElevenLabs. Result 03 shows Welt's real voice events exist; given the owner uses Star Rail assets privately, **extracting Welt's voice (V1) beats synthetic voice**. Result 03 left voice and music as later steps; I rank voice into the top five and leave music extraction as an owner question.
- Result 21 section 9 disagrees with result 10 slightly: it would not cut other sound for two frames on an impact frame (B25, now built) but dip the SFX bus. B25 landed after the results; nothing in code cuts sound on it, so check by ear in rehearsal before touching it.
- Result 21 wrote 59 entries and 161 files, which matches today. It says the `docs/assets.md` credit for the battle loop may be wrong (composer Ville Nousiainen, licence field blank). Irrelevant for a private project.
- Result 22 says `hide_hud()` has no callers; still true. D03 must call it.
- Result 22 finds the menu theme and `UiTheme.apply()` already exist; the battle HUD uses it but with no battle look. U1 adds the battle look, not a first theme.

## 5. What was tested and what was guessed

Tested in a scratch Godot 4.8 project (not the real game): limiter holds -1 dBFS; tween duck 12.3 dB with release in 0.52 s; sidechain pumping; `AudioStreamInteractive` switching on a bar line only when the OGG carries a BPM; music pitch compensation at 2x; 3D panning wraps to zero above strength 2.0; cut-corner and skewed `StyleBoxFlat` render crisp at 1080p and 4K; tokens to Theme route with two moods and gamepad focus; digit widths and the font axis tag gotcha; the real battle scene at seven screen sizes; contrast and colour-blind numbers on the real palette (measured, thresholds are judgement).

Measured but not in the live game: all loudness numbers (computed from files in Python).

Guessed: every per-tier layer count, length and dB step; the -20 LUFS target; the music state plan; whether the HUD route holds on the full real HUD; stereo placement (risky with camera cuts). Not tested: a real gamepad, Arabic text, any real HSR voice or music pack (result 03 never had the game files), and nobody listened to anything.

## 6. What to do in what order

1. S1 mix pass (3 h). Biggest "sounds finished" gain, no new assets.
2. U1 theme with Saira (5-6 h), then U2 sizes (3 h) the same week.
3. S2 as part of D03, so the ultimate sounds as big as it looks.
4. V1 Welt voice (5 h) after the mix is sane.
5. U4 numbers (3 h), S3 jingles (2 h), U3 buttons and bars (5 h).
6. Owner decision: music (S4) and the sound timeline D09.

## 7. Drop or postpone for a golden-stage-only focus

- **Stereo placement with 3D audio players:** the camera cuts make hits jump left and right; low gain.
- **FMOD or Wwise middleware:** days of setup; Godot 4.8 already covers states and transitions.
- **AI music (Suno), Udio, ElevenLabs:** terms keep changing and loops come without bar lines; Star Rail's own music is the better test (owner choice).
- **U5 gamepad ultimates and button glyphs:** a keyboard-and-mouse golden stage does not need it.
- **U7 ultrawide and 4:3 layouts:** the golden stage is judged at 16:9; do it before sharing, not before polishing.
- **U9 boss mood file and U8 style guide:** they cost little but do not change what the stage looks like; do U8 only if agents keep restyling the HUD wrongly.
- **D10 keep sound variety on export (8 h):** matters for scaling to many characters, not the golden stage.
- **Replacing the custom variant code with `AudioStreamRandomizer`:** the current code works and is data-driven.
- **Arabic text:** no product decision to ship it.
