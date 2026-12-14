# State (one page, update one line per finished item)

Last updated: 2026-12-14. This file replaces new handoff files. Old handoffs: `docs/archive/handoffs/` (hidden from Claude on purpose).
Setup on a new PC (Godot path, `GODOT_BIN`): `docs/handoffs/START-HERE.md`.

## Done
- Foundation: Godot project, `tools/verify.sh`, GdUnit4 tests, data-driven battle simulation (`game/combat/`), 3D battle scene that plays its events.
- Demo: menu, team select (pick 4 of 6), endless mode, Basic / Light / Heavy / ultimate with hit counts, damage numbers.
- Built but never played by the owner (frozen): back row and assists, statuses, support zone, the node-map run, hub and shops, weapons, boss (Hollow Tyrant), anime VFX pass, six placeholder stages.
- Character pipeline: a model goes to a playable skin with one command per step (`docs/workflows.md`, `docs/pipeline/README.md`).
- Battle layout: three-quarter camera from behind-left, heroes lower-left, enemies upper-right, several visual-qa rounds (latest commit: battle polish).
- Phase B job 1: battle clock (F6 slow motion, F7 pause, F8 step, developer mode) and one hit-stop that freezes only the attacker and target bodies for per-tier frames (`content/presentation/feedback.tres`); engine-wide `Engine.time_scale` hit-stop removed.
- Welt character (in progress on the model session): see `docs/pipeline/welt-journey.md`.
- Archer character (2026-12-13): model, 10 battle clips, skin, moves, clip marks and run row are in. No weapon model or effects yet. Journey: `docs/pipeline/archer-journey.md`.
- Mydei character (2026-12-13): model, 8 battle clips, skin, 7 moves, clip marks, weapon record and run row are in. The ultimate uses `Ani_Skill02` because `Ani_Skill03` is a seated pose with no attack. No effects yet. Journey: `docs/pipeline/mydei-journey.md`.
- Phase B job 2: rehearsal mode (developer): `tools/godot.sh run -- --rehearse=welt` or the main menu "Rehearsal" button; keys 1 basic, 2 light, 3 heavy, 4 ultimate, R replay, F6/F7/F8 clock; each press rebuilds the same battle (training dummy, `content/encounters/rehearsal.tres`); `--rehearse-move=basic` plays one move after load for captures.
- Phase B job 3: move timeline and cue player: `content/presentation/timelines/` (`defaults.tres`, `basic_melee.tres`), code in `game/battle/cue_player.gd`; the rehearsal strip (beats, cue ticks, playhead) shows under the battle with `--rehearse=welt` key 1. Details in `game/battle/README.md`.
- Phase B job 4: camera director (`game/battle/camera_director.gd`): named shots in `content/presentation/camera/` (`camera_rig.tres` lists them: overview, actor_idle, target_pick, attack_track, contact_punch, enemy_turn), breathing sway, smooth directional shake per tier (`feedback.tres`), field-of-view kick; `only_actor_visible` is now on (over-the-shoulder view). Details in `game/battle/README.md`.

- Phase A (2026-12-13): the owner filled in `docs/art/target.md` (look, camera, UI, effect loudness, pace budget, reaction references, sword-slash beat sheet) with stills in `docs/art/reference/`.
- Phase B job 5: tuning panel (rehearsal + developer mode): **F10** opens sliders for the move's timeline cues, its camera shots, the camera rig and hit-stop/shake (`feedback.tres`); edits apply on the next replay (R); Save writes the edited resources back to their `.tres` under `content/presentation/` (developer mode only, validated after), Reset reloads from disk, F9 drops edits. Details in `game/battle/README.md`.
- Phase B job 6: the HUD as a scene: `game/battle/battle_hud.tscn` + `battle_hud.gd` (`BattleHud`) holds the turn rail, hero cards, action bar, skill points, target plate and brackets; `battle.gd` only calls its methods; `hide_all()` / `show_all()` hide and show the whole HUD in one call (the rehearsal strip and F10 panel stay outside). Details in `game/battle/README.md`.
- Phase B follow-ups (2026-12-14): camera closer with whole hero in frame and wider fov (camera shots in `content/presentation/camera/`), damage number above the name label, tuning panel Reset works after F9, Save checks before writing, one `hide_all()` covers every HUD element.
- Phase B plan (2026-12-13): `docs/specs/07-golden-stage.md`, six jobs in order.

