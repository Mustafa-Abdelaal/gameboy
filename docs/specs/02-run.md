# Spec 02: the run (phase 4, lean version)

> **Update 2026-12-12:** the economy is now spec 04 (`04-hub-and-shops.md`). Decided there: the heal item and the shop node are gone (full heal after every fight), the rest node became a **reward node** (extra gold, may open the item shop, raises rarity odds), buying is a character shop with a shared pool and merging three copies per rank (the rank replaces the "star" in this spec). Since 31 December there are also player levels 1 to 10 (spec 04). The lines below were brought up to date with both on 31 December.

> **Read this first.** Owner's answers (2026-12-12) turned into a build plan. Hobby project: build it fast, few tests, don't over-engineer, but keep logic in plain classes and every number in `content/` so it is easy to change later. Everything marked "placeholder" is a stand-in the owner will tune.

## Owner's decisions

- The run is a node map with fights (easy and hard), reward nodes and a boss. The hero shop is always open between fights.
- Currency is **gold**, earned by winning fights, spent in shops.
- Upgrading a character = **merging copies**: three copies of a character merge into one of the next rank (stat bonus per rank, in content).
- You pick the starting squad of 3 (a Random button picks for you).
- On defeat the run ends. Nothing carries over between runs (no account progression for now).
- A run is **12 to 30 nodes depending on difficulty** (placeholder: Short 12, Normal 20, Long 30).
- **Endless mode stays** as it is, always available to try characters. The run is a second button on the main menu.
- Saving (done): the run saves at every map screen and after each shop purchase, to `user://run_save.json` (JSON, `RunState.to_dict()` / `from_dict()`: difficulty, seed, rng state as strings, gold, current node, cleared count, owned heroes by id with star and HP share, upgrades by id, an open shop's stock). The map is rebuilt from the seed. Main menu shows Continue when a save exists; Run asks "Abandon the saved run?"; a won or lost run deletes the save. Quitting mid-fight resumes at the map with that fight undone (same enemies, because the rng state is from the map save). An unknown id on load discards the save with a warning.

## Placeholder design the owner has not decided (keep it simple, mark in docs)

- Map shape: layers of 2 to 3 nodes; the player picks one node per layer, each node links to 1 to 2 nodes in the next layer; the last layer is one boss node. Node kinds by weighted random from content: easy fight, hard fight, reward. A reward node is guaranteed about every 5 layers.
- Easy fight pays less gold than hard fight; enemies come from the existing enemy pool, scaled by depth (reuse the endless wave generator and growth idea; do not duplicate it if it can be reused).
- Reward node: no fight; extra gold, and it may open the item shop (weapons and bonus team slots).
- Hero shop: 5 offers, prices by rarity from content; it also sells XP and a refresh. There is no heal item.
- Squad: starts with 3 characters. The player level (1 to 10) sets how many heroes may stand on the board: 3 at level 1, one more per level, plus up to 2 bonus team slots. A fight needs at least one hero in the front row. The other heroes wait on the bench (15 places).
- HP: the squad is restored after each fight (placeholder, noted in the doc).
- Defeat: run-over screen with nodes cleared and gold, back to menu.
