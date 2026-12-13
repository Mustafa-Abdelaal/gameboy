# Handoff 2026-12-12: hub, weapons, animation map

> **Read this first.** This session built the run hub (character shop, bench, merging, board), weapons, a balance pass, the Time Eater second boss, new statuses and shield layers, the gallery, and the data side of the animation map. All committed, nothing pushed. Next: the three changes the owner asked for at the end (below), then the animation assign screen, then a batch of screenshots to check what nobody has seen.

## Rules for the next session (from the owner)

- **Headless Godot only.** `tools/screenshot.sh`, `tools/godot.sh run` and the editor open a window that steals the owner's keyboard focus. Tests, `tools/verify.sh`, check scripts and balance sims are headless and fine. When visuals must be checked, warn the owner and run ONE small batch of screenshots. Saved as a memory note.
- **Wrap every Godot command** in `flock /tmp/claude-1000/s/292882068662/scratchpad/godot.lock <command>` if more than one agent runs. (That path is from the old session and may be gone; use any shared lock file path.)
- **Delegate the doing** to subagents (`implementer`, Sonnet) with full briefs; the main session plans and reads diffs. Agents' interim "placeholder" or "still running" messages are not final reports: ask for the final one with SendMessage.
- Hobby mode: lean, few tests, numbers in `content/`, rules in plain classes, commit regularly, do not push unless asked.
- **Another Claude session** works on 3D models, animations and the model pipeline. Its files are uncommitted and must stay out of our commits: `project.godot`, `assets/animations/`, `assets/characters/kiana_imported.res`, `assets/audio/music/sente_mais.wav*`, `.claude/skills/character-pipeline/`, `.claude/skills/animate-character/`, `.claude/agents/animator.md`, `.claude/agents/model-onboarder.md`, `pipeline/`, `tools/anim/`, `tools/blender/`, `tools/pipeline/`, `tools/cleanup*`, `tools/viewer*`, `tools/make_character.*`, `tools/build_kiana_animations.gd`, `docs/pipeline/`, `docs/assets.md` edits for its clips, `tests/unit/tools/`, `content/animation_catalog/`, the deletions under `assets/_extras/` and `assets/SENTE MAIS BY CARD KING/`.

## What exists now

| Area | State |
|---|---|
| Window | Fills the screen at 16:9 by default; a saved width only counts if the owner picked it in Options (`window_custom`). |
| Battle layout | Second pass done for 4 front + 4 back + 1 support (camera, spacing, back-row tag band). Seen on screen once. |
| Statuses | Stun, speed up/down, heal over time, cleanse, on placeholder moves. |
| Enemy shields | Layers: each hit removes one, break at zero (Sentinel 3, Brute 2). |
| Bosses | Hollow Tyrant and Time Eater (static converted model, tween motion). Run picks one by seed. |
| Hub rules | `CharacterPool`, `CharacterShop`, `Bench`, `Board`, `RunTeam`, rank merging, selling, reward node. Spec `docs/archive/specs/04-hub-and-shops.md`. |
| Hub screen | `game/run_ui/team_hub.*`: map strip, 3D board, bench, shop modal, sell. Click-click only, no drag. |
| Weapons | Rules and data (`docs/archive/specs/05-weapons.md`), 11 signature weapons, bag, drops, merge, item shop rules, equip window, signature-move button, placeholder weapon in hand. |
| Balance | Bot wins about 47% Short, 40% Normal, 13% Long (30 runs each). Log in `docs/testing.md`. |
| Gallery, icons, info panel | Main menu "Characters", icons in `assets/icons/`, panel on team select. |
| Animation map, part A | Types, resolver, hit weight (impact/poise/tiers), battle asks the resolver, store with dev/player save targets. Spec `docs/specs/06-animation-assign.md`. |

## Update, later on 2026-12-12: the three requests and animation part B are DONE

