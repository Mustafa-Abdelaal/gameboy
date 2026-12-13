# Spec 07: the golden stage (phase B, make the battle tunable)

> **Read this first.** Phase B turns the battle from "code decides every timing" into "data decides, the owner tunes by playing". It is built as six jobs, one fresh `implementer` session each, in the order below. Jobs 1 to 3 are enough to start phase C (one perfect attack).

Written 2026-12-13 by the Opus planning session. Inputs: `docs/art/target.md` (the owner's art target, pace budget and the sword-slash beat sheet), `docs/polish-checklist.md`, `game/battle/README.md`, and a read of `game/battle/battle.gd` (2,179 lines).

## The story in one paragraph

Today a basic attack plays like this: `battle.gd` gets the attack's events from the sim, starts the attacker's clip, slides the attacker toward the target, waits for the clip's hit mark, then fires the number, sparks, shake and flash all at once. Every timing is spread across `battle.gd`, `effects_player.gd` and `combatant_view.gd`, and there is no way to watch it slowly or play it again. The owner's beat sheet describes an attack as beats on a 30-frames-per-second clock (wind-up, travel, contact, hold, reaction, return, plus a camera track). Phase B makes that beat sheet a real data file the game plays, and gives the owner slow motion, replay and sliders to tune it.

## Decisions made in this session

Each was decided here; all are reversible.

1. **A move's timeline is a custom Resource, not an AnimationPlayer track.** The roadmap first said "AnimationPlayer with call-method tracks". A custom `MoveTimeline` resource is better here: it lives in `content/` like every other number, the content validator can check it, F9 reloads it, and in-game sliders can edit it live. An AnimationPlayer's method tracks don't preview in the editor anyway, and the owner tunes by playing, not in the editor. To make up for the missing editor view, rehearsal mode draws a timeline strip with a playhead (job 3).
2. **Every cue is timed from the contact frame.** The character's clip decides when contact happens in real time (its hit mark in `content/clip_marks/`). Cues before contact (wind-up, travel) count backwards from it, cues after it (hold, reaction, return) count forwards. So a HoYoverse clip with contact at 0.42 s and a mannequin clip with contact at 0.30 s can share one timeline. A move without a hit mark uses the timeline's own contact frame.
3. **Frames, at 30 per second,** are the unit for every timeline and feedback number, because that is how the owner writes beat sheets. Code converts to seconds.
4. **One hit-stop system: freeze the bodies, not the world.** Today there are two: `EffectsPlayer.hit_stop()` slows the whole engine (`Engine.time_scale`), and `CombatantView._hit_stop()` pauses one model's AnimationPlayer on a real-time timer. The art target says the characters hold their poses while the impact effects keep expanding, so the second idea wins: hit-stop pauses the attacker's and the target's AnimationPlayers and their movement tweens, while VFX, camera shake and numbers keep running. It runs on game time, so slow motion stretches it too. The engine-wide version goes, including the ultimate's freeze-frame, which becomes a body freeze plus a flash.
5. **One owner of game speed.** A new `BattleClock` is the only code that sets `Engine.time_scale`. It multiplies the debug slow motion (1, 0.25, 0.1), battle speed (1x, 2x later, autoplay's fast mode) and pause. Sound follows it (`AudioServer.playback_speed_scale`) so sync can be judged in slow motion.
6. **"Replay last action" becomes rehearsal mode.** Rewinding a live battle would need a copy of the whole sim. Instead, rehearsal mode starts a small fixed battle (one hero, one training enemy, same seed every time) and plays one chosen move on a key press; R plays it again from the same start. Every replay is identical, which is what tuning needs. It also replaces the `TMP_MOVE` environment hack the model session added to `battle.gd` for testing Welt's moves.
7. **New code goes beside the old path, not instead of it.** A move uses the new cue player only when a timeline exists for it. Phase B ships one timeline (basic melee). Everything else (guns, multi-hit, ultimates, assists, support, boss) keeps today's code until phase D copies the timeline to them. This keeps the frozen systems working.
8. **Phantom Camera is not used.** The camera needs a handful of named shots, eased blends, a sway and a shake. A small `CameraDirector` node of our own is less to learn than an addon, and `BattleCamera`'s tested maths already does the framing.

## The jobs, in order

Each job is one `implementer` session (Sonnet), about 40 to 60 turns. They run one after another because they all touch `battle.gd`. Every job ends with `tools/verify.sh` (only the failures listed in `docs/STATE.md` as known may remain), one capture for `visual-qa` if something on screen changed, a commit of its own files only, and one line in `docs/STATE.md`.

### Job 1: the battle clock and one hit-stop

What the owner gets: keys to slow the battle down, pause it and step it one frame at a time, in any battle.

- New `game/battle/battle_clock.gd` (`BattleClock`, a Node the battle owns): factors for slow motion, speed and pause; the only writer of `Engine.time_scale` and `AudioServer.playback_speed_scale`. `battle.gd` `_set_fast()` goes through it.
- Debug keys (developer mode only, see `AnimationMapStore` for how developer mode is read): one key cycles slow motion 1, 0.25, 0.1; one pauses; one steps one frame (1/30 s of game time) while paused. A small corner label shows the current speed and "PAUSED".
- New data type `FeedbackLibrary` (`game/content_types/feedback_library.gd`, file `content/presentation/feedback.tres`): per hit tier (light, heavy, crit, kill, ultimate) the hit-stop in frames, and room for the shake numbers job 4 adds. Start values from the polish checklist: light 3, heavy 6, crit 8, kill 10, ultimate 8. Validator checks in `tools/validate_content.gd`.
- One hit-stop: freeze attacker and target bodies for the tier's frames, on game time. Remove `EffectsPlayer.hit_stop()` and its `Engine.time_scale` use, `EffectStyle.hitstop_time`, `BattlePresentationConfig.hitstop_time_scale`, and the real-time timer in `CombatantView._hit_stop()`; their callers use the new one. `MotionSmoothing.hit_stop_min_tier` may stay as the "which tiers freeze" switch if it is still useful; otherwise fold it into the library.
- Tests: the clock's sums (factors multiply, pause is zero, step gives one frame) as a plain class test.
- Done-check: in a normal battle, the slow-motion key makes everything slower including sound, the pause key freezes it, the step key advances one frame, and a heavy hit freezes both bodies while the sparks keep moving (check in a capture taken during a hit-stop).

### Job 2: rehearsal mode

What the owner gets: a practice room where one key plays one move and R plays it again, identically.

- Started with `--rehearse=<hero_id>` (user arg) and from a developer-mode entry on the main menu. One hero against one training enemy from `content/encounters/rehearsal.tres` (a sturdy enemy that never dies and never acts; give it huge HP and skip its turns through the sim's existing ways, no new sim rules). Fixed seed.
- Keys: 1 basic, 2 light, 3 heavy, 4 ultimate (energy filled first), R replays the last one. Each press rebuilds the battle from the same start (`restart()` path), so the replay is identical. HP and energy reset every time.
- Remove the `TMP_MOVE` / `# TEMP-HACK` lines from `battle.gd` (the model session's test hack; rehearsal mode replaces it). Tell the owner in the report so the model session knows.
- Works with job 1's keys (slow motion and stepping during a rehearsed move).
- Done-check: `--rehearse=welt`, press 1 three times: the three plays look the same frame for frame (two captures at the same frame count match).

### Job 3: the move timeline and the cue player

What the owner gets: the basic attack plays from a data file shaped like the beat sheet, and rehearsal mode shows a timeline strip with a playhead.

- New types in `game/content_types/`: `MoveTimeline` (fps = 30, `contact_frame`, a list of beats and a list of cues) and `TimelineCue` (frame relative to contact, kind, scope, a few typed params). Beats are named spans (wind-up, travel, contact, hold, reaction, return) used for the travel dash and the strip; cues are the things that fire.
- Cue kinds for now: `camera_shot` (a shot name; until job 4, the current framing), `travel` (dash toward the target, ease name), `return` (walk back), `hitstop` (tier), `shake` (tier), `vfx` (an existing EffectsPlayer effect by name), `sfx` (a sound key), `flash` (target flash), `react` (target's hit clip by tier, plus a push-back distance), `number` (damage number and bars). Unknown kinds are ignored with a warning so later kinds don't break old files.
- Cue scope: `move` (once), `each_hit` (at every hit's contact), `last_hit` (only the final hit, for the "last hit is biggest" rule).
- Which timeline a move uses: the skin's override for that move id if it has one, else a default per archetype (`kind` plus `delivery`, for example `basic_melee`) from `content/presentation/timelines/defaults.tres`. No timeline found means the old code path.
- New `game/battle/cue_player.gd` (`CuePlayer`, a Node): given the action's event and its damage events, it starts the clip, works out the real time of each contact from the hit marks, and fires each cue at the right moment on game time (so slow motion and hit-stop stretch it). `battle.gd` hands `ACTION_USED` and the matching `DAMAGE_DEALT` events to it when a timeline exists. The old `_lunge` / `_wait_for_mark` / `_marked_hit` path stays for everything else.
- First file: `content/presentation/timelines/basic_melee.tres`, from the owner's sword-slash beat sheet in `docs/art/target.md`: contact at frame 12, wind-up 0 to 6, travel 6 to 12, hold 12 to 15 (light hit-stop), reaction 15 to 27, return 27 to 48, plus the existing slash VFX and sounds at contact. New effects (impact frame, dust ring, squash and stretch) are phase C, not this job.
- Rehearsal strip: a thin bar at the bottom in rehearsal mode: beats as coloured blocks with names, cue ticks, a playhead that moves on game time (so it crawls in slow motion and stops in pause).
- Tests: cue timing maths (contact from marks, frames to seconds, scopes on a three-hit move) as plain class tests.
- Done-check: Welt's basic attack in rehearsal plays through the cue player; at 0.1x the strip's playhead reaches the contact block exactly when the blow lands; editing a cue's frame in `basic_melee.tres` and pressing F9 changes the timing.

### Job 4: the camera director

What the owner gets: the camera style from the art target (over-the-shoulder low three-quarter with a slight roll, breathing sway, eased blends, tiered shake and field-of-view kicks), tunable as data.

- New `game/battle/camera_director.gd` (`CameraDirector`, a Node that owns the `Camera3D`): moves `_stage_camera`, `_stage_pick_camera`, `_stage_move_camera` and `_stage_cam_step` out of `battle.gd`. `BattleCamera`'s maths stays and gains roll.
- Named shots as data (`CameraShot` resources in `content/presentation/camera/`): `overview`, `actor_idle` (behind the hero, low, 5 degree roll), `target_pick` (leans toward the picked enemy, 5 to 10 degree roll), `attack_track`, `contact_punch`, `enemy_turn`. Each: framing numbers, roll, field of view, blend time and ease.
- Layers added on top of the current shot, in this order: breathing sway (slow, small), shake (smooth noise, a direction, decays fast; numbers per tier in `FeedbackLibrary`), field-of-view kick (widen on wind-up, snap tight on contact). `EffectsPlayer.shake()` and `camera_punch()` call the director instead of moving the camera themselves.
- The cue player's `camera_shot` and `shake` cues drive it.
- Done-check: captures of idle, target pick and a contact frame show the roll and framing; in rehearsal at 0.25x a light hit gives a small sideways jolt and a heavy one a bigger vertical rumble.

### Job 5: the tuning panel

What the owner gets: sliders in the running game for the numbers being tuned, and a Save button that writes them back to `content/`.

- A developer-mode panel (toggle key) in rehearsal mode: the current move's timeline cues (frame, tier, distances), the hit-stop and shake numbers of `FeedbackLibrary`, the camera shot being used. Changes apply on the next replay.
- Save writes the edited resources back to their `.tres` files with `ResourceSaver`, only in developer mode (same rule as `AnimationMapStore.save_map`).
- Done-check: change the light hit-stop from 3 to 6 frames with a slider, press R, see the longer freeze; press Save, `git diff content/presentation/feedback.tres` shows the 6.

### Job 6: the HUD as a scene

What the owner gets: the HUD can be restyled to the art target ("sleek modern tactical HUD") in the Godot editor instead of in code, and hidden in one call for the ultimate takeover.

- `_build_hud()` and the HUD parts of `battle.gd` move into `game/battle/battle_hud.tscn` with its own script. `battle.gd` talks to it through a few methods (set actor, show buttons, update pips, show target, hide all, show all). The existing small scenes (`hero_card`, `turn_rail`, `skill_pips` and so on) are reused, not rewritten.
- No restyle yet: same look, new structure. The restyle is phase D work.
- Done-check: a capture before and after look the same; `hide_all()` hides every HUD element in one call.

### Later, not phase B

- Boss presentation out of `battle.gd` (telegraph, break, phase cinematic): only when phase D touches the boss. The boss is frozen until then.
- Battle speed 2x and skipping the ultimate cut-in for the player (pace budget): phase D, the clock already supports it.

## Working alongside the model session

Another Claude session imports models and animations in this repo at the same time and has its own uncommitted files (including a test hack in `battle.gd` and edits to `content/characters/kiana.tres`, `content/endless/endless.tres`, `content/moves/ashbrand_basic.tres`). Rules for every job:

- Commit only your own files, by path. Never `git stash`, `git checkout --` or reset anything you didn't change.
- `battle.gd` has their uncommitted lines marked `# TEMP-HACK`. Until job 2 removes them, commit `battle.gd` without them: `grep -v "# TEMP-HACK" game/battle/battle.gd > /tmp/b.gd && git update-index --cacheinfo 100644,$(git hash-object -w /tmp/b.gd),game/battle/battle.gd`, check `git diff --cached --name-only` shows only your files, then `git commit` without paths.
- Known check failures, most likely caused by their unsaved work (as of 2026-12-13; the docs restructure touched no code): the import step errors on duplicate archer clip names (`Ani_Die`, `Ani_Skill01_Ready`, `Ani_State_Stun`); tests `test_tweak_hero_attack_in_data_raises_damage`, `test_autoplay_a_whole_endless_run_to_defeat` and `test_three_copies_merge_into_one_of_the_next_rank_and_the_pool_is_not_refilled` fail. Don't fix those; report any new failure.

## Bottom line

Six short jobs turn the attack into a beat-sheet file the owner can watch in slow motion, replay identically and tune with sliders; after the first three, phase C can start.
