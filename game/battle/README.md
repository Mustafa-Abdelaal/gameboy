# Battle scene (game/battle)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

### Battle scene: the presentation layer (`game/battle/`)
- `battle.tscn` / `battle.gd`: floor, light, a fixed camera looking across the arena (party
  on the left, enemies on the right), and the HUD. It builds a `BattleSim` from the sandbox and
  never calculates gameplay: buttons are enabled from `can_use()`, rings come from
  `valid_targets()`, the turn strip from `preview_turns()`, and HP, energy and skill points
  are updated from the values inside the events.
- The presentation queue: `_play(events)` awaits each event's animation before the next
  (`ACTION_USED` lunges toward the target, `DAMAGE_DEALT` flashes the target and floats a
  number, crits bigger, `HEALED` green numbers, `UNIT_DEFEATED` fades and sinks, the actor walks
  back before the next `TURN_STARTED`). Then it hands the turn to the player, to
  `run_enemy_turn()` after a pause, or to the autoplayer.
- `combatant_view.tscn`: one unit, keyed by `Combatant.key`. A capsule in the skin's
  `placeholder_color` with a visor showing its front, or the skin's `model_scene` when set.
  A ring under it for turn and target highlights, and a pick area for mouse clicks.
- `unit_status.tscn` (name, HP bar, energy bar, follows the unit on screen) and
  `turn_entry.tscn` (one box of the turn-order strip).
- Debug: F9 calls `Content.reload()` and restarts the battle. `--autoplay=<n>` (user arg)
  plays n actions by itself, sped up by `autoplay_time_scale`, then emits `autoplay_finished`.
  Restarts bump a generation counter so animations of the old battle stop.

### Hit marks (attack feedback timed by the clip)
- `ClipMarks` (`content/clip_marks/<character_id>.tres`, plus `_stock.tres` for `stock/...` clips):
  per clip name (as the skin uses it), the seconds from clip start where each blow lands, ascending,
  and `extra_hit_gap` for hits without a mark. Example:
  `marks = { "Sword_Attack": PackedFloat32Array(0.417) }`. Lookup: the character's file, then `_stock`
  (`Content.registry.clip_marks()`); F9 reload picks edits up. `validate_content.gd` checks ascending and >= 0
  (not the clip length: it would need the model).
- `ClipMarks.hit_times(marks, hits, clip_length, gap)` maps hits to marks: equal counts one to one, fewer
  hits use the first marks, extra hits are spread evenly between the last mark and the clip end.
- In `battle.gd`, `ACTION_USED` loads the marks of the clip that started (`_load_marks`). Each
  `DAMAGE_DEALT` of that move then waits until the attacker's `AnimationPlayer` reaches its mark
  (`_wait_for_mark`), and fires the whole feedback (`_damage_feedback`: number, bars, effect, sound, target
  flash and reaction) without awaiting it, so close marks do not slip. The attacker's clip freezes for the
  hit-stop too (`CombatantView.freeze_for_hit`), so later marks stay in step. The lunge lasts at most until
  mark 1. Clips without marks, enemies with procedural motion and party ultimates with a cinematic run
  the old timing.
- `tools/anim/detect_hits.sh <model> <clip> [--hits=N] [--write --character=<id>]` finds the marks
  (speed peak followed by a sharp stop of hands, feet and Muzzle, relative to the hips); check by eye.

## Models and animation clips

A skin's `model_scene` replaces the capsule. Heroes use `assets/characters/mannequin/hero_model.tscn` (the Quaternius mannequin from `UAL1_Standard.glb`, which carries the AnimationPlayer). `CombatantView._setup_model()` scales and turns the model (`model_scale`, `model_yaw_degrees`), tints a private copy of each mesh material with the skin color, and plays the idle clip. `battle.gd` calls `play_attack()`, `flash()` (which plays the hit clip on models) and `play_defeat()` at the same moments as the lunge, flash and defeat; each is a no-op or the old capsule behaviour when there is no AnimationPlayer. Clip names and blend time live in `content/presentation/battle_presentation.tres`. Godot drops the `_Loop` suffix from imported clip names (`Idle`, not `Idle_Loop`).

**Per-move clips.** `SkinData.move_anims` maps a move id to a list of clip names; the list index is the hit of the move (0 = action start, the last entry repeats). `battle.gd` passes the move id and hit index to `CombatantView.play_attack()`, which asks `SkinData.move_clip()` and plays that clip when the model has it; otherwise it plays the old attack or ultimate clip. Clip names with a library prefix (`custom/Kiana_Slash`) work. Skins can also hold a second weapon in the left hand (`offhand_weapon_scene`); weapons attach to `hand_r`/`RightHand` and `hand_l`/`LeftHand`, and the shot muzzle is the first held weapon's `Muzzle`.