- Research round 1 (2026-12-14): 15 of the 30 briefs in `docs/research/` are answered and on `main` (`docs/research/results/`; brief 01 has two runs). Briefs 16, 24 and 29 (high priority) and 17, 21, 22, 23, 25, 27, 30 (medium) are still open; 18, 19, 20, 26, 28 wait for phase E. How results become work: `docs/research/README.md`, section "After a result lands". Digests in `docs/research/digest/`, ordered build list in `docs/research/BUILD-ORDER.md`.
- Welt basic-hit effect (2026-12-14): `SceneFx` layered effect scene (`game/battle/scene_fx.gd`, `content/presentation/welt_basic_hit_look.tres`) played through the effect style's `hit_scene`.
- Short failure output (2026-12-14, build item B01): `tools/verify.sh` and `tools/test.sh` print only failing lines and the full log's path. A failing verify run now prints about 1.3 KB instead of about 140 KB.
- Red damage test fixed (2026-12-14, build item B02): the test that raises Ashbrand's attack in data had his basic move's multiplier written in as 1.0, but the 2026-12-14 sync raised it to 3.25 in `content/moves/ashbrand_basic.tres`. The test now reads the multiplier from the move; no balance changed. `tools/verify.sh` is fully green.
- Clip blending on (2026-12-14, build item B03): `CombatantView._play_clip()` no longer calls `AnimationPlayer.stop()` (in Godot 4.8 it switched the old clip off, so every attack, hit and callback clip snapped in); a repeated clip restarts with `seek(0.0)`. Blend times in `content/animation_map/motion_smoothing.tres`: to idle 0.25 to 0.30, to defeat 0.12 to 0.18. New test `tests/unit/animation/test_clip_blending.gd` (worst one-frame jump idle to attack 75.7 degrees with `stop()` back, 14.8 without). Finding: Liora's and Tamsin's `Pistol_Shoot` hit mark at 0.067 s still has a blended pose, at most 6.8 degrees off the clean clip (marks unchanged). Before and after sheets: `docs/research/captures/B03-basic-*.png` (Tamsin's Quick Jab, action 1; Welt is not in the test battle). `tools/verify.sh` is fully green.
- Clips baked at their real frame rate (2026-12-14, build item B04): `tools/anim/import_clip.gd` now gives Godot's glTF/FBX bake the clip's own `--fps` (it used the default 30, so Welt's 60 fps clips were resampled at 30 first); `tools/blender/anim_to_glb.py` sets the Blender scene to the BVH's frame rate; `tools/anim/import_clip.sh` now accepts `--fps` and `--exclude-bones`. Welt's 24 clips re-imported. New `tools/anim/key_line_check.gd`. Welt `Ani_Skill02` rotation keys on the straight line between neighbours (0.3 degree tolerance): 90.8% before, 86.7% after (at 0.02 degrees: 18.5% before, 12.2% after); the source file itself is 76.6%, so the under-50% target was not reachable with that tolerance. The clear measure is fast keys only (neighbours more than 2 degrees apart; `key_line_check.gd` prints it): `Ani_Skill02` 64.2% on the line before, 44.1% after, `Ani_Skill01` 71.5% to 65.2%, `Ani_MazeAttack01` 70.8% to 61.8%. Star Rail's own `.anim` files score 43.6%, 63.6% and 61.3% on the same measure, so Welt's clips now match the source. Mydei and Archer libraries still carry the 30 fps bake (not re-imported).
- Data quick wins (2026-12-14, build item B05): Welt's coat tail now has body colliders (`content/presentation/welt_cloth.tres`: Hips, Chest and both upper legs, `end_bone_length` 0.16) so it should stop going through his back; the battle `Sun` uses 2 shadow splits and max distance 20 (`game/battle/battle.tscn`); 60 character colour textures (not the three normal maps) went from lossless to VRAM compressed (`compress/mode=2`) to roughly halve texture memory. Captures in `docs/research/captures/b05/`.
- Base render settings (2026-12-14, build item B06): the battle now uses the AgX tonemap (new `StageData` fields `tonemap_mode` 4 = AgX / 0 = Linear, `tonemap_exposure` 1.0, `tonemap_agx_white` 16.29, `tonemap_agx_contrast` 1.25, set in `content/stages/marsh.tres`, applied in `StageBuilder._environment()`); 4x MSAA 3D in `project.godot`; glow threshold 1.0 in `content/presentation/vfx.tres`; the stage rim light has no shine (`StageData.rim_specular` 0.0); new `SceneFxLayer.brightness` (multiplies a layer's colour so it can go over 1 and bloom; Welt's basic hit layers use 1.4 to 2.0 in `welt_basic_hit_look.tres`; validator rejects below 0). Captures in `docs/research/captures/b06/` (battle and effect, before, after, after with Linear).

## Next
1. Work through `docs/research/BUILD-ORDER.md` (written 2026-12-14): one item per fresh session, in order, B01 (short failure output), B02 (the red damage test) and B03 (clip blending), B04 (real clip frame rate), B05 (data quick wins) and B06 (base render settings) are done. It settles the research disagreements and lists the owner's play checkpoints.
2. Phase B is done. Phase C: the owner tunes Welt's basic attack in rehearsal (F10 panel) at the build order's checkpoints.

## Freeze
No new waves, bosses, systems, run or shop work until phase E of the roadmap is proven.

## Open questions for the owner
- Run balance numbers (`content/run/run.tres`) are placeholders; the boss is the wall in short runs (47% win rate in the bot sim).
- Known verify failures (2026-12-13), most likely from the model session's unsaved work: archer import has duplicate clip names; three tests fail (hero attack tweak, endless autoplay run, three-copies merge). Listed in `docs/specs/07-golden-stage.md`.

## Shot list (current: none started)
Phase C picks one item at a time, one fresh session per item. Each has a done-check.
| # | Item | Done-check | Status |
|---|---|---|---|
| 1 | One attack beat sheet (frames for wind-up, travel, contact, hold, reaction, return, camera) | Owner approves the sheet | done: the sword-slash sheet in `docs/art/target.md` |
| 2 | Move sequence as one AnimationPlayer with cue tracks | Plays in slow motion, contact frame lands where the sheet says | blocked on phase B |
| 3 | Tuning tools (slow motion, replay last action, single-step, sliders) | Owner can scrub the attack in the running game | blocked on phase B |
