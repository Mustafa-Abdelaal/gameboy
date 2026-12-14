# 12 · Ultimate cut-ins and finisher cinematics, cheap to author

> **Read this first**
> **Answer:** build every ultimate from one shared template of seven beats (takeover, face close-up, wind-up, big hit, impact hold, return), played by our existing cue player on the hero's clip, with a small per-hero override file. HSR does the same: in its game data, 98 of 98 heroes run the same ten-or-so step types and only the animation and camera asset differ. Half of the pieces already exist in `effects_player.gd`; every missing Godot piece ran in a 4.8 scratch test.
> **Confidence:** high on HSR's structure (read in its game data) and on the Godot recipes (run in 4.8). Low on exact beat timings for Genshin, Granblue Fantasy Versus, Persona 5 and Honkai Impact 3rd, because video could not be downloaded here; section 1.7 gives a script to time the owner's own recordings.
> **Next step (about 2 h):** let the cue player run party ultimates (remove the one `return null` in `cue_player.gd`), make an `ultimate_melee` timeline that calls the existing `hide_hud()`, the existing cinematic overlay and the existing music duck, and tune it on Welt with `--rehearse=welt --rehearse-move=ultimate`. Plan in section 6.

Research for brief [`12-ultimate-cinematics.md`](../12-ultimate-cinematics.md). Written 2026-12-14 against repo `main` at `b11a3e6`. Engine: Godot **4.8-stable** (`6b1d9928d`).

Nothing in the game, its tools or its content was changed. All tests ran in a scratch Godot 4.8 project outside the repo (`/tmp/s12/proto` on a cloud Linux machine, Forward+ on the software Vulkan driver "llvmpipe", the same route `tools/screenshot.sh` uses). They used capsules and boxes, no game files. No extracted game data, images or test files were added to the repo. Everything named here is free; no paid tool is needed.

