# Spec 03: account progression (the hub), lean version

> **Mostly removed on 2026-12-12**: no account progression yet, so the Shards, Collection hub, slot and buff shops, owned characters and permanent stars were deleted. Kept: the saved profile with wins per difficulty (the unlock) and the last squad, and the squad pick from the fixed roster in `content/meta/meta.tres`. The text below is the old design, for reference.

> Owner's decisions (2026-12-12). Hobby project: all numbers are placeholders in `content/meta/` the owner tunes. Rules live in plain classes (`game/meta/`), screens in `game/run_ui/`.

## What it is
- A **permanent profile** that outlives runs: the characters you own (each with a permanent star), **Shards** (the meta currency, display name is data), slot and buff levels, wins per difficulty. A new profile owns 4 characters (list in `content/meta/meta.tres`). Saved as JSON at `user://profile.json` (`SaveStore.save_profile`), separate from the run save. Never in the project folder.
- **Earning**: at the end of a run (the run-over screen pays once): per node cleared, plus a boss bonus on a win; a defeat pays a share of the per-node amount and no boss bonus. An abandoned run earns nothing.
- **Hub** (main menu button "Collection", like a bench shop with no timer), tabs:
  1. Characters: a stock of `stock_size` characters from the run roster (owned or not). Buying a new one adds it; buying an owned one raises its permanent star (cap in data). Selling an owned one refunds a share of price x star. You cannot sell below `min_owned`. The stock is seeded by a profile counter that goes up when a run ends, so leaving and re-entering the hub never rerolls it. Price per character in `price_overrides`, else `default_price`.
  2. Team slots: +1 starting squad size and +1 back-row size, rising prices, the price list length is the cap.
  3. Buffs: `MetaBuff` resources (starting gold, squad max HP %, squad attack %, shop discount %), each with price, cap, amount.
  4. Gear: a greyed "Coming soon" tab. Not designed (see `docs/wayfinder/map.md`, "Not yet specified").
- **Difficulties unlock**: Short is open; a difficulty has `unlock_requires` (the difficulty id that must have been won). Locked ones are greyed with a hint on the difficulty screen.
- **Before each run**: difficulty, then a squad pick screen: choose exactly `starting_squad_size + bought slots` heroes from your collection (fewer if you own fewer); Random fills it; the last pick is remembered. The run's shop and random pool still sell the whole `RunConfig.roster`.

## Rules that touch the run
- The profile gives a `MetaBonus` that `RunState` reads once at creation (and saves with the run): extra start gold, extra back-row slots, squad-wide max HP and attack share in `make_combatant`, shop discount on shop prices. The run's own rules are unchanged; no combat code is touched.
- **Permanent star** adds the same stat bonus as an in-run star (`stat_bonus_per_star` per star above 1) but does not change the in-run star count (merging in the shop still starts from star 1).
- Under the smoke test (`--runplay`) the profile is a fresh, unsaved one.

## Open
Gear/weapons, what else the Shards buy, balance of every number, whether stars should also unlock moves.