## Support zone on screen (phase 3 chunk B)
- `SupportCard` (`game/battle/support_card.gd`) is one card per supporter in the `SupportColumn` at the right edge of `battle.tscn`
  (no 3D model, never targeted, never in the turn strip). `battle.gd` feeds it from played-back events only: `SUPPORT_CHARGED` sets the bar
  and pops "+n", `SUPPORT_FIRED` flashes and drops the bar. The fire's own `ACTION_USED` and damage/heal events play like an assist
  (`_lunge` skips units without a view). The permanent buffs show as `SupportBuffLabel` ("Support: +10% attack").
- `SupportText` (`game/battle/support_text.gd`) builds every support text from the data (cards, team select, buff line). Look numbers are in
  the presentation config (`support_card_*`, `support_charge_color`, `support_flash_time`). Team select has a Support group saved as `squad/support_ids`.

## Back row on screen (phase 2 chunk C1)
`battle.gd` builds one view per front and back hero (`_home_for(unit)` gives the stand position from the unit's row and slot).
Keys stay fixed on a swap; on a SWAPPED event the two views `relocate()` to their new slots and `_layout_cards()` moves the cards
between the big row and the small back-row strip. Assist turns run through the same auto-turn path as enemy turns. `_play()` checks
`sim.needs_replacement()` after every batch of events: the replacement prompt (or, in autoplay, the first choice) answers it.
Swap is a mode (`_swap_mode`): the Swap button highlights living back heroes, a click, a card or Enter queues `queue_swap`.

## Statuses on screen (phase 2 chunk C2)
`StatusChips` (`game/battle/status_chips.gd`) is one row of chips; every `UnitStatus` tag and every `HeroCard` owns one. It keeps its own copy of
each status (stacks, turns, shield) and changes it only from events as `battle.gd` plays them (`_status_chips`), never from the live
`unit.status_list()`, because the sim runs ahead of the playback. New sim bits for that: event `STATUS_TICKED` (a status counted down but did
not expire) and `BattleEvent.pool` (shield pool when applied). Colors and sizes are in the presentation config; chip text and pop text are
`short_label` / `pop_text` on the status files. `UNIT_DEFEATED` clears the chips. Taunt needed no new code: rings, click picking, Enter and
autoplay already go through `sim.valid_targets()`.

Placeholder visuals: `game/battle/effects_player.gd` draws attack effects from `EffectStyle` resources (`content/presentation/styles/`); `placeholder_motion.gd` animates skeleton-less enemy models from `MotionStyle` resources; skins carry weapon scene, clip overrides and styles. `EffectsPlayer.warm_up(styles)` plays every style's hit once, tiny and silent, during battle setup so shaders compile on the loading frames; `SceneFx` shares one material and mesh per look layer (cached on `SceneFxLayer`) and fades each instance with `transparency`. Presentation only, driven by battle events.

**Anime VFX pass** (`content/presentation/vfx.tres`, type `VfxConfig`, referenced as `BattlePresentationConfig.vfx`; all numbers and colors are data, re-read on F9): every landed hit gets a star burst, an impact ring and, on heavy hits, crits and ultimates, a crossing slash and radial speed lines; camera shake scales with the share of max HP lost; crits add a yellow-white screen flash and a bigger damage-number pop. A hero's ultimate plays a short cinematic (`EffectsPlayer.ultimate_cinematic`, about 1 s): spotlight dim and speed lines from `game/battle/vfx_overlay.gdshader`, camera dolly toward the hero, a big burst and the hero name as a tilted banner. It is skipped under `--autoplay` and awaited inside `_present`, so event order is unchanged. Statuses: heal sparkles, a shield bubble (`vfx_bubble.gdshader`) that flashes on absorb, bleed drips and a red tick flash, attack/defense arrows, a taunt ring; each has a burst when applied and a light looping aura while it lasts (`status_applied` / `status_removed` / `clear_auras`). Hook for later boss moments: `EffectsPlayer.play_named_effect(id, position)` plays an `EffectStyle` registered in `VfxConfig.named_effects`. **Polish pass (2026-12-12)**: hits add a core flash, shards thrown away from the attacker (count by tier, `hit_shards_*`), a camera-facing ring and, on crits, a color-shifted burst plus a camera punch (`EffectsPlayer.camera_punch`: offset and field-of-view kick only, never the position). Melee swings get a ribbon trail and guns a muzzle flare plus a two-layer tracer (`vfx_trail.gdshader`). The ultimate charges first (aura, rising motes, closing rings), flashes and freezes on release, then the dim with colored lines; the cinematic zooms the field of view instead of moving the camera, so it works with the behind-the-hero camera. Heals, buffs and debuffs have soft motes and a climbing ring, shields a hex grid (`vfx_bubble.gdshader`), defeats a burst of shards and motes (`fx.defeat`), units a soft blob shadow (`fx.add_blob_shadow`), the environment a light glow (`fx.apply_glow`), and damage numbers stagger, arc and overshoot (`fx.animate_number`). Far targets get bigger billboards (`view_ref_distance`). All numbers: new groups in `vfx.tres`. Preview one effect: `tools/screenshot.sh out.png res://game/battle/battle.tscn 55 --vfx=<hit|heavy|crit|ult|heal|shield|shieldhit|bleed|bleedtick|atkup|defdown|taunt>@-1` (the frame count picks the moment; `@<seconds>` freezes the game, but frozen particles do not draw).

## Battle clock and hit-stop (spec 07 job 1)

`BattleClock` (`game/battle/battle_clock.gd`, a child of the battle) is the only code that writes `Engine.time_scale` and `AudioServer.playback_speed_scale`. Slow motion (steps in `BattlePresentationConfig.slow_motion_steps`: 1, 0.25, 0.1), speed (autoplay's fast mode, `_set_fast()` goes through `set_speed()`) and pause multiply; the maths is in static functions (`tests/unit/battle/test_battle_clock.gd`). Leaving the battle resets both to 1. Debug keys, developer mode only (`AnimationMapStore.developer_mode()`): **F6** cycles slow motion, **F7** pauses, **F8** steps one frame (1/30 s of game time) while paused; a corner label shows "0.25x", "0.1x" or "PAUSED" (hidden at 1x). F9 stays hot reload.

Hit-stop is one system: `battle.gd` `_hit_stop()` runs at every landed hit and calls `CombatantView.freeze_body(seconds)` on the attacker and the target. That holds the body for the tier's frames on game time (slow motion stretches it); VFX, numbers and camera shake keep running. **One clock for clip and cloth (B09):** each `CombatantView` drives its model by hand. The AnimationPlayer and the skeleton's modifiers (Welt's coat springs) are set to manual, and the view's `tick(dt)` (called from `_process` with the frame's game time) does `anim.advance(dt × factor)` then `skeleton.advance(dt × factor)`. The factor is 0 while a hit-stop holds the body, else the fighter's own `set_time_factor()` (1 normal; a later slow cue sets less). At 0 both calls are skipped entirely, so the coat stops dead and resumes with the same swing (any advance, even by 0 s, moves the springs). The freeze is counted down inside `tick()`, a new freeze restarts the count, and the move/relocate tweens are held (or run at the factor). Tests turn `auto_tick` off and call `tick()` themselves (`tests/unit/battle/test_fighter_clock.gd`). Bone helpers (skeleton modifiers) are added through `_add_bone_helper()`, which keeps one order: hit inertialization, look-at, squash, cloth springs last. Frames per tier are data: `content/presentation/feedback.tres` (`FeedbackLibrary`, which also documents which tier a hit gets: kill, ultimate, crit, heavy, light). The ultimate's freeze on release is the ultimate tier plus the existing flash. Skipped while autoplaying fast.

## Stages (battle environments)
A `StageData` file in `content/stages/` describes one environment: sky colours, ambient and sun light, fog, floor colour (plain or checker), a list of `StageProp` placeholder shapes (box, cylinder, sphere, cone, optionally glowing) and optional drifting particles. `StageBuilder` (`game/battle/stage_builder.gd`) builds it into nodes under a `Stage` node of the battle scene and sets the scene's environment and sun; the old flat look is kept as the fallback when no stage applies. `battle.gd` picks the stage per fight: endless mode cycles `EndlessConfig.stages` by wave, run mode picks `RunConfig.stages` by node id and uses `RunConfig.boss_stage` for the boss node. `--stage=<id>` on the command line forces one (for screenshots). Props stay behind and beside the battle positions so they never hide the units or the UI.

## Animation map (spec 06 part A)

Which clip a character plays is chosen by rules in data, not by code. Skin fields (`anim_*`, `move_anims`) and the generic aliases stay as the fallback.

- Types (`game/content_types/`): `AnimationCondition` (a `kind` name: delivery, hit_tier, attacker_size, move; unknown kinds never match, so new kinds do not break old files), `AnimationRule` (slot, `library/clip`, conditions, note; also the `SLOTS` list), `AnimationMap` (one per character, ordered rules), `AnimationInteractions` (pair rules, empty for now), `HitTierBands` (tier names and minimum weights).
- Content: `content/animation_map/<character_id>.tres`, `interactions.tres`, `hit_tiers.tres`. New fields: `MoveData.impact` and `MoveData.delivery`, `CharacterData.poise`, `EnemyData.poise` and `size_class`.
- **Pair idles (part C piece 3)**: `content/animation_map/interactions.tres` (type `AnimationInteractions`) has a hand-edited list `pair_idles` of `PairIdle` entries: `character_a`, `character_b` (character or enemy ids), `clip_a`, `clip_b` (`library/clip`, may be the same), `note`. In plain words: "while Kiana and Mira are both on the field and alive, Kiana plays `custom/DanceLeft` as her idle and Mira plays `custom/DanceRight`; when either is defeated or gone, the survivor goes back to her normal idle." The first pair that names a unit and whose partner is present wins. A clip the model lacks falls back to the normal idle. `battle.gd` `_refresh_pair_idles()` (after the wave is built, on each defeat, on each pop-in) works out who is present (alive, with a view, any row, enemies too) with `AnimationResolver.pair_idle_clip()` and tells each view `set_pair_idle(clip)` in one frame. It never overrides attack or hit clips. `validate()` and the content validator catch empty ids, a pair with itself, bad clip names, the same pair twice and unknown characters. No assign-screen UI. `rules` in the same file is unused for now.
- **Kill callbacks (part C piece 4)**: the same file has a list `kill_callbacks` of `KillCallback` entries: `killer` (character or enemy id, required), `victim` (id, empty = any target), `move_id` (empty = any move), `clip` (`library/clip`), `note`. In plain words: "when Kiana lands the killing blow on anyone with `ashbrand_basic`, she plays `custom/Taunt` once the victim has finished falling, then goes back to idle." The first matching entry wins (`AnimationResolver.kill_callback_clip()`). In `battle.gd`, `_present` for `UNIT_DEFEATED` waits for the victim's defeat, then `_play_kill_callback()` tells the killer's view `play_callback(clip)` and waits for it. Skipped when the kill has no move (damage over time), the killer is dead or has no view, or the model lacks the clip. The validator checks killer, clip name and that named ids exist.
- `AnimationResolver` (`game/battle/`, plain class): `resolve(map, slot, context)` returns the first matching rule's clip or an empty name; `tier_for(impact, poise, bands)`; `event_context(event)`.
- The sim puts `hit_tier`, `delivery` and `attacker_size` on DAMAGE_DEALT and on a killing hit's UNIT_DEFEATED (from `EffectContext.deal_damage`; the bands come from `BattleSim.hit_bands`).
- `CombatantView` asks the resolver first (idle at setup, attack slot by move kind, `hit`, `death`) and plays the clip only if the AnimationPlayer has it; otherwise the old lookup runs unchanged. Slots `support`, `assist`, `victory`, `block` exist in data but no battle code plays them yet.
- `AnimationMapStore` (`game/battle/`): `load_map` reads the player overlay (`user://animation_overlay/`) before the shipped map; `save_map(map, dev_mode)` writes to the shipped folder in developer mode, else the overlay. `developer_mode` lives in `user://save.cfg` (default on when run from the editor build). `Content.registry.animation_map(id)` uses it and is cleared by F9 reload.

## Rehearsal mode (spec 07 job 2)

Developer practice room: one hero alone (no back row, no support) against the `training_dummy` (`content/enemies/`, huge HP, speed 1, so it never dies and the hero always acts first) from `content/encounters/rehearsal.tres` (its `stage` field picks the marsh). Start it with the user arg `--rehearse=<hero_id>` or the developer-mode "Rehearsal" button on the main menu (`RunSetup.rehearse_hero`; Welt, else the first hero). Keys: **1** basic, **2** light, **3** heavy, **4** ultimate (energy filled, then queued like a click on the hero card), **R** replays the last one. Each press calls `restart()`, so the battle is rebuilt from the same seed and every replay is identical; after the move's events `_play()` stops (no enemy turn, no next turn). The action bar and turn rail are hidden and a hint line shows the keys. `--rehearse-move=<basic|light|heavy|ultimate>` plays one move after load, for captures: `tools/screenshot.sh out.png res://game/battle/battle.tscn 14 --rehearse=welt --rehearse-move=basic` (the move is over by about frame 45). The clock keys and F9 work inside it. Code: the `_rehearsal_*` functions in `battle.gd`; test `tests/integration/test_rehearsal.gd`.

## Move timelines (spec 07 job 3)

A move can play from a timeline: a short list of named phases (beats) and cues that fire at frames around the moment of contact. With no timeline the old path (`_lunge` plus marks) runs unchanged.

- Types (`game/content_types/`): `MoveTimeline` (fps, `contact_frame`, `fallback_hit_gap_frames`, `beats`, `cues`), `TimelineBeat` (name, start and end frame, colour), `TimelineCue` (frame, `kind`, `scope`, plus `tier`, `distance`, `amount`), `TimelineSet` (archetype name to timeline). Cue kinds: travel, return, hitstop, shake, vfx, sfx, flash, number, camera_shot. An unknown kind is a validator warning and one `push_warning` when it would fire. Scope: MOVE (once, timed from the first hit), EACH_HIT, LAST_HIT.
- Content: `content/presentation/timelines/defaults.tres` maps `<kind>_<delivery>` (for example `basic_melee`) to a file such as `basic_melee.tres`. A skin can override one move with `SkinData.timelines` (move id to timeline). Lookup is `Content.registry.timeline_for(skin, move)`, so F9 reloads edits. Shake strengths per tier are in `content/presentation/feedback.tres`.
- Timing: frame 0 is the contact, measured by the attacker's clip position (the hit marks in `content/clip_marks/`, else `contact_frame` plus the fallback gap). A cue at frame 0 or earlier waits until the clip reaches contact plus its offset; a positive frame waits that many frames of game time after the contact was seen, so slow motion and hit-stop stretch it the same way. `cue_player.gd` (`CuePlayer`) runs one coroutine per cue and `battle.gd` waits for them before the next turn.
- Rehearsal strip (`timeline_strip.gd`): coloured beat blocks with names, cue ticks above them and a white playhead, shown only in rehearsal mode while a move with a timeline plays. See it with `tools/godot.sh run -- --rehearse=welt` (key 1), or capture it: `tools/screenshot.sh out.png res://game/battle/battle.tscn 8 --rehearse=welt --rehearse-move=basic`. Edit a cue frame in the `.tres`, press F9 and press R to replay.
- Test: `tests/unit/battle/test_cue_player.gd`.

## Camera (spec 07 job 4)

`CameraDirector` (`camera_director.gd`, a node the battle owns as `_director`) is the only code that sets the `Camera3D` transform and field of view. A base shot, blended eased from the previous one, plus layers combined every frame: breathing sway, trauma shake (B11: ONE value 0..1, hits add to it, capped at `trauma_max`, drains by `trauma_drain` per second; the picture pitches, yaws and rolls by trauma^`trauma_power`, plus one tiny sideways kick that shows the blow's side; the total roll of shot, sway and shake is capped at `max_total_roll_degrees`) and field-of-view kick/zoom. It runs on game time, so F6 slow motion and F7 pause apply.

- Shots are `CameraShot` files in `content/presentation/camera/` (framing back/height/side/look share/look height/push/focus share, `roll_degrees`, `fov`, `blend_time`, `ease`): `overview`, `actor_idle`, `target_pick`, `attack_track`, `contact_punch`, `enemy_turn`. `camera_rig.tres` (`CameraRig`) holds them by name plus sway, shake and kick numbers; `BattlePresentationConfig.camera_rig` points at it. `BattleCamera` (pure maths) turns a shot and a context into a pose and adds roll.
- Wiring: turn start `show_turn` (actor_idle, enemy_turn, overview), target picking `show_pick` (target_pick), old non-timeline actions attack_track. A timeline `camera_shot` cue uses its `name` as the shot; the `shake` cue calls `shake_tier` (adds the tier's trauma from `feedback.tres`). On a move with a timeline, `EffectsPlayer.hit()` gets `with_shake` false and fires no camera punch (shake or field-of-view kick) of its own, so one hit shakes once. `EffectsPlayer.shake()`, `camera_punch()` (old path, trauma via `legacy_trauma_scale`) and the ultimate cinematic's zoom go through the director (`fx.director`).
- Tune: edit the shot or rig `.tres`, F9, then R in rehearsal. Check a shake in slow motion with F6.
- `only_actor_visible` in `battle_presentation.tres` is on: set it false for the old fixed camera (the director then just holds `camera_position`).
- Tests: `tests/unit/battle/test_camera_director.gd`, `test_battle_camera.gd`.

## Tuning panel (spec 07 job 5)

Rehearsal mode and developer mode only. **F10** shows or hides `tuning_panel.tscn` (`tuning_panel.gd`, a child of `$HUD/Root` so it survives each replay), on the right side, scrollable, folded groups. It shows the timeline of the move last played (contact frame, beats, every cue with its numbers and a tier dropdown), the camera shots that timeline names, the camera rig, and the hit-stop and shake numbers of `feedback.tres`. Sliders are generated from each resource's exported int/float fields (`TuningFields.numeric_fields`); ranges come from `content/presentation/tuning_ranges.tres` (`TuningRanges`, exact field name or `*_suffix`, widened to fit the current value; `hidden` lists fields never shown).
- Edits change the live resources the battle uses; R rebuilds the battle without reloading them, so the change applies on the next replay. "unsaved changes" shows until Save, Reset or F9. F9 reloads everything from disk and drops edits.
- **Save** (developer mode only) writes each edited resource to its own `.tres` with `ResourceSaver` (sub-resources stay inline, ids kept; fields equal to their default are no longer written), reloads it from disk and runs the content validator on it; problems show in red in the panel. **Reset** reloads the edited files from disk into the same objects.
- Captures: add `--tuning-open` next to `--rehearse=welt --rehearse-move=basic`.
- Code: `tuning_fields.gd` (walker, save), tests `tests/unit/battle/test_tuning_fields.gd`, `tests/integration/test_tuning_panel.gd`.

## The HUD as a scene (phase B job 6)
`battle_hud.tscn` / `battle_hud.gd` (`BattleHud`): the turn rail, hero cards (front and back row), actor name, hint, Confirm button, skill-point pips, action buttons (Swap included), target plate and brackets. The containers and their anchors are in the scene (`%Cards`, `%BackCards`, `%HeroCards`, `%ActionColumn`, `%ActionRow`...); `setup(hud_config, presentation)` fills in sizes and colors from `HudConfig`, builds the per-content pieces (buttons, rail, plate) and is run again every wave, so F9 restyles it. `battle.gd` (the `hud` member) never touches its nodes: it calls `set_actor_text`, `set_hint`, `set_points`, `show_turns`, `clear_turn`, `show_buttons`, `build_cards` / `layout_cards`, `set_card_hp` / `set_card_energy`, `set_active_card`, `update_marks`, `show_plate`, and listens to the signals `action_pressed`, `swap_pressed`, `confirm_pressed`, `card_pressed`. `hide_all()` / `show_all()` on `BattleHud` hide and show only the HUD scene. To hide every gameplay HUD element in one call (for the ultimate takeover) use the battle's `hide_hud()` / `show_hud()` in `battle.gd`: they also cover the wave label, support column and buff line, move total, the overhead name and HP tags (`StatusLayer`), the boss bar and the clock label, remember what was visible and restore exactly that (an element hidden on its own, like the action bar in rehearsal or the boss bar outside a boss wave, stays as it was). The rehearsal timeline strip, its key-hint line and the F10 tuning panel are developer overlays, so they sit beside the HUD in `$HUD/Root` and `hide_hud()` leaves them alone. The boss HUD, support zone and the banner and toast are still in `battle.gd` / `battle.tscn`. Test: `tests/integration/test_battle_hud.gd`.

## Toon look (build item B15)
`toon_body.gdshader` is the Honkai: Star Rail style body and hair shader (ramp by material ID from the light map, Blinn-Phong specular per ID, fresnel rim, hit flash). A skin opts in with `toon_preset` (a `ToonPreset` under `content/presentation/toon/`, surfaces matched to mesh names); `ToonLook` builds and caches the materials, `CombatantView._setup_model()` applies them, puts toon meshes on visual layer 2 and skips the overlay on them. Hit flash and boss tint go through the instance uniforms `hit_flash`, `flash_color`, `tint`. `StageBuilder` writes the global uniforms `toon_rim_color`, `toon_rim_dir`, `toon_ambient` from the `StageData` and keeps the stage RimLight off layer 2. Test: `tests/unit/battle/test_toon_look.gd`. Capture flag `--closeup=<key prefix>` for a close shot.

