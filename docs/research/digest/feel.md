# Digest: feel and camera

> **Read this first**
> This page boils five research results (cloth physics, impact frames and hit-stop, camera direction, ultimate cinematics, animation quality) down to a list of things to build, checked against the repo as it is today (2026-12-14).
> Main conclusion: do not add new tools. Turn on what is already built but switched off (clip blending, party ultimates on the cue player), fix a few numbers in `.tres` files, then add the missing pieces as small cue kinds on the existing cue player and camera director.
> One next step: remove `_anim.stop()` in `game/battle/combatant_view.gd` line 352 (about 1 hour). Every other feel item looks better on top of it.

Words used here. **Cue player**: `game/battle/cue_player.gd`, which fires "at frame N, do this" lines from a move timeline. **Camera director**: `game/battle/camera_director.gd`, the only code that moves the battle camera. **Battle clock**: `game/battle/battle_clock.gd`, the only code that writes the game speed. **Hit-stop**: the short freeze when a hit lands. **Rehearsal mode**: the practice room started with `--rehearse=welt`, where you replay one move with R and slow it with F6. **Spring bones**: Godot's `SpringBoneSimulator3D`, which makes coat tails swing.

## 1. Build items

Sizes are hours of work for an agent plus a look. Kinds: QUICK WIN (known small fix), BUILD (its own session), OWNER STEP (only the owner's PC or eye can do it). "Writer's judgement" means I added it; the research results did not.

| Name | What it does and why it matters | Files or tools | Depends on | Size | Kind |
|---|---|---|---|---|---|
| Turn on clip blending | Every attack and hit snaps into its clip (jumps of 35 to 78 degrees in one frame) because `_anim.stop()` cancels the blend times already set in `motion_smoothing.tres`. Dropping it turns the existing blends on. A repeated clip restarts with `play()` then `seek(0.0, false)`. | `game/battle/combatant_view.gd` (`_play_clip`) | none | 1 | QUICK WIN |
| Retune blend times | Set the blend lengths per kind of move to the table in result 13 (attack 0.10 to 0.12 s, hit 0.06 s, back to idle 0.25 to 0.35 s, defeat 0.15 to 0.2 s). | `content/animation_map/motion_smoothing.tres` | Turn on clip blending | 1.5 | QUICK WIN |
| "Blend really happens" test | One test that plays idle then attack and fails if one frame jumps more than 30 degrees. It would have caught the `stop()` bug. | `tests/`, `tools/anim/qa_library.gd` | Turn on clip blending | 2 | BUILD |
| Welt coat tail colliders | The coat tail goes through Welt's back (10.8 cm deep) when he dashes back, because his cloth file has no body shapes. Add hips, torso and two thigh capsules and a tip length of 0.16. | `content/presentation/welt_cloth.tres` | none | 0.5 | QUICK WIN |
| Spring bone centre, wind and reset | Add a "simulate relative to the character" setting (calms the whip when the whole body dashes), an optional wind vector, the bone direction for the extended tip, and `reset()` after `place()`. | `game/content_types/skirt_physics_data.gd`, `game/battle/combatant_view.gd` (`_add_skirt_physics`, `place`), `tests/` | Welt coat tail colliders | 2 | BUILD |
| One clock for clip and cloth | Today hit-stop sets the clip speed to 0, but the cloth keeps swinging through the freeze (31 cm in 0.2 s). Drive the `AnimationPlayer` and the skeleton by hand from one per-fighter time factor (0 while frozen, 0.2 for a slowed target). Also gives correct per-target slow motion. | `game/battle/combatant_view.gd` (`freeze_body`, new time factor) | Turn on clip blending | 4 | BUILD |
| Pure white hit flash | The body flash is 60 percent white, so it reads pale. Move the 0.6 out of code into content and use 1.0 for heavy hits and up, with hold and fade frames per tier. | `game/battle/combatant_view.gd` line 602, `content/presentation/feedback.tres`, `content/presentation/battle_presentation.tres` | none | 0.5 | QUICK WIN |
| Victim shake during hit-stop | The hit fighter jitters sideways while frozen and the attacker holds still (Sakurai's main trick). | `game/battle/combatant_view.gd`, `content/presentation/feedback.tres` | One clock for clip and cloth (optional) | 1 | BUILD |
| One shake budget | One heavy hit can stack three shakes. Make the camera shake one capped "trauma" value (shake grows with its square), mostly rotation, and stop the second camera punch when a timeline already shakes. | `game/battle/camera_director.gd`, `game/battle/effects_player.gd` (`_anime_hit`, `camera_punch`), `content/presentation/feedback.tres`, `camera_rig.tres` | none | 3 | BUILD |
| Squash and knockback | Imported models get no squash, recoil or push-back on a hit (only the placeholder capsules do). A tween on the whole body, held by hit-stop. | `game/battle/combatant_view.gd`, `content/presentation/feedback.tres` | none | 2 | BUILD |
| Stencil impact frame | One or two frames where fighters turn solid ink on a bright paper with radial lines, on crit, kill and ultimate finishers. Built from two full-screen quads and the stencil buffer. | new shader files in `game/battle/`, fighter materials, `game/content_types/timeline_cue.gd` (new `impact` kind), `feedback.tres` | Pure white hit flash (shares the tier fields) | 4 scratch, then 4 | BUILD |
| Flash and impact-frame off switch | A setting that turns screen flashes and impact frames off, and a rule of at most one impact frame per 0.33 s. | settings, `game/battle/effects_player.gd` | Stencil impact frame | 1 | BUILD |
| Move timelines for the other moves | Only `basic_melee` has a timeline (`content/presentation/timelines/defaults.tres`). Light, heavy, ranged and ultimate moves still run the old path, so hit-stop cues, shake cues and camera cues reach only one move type. Writer's judgement. | `content/presentation/timelines/` | none | 3 | BUILD |
| Camera move keys | A `camera_move` cue that plays a few keyframes held relative to the actor, with an orbit path so a swoop circles the hero instead of cutting through. Also turns the six hard-coded shot names into data. | new `CameraKey`, `CameraMove` in `game/content_types/`, `game/battle/camera_director.gd`, `game/content_types/camera_rig.gd` (`SHOT_NAMES`), `cue_player.gd`, `tools/validate_content.gd` | none | 7 | BUILD |
| Basic attack whip-pan | First use of the keys: a fast turn from actor to target, then the existing punch-in. | `content/presentation/timelines/basic_melee.tres`, a new `CameraMove` file | Camera move keys | 2 | BUILD |
| Framing test and HUD boxes as data | A test that projects every shot with 1, 3 and 5 enemies against the HUD boxes. Today 16 of 84 five-enemy framings put someone under the HUD or off screen. | `tests/unit/battle/test_battle_camera.gd`, new HUD-box resource under `content/presentation/` | none | 3 | BUILD |
| Judge the flatter idle framing | A candidate idle shot passes every limit but contradicts an older decision. | `content/presentation/camera/actor_idle.tres` | Framing test and HUD boxes as data | 0.5 | OWNER STEP |
| Party ultimates on the cue player | Remove the `return null` for party ultimates and the skipped hit marks, add `ultimate_template.tres` that copies today's behaviour as cues, and cue kinds `hud`, `overlay`, `banner`, `duck`. Nothing looks different yet. | `game/battle/cue_player.gd`, `game/battle/battle.gd`, `game/content_types/timeline_cue.gd`, `content/presentation/timelines/` | Move timelines for the other moves | 2 | BUILD |
| Ultimate takeover pieces | Letterbox bars, scene dim, arena hide, wipe, a music fade, and speed lines drawn behind the hero. | `cue_player.gd`, `game/battle/vfx_overlay.gdshader`, `game/audio/audio_hub.gd` | Party ultimates on the cue player | 4 | BUILD |
| Ultimate camera shots | Face close-up, orbit to a low-angle wide, as three camera moves. | new `CameraMove` files | Camera move keys, Party ultimates on the cue player | 4 | BUILD |
| Face cut-in | A live 3D close-up of the face on a slanted panel, plus the voice line. | `game/battle/` (new `SubViewport` panel), `cue_player.gd` | Party ultimates on the cue player | 3 | BUILD |
| Target slow motion and impact hold | A `slow` cue slows only the targets to 0.2 for about 1 s after the big hit. | `cue_player.gd` | One clock for clip and cloth, Party ultimates on the cue player | 1 | BUILD |
| Ultimate override file and skip | A small per-hero file over the shared template, a skip button, and a short repeat version. | new `UltimateOverride` in `game/content_types/` | all four ultimate items above | 4 | BUILD |
| Look-at head | Heads turn toward who they hit or who hits them, with limits. | `game/battle/combatant_view.gd` | Turn on clip blending | 4 | BUILD |
| Hit inertialization | A small modifier so hit reactions show on the impact frame without a snap. | new modifier in `game/battle/` | Turn on clip blending | 8 | BUILD |
| Start-snap and gap checks | Checks for start gap, first-frame spike and hit marks beyond the clip end. | `tools/anim/qa_library.gd` | none | 8 | BUILD |
| Time reference games | Record the owner's own play of the ultimates of a few games and run the `beats.sh` script from result 12 to get real beat timings. | owner's PC, `ffmpeg` | none | 2 | OWNER STEP |
| Tune the starting numbers | Every flash, impact-frame, shake and field-of-view number below is a guess. Tune in rehearsal mode (F9, R, F6). | `.tres` files above | the items being tuned | 2 each | OWNER STEP |

Left out on purpose: root motion and warping, foot IK, `AnimationTree`, ragdoll, Phantom Camera, a second spring add-on. The results say not yet.

## 2. How sure are we

For every item: what was checked, what is a guess, and the first check that proves or kills it. All starting numbers for flash length, impact frame length, shake size and field-of-view kick are the research writers' judgement, not published values. Hit-stop frame counts are the exception: they match published fighting-game ranges.

**Turn on clip blending.** Verified in Godot 4.8 source and by a scratch test: after `stop()` the first frame is 75.7 degrees from idle, without it 14.8 and still blending. Not watched on screen. First check: play Welt's basic attack and a hit before and after the edit; kill it if hit marks drift (the attacker's `AnimationPlayer` position drives `_wait_for_mark`, and a blend shows the old pose for 0.10 s, harmless while Welt's first mark is at 0.417 s).

**Retune blend times.** The gaps are measured, the suggested times are a guess from them. First check: all three characters in rehearsal, by eye.

**"Blend really happens" test.** Verified idea, code not written. First check: put `stop()` back and see the test fail.

**Welt coat tail colliders.** Measured on the real model in a scratch copy: poke-through fell from 10.8 to 0.5 cm. The capsule sizes were fitted to his skin weights. Nobody has looked at it on screen. Risk I see: the result says the tip needs the bone direction set when `end_bone_length` is above 0, but that setting is not in the data file yet. First check: change the file, run Skill01 and the dash back in a real battle; if the coat tail points the wrong way, set only the capsules and leave the tip at 0.

**Spring bone centre, wind and reset.** Centre "character" cut the largest swing from 87 to 58 cm (47 with colliders); verified by measurement. Wind and the cane collider were not tried. `reset()` after `place()` is a guess. First check: dash twice, compare the coat swing with and without the centre setting. Wind strength and sway rate must be data in the cloth `.tres`.

**One clock for clip and cloth.** Tested in a scratch rig: no cloth motion during a freeze, same momentum on resume. Not tested on Welt in the battle, and not with queued clips and `animation_finished` signals, which this battle uses. First check: freeze Welt for 12 frames and watch the coat; kill it if clip queueing or hit marks break.

**Pure white hit flash.** Alpha 0.6 at `combatant_view.gd:602` is confirmed; white at 1.0 tested in scratch. Hold and fade frame counts are a guess (light 1+2, heavy 2+3, crit 2+4). First check: one crit in rehearsal.

**Victim shake during hit-stop.** Tested: visible jitter in a scratch scene. Size (0.02 to 0.10 m) is a guess. One caution: the "no change in pixels" test had no spring bones, so Welt's coat will still move unless the one-clock item is done. First check: heavy hit on the dummy in slow motion.

**One shake budget.** The double stacking is confirmed in code (see section 4). The trauma maths is from a GDC talk (verified slides); the angles (4, 4, 6 degrees) and drain rate are guesses. First check: record the camera's total offset on a crit before and after; the new total should not be bigger than today's.

**Squash and knockback.** Whole-body squash tested on a skinned model; amounts (0.08 to 0.25) and distances are guesses. First check: Welt basic hit, watch the weapon and effects that hang under the squashed node.

**Stencil impact frame.** Built and rendered in 4.8 on a software GPU, silhouettes closest to the reference stills. Stencil is marked experimental in 4.8, timings are not from a real graphics card, and nothing was tried with Welt's real materials or with the AgX tonemap that result 09 proposes. Lengths (2 frames, 3 on an ultimate) are a guess. First check: scratch copy of the battle scene, show it on Welt's crit for 2 frames with AgX on. Kill it if white paper comes out grey or the stall on first show is over about 100 ms after warm-up.

**Flash and impact-frame off switch.** The three-flashes-per-second rule is a web accessibility rule, applied by analogy. First check: count flashes in the fastest multi-hit move.

**Move timelines for the other moves.** Read in the content folder today. No result tested it. First check: copy `basic_melee.tres` to a heavy move and run it in rehearsal.

**Camera move keys.** The key format compiled and the orbit stayed on its circle in 4.8 (verified); a straight blend through a 160 degree turn passed 0.52 m from the hero (verified). Shot numbers are guesses. First check: orbit test on one party slot in rehearsal; kill it if the layers (sway, shake, field-of-view kick) fight the keys.

**Basic attack whip-pan.** Numbers are guesses. Result 11 did not check whether Godot 4.8 has camera motion blur. First check: R in rehearsal on Welt basic, judge by eye.

**Framing test and HUD boxes as data.** The 68 of 84 count is measured in a scratch copy but the HUD boxes come from one screenshot, so approximate. First check: run the test on the real HUD boxes and see whether the same 16 fail.

**Judge the flatter idle framing.** Found by grid search, not by eye. It contradicts decision 003 (the camera behind the acting hero, framing numbers now out of date). First check: capture it with `tools/screenshot.sh`.

**Party ultimates on the cue player.** Pure refactor, nothing new visible. First check: `--rehearse=welt --rehearse-move=ultimate` looks the same as before.

**Ultimate takeover pieces.** Each recipe ran in a 4.8 scratch scene. The recipe's dim tweens a light, but the toon shader (result 06) turns engine ambient off, so the dim has to feed the toon uniforms too. First check: dim on Welt with the real stage.

**Ultimate camera shots.** Starting numbers are guesses, face height should come from the skin. First check: one face shot on Welt and one on Mydei, whose models differ in height.

**Face cut-in.** Ran in scratch. Second render of the scene for about 1 s. First check: frame time with the panel on, on the owner's PC.

**Target slow motion.** Tested on a scratch `AnimationPlayer`: advanced 0.240 s in a 1.2 s orbit as expected. Cloth ignores it unless the one-clock item is done. First check: slow targets in rehearsal, watch their coats.

**Ultimate override file and skip.** Skip pieces (`custom_step`, `seek`) tested. HSR beat timings are scaled from normalized times and assume an 8 s clip: a guess. First check: skip at three different moments and confirm HP, deaths and turn order match a full play.

**Look-at head.** Tested on Welt's rig: limits count from the clip's head pose, not the body. First check: a hit from the side, head stays under 60 degrees.

**Hit inertialization.** A 40-line scratch modifier cut the hit snap from 34.7 to 8.6 degrees with no measurable cost. Half-life 0.05 s is a guess. First check: compare with the plain 0.06 s blend; only build it if the blend feels late.

**Start-snap and gap checks.** Limits come from audit numbers on three characters (verified), the limits themselves are guesses. First check: run on the existing clips; the known bad ones (Welt `MazeSkill01`, Mydei `Die`) should warn.

**Time reference games, Tune the starting numbers.** Owner work. `beats.sh` was tested on a Godot recording; at threshold 0.08 it found six beats.

**Number rule check.** Everything below must live in `.tres`, not code: flash alpha and frames, shake and trauma settings, squash, knockback, impact lengths, wind and its sway, blend times, inertialization half-life, look-at limits, camera key values, slow motion amounts. The sketches in results 10, 11 and 12 follow this, but two proposals risk it: the flash alpha is in code today (`combatant_view.gd:602`, marked `# tune-ok`), and the framing test limits (0.20 to 0.35 of screen width and so on) may sit in the test file, which is fine because they are not game numbers.

## 3. Build order that fits all five results

1. Turn on clip blending, then retune blend times and add the test.
2. Data fixes: Welt coat tail colliders, pure white hit flash.
3. Move timelines for the other moves, then One shake budget and Camera move keys together (same camera director).
4. One clock for clip and cloth, then victim shake and target slow motion.
5. Stencil impact frame (after rehearsal tuning of flash and shake).
6. Party ultimates on the cue player, takeover pieces, ultimate camera shots, cut-in, override file.

## 4. Where the results disagree or overlap

**Shake: result 10 (impact frames and hit-stop) against result 11 (camera direction).** Result 10 wants one capped trauma value with rotation, because the director "sums up to 8 shakes with no cap" and moves sideways only. Result 11 wants keyed camera moves for the base pose and keeps shake and field-of-view kick as layers on top. These do not truly collide: moves change the base, trauma changes a layer. Two corrections to result 10: `camera_director.gd:28` has `MAX_SHAKES := 8`, so the count is capped (oldest dropped), only the strength is not. And the double stacking is real: `effects_player.gd` `_anime_hit` calls `camera_punch` at lines 494 and 496 whatever `with_shake` says. Proposal: result 10 wins for the shake layer and goes first, because camera moves from result 11 add whip-pans and roll on top; cap the total roll (shot roll plus shake roll) in the same change. Result 11 wins for the base pose.

**Clock: result 07 (cloth) against results 10, 12 and 13.** Result 07 wants the clip and skeleton driven by hand from one clock. Result 10's hit-stop (`freeze_body`) sets `speed_scale = 0.0` on the clip (confirmed `combatant_view.gd:465`), and result 12's slow cue also uses `speed_scale`. Result 07 shows the spring ignores `speed_scale`, so cloth keeps full speed on a frozen or slowed body. Result 10's test "0 changed pixels in the freeze" used a model without spring bones, so it does not hold for Welt. Result 13 adds that `speed_scale = 0` also freezes a blend in progress, so a hit during a blend holds a half-blended pose. Proposal: result 07's one time factor wins as the single mechanism, with `freeze_body`, the `slow` cue and later the battle clock all setting it. Do it after the blending fix so there is one edit pass through `combatant_view.gd`.

**Skeleton modifiers piling up.** Result 07 (springs), result 10 (squash modifier), result 13 (inertialization, look-at) each add a `SkeletonModifier3D` on the same skeleton. Modifiers run in child order, and a manual skeleton clock (result 07) advances all of them. Proposal: fix an order (inertialization, look-at, squash, springs last) and put it in one place in `combatant_view.gd`.

**Ultimate camera: result 12 against result 11.** Result 12 adds three hard-coded shots (`ult_face`, `ult_low`, `ult_orbit`) and makes `CameraShot` accept `back <= 0` or a yaw sweep; result 11 builds `CameraMove` keys and says the same three shots should be three move files. Result 11 wins: it needs no change to the validator rule at `camera_shot.gd:48`, and it removes the fixed shot-name list that result 12 would grow.

**Ultimate dim: result 12 against result 09 (lighting).** Result 12's `dim` cue tweens one light's energy to 0.35. Result 09 builds a `LightingPreset` blend that also updates the toon ambient and keeps the hero's effects bright. Proposal: result 12 owns the cue and timing, result 09 owns what the cue blends. Do not build the plain light tween.

**Impact frame route: result 10 against result 09.** Result 09 wants `invert` and `mono` switches in `vfx_overlay.gdshader`; result 10 tested that route and says a lit floor turns white and silhouettes depend on light. Result 09 itself notes the problem and names stencil. Result 10 wins. Open point neither tested: result 09 proposes the AgX tonemap, which may stop "paper" being pure white. The flash is also a clash: result 06 plans `material_overlay` for the hit flash, result 10 would use an instance uniform in the toon shader later. Same plan in two steps, no conflict. Result 06's outline lives in `next_pass`, so it does not write stencil and will drop out in an impact frame; probably fine, look at it.

**Hit-stop length: result 10 against the art target.** `docs/art/target.md` asks for heavy hit-stop of 2 to 3 frames, `feedback.tres` has `heavy_frames = 6`. Result 10 says 6 matches Guilty Gear. The owner decides in rehearsal. Related: result 10 warns hit-stop over about 12 frames eats the reaction cue at frame 15 in `basic_melee.tres`.

**Blending against hit marks: result 13 against result 10.** Result 13's blending lets the old pose linger for 0.06 to 0.12 s; result 10 puts flash, stop and impact frame exactly on the contact frame. Fine when marks are later than the blend, but a hit mark under about 0.12 s would show a half-blended pose at contact. Check every `content/clip_marks/` entry once.

**Stale claim inside result 07.** It says brief 10 is not started; result 10 has since landed, and result 07's clean freeze is what result 10's victim shake and result 12's slow cue need.

**Overlaps with other results.** Result 04 (import) and result 14 (animation sources) both flag the 30 fps clip bake in `tools/anim/import_clip.gd`; result 07 says fix it before judging keyed hair, so it is a hidden dependency for cloth tuning (owned by another page). Result 05 (effects) owns dust rings and sparks; result 10 says they should be `VfxDef` files there. Result 03 (audio) owns hero voice lines; result 12's `voice` cue needs them. Result 06 (toon shader) is where result 10's stencil write on the body material and the flash uniform land.

## 5. Already stale?

Results were written against commit `b11a3e6` (result 07 against `c8ccce1`). The committed game code has not changed since, but the working tree has uncommitted edits to `game/battle/effects_player.gd` (7 lines added in `hit()` for a new effect scene), which moved some line numbers.

| Claim | Now |
|---|---|
| `combatant_view.gd` line 352 calls `_anim.stop()` (results 13) | Confirmed at `combatant_view.gd:352`. Still unfixed. |
| `freeze_body` at 458 to 476 sets `speed_scale = 0.0` (results 07, 13) | Confirmed, `combatant_view.gd:458` to about 473, `speed_scale` at 465 and 472. |
| `place()` sets position directly, 533 to 535 (result 07) | Confirmed at 533 to 537. `move_to` at 573 confirmed. |
| `_add_skirt_physics` at 158 to 197, called at 116 (result 07) | Same function, now starts at line 160 (doc comment at 156). Call at 116 confirmed. |
| `welt_cloth.tres`: one chain, no colliders, `end_bone_length = 0.0` (result 07) | Confirmed. |
| `SkirtPhysicsData` has no centre, wind or bone-direction field (result 07) | Confirmed: only `chains`, `gravity_direction`, `end_bone_length`, `colliders`. |
| Hit flash alpha 0.6 in code (result 10) | Confirmed at `combatant_view.gd:602`; `hit_flash_duration` 0.18 confirmed. |
| `feedback.tres` frames 3, 6, 8, 10, 8 (result 10) | Confirmed. |
| `_hit_stop` freezes attacker and target, `battle.gd` 1514 to 1521 (results 07, 10) | Confirmed at 1514 to 1521. |
| `_anime_hit` still calls `camera_punch` on timeline hits (result 10) | Confirmed, `effects_player.gd:494` and `496`; `with_shake` parameter at 118 and 169. |
| Director sums shakes with no cap (result 10) | Partly wrong: `camera_director.gd:28` caps the count at 8. Strength is uncapped. |
| `cue_player.gd` returns `null` for party ultimates, line 101 (result 12) | Confirmed, but at `cue_player.gd:99` to `100` (the `return null` is line 100). |
| `battle.gd` skips `_load_marks` for party ultimates, line 1096 (result 12) | Confirmed at 1095 to 1096. |
| `hide_hud()` and `show_hud()` exist but nothing calls them (result 12) | Confirmed: defined at `battle.gd:504` and `514`, no caller in `game/`. |
| `ultimate_cinematic` at `effects_player.gd:599`, "only the field of view moves" at 597 (results 12, 11) | Moved: now 606 and 604 (uncommitted edits above it). Content unchanged. |
| `camera_shot.gd:48` rejects `back <= 0`; `camera_rig.gd:7` has `SHOT_NAMES` (results 11, 12) | Confirmed at both lines. |
| Cue kinds are the nine listed; `camera_shot` at `cue_player.gd:248` (results 10, 11, 12) | Confirmed (`timeline_cue.gd:15`, `cue_player.gd:248`). |
| `basic_melee.tres` holds the camera cues at -6, 0 and +15 (result 11) | Confirmed at least for the -6 and 0 cues. It is also the only timeline in `defaults.tres`, which none of the results state clearly. |
| Spec says `ultimate_melee` would map in `defaults.tres` (result 12) | Not there yet; only `basic_melee` is mapped. |
| Result 11 camera numbers: roll values and `actor_idle` | Not rechecked line by line; the shot files exist in `content/presentation/camera/`. |
| `import_clip.gd` line 222 bakes at 30 fps (result 13, result 04) | Not part of this page's grep; owned by the import page. |

## 6. Questions for the owner

1. **Idle camera framing.** The candidate idle shot (back 5.0, height 2.0, side 2.6, field of view 38) fits all HUD boxes for 1, 3 and 5 enemies but flattens the camera to about -3 degrees and drops the older "behind the acting hero" feel. Options: (a) keep today's framing and only fix the 16 bad framings; (b) take the candidate; (c) capture both and pick by eye. Recommended: (c), it costs half an hour.
2. **Heavy hit-stop length.** The art target says 2 to 3 frames, the file has 6. Options: (a) keep 6; (b) go to 3; (c) 4 for heavy and 6 for crit. Recommended: (a) until you have played it in rehearsal, then change one number.
3. **Impact frames: which hits.** Options: (a) crit, kill and ultimate finisher only; (b) also heavy hits by a per-move flag; (c) every hit. Recommended: (a). More runs into the flashing-light limit and makes finishers feel the same as everything else.
4. **Ultimate length.** Half-Star-Rail clips are about 8 s, the target is 5.5 to 6.5 s. Options: (a) a fixed 6 s budget; (b) full version first time in a battle, a 2 s short version after; (c) always full. Recommended: (b), with a setting to always show the full one.
5. **Face close-up for ultimates.** Options: (a) a live 3D close-up of the model (nothing to draw, matches the reference stills); (b) a drawn 2D portrait per hero (needs art you do not have yet). Recommended: (a).

No item costs money or drops assets. Phantom Camera, paid Blender retarget add-ons and the Vefects impact pack (its licence bars a public repo) are not recommended.
