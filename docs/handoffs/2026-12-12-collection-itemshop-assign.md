# Handoff 2026-12-12 (evening): Collection viewer, item shop, animation screen

> **Read this first.** The owner's three requests and the animation assign screen (parts B1 and B2) are built, committed and pass `tools/verify.sh`. Two screenshot batches were taken. What is left is a list of layout problems (below) and part C of the animation spec. Read `docs/handoffs/2026-12-12-hub-weapons-animation.md` for the earlier state; this note adds to it.

## Rules (unchanged, from the owner)

- Headless Godot for tests and checks. Screenshots are fine when needed (the owner said to go ahead without asking), one small batch at a time, never in parallel.
- Hobby mode: lean, numbers in `content/`, rules in plain classes. Delegate the doing to `implementer` subagents with full briefs; the main session plans and reads diffs.
- Wrap every Godot command in `flock <shared lock file> <command>` when more than one agent runs. **Never run two `tools/verify.sh` at once**: `tests/integration/test_content_registry.gd` temporarily edits `content/moves/ashbrand_basic.tres` (to 3.25) and restores it. A cut-off or overlapping run leaves it at 3.25 and then `test_damage.gd` fails (expects 192, gets 625). Fix: `git checkout -- content/moves/ashbrand_basic.tres`.
- **Nothing that belongs to the game is ever git-ignored** (owner rule, now in `CLAUDE.md`). The `.gitignore` lists only caches and scratch folders.
- The model session owns and commits: `project.godot`, `assets/animations/`, models, `.claude/skills/character-pipeline` and `animate-character`, `.claude/agents/animator.md` and `model-onboarder.md`, `pipeline/`, `tools/anim|blender|pipeline|cleanup*|viewer*|make_character*`, `docs/pipeline/`, `docs/assets.md` edits, `content/animation_catalog/`, `tests/unit/tools/`, `game/battle/model_test.tscn`. Do not commit them.

## What was done today

| Change | Where |
|---|---|
| Free new character-shop offers after every node (paid 1-gold refresh stays) | `RunState.finish_node()` |
| Item shop is a special shop on some reward nodes, own screen, gone when you leave. Chosen when the map is made (`has_item_shop` on `RunNode`). Run save version is now 5. | `game/run/run_node.gd`, `run_map.gd`, `run_state.gd`, `game/run_ui/item_shop_screen.*`, `run_reward.gd` |
| The global shard currency and the old "Collection" shop are removed. The profile keeps only wins and last squad; Short win unlocks Normal; the starting roster (Ashbrand, Liora, Tamsin, Brann) is a fixed list in `content/meta/meta.tres`. | `game/meta/`, `content/meta/` |
| Main menu "Collection" is now a viewer: Characters tab (full kit, signature weapon) and Weapons tab (all weapons) | `game/gallery/` (`gallery_logic.gd`), `game/ui/character_panel.gd` |
| Animation assign screen, parts B1 and B2: grid, 3D preview with `play_clip`, slots and rules, clip browser, Save and Revert, Test button, "review" tags | `game/animation_ui/`, spec `docs/specs/06-animation-assign.md` |
| Demo and screenshot flags never write saves (`RunSession.is_demo()`); run-screen buttons get a visible look | `game/run_ui/run_session.gd`, `run_screen.gd` |

New screenshot flags: `assign_screen.tscn --assign=<id>`, `gallery.tscn --gallerytab=weapons`, `run_reward.tscn --rewardshop`. `--runsave` still writes a save on purpose.

## Open layout problems (seen in screenshots, not yet fixed)

Pictures from the last batch are in the scratchpad of the old session and may be gone; re-shoot if needed.

- **Battle:** the "Assist (placeholder)" banner covers a unit's HP and energy bar; name tags crowd in the middle of the field; the Heavy button sits higher than Basic and Light; labels repeat ("Basic / Basic (placeholder)"). The signature button was never seen (needs a hero with a signature weapon on turn).
- **Hub board:** name tags touch each other (long weapon names are cut with "..."), overlap the front-row rank dots, and Kiana's wings overlap a label and clip at the top edge of the board.
- **Item shop screen:** cards are very tall with a mostly empty top third; no visible Buy button (a click on the card buys, but nothing says so); one card's text sits lower than the others.
- **Reward screen:** large empty gap between the text and the buttons (cosmetic).
- **Assign screen:** the slot list is cut off after "hit"; the Test row is cramped and its last field is clipped; "Add rule", "Assign to rule", Back, Revert and Save still look like plain text (the new button look was only applied to the run screens, not `game/animation_ui/` or the gallery); the Kiana preview is cropped at the bottom.
- **Collection viewer:** Back button and unselected tabs have low contrast; the detail panel is mostly empty below the text. A shared fix for button looks (the project theme) would cover the assign screen, gallery and run screens at once.
- **Engine log:** `grab_focus ... !is_inside_tree()` error on every scene (find the caller that calls `grab_focus()` before the node is in the tree). Harmless.

## Next work

1. Fix the layout list above in small batches (button look through one shared theme first).
2. Check by screenshot: the signature button in battle, the reward screen on the way into an item shop, the assign screen with rules.
3. Animation part C (kill callbacks, pair idles, weapon-dependent clips), then voice and sound, then the owner's own characters.
4. Open questions: weapons drop only from won fights and bosses (reward nodes give none), and a drop into a full bag of 20 is lost; both are guesses. The Test button says "the skin's own animation plays, or the generic default" when no rule matches, without naming the clip.

## Notes

- `stat_bonus_per_rank` stays at 0.3 (owner confirmed).
- `MetaProfile` and `MetaConfig` kept their names although the shop is gone; rename only if cheap.
- Autoplay ignores the signature move. Assist, support, victory and block animation slots exist but nothing plays them yet.
