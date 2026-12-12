# Handoff 2026-12-12 (night): layout fixes and shared UI theme

> **Read this first.** The layout problems from `docs/handoffs/2026-12-12-collection-itemshop-assign.md` are fixed and committed (`e093720`, `6c57c3f`), and `tools/verify.sh` passes. A few things were never seen on screen (below). Next step: animation spec part C. Read the two earlier 2026-12-12 handoffs for the rules and background.

## What changed

| Change | Where |
|---|---|
| One shared look for buttons, tabs and inputs. Set on each screen's root with `UiTheme.apply(node)`, not project-wide, because `project.godot` belongs to the models session. | `content/ui/ui_theme.tres`, `game/ui/ui_theme.gd` |
| Hub board: name tags wrap and stay one tile wide, hero scale 1.0 to 0.8 so tall models fit | `game/run_ui/hub_board_view.gd`, `content/presentation/hub_presentation.tres` |
| Item shop: compact cards, a "Buy (N gold)" button under each (or the reason it is disabled) | `game/run_ui/item_shop_screen.gd`, `hub_card.gd` |
| Reward screen: no stretch between text and buttons | `game/run_ui/run_reward.gd` |
| Assign screen: taller slot list, Test row wraps, preview camera shows the whole body | `game/animation_ui/`, `game/ui/preview_stage.gd` |
| Collection viewer: bigger centred "no model" note, model area expands | `game/gallery/` |
| Battle: banner moved to the top centre, attack buttons share one row and size, the move name shows once with one "(placeholder)", enemy name tags staggered | `game/battle/battle.gd`, `battle.tscn`, `content/presentation/battle_presentation.tres` |

## Not seen on screen yet

- The item shop card height was raised from 220 to 270 after the last screenshot (the first card's text overflowed).
- The Collection viewer after the preview camera change (the camera is shared with the icon tool, so models look slightly smaller).
- The "Assist" banner at its new place, and the signature button (needs a hero holding their signature weapon in a run).
- A full squad plus enemies in battle: name tags are spread out but still close in the middle.

## Traps

- `tools/screenshot.sh team_hub.tscn ... --hubshop=items` hangs, because the flag changes scene and the screenshot never fires. Shoot `res://game/run_ui/item_shop_screen.tscn --hubdemo=5 --hubweapons` directly. Always wrap it in `timeout 100`.
- Never run two `tools/verify.sh` at once (see the earlier handoff). Use `flock /tmp/gameboy.lock tools/verify.sh`.
- The multi-skin work (`pipeline.sh add-skin`, viewer skin dropdown) is uncommitted on purpose: it sits in files the models session owns. That session carries it over.

## Next work

1. Animation part C (kill callbacks, pair idles, weapon-dependent clips), spec `docs/specs/06-animation-assign.md`.
2. Open questions from before: weapons drop only from won fights and bosses, and a drop into a full bag of 20 is lost; the Test button names no clip when no rule matches.
3. Then voice and sound, then the owner's own characters.
4. Harmless engine log error: `grab_focus ... !is_inside_tree()` on every scene (find the caller).