Marks used on every claim, with a source number [S#] from the list at the end:

- **verified**: I read it in the primary source (HSR game data, the Godot 4.8 class reference at the `4.8-stable` tag, our repo) or ran it myself, on 2026-12-14 unless another date is given.
- **reported**: a secondary source (a wiki, a news article) says so, and I could not check it against the game.
- **guess**: my own judgement, with the reason.

## Words used here

- **Ultimate:** the hero's big special move (HSR "Ultimate", Genshin "Elemental Burst", fighting games "super" or "Skybound Art").
- **Cinematic / takeover:** the seconds where the game stops being a battle screen and becomes a short film: HUD gone, special camera, effects.
- **Beat:** one short part of the cinematic with one job, such as "close-up of the face" or "the hit lands".
- **Cut-in:** a picture of the hero (a 2D portrait or a live 3D close-up) that slides onto the screen for a moment.
- **Superflash:** the fighting-game moment where the screen darkens and the game freezes for a fraction of a second as the super starts.
- **HUD:** the battle interface on screen (turn order, cards, buttons, HP bars).
- **Letterbox bars:** black bars at the top and bottom of the screen, which make the picture look like cinema.
- **Ducking:** turning the music down while something more important plays, then back up.
- **Time dilation / slow motion:** playing part of the game slower than real time. **Per-target slow motion** slows only some characters.
- **Wipe:** a shape that sweeps across the screen to cover one picture and reveal the next.
- **Speed lines:** thin streaks pointing at the centre of the screen, from manga.
- **Parallax:** layers that move at different speeds, so a flat picture looks deep.
- **Normalized time:** a point in a clip given as a share of its length: 0 is the start, 0.5 the middle, 1 the end.
- **Template plus overrides:** one shared recipe that every ultimate uses, plus a small file per hero that changes only what differs.
- **Cue:** one line in our timelines (`TimelineCue`): "at frame N, do this".
- **Presentation vs simulation:** the simulation (`BattleSim`) decides what happens; the presentation (`game/battle/`) only shows it.

---

## 0. What the brief has wrong or already has

Said first, as the brief asks.

| Brief says | What the repo has (verified [S4]) |
|---|---|
| "Welt's ultimate (`Ani_Skill03`) is trimmed to 3.3 to 4.8 s" | Out of date. Welt now plays `imported/Ani_Ultimate`, a joined clip: `Ani_Skill03` 0 to 1.5 s plus `Ani_Skill03_End` 0 to 1.7 s, blended 0.2 s, about 3.4 s long (`pipeline/welt/joins.json`, `content/skins/welt_default.tres`). Its hit marks are 0.85 s and 2.65 s (`content/clip_marks/welt.tres`). `Ani_Skill03_Ready`, the held pose while choosing, is imported but not played. |
| "No cut-in system", "no dimming and spotlight preset" | Partly there. `EffectsPlayer.ultimate_cinematic()` (`game/battle/effects_player.gd` line 599) already does a 0.5 s charge (aura, motes, closing rings), a freeze flash with `freeze_body`, a full-screen overlay shader (`vfx_overlay.gdshader`: dark vignette, spotlight that follows the hero, radial speed lines), a field-of-view zoom through `CameraDirector.zoom`, and a tilted name banner. Tuning lives in `content/presentation/vfx.tres` (`ult_*` values). It lasts about 1.5 to 1.8 s. What is missing is a face close-up, a wipe, a stage hide and letterbox bars. |
| HUD `hide_all()` / `show_all()` | Better than that exists: `battle.gd` `hide_hud()` / `show_hud()` (lines 504 to 520) hide every gameplay HUD piece and restore exactly what was visible. They are tested (`tests/integration/test_battle_hud.gd`) but **no game code calls them yet**. |
| "No audio sequencing (music duck)" | Ducking exists: `AudioHub.set_ducked()` and a per-sound `duck_seconds` (`ultimate_blast` ducks music 1.6 s by `duck_db` −10 dB, release 0.6 s, `content/audio/audio.tres`). It is an instant step, not a fade. A voice line per hero is not wired. |
| "No skip logic" | There is a fast path: when `fx.fast` is on (autoplay), `ultimate_cinematic` falls back to the plain burst (line 606). That is the skip, minus a button. The battle clock (`BattleClock`) can already run the game at 2x. |
| "Tools we have: cue timelines" | True, but `CuePlayer.timeline_for()` returns `null` for party ultimates (`cue_player.gd` line 101), and `battle.gd` skips `_load_marks` for them ("a cinematic ultimate runs on its own clock", line 1096). So ultimates today do not use cues at all. |
| (not in brief) | The camera cannot frame a face from the front: `CameraShot.validate()` rejects `back <= 0` (`camera_shot.gd` line 48), and `CameraRig` has a fixed list of six shot names (`camera_rig.gd` line 7). This is the main code gap for a close-up. Brief 11 (camera) overlaps here. |

So the brief's real gaps are: one timeline per ultimate on the cue player, a face close-up, a stage hide and wipe, letterbox bars, a voice line and a music fade, a skip button, and the 5.5 to 6.5 s length the target asks for.

---

## 1. Findings: how the best games build an ultimate

### 1.1 Honkai: Star Rail, read from its game data (the strongest source)

HSR's ability files are text (JSON) in the community dump `TurnBasedGameData` [S1], built from game version OSPRODWin4.7.0, commit `957e082a` of 2026-12-01. Each hero's ultimate is a list of small steps. I read them for every playable hero (98 with an ultimate, leaving out mode-only copies), with scripts in the scratch folder (verified).

**What one ultimate looks like: Welt (verified [S1], `Config/ConfigAbility/Avatar/Avatar_Welt_00_Ability.json` and `.../Camera/Avatar_Welt_00_Camera.json`).** Times are normalized times in the `Skill03` clip.

| When | Step (HSR's own name) | What it does |
|---|---|---|
| on pressing the button | `EnterReady` phase | Hero steps to the team centre, enemies turn their heads to him, camera moves onto him and waits while the player picks a target. This is the held "ready" pose. |
| 0 | `LookAt` target, camera ability starts | Camera switches to a hand-made camera path (`CloseupShotConfig` with `CameraTimelineAssetName: "Character_Welt_00_Skill03_TimeLine"`), following the caster and aiming at the target. |
| 0 | `ShowBattleUI {}` | HUD hidden. |
| 0 | `HideLevelStage IsHide: true` | The arena is hidden; the hero plays in his own space. |
| 0 to 0.35 | `ShowEntityConfig: CasterWithAllEnemy` | Only the hero and enemies are drawn. |
| 0.35 to 0.65 | `ShowEntityConfig: Caster` | Only the hero is drawn: the solo hero shot. |
| 0.594 | `SetTeamRootOffset TeamDark Z+2` | Enemies are moved 2 m for the framing. |
| 0.604 | `HideLevelStage {}` | Arena comes back. |
| 0.102 and 0.911 | damage steps (`Phase02`) | The two hits. |
| 0.911 | `TargetTimeSlow AllEnemy 0.2, 1 s unscaled` | Only the enemies play at 0.2x speed for 1 real second: the impact hold. |
| 0.98 | `TryStartConnectUltraSkillFrameCapture` | A frozen still is captured, so a second ultimate can chain from it. |
| end | `WaitTimelineFinish`, `ShowBattleUI true`, `SetTeamFormation DarkTeamNormal` | Wait for the camera path, bring HUD back, put enemies back in place. |

**The same steps across all 98 heroes (verified [S1], my count):**

| Step | Heroes using it | Typical time |
|---|---|---|
| `ShowBattleUI` (hide HUD, later show) | 98 of 98 | hide at 0; show at median 0.86 (95 cases) |
| `WaitTimelineFinish` (wait for the hand-made camera path) | 93 | end |
| `HideLevelStage` (hide arena, later restore) | 86 | hide at median 0; restore at median 0.80 |
| `SetTeamFormation` (move teams for framing, then back) | 81 | start and end |
| `GlobalMainIntensityEffect` (dim the scene light) | 60 | dims to median 0.35 of normal (range 0.05 to 1), fade-in median 0.35 s; fade back median 1.0 s |
| `MoveToTargetPosition` | 46 | — |
| `TryStartConnectUltraSkillFrameCapture` (still frame for chaining) | 34 | median 0.98 |
| `ScaleCharacterModel` | 33 | — |
| `SyncCharLightAndCameraDir` (key light follows the camera) | 30 | — |
| `TargetTimeSlow` (per-target slow motion) | 27 heroes (30 to 32 uses, depending on whether mode-only copies count) | speed median 0.2 (0.2 in about half the uses, then 0.3 and 0.25), median 1.0 s real time (range 0.3 to 5.5 s); targets all enemies or the chosen target, rarely the caster too |
| `LevelAudioState`, `CharacterPlayVO` (music state, voice) | 7 each | — |
| `ShowBattleScreenEffect` (`CameraSnapshot`) | 3 | — |

Camera, from the 153 ultimate camera abilities (verified [S1]): 115 use `CloseupShotConfig` with a per-hero Unity Timeline camera asset (`Character_<Name>_Skill03_TimeLine`). The common pattern is: start with only the hero visible, then at normalized time about 0.25 to 0.83 switch to "hero plus enemies" (Archer 0.31, Jingliu 0.35, Gallagher, Luocha and Lingsha 0.358, Himeko 0.543, Fugue 0.66, Bronya 0.73, Lynx 0.74). Welt and Kafka do it the other way round (enemies, then a solo hero window, then enemies).

**Length (verified in our own pipeline notes [S6]):** HSR ultimate clips run about 8 s: our pipeline cuts Welt's ultimate pieces up to 8 s (`Ani_Skill03_End` is trimmed at 4.84 to 8 s in `pipeline/welt/manifest.json`), and Archer's `Ani_Skill03` is 8.1 s. That is longer than our target of 5.5 to 6.5 s.

**Skip (verified by absence in [S1] text map, reported [S7]):** HSR's English text has a "Battle Speed-Up" option but no string for skipping ultimate animations. A news article of 2023-04-27 says "the Ultimate Battle Animation is unskippable in Honkai: Star Rail" (reported [S7]). HSR answers pacing with 2x speed, not with a skip.

**What this tells us (guess, from the data above):** HSR is template plus overrides already. The *logic* (hide HUD, hide stage, dim light, slow the targets, wait, restore) is the same short list for every hero, copied with small timing changes. The *art* is per hero: the animation clip and the camera path asset. Our cue timelines can copy this split exactly.

Approximate seconds for Welt, if the normalized times refer to the whole ~8 s clip (guess: HSR's animator state for `Skill03` may be one long clip; I did not check its length in the bundle): HUD and stage gone at 0 s; solo hero 2.8 to 5.2 s; arena back 4.8 s; big hit and slow motion 7.3 s; HUD back about 6.9 to 8 s.

### 1.2 Genshin Impact (reported only)

Genshin's ability data in the community dump uses scrambled names, so I could not read it like HSR's (verified: keys are obfuscated in [S8]). From secondary sources:

- Keqing's burst "Starward Sword" animation is 125 frames long (reported [S9], community measurement of 2020-12-15; the frame rate is not stated, at 60 fps that is about 2.1 s).
- "Certain characters' Elemental Bursts provide i-frames far beyond the first cancelable frame", and those i-frames end when the player inputs any action (reported [S10]). i-frames are frames where the hero cannot be hurt.
- "The majority of Elemental Skills and Elemental Bursts do not have hitlag" (reported [S10]), so the feel comes from the camera and effects, not from freezing.

Lesson (guess): an action game keeps its ultimate cut-in to about 2 s and lets the player cut it short. A turn-based game like ours can afford more, but not 8 s every turn.

### 1.3 Granblue Fantasy Versus: Rising (reported)

From the Dustloop wiki page for Katalina (reported [S11], stored copy):

- Blades of Frost: startup "8+5", invulnerable frames 1 to 15, and separate numbers for the "non-cinematic far hit".
- Realm of Ice: startup "6+6", recovery 55.
- The cinematic plays only on a close hit; a far hit does the damage without it, and is "relatively lacking in invulnerability if the cinematic doesn't trigger".

The "X+Y" startup is probably frames before and after the superflash freeze (guess: the common Dustloop convention; the Katalina page does not define it). The page gives no length for the cinematic itself.

Lesson (guess): fighting games have **two versions of every super**, a full cinematic and a short "non-cinematic" one that does the same damage. That is exactly the fallback and fast-forward we need (sections 4 and 5).

### 1.4 Persona 5 / Persona 5 Royal All-Out Attack (reported)

From the Megami Tensei Wiki (reported [S12], read 2026-12-14):

- Triggered when all enemies are Downed: the party does a "Hold Up", and the player picks attack, talk or cancel.
- After the attack there is a **finishing screen** unique to the party member who started it, with a unique tagline, if that attack wins the fight; otherwise the protagonist's. Screens are collected in a gallery.
- Persona 3 Reload uses "static finisher screen artwork depicting the character who initiated it".

Lesson (guess): the cheapest big finisher is a **2D end card**: one still image per hero, drawn once, shown over a frozen battle. It works without any special animation, which makes it a good fallback for heroes we cannot animate.

### 1.5 Honkai Impact 3rd (reported)

From the HI3 wiki combat page (reported [S13]): one-time ultimates "usually grant immunity to all types of damage in a short time (i-Frame)"; a perfect evade gives "0.2 seconds slow down". No cutscene timings.

Lesson (guess): the 0.2 slow-down number matches HSR's 0.2 target slow (section 1.1), so 0.2x for about 1 s is a sound default for the impact hold.

### 1.6 The common structure

Putting the HSR data together with our own target (`docs/art/target.md`: HUD vanishes, cut to a close-up face with a speed-line backdrop, orbital swoop or low-angle hero shot, level 5 effects, 5.5 to 6.5 s, skippable [S5]) gives seven beats. Timings are my proposal for a 6.0 s ultimate (guess, scaled from HSR's ~8 s data and the owner's budget):

| # | Beat | Seconds | Reused (template) | Per hero (override) |
|---|---|---|---|---|
| 1 | **Takeover**: HUD fades, letterbox bars slide in, music ducks, scene light dims to ~0.35 | 0.0 to 0.3 | all of it | nothing |
| 2 | **Face close-up**: live 3D close-up on a slanted panel with speed lines behind, name banner, voice line | 0.3 to 1.3 | panel, lines, banner, timing | face camera offset, voice, colour |
| 3 | **Wipe and solo stage**: wipe covers the screen, arena hidden, plain or patterned backdrop | 1.3 to 1.6 | wipe, stage hide | backdrop colour |
| 4 | **Wind-up**: the hero's own clip, orbit or low-angle camera | 1.6 to 3.6 | camera path shape | clip, camera path choice |
| 5 | **Big hit**: hit flash, shake, big effect (pillars, shatter), targets slow to 0.2x | 3.6 to 4.6 | flash, shake, slow motion | effect, hit frames |
| 6 | **Impact hold**: frozen pose, damage numbers | 4.6 to 5.4 | all | nothing |
| 7 | **Clean return**: arena back, bars out, HUD back, music up over 0.6 s | 5.4 to 6.0 | all | nothing |

About 70 % of the cues are template and the rest are a few numbers and names per hero (guess, by counting the table).

### 1.7 Timing other games yourself (tested)

YouTube downloads are blocked from this machine (verified: proxy 403), so I could not time Genshin, GBVS, P5 or HI3 frame by frame. The owner can, from his own recordings, with this script (free, needs `ffmpeg`). It lists every moment the picture changes a lot: cuts, wipes, flashes.

```bash
#!/usr/bin/env bash
# beats.sh clip.mp4 [threshold 0..1, default 0.25]: times of big picture changes in a recording.
set -euo pipefail
ffmpeg -hide_banner -nostats -i "$1" -vf "select='gt(scene,${2:-0.25})',showinfo" -an -f null - 2>&1 \
  | grep -o 'pts_time:[0-9.]*' | cut -d: -f2 | awk '{printf "%6.2f s  (frame %d at 30 fps, %d at 60 fps)\n", $1, $1*30+0.5, $1*60+0.5}'
```

Tested (verified [S3]): I recorded my scratch ultimate with Godot's Movie Maker mode (`--write-movie out.avi --fixed-fps 30`). At threshold 0.08 the script found six beats (letterbox in, cut-in in, cut-in out, wipe, return); at 0.2 it found only the two hard cuts. Use 0.08 to 0.15 for anime ultimates, then step through the found frames by hand. Writing the results into a table like 1.6 gives the missing timings.

---

## 2. Template plus overrides: the data structure

### 2.1 What is shared and what is per hero

From 1.1 and 1.6 (guess, grounded in the HSR counts):

- **Template (one file):** beat timing, HUD hide and show, letterbox, music duck and release, light dim, wipe, stage hide and restore, speed-line backdrop, the cut-in panel layout, hit flash, slow motion, impact hold, return.
- **Per hero (small override):** which clip, its hit frames (already in `clip_marks`), the face camera offset, the wind-up camera (orbit, low angle or the default track), the big effect, the voice line, the colour, the banner text (already the move name), and any beat to move or drop.

### 2.2 Proposed shape (fits our existing types)

Our timelines are already the right shape: `MoveTimeline` holds `TimelineCue`s (`frame`, `kind`, `scope`, `name`, `tier`, `distance`, `amount`) and `TimelineSet` picks one by archetype `<kind>_<delivery>` such as `ultimate_melee` (verified [S4]). So no new system is needed, only:

1. **New cue kinds** (the `KINDS` list in `timeline_cue.gd`), each a thin call into code that exists or is small. Frame 0 is still contact, so takeover cues sit at negative frames.

| Cue kind | Uses | Exists? |
|---|---|---|
| `hud` (name `hide` / `show`) | `battle.hide_hud()` / `show_hud()` | yes, unwired |
| `letterbox` (amount = bar height share, 0 to remove) | new `ColorRect` pair, tween | new, ~20 lines, tested in 3.2 |
| `duck` (amount = dB, 0 to release) | `AudioHub.set_ducked()` plus a fade | exists as a step; fade is ~10 lines |
| `overlay` (name `on` / `off` / `flash`) | the existing `_cine_rect` overlay from `ultimate_cinematic` | yes, needs splitting into on/off |
| `banner` | the existing banner in `ultimate_cinematic` | yes, needs splitting out |
| `cutin` (name = face shot) | `SubViewport` close-up on a slanted panel | new, ~60 lines, tested in 3.5 |
| `wipe` | wipe shader, tested in 3.4 | new, ~30 lines |
| `stage` (name `hide` / `show`) | hide the arena node, backdrop colour | new, ~15 lines |
| `dim` (amount = light share) | tween the arena lights' energy | new, ~15 lines |
| `slow` (scope targets, amount = speed, distance = real seconds) | `speed_scale` on the targets' `AnimationPlayer`s | new, ~20 lines, tested in 3.7 |
| `voice` (name = sound key) | `AudioHub` | uses existing `sfx` cue with a voice key |
| `camera_shot` (name = `ult_face`, `ult_orbit`, `ult_low`) | `CameraDirector` | needs new shot names and a front / orbit option (section 6 step 4) |
| `skip_to` (marks the frame a skip jumps to) | skip logic, section 4 | new |

2. **The template is a normal timeline file**, `content/presentation/timelines/ultimate_template.tres`, mapped in `defaults.tres` for `ultimate_melee` and `ultimate_ranged`.

3. **A per-hero override** is a small resource, for example `content/presentation/ultimates/welt.tres`:

```gdscript
# Sketch only (guess at the final shape). A Resource in game/content_types/.
class_name UltimateOverride
extends Resource
@export var template: MoveTimeline            # usually ultimate_template.tres
@export var face_shot: CameraShot             # where the close-up camera stands
@export var windup_shot: StringName = &"ult_orbit"
@export var accent: Color                     # banner, lines, flash tint
@export var voice: StringName                 # AudioHub key, e.g. &"welt_ult_cast"
@export var big_effect: StringName            # effect key for the hit
@export var add_cues: Array[TimelineCue] = [] # extra cues on top of the template
@export var drop_kinds: Array[StringName] = [] # template cue kinds to leave out, e.g. [&"wipe"]
@export var beat_shift: Dictionary = {}       # beat name -> frames to move it
```

`CuePlayer.timeline_for()` would build the timeline for one ultimate as: template cues, minus `drop_kinds`, shifted by `beat_shift`, plus `add_cues`, with the hero's hit marks as contact frames (it already maps clip time through `contact_times`). Every number stays in `content/*.tres`, as the project rule asks.

Why not one full timeline per hero: 7 beats × about 15 cues per hero would be copied and drift apart, and a fix to the template would have to be made in every file (guess). HSR copies its step lists per hero (verified [S1], each ability JSON repeats them), and its timings drift: the same step sits at 0.80, 0.86 or 0.98 for no visible reason, which is what copying produces (guess).

---

## 3. Godot 4.8 recipes, each tested in scratch

All of these ran together as one 6-second test ultimate in the scratch project on Godot 4.8-stable (verified [S3]); APIs were checked in the 4.8 class reference [S2]. Measured results are in the table; the code is in Appendix A.

| Recipe | Godot pieces | Result in the test |
|---|---|---|
| 3.1 HUD fade and music duck | `Tween` on `Control.modulate:a`; `tween_method` calling `AudioServer.set_bus_volume_db` | HUD alpha 0.00 after 0.2 s; Music bus −12.00 dB after 0.3 s; both back to 1.00 and 0.00 dB on return |
| 3.2 Letterbox bars | two `ColorRect` on a `CanvasLayer`, tween `size:y` and `position:y` | bars 62 px (11.5 % of 540) in 0.25 s, back to 0 on return |
| 3.3 Scene dim | tween `DirectionalLight3D.light_energy` to 0.35 of normal | 1.2 → 0.42 → 1.2, matches HSR's median 0.35 |
| 3.4 Background wipe | `canvas_item` shader on a full-screen `ColorRect`, `progress` 0 to 1 | covered the screen in 0.15 s; swap stage behind it; reveal in 0.15 s. Gotcha: hide the rect when idle, at `progress` 0 one corner still shows |
| 3.5 Face cut-in with parallax | `SubViewport` with its own `Camera3D` in the same world, shown by a `TextureRect`; a coloured slanted panel behind it; panel and picture tweened at different speeds | live 3D close-up of the hero's face on a tilted yellow panel; works because a `SubViewport` without `own_world_3d` draws the parent's world |
| 3.6 Speed lines behind the hero | the repo's own `vfx_overlay.gdshader` on a `CanvasLayer` with `layer = -1`, and `Environment.background_mode = BG_CANVAS`, `background_canvas_max_layer = -1` | lines drawn **behind** the 3D hero (on a normal overlay they cross the hero's body). Matches HSR's dark-void close-ups in `ref-02` |
| 3.7 Per-target slow motion | `AnimationPlayer.speed_scale = 0.2` on the targets only | target animation advanced 0.240 s during a 1.2 s orbit (expected 0.24) while the hero and camera ran at full speed |
| 3.8 Camera orbit | `Path3D` with a `Curve3D` arc around the hero, `PathFollow3D.progress_ratio` tweened 0 to 1, camera copies its position and `look_at`s the hero | smooth 135° swoop in 1.2 s, sine ease |
| 3.9 Stage hide | `visible = false` on the arena node plus `Environment.background_color` swap, done under the wipe | no pop visible because the wipe covered it |
| 3.10 Global time dilation | `Engine.time_scale` | at 0.25, a 0.5 s timer took 2015 ms; with `create_timer(0.5, true, false, true)` (ignore time scale) 505 ms; a tween with `set_ignore_time_scale(true)` 487 ms |
| 3.11 Skip to end | `Tween.custom_step(100.0)` on the sequence tween; `AnimationPlayer.seek(end, true)` | all callbacks reached, final values applied, in 0 ms; `seek(0.5, true)` put the key value 0.600 in place at once |

Screenshots of each beat were checked by eye in scratch and not added to the repo.

Notes that matter for our code:

- **`Engine.time_scale` is the battle clock's job.** `BattleClock` is the only writer of `Engine.time_scale` and `AudioServer.playback_speed_scale` (verified [S4]). So for slow motion use per-target `speed_scale` (3.7), like HSR's `TargetTimeSlow`, and leave global time to the clock. The 4.8 docs say `Engine.time_scale` affects `Timer`, `SceneTreeTimer` and `_process` delta but "does not affect audio playback speed" (verified [S2]); `BattleClock` handles audio itself.
- **Which timers follow 2x.** `effects_player.gd` uses `get_tree().create_timer(t, true, false, false)` (verified [S4]): those follow `Engine.time_scale`, so 2x speed already shortens the existing cinematic. Keep that: cinematic timers must follow the clock, so that 2x and pause work, unlike 3.10's "ignore" option.
- **CanvasLayer order.** "Lower values are drawn behind higher values" (verified [S2]). A layer below 0 is drawn behind 3D only with `BG_CANVAS`; any other `CanvasLayer` draws over the 3D scene.
- **2D portrait instead of a live close-up.** A `TextureRect` with a drawn portrait works the same way as 3.5 and costs nothing at run time. The `ref-02` stills show HSR uses live 3D close-ups (verified by looking at `docs/art/reference/ref-02-hsr-ult-cutin*.png` [S5]), so 3D is closer to the target and needs no drawing.

---

## 4. Under 6 seconds, skippable, without touching the simulation

### 4.1 Why skipping is safe here

The simulation resolves the whole action before anything is shown: `battle.gd` `_play(events)` receives the finished `BattleEvent` list and awaits `_present(ev)` for each one (verified [S4], line 981). The HP, deaths and turn order are already decided. A cinematic is only presentation, so cutting it short cannot change the battle, as long as the skip still **applies the end state of every remaining event** (damage numbers, HP bars, deaths). The existing `fast` path already does this for autoplay (verified [S4]).

### 4.2 Keeping it short

| Way | What it gives | Cost | Risk |
|---|---|---|---|
| A. Trim each clip to fit 6 s (as done for Welt, 3.4 s) | Exact length control | Pipeline work per hero | Lost wind-up drama |
| B. Template beats with fixed budget, clip plays inside beat 4 at `speed_scale` 1.0 to 1.3 | One budget for all heroes | Small | Fast clips look rushed above ~1.3x (guess) |
| C. Full ultimate the first time in a battle, a 2 s short version after that | HSR-level drama once, quick repeats | One extra cue list per template (`short` variant) | Players may want the full one (make it a setting) |
| D. 2x speed (`BattleClock.set_speed(2.0)`) | Halves everything, HSR's answer | None, exists | Music and voice pitch up with it, since the clock sets audio speed too (guess from [S4]) |

Recommended: B plus C, with D available (guess, reason: B keeps every hero in budget without per-hero trimming, C fixes the biggest complaint about long ultimates, and D is already built).

### 4.3 Skip design

1. **Input:** tap or hold confirm during an ultimate (target.md says "hold/tap" [S5]).
2. **Skip:** jump to the cue marked `skip_to` (start of beat 6, impact hold). Kill pending cue timers, run every cue between now and `skip_to` with an `instant` flag (HUD stays hidden, stage stays hidden, effects not spawned), fire the remaining hit events through the normal fast path, then play beats 6 and 7 normally (0.8 s) so the return is clean. Tested pieces: 3.11 (`custom_step`, `seek`).
3. **Guard:** the existing `_cine_id` counter in `effects_player.gd` (verified [S4]) is the pattern: any late callback checks the id and does nothing if a skip moved on.
4. **Fast-forward:** hold to play at 2x through `BattleClock.set_speed()`, release to go back to 1x.

---

## 5. Cheap fallback for heroes without a special animation

| Option | What it gives | Cost per hero | Risk |
|---|---|---|---|
| A. Template beats around a stock clip (heavy attack or skill) | Same takeover, close-up, wipe, hit and return; only beat 4 is plain | 0 (one `UltimateOverride` with defaults) | Same motion as the heavy attack |
| B. A plus a 2D end card (P5 style) | A memorable last frame | One drawn or rendered image | Art time |
| C. "Non-cinematic" version (GBVS style): no takeover, just a big effect and hit-stop | Fastest | 0 | Feels like a normal attack |
| D. Freeze-frame pose: pick one strong frame of any clip, hold it with the face cut-in and speed lines | Reads as an anime ultimate pose | Pick one frame time | Can look stiff |

Recommended: **A, with D for beat 4 when the stock clip is weak** (guess, reason: costs nothing per hero, keeps every ultimate on the same template so a fix applies to all, and the face close-up plus backdrop carry most of the drama; HSR's own data shows the shared steps, not the clip, make the "ultimate" feel). Mydei already uses `Ani_Skill02` for his ultimate (verified [S4], his `Skill03` is a seated pose), so this is the path he would take. C stays as the short or fast-forward version.

---

## 6. Recommendation and first implementation plan

### 6.1 Options for the whole system

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| 1. Keep `ultimate_cinematic()` and grow it with more hard-coded steps | Quick first win | 1 evening | Stays code, not data; per-hero changes need code; can't be tuned in the cue strip |
| 2. **Template timeline plus per-hero override on the existing cue player** | Data-driven, tunable in rehearsal, matches HSR's split | 3 to 4 evenings | Needs new cue kinds and camera shots |
| 3. Godot `AnimationPlayer` scene per ultimate, with method tracks | Visual editing in the Godot editor | 1 evening per hero after the system | Per-hero files, two timing systems (cue player and animation), hard to keep in budget |
| 4. Export HSR's per-hero camera Timeline assets and replay them | Exact HSR camera paths | Unknown; needs AnimeStudio work | Untested; Unity Cinemachine data may not map to Godot (guess) |

**Recommendation: option 2.** Reason: it reuses the cue player, timelines, rehearsal mode and F10 panel the owner already tunes with; it keeps numbers in `content/`; one template covers every hero including those without special clips; and it is the same structure HSR uses (verified [S1]). Option 4 is a later bonus for heroes whose camera we want exactly.

### 6.2 Plan using only the cue player and camera director

Each step is small, tested and visible in rehearsal. Times are my estimate for an owner working with Claude Code (guess).

1. **Run ultimates on cues (about 2 h).** Remove the party-ultimate `return null` in `CuePlayer.timeline_for()` and the `_load_marks` skip in `battle.gd`. Make `ultimate_template.tres` with today's behaviour as cues and map `ultimate_melee` / `ultimate_ranged` in `defaults.tres`. Add cue kinds `hud`, `overlay`, `banner`, `duck` that call the existing `hide_hud()`, the `_cine_rect` overlay, the banner and `set_ducked()`. Check with `--rehearse=welt --rehearse-move=ultimate`.
2. **Takeover pieces (about 3 h).** Cue kinds `letterbox`, `dim`, `stage`, `wipe` (recipes 3.2, 3.3, 3.4, 3.9), and a duck fade instead of the step in `AudioHub.apply_volumes`.
3. **Speed lines behind the hero (about 1 h).** Second copy of the overlay on a `CanvasLayer` at −1 with `BG_CANVAS` during beats 2 to 5 (recipe 3.6). Note: our arena may use a sky or colour background; switch the mode only during the cinematic.
4. **Camera shots (about 3 h, coordinate with brief 11).** Add `ult_face`, `ult_low` and `ult_orbit` to `CameraRig`. Allow a front-facing shot (either allow negative `back` or add a `yaw` option to `CameraShot`), and an orbit (a `yaw_sweep` in degrees over `blend_time`, or the `Path3D` of recipe 3.8). Fire them with the existing `camera_shot` cue.
5. **Face cut-in (about 3 h).** `cutin` cue: a `SubViewport` close-up on a slanted panel with parallax (recipe 3.5); face camera offset from the override. A voice line via an `sfx` cue with the hero's voice key.
6. **Per-target slow motion and impact hold (about 1 h).** `slow` cue on the targets' `AnimationPlayer.speed_scale`, default 0.2 for 1 s (recipe 3.7). Coordinate with brief 10, which covers hit-stop.
7. **Override resource and skip (about 4 h).** `UltimateOverride` (section 2.2), the `skip_to` cue and skip input (section 4.3), the short repeat variant (option C in 4.2).
8. **Fallback check (about 1 h).** Give Mydei an override with defaults only; confirm a full ultimate with no special clip.

Total about 18 h, three or four evenings (guess). Steps 1 and 2 alone give HSR's core look: HUD gone, bars, dim, wipe, arena gone, clean return.

### 6.3 What to try first

Step 1, about 2 hours: it turns today's code into cues without changing what the player sees, so nothing can look worse, and every later step is then a cue added in a data file.

---

## 7. Trade-offs, limits and what I could not check

- **Beat timings for Genshin, GBVS, P5 and HI3 are not measured.** Video download is blocked here. Their sections give structure from wikis (reported), not timings. Section 1.7 gives a tested script for the owner's own recordings.
- **HSR seconds are estimated.** The data gives normalized times; turning them into seconds assumes the `Skill03` state is the whole ~8 s clip (guess). The step order and counts are verified.
- **HSR's camera paths are in Unity Timeline assets**, not in the JSON. I did not export them (option 4 untested).
- **GDC talk on Guilty Gear Xrd's cinematic supers** (Motomura, GDC 2015 [S14]) is the best first-party talk on this topic; its slides on `www.ggxrd.com` returned 403 here, so I could not read it.
- **Performance:** the face `SubViewport` renders the scene a second time while it is visible (about 1 s). Fine on desktop (guess); keep it at 512×256 or smaller and set `render_target_update_mode` to `UPDATE_DISABLED` when hidden.
- **Audio speed at 2x:** `BattleClock` also sets `AudioServer.playback_speed_scale`, so music and voice speed up during fast-forward (verified [S4]); this may sound odd for voice lines (guess).
- **Overlaps:** brief 10 (hit-stop, impact frames) owns the impact hold feel; brief 11 (camera) owns the camera shot changes in step 4; brief 05 (effects) owns building the level 5 effects themselves (light pillars, shattering barriers), which this template only triggers. `docs/specs/07-golden-stage.md` puts 2x speed and ultimate skip in its phase D, so step 7 of the plan belongs there (verified [S5]).
- Every Godot claim applies to 4.8-stable; `BG_CANVAS`, `custom_step`, `set_ignore_time_scale` and `create_timer`'s fourth argument exist in 4.8 (verified [S2]).

---

## 8. Sources (all read 2026-12-14 unless noted)

- **[S1]** TurnBasedGameData (HSR game data dump), GitLab `Dimbreath/turnbasedgamedata`, commit `957e082a26122ad5a9f41d7b7746a363c7fcef25` (2026-12-01, build OSPRODWin4.7.0): `Config/ConfigAbility/Avatar/Avatar_*_Ability.json`, `Config/ConfigAbility/Avatar/Camera/Avatar_*_Camera.json`, English text map. https://gitlab.com/Dimbreath/turnbasedgamedata (primary game data; read with my own scripts).
- **[S2]** Godot 4.8-stable class reference, `doc/classes/` at tag `4.8-stable` (commit `6b1d9928daae3867beddb1110a99468b4b09cf34`): `Environment.xml` (`BG_CANVAS`, `background_canvas_max_layer`), `Tween.xml` (`custom_step`, `set_ignore_time_scale`), `Engine.xml` (`time_scale`), `SceneTree.xml` (`create_timer`), `AnimationPlayer.xml` (`seek`, `speed_scale`), `SubViewport.xml`, `AudioServer.xml`, `PathFollow3D.xml`, `CanvasLayer.xml`. https://github.com/godotengine/godot/tree/4.8-stable/doc/classes
- **[S3]** My scratch tests in Godot 4.8-stable (`Godot_v4.8-stable_linux.x86_64`, `--version` 4.8.stable.official.6b1d9928d), Forward+ on Vulkan llvmpipe under `xvfb-run`; code in Appendix A. Not in the repo.
- **[S4]** This repo at `b11a3e6`: `game/battle/effects_player.gd`, `game/battle/vfx_overlay.gdshader`, `game/battle/battle.gd`, `game/battle/cue_player.gd`, `game/battle/camera_director.gd`, `game/battle/battle_clock.gd`, `game/battle/battle_hud.gd`, `game/battle/README.md`, `game/content_types/camera_shot.gd`, `camera_rig.gd`, `timeline_cue.gd`, `timeline_set.gd`, `game/audio/audio_hub.gd`, `content/presentation/vfx.tres`, `content/presentation/timelines/`, `content/audio/audio.tres`, `content/skins/welt_default.tres`, `content/clip_marks/welt.tres`, `pipeline/welt/joins.json`, `tests/integration/test_battle_hud.gd`.
- **[S5]** This repo: `docs/art/target.md`, `docs/art/reference/ref-02-hsr-ult-cutin*.png`, `docs/specs/07-golden-stage.md`, `docs/polish-checklist.md`.
- **[S6]** This repo: `docs/pipeline/welt-journey.md`, `docs/pipeline/archer-journey.md`, `docs/handoffs/welt.md`, `pipeline/welt/manifest.json`.
- **[S7]** Spieltimes, "Honkai: Star Rail | Can You Skip the Ultimate Battle Animation?", 2023-04-27. https://www.spieltimes.io/news/honkai-star-rail-skip-ultimate-battle-animation (secondary).
- **[S8]** AnimeGameData (Genshin game data dump), checked 2026-12-13 for burst ability files; names are obfuscated. https://gitlab.com/Dimbreath/AnimeGameData, commit `433284d` (primary data, not usable for this).
- **[S9]** KQM Theorycrafting Library, Keqing evidence page (user submission 2020-12-15, "Starward Sword 125 Frames"), stored copy retrieved 2026-12-13. https://library.keqingmains.com/evidence/characters/electro/keqing (secondary).
- **[S10]** KQM Theorycrafting Library, "Frames". https://library.keqingmains.com/combat-mechanics/frames (secondary).
- **[S11]** Dustloop Wiki, GBVSR Katalina, stored copy. https://www.dustloop.com/w/GBVSR/Katalina (secondary).
- **[S12]** Megami Tensei Wiki, "All-Out Attack", stored copy retrieved 2026-12-13. https://megatenwiki.com/wiki/All-Out_Attack (secondary).
- **[S13]** Houkai Impact 3rd Wiki, "Combat system" (revision 8887). https://houkai3rd.fandom.com/wiki/Combat_system?oldid=8887 (secondary).
- **[S14]** Junya C. Motomura, "GuiltyGearXrd's Art Style: The X Factor Between 2D and 3D", GDC 2015. https://gdcvault.com/play/1022031/GuiltyGearXrd-s-Art-Style-The (pointer only; slides not readable from here).

---

## Appendix A: scratch test code (Godot 4.8, not in the repo)

The wipe shader (recipe 3.4):

```glsl
shader_type canvas_item;
// Diagonal wipe that covers the screen with a flat colour. progress 0..1.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float softness = 0.05;
uniform float angle = 0.35;
uniform vec4 color : source_color = vec4(0.05, 0.05, 0.12, 1.0);
void fragment() {
	vec2 d = vec2(cos(angle), sin(angle));
	float p = dot(UV - 0.5, d) + 0.5;
	float edge = progress * (1.0 + softness) - softness;
	COLOR = vec4(color.rgb, color.a * smoothstep(edge + softness, edge, p));
}
```

The main pieces of the test ultimate (cut from the full 270-line script; `hud`, `bars`, `sun`, `cam`, `stage`, `env`, `enemy_anim`, `orbit_follow`, `cutin_back`, `cutin_rect` built in `_ready`):

```gdscript
# 3.1-3.3 takeover: HUD out, letterbox in, music duck, light dim
var tw := create_tween().set_parallel(true)
tw.tween_property(hud, "modulate:a", 0.0, 0.2)
tw.tween_property(bars[0], "size:y", 62.0, 0.25)
tw.tween_property(bars[1], "size:y", 62.0, 0.25)
tw.tween_property(bars[1], "position:y", 540.0 - 62.0, 0.25)
tw.tween_method(func(db): AudioServer.set_bus_volume_db(music_bus, db), 0.0, -12.0, 0.3)
tw.tween_property(sun, "light_energy", 1.2 * 0.35, 0.35)
await tw.finished

# 3.5 face cut-in: a SubViewport with its own Camera3D draws the same world
var vp := SubViewport.new(); vp.size = Vector2i(512, 256)
vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
add_child(vp)
var face_cam := Camera3D.new(); face_cam.fov = 30; vp.add_child(face_cam)
face_cam.position = head + Vector3(0.3, 0.0, 1.6); face_cam.look_at(head)
cutin_rect.texture = vp.get_texture()
# parallax: panel and face slide in, then drift at different speeds
var tw2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
tw2.tween_property(cutin_back, "position:x", -70.0, 0.25)
tw2.tween_property(cutin_rect, "position:x", 360.0, 0.32)

# 3.6 speed lines BEHIND the 3D hero
var back := CanvasLayer.new(); back.layer = -1; add_child(back)   # holds the vfx_overlay ColorRect
env.background_mode = Environment.BG_CANVAS
env.background_canvas_max_layer = -1

# 3.7 per-target slow motion, 3.8 orbit on a Path3D
enemy_anim.speed_scale = 0.2
var tw4 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
tw4.tween_property(orbit_follow, "progress_ratio", 1.0, 1.2)
tw4.parallel().tween_method(func(_v):
	cam.global_position = orbit_follow.global_position
	cam.look_at(hero_chest), 0.0, 1.0, 1.2)

# 3.11 skip: jump a whole sequence tween to its end, callbacks included
sequence_tween.custom_step(100.0)
anim_player.seek(clip_end, true)
```

Run command used: `xvfb-run -a /path/Godot_v4.8-stable_linux.x86_64 --rendering-driver vulkan --path proto` (add `--write-movie out.avi --fixed-fps 30` to record a video for `beats.sh`).
