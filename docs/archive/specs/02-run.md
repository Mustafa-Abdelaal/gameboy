# Spec 02: the run (phase 4, lean version)

> **Update 2026-12-12:** the economy is now spec 04 (`04-hub-and-shops.md`). Decided there: the heal item and the shop node are gone (full heal after every fight), the rest node became a **reward node** (extra gold, may open the item shop, raises rarity odds), buying is a character shop with a shared pool and merging three copies per rank (the rank replaces the "star" in this spec). The sections below that mention shops, rest cards or stars are out of date.

> **Read this first.** Owner's answers (2026-12-12) turned into a build plan. Hobby project: build it fast, few tests, don't over-engineer, but keep logic in plain classes and every number in `content/` so it is easy to change later. Everything marked "placeholder" is a stand-in the owner will tune.

## Owner's decisions

- The run is a node map with fights (easy and hard), shops, rest stops and a boss.
- Currency is **gold**, earned by winning fights, spent in shops.
- Upgrading a character = **merging copies**: buying a character you already own raises its star level (stat bonus per star, in content).
- Starting characters are **random** in the run.
- On defeat the run ends. Nothing carries over between runs (no account progression for now).
- A run is **12 to 30 nodes depending on difficulty** (placeholder: Short 12, Normal 20, Long 30).
- **Endless mode stays** as it is, always available to try characters. The run is a second button on the main menu.
- Saving (done): the run saves at every map screen and after each shop purchase, to `user://run_save.json` (JSON, `RunState.to_dict()` / `from_dict()`: difficulty, seed, rng state as strings, gold, current node, cleared count, owned heroes by id with star and HP share, upgrades by id, an open shop's stock). The map is rebuilt from the seed. Main menu shows Continue when a save exists; Run asks "Abandon the saved run?"; a won or lost run deletes the save. Quitting mid-fight resumes at the map with that fight undone (same enemies, because the rng state is from the map save). An unknown id on load discards the save with a warning.

## Placeholder design the owner has not decided (keep it simple, mark in docs)

- Map shape: layers of 2 to 3 nodes; the player picks one node per layer, each node links to 1 to 2 nodes in the next layer; the last layer is one boss node. Node kinds by weighted random from content: easy fight, hard fight, shop, rest. A shop is guaranteed about every 5 layers.
- Easy fight pays less gold than hard fight; enemies come from the existing enemy pool, scaled by depth (reuse the endless wave generator and growth idea; do not duplicate it if it can be reused).
- Rest node: pick 1 of 3 squad upgrade cards (reuse the endless reward cards).
- Shop: 3 random characters for sale (price by rarity-free flat price from content, placeholder) plus a "heal squad" item. Buying a duplicate merges (star +1, max star from content).
- Squad: starts with 3 random characters. Fights use up to the front-row size; extra characters sit in the back row automatically if they have an assist, otherwise bench. Arrange before a fight with the existing team-select screen limited to owned characters if that is easy; otherwise auto-arrange.
- HP: the squad is restored after each fight (placeholder, noted in the doc).
- Defeat: run-over screen with nodes cleared and gold, back to menu.
