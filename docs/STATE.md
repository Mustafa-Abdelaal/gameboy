# State (one page, update one line per finished item)

Last updated: 2026-12-13. This file replaces new handoff files. Old handoffs: `docs/archive/handoffs/` (hidden from Claude on purpose).
Setup on a new PC (Godot path, `GODOT_BIN`): `docs/handoffs/START-HERE.md`.

## Done
- Foundation: Godot project, `tools/verify.sh`, GdUnit4 tests, data-driven battle simulation (`game/combat/`), 3D battle scene that plays its events.
- Demo: menu, team select (pick 4 of 6), endless mode, Basic / Light / Heavy / ultimate with hit counts, damage numbers.
- Built but never played by the owner (frozen): back row and assists, statuses, support zone, the node-map run, hub and shops, weapons, boss (Hollow Tyrant), anime VFX pass, six placeholder stages.
- Character pipeline: a model goes to a playable skin with one command per step (`docs/workflows.md`, `docs/pipeline/README.md`).
- Battle layout: three-quarter camera from behind-left, heroes lower-left, enemies upper-right, several visual-qa rounds (latest commit: battle polish).
- Welt character (in progress on the model session): see `docs/pipeline/welt-journey.md`.

## Next
1. Phase A of the golden battle (`docs/roadmap.md`): the owner fills in `docs/art/target.md`, drops 5-10 reference stills in `docs/art/reference/`, and writes the beat sheet for one attack. Needs the owner, no AI.
2. Phase B: one Opus planning session writes `docs/specs/07-golden-stage.md` (cue player, camera director, HUD scene, boss presentation, tuning tools first).

## Freeze
No new waves, bosses, systems, run or shop work until phase E of the roadmap is proven.

## Open questions for the owner
- Art target: palette, lighting mood, camera style, UI style, how loud VFX are, pace budget (all in `docs/art/target.md`).
- Run balance numbers (`content/run/run.tres`) are placeholders; the boss is the wall in short runs (47% win rate in the bot sim).
- Three known verify failures exist from before this restructuring; not looked at yet.

## Shot list (current: none started)
Phase C picks one item at a time, one fresh session per item. Each has a done-check.
| # | Item | Done-check | Status |
|---|---|---|---|
| 1 | One attack beat sheet (frames for wind-up, travel, contact, hold, reaction, return, camera) | Owner approves the sheet | waiting for phase A |
| 2 | Move sequence as one AnimationPlayer with cue tracks | Plays in slow motion, contact frame lands where the sheet says | blocked on phase B |
| 3 | Tuning tools (slow motion, replay last action, single-step, sliders) | Owner can scrub the attack in the running game | blocked on phase B |
