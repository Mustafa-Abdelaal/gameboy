# Handoff 2026-12-12 (late): animation part C

> **Read this first.** Animation part C is built, committed and passes `tools/verify.sh`: rules that depend on the held weapon, pair idles and kill callbacks. None of it has been seen in a real fight, because no pair, callback or weapon rule has real content yet. Next step: the owner picks real clips and writes the first entries. Earlier notes: `docs/handoffs/2026-12-12-layout-fixes.md`.

## What was built

| Piece | What it does | Where |
|---|---|---|
| Weapon clips | Two new rule conditions: "holds a weapon of class X" and "holds exactly weapon Y". A hero's idle switches when the weapon changes. The assign screen's condition editor and Test row have matching controls. | `game/content_types/animation_condition.gd`, `game/battle/combatant_view.gd`, `game/animation_ui/` |
| Two weapon types | No separate build. A character using a gun and a sword is covered by per-move delivery plus the weapon-class condition. | spec 06 |
| Pair idles | A hand-written list in `content/animation_map/interactions.tres`: two character ids and a clip each. Both play their clip while both are alive on the field. | `game/content_types/pair_idle.gd`, `AnimationResolver.pair_idle_clip`, `Battle._refresh_pair_idles` |
| Kill callbacks | Same file: killer, optional victim, optional move, clip. The killer plays it once after the victim's defeat. A kill by damage over time plays nothing. | `game/content_types/kill_callback.gd`, `AnimationResolver.kill_callback_clip`, `Battle._play_kill_callback` |

File formats with examples: `docs/architecture.md`.

## Not seen on screen

- No real pair or callback exists, so the battle wiring has only been run through unit tests.
- The weapon id field in the condition popup is plain text, not a list of weapons.
- From the layout batch: the "Assist" banner and the signature button were never captured. Tiny overlaps remain (a name tag touching an HP bar, a tag floating over an enemy).

## Next work

1. Owner picks real clips and fills `interactions.tres` (one pair, one callback) so the wiring can be checked by screenshot.
2. Open questions: weapons drop only from won fights and bosses, and a drop into a full bag of 20 is lost; the Test button names no clip when no rule matches.
3. Voice and sound, then the owner's own characters.
4. Harmless engine log error: `grab_focus ... !is_inside_tree()` on every scene.