- Collection button hidden from the main menu (meta code kept: difficulty unlock, squad pick, run payout and run bonus still use it; deleting it needs the owner's OK and a replacement for the Normal unlock).
- Character shop redraws free after every node; paid refresh stays.
- Item shop is a special shop on some reward nodes, own screen (`game/run_ui/item_shop_screen.*`), run save version 4.
- Animation assign screen part B1 and B2 built in `game/animation_ui/` (Test button, review tags). Unseen on screen.
- `stat_bonus_per_rank` stays 0.3 (owner confirmed).
- Still to do: the one screenshot batch (add `--hubshop=items` for the new item shop screen, and the Animations screen), part C, `game/battle/model_test.tscn` is untracked (model session).

## The owner's three new requests (original text; now done)

1. **Remove the global "Collection" mode.** There is no account progression, so the between-run Collection hub (old `game/run_ui/run_hub.gd`, kept as the between-run screen, plus the meta roster of 6 characters and meta buffs if they only serve it) makes no sense. Find what it is, confirm what depends on it (meta progression in `game/meta/`, `content/meta/`, `tools/check_meta.gd`, main menu entries) and remove or hide it, keeping the Run and Endless buttons working. Ask the owner before deleting the meta progression code itself; hiding the entry from the menu is the safe first step.
2. **The character shop refreshes by itself between every node** (free, new 5 offers after each node), and the paid refresh (1 gold) stays as an optional extra within a visit. Today it refreshes only when all five are bought or when paid.
3. **The item shop becomes a special shop on reward nodes**, not a permanent tab. Today `item_shop_open` is a permanent flag set by some reward nodes. The owner's wording: "the item shop should be on the rewards nodes as a special shop, not available on every run". My reading: only some reward nodes contain an item shop; you visit it at that node, buy weapons there, and it is gone afterwards. Confirm with the owner whether it should be a separate screen at that node or a tab that is only open during that node. Remove the permanent flag and its UI tab from the hub accordingly. The rarity boost from reward nodes stays permanent for the run (earlier decision).

## Next work, in order

1. The three requests above (rules in `game/run/`, screens in `game/run_ui/`).
2. **Animation assign screen, part B** (`docs/specs/06-animation-assign.md`, build order 5 and 6): main menu "Animations" button, characters grid, assign screen with 3D preview (reuse `game/ui/preview_stage.gd`, add `play_clip(name)`), slot/rule list, clip browser reading `content/animation_catalog/stock_clips.json` read-only, Save/Revert, Test button. Use `AnimationMapStore` for saving. Show catalog clips the character does not have yet with a "missing" tag.
3. One batch of screenshots (warn the owner first): `tools/screenshot.sh <out> res://game/battle/battle.tscn 20 --hubweapons`; `... res://game/run_ui/team_hub.tscn 30 --hubweapons`; `... team_hub.tscn 20 --hubweapons --hubshop=items`; `... team_hub.tscn 20 --hubweapons --hubweaponmodal=1`; `... battle.tscn 20 --fullsquad`. Nobody has seen: the signature button, a weapon in a hand, the taller bag rows, shortened weapon labels, and whether the wider action area still fits the full squad layout.
4. Later: part C of the animation spec (kill callbacks, pair idles, weapon-dependent clips), voice and sound, the owner's own characters.

## Open questions for the owner

- Balance: Normal is 5 points over target, Long 7 under, and fights before the boss are easy (the boss is the only wall). The balance helper raised `stat_bonus_per_rank` from 0.2 to 0.3 (an owner design number). Keep 0.3 or go back to 0.2 and retune?
- Weapons: only won fights and bosses drop weapons, reward nodes do not (a guess). A drop into a full bag (20) is lost (a guess). Right?
- The Time Eater body texture in the model was a black placeholder, so it was painted purple-grey. Fine, or does the owner have a better texture?
- Dax's moves read as sword cuts, but his skin uses gun effects; only his signature is tagged projectile.

## Known gaps and traps

- FIXED 2026-12-12: the `kiana_*` ignore rules are gone and Kiana's files are tracked. Rule from the owner: nothing that belongs to the game is ever git-ignored (see CLAUDE.md, Git).
- Commit `1160069` (weapons) may not build on its own because `battle_sim.gd` and `combatant.gd` went into the later animation commit `8a84491`. Fine for a hobby repo; do not bisect across them.
- Run saves are version 3; old saves are discarded with a warning.
- Mannequin heroes share one body, so most icons differ only by tint; Garrow, Vexa, Zephyra, Orrin have no models yet (letter squares).
- Autoplay ignores the signature move. Assist, support, victory and block animation slots exist but nothing plays them.
- A `grab_focus` "not inside tree" log error appears on the main menu (`game/main/`); harmless so far.
- Content that is placeholder and for the owner to tune: all weapon stats and signature moves, impact and poise numbers, hit-tier band limits, Time Eater moves and phases, Kiana's 2x run stats, reward-node gold (15).
