# Spec 04: the hub, the character shop and merging

> **Read this first.** The owner's design (2026-12-12) for what you see between fights in a run: a team-builder screen in the style of TFT (Teamfight Tactics) and the HSR (Honkai: Star Rail) "Currency Wars" mode. The plan is written, the four open questions were answered (see "Decided" near the bottom). Next step: build in the order at the end.

## The idea in one paragraph

Between fights you stand in a **hub**. At the top is the node map, where you pick the next node whenever you are ready. In the middle is your team seen from above. At the bottom is your **bench** of 10 slots, where bought characters wait. A **shop** button opens and closes a modal (a window on top of the hub) that sells characters for gold. Merging three copies of a character makes one stronger copy.

## Words used here

| Word | Meaning |
|---|---|
| Rarity | A character's tier, shown as stars: 1-star or 3-star. It sets the shop price and how strong the character is. Fixed per character. |
| Rank | How many times a character has been merged: rank 1 (base) to rank 4. The code calls this `star` today; the docs and screens say rank. |
| Pool | The shared stock the shop draws from. 27 copies of every character at the start of a run. |
| Bench | 10 slots below the team where bought characters wait. Characters on the bench do not fight. |
| Board | The team positions: 4 front row, 4 back row, 1 support. Same as the battle layout. |

## Economy

- A run starts with **0 gold** and a **random squad of 3** characters (placed on the board).
- Every node you win pays **10 gold** (number in `content/run/`).
- You can sell a character back (see Decided). A 1-star character costs **1 gold** per copy. A 3-star character costs **3 gold** per copy.
- Reward nodes (see below) pay extra gold.
- You keep full HP between fights (decided: full heal after every fight). So there is no heal item.

## The character shop

1. It always exists. You can open it in the hub at any time between nodes.
2. It shows **5 random offers** drawn from the pool. Each offer is one copy of one character. Higher-rarity characters show up less often (weights in `content/run/`).
3. Buying an offer moves one copy from the pool to your bench and empties that offer slot.
4. **Refresh**: the shop gets 5 new offers for free after every node, and also when you buy all 5. An extra refresh in between is optional and costs 1 gold.
5. A bought copy needs a free bench slot. With a full bench you cannot buy.

## Merging

1. Three copies of the same character at the same rank (on the bench or the board, any mix) merge into one copy of the next rank. It happens automatically the moment you own the third copy.
2. Rank 4 is the top. It needs 27 copies in total (3 x 3 x 3), which is exactly the pool size, so it is possible but takes the whole pool.
3. Each rank adds a stat bonus. The numbers live in content, same place as today's star bonus.
4. Merged-away copies do not go back to the pool.

## Stats in run mode

Run mode has its own base stats per character, because the Endless mode stats are nearly equal for everyone. Each character gets a row in `content/run/` with rarity, shop price, and run base stats. **Kiana is rarity 3, costs 3 gold per copy, and has much higher base stats** than the 1-star characters (numbers are placeholders for the owner to tune).

## Node kinds

| Node | What it does |
|---|---|
| Easy fight / hard fight | A fight. Pays gold. Hard pays more. Later it also drops a weapon (spec 05). |
| Reward node (replaces the old rest node) | No fight. Gives extra gold. Some reward nodes (decided when the map is made, chance `reward_item_shop_chance`, marked "+ Item shop" on the map) also hold a special item shop (weapons, spec 05) on its own screen, reached with a "Visit item shop" button. It is gone when you leave the node. Raises the chance of higher-rarity offers in both shops, for the rest of the run. |
| Boss | The last node. One boss picked from a pool (Hollow Tyrant, Time Eater). |

The old shop node goes away, because the character shop is always open.

## The hub screen

- Top: the node map with the next choices highlighted. Picking one starts that node.
- Middle: the team on the board, seen from a higher camera, front row, back row and support.
- Bottom: the bench of 10 slots. Drag a character between bench and board, or between board slots.
- A shop button opens the shop modal. A gold counter is always visible.

## Decided (owner, 2026-12-12)

1. **Selling is allowed.** A character on the bench or board sells for what it cost to buy; a merged one sells for price x the base copies in it (rank 2 = 3 copies, rank 3 = 9, rank 4 = 27). Sold copies do not return to the pool. You cannot sell your last character. How (built 2026-12-31): drop the character on the Shop button (or on Sell), press Backspace or the gamepad's X while it is highlighted, or pick it and press Sell; a window then asks "Sell ... for N gold?" with the highlight on Keep. The share of the price that comes back is `sell_share` in `content/run/run.tres` (1 = all of it).
2. **The rarity boost is permanent** for the rest of the run (each reward node adds an amount, up to a cap, both in `content/run/`); it is not cleared when a fight starts. **The item shop is not permanent**: it exists only at the reward nodes marked with it, only while you stand in that node, with fresh offers each visit. The character shop modal has no item tab any more.
3. Merged-away copies do **not** return to the pool.
4. A bench character can swap with a character in a full board slot.

## Build order

1. Run data: rarity, price, run base stats, pool size, shop size, refresh cost, gold per node, in `content/run/`. Kiana as rarity 3.
2. Plain classes in `game/run/`: the pool, the shop (5 offers, weights, refresh, auto-refresh), the bench, merging. Saving them in the run save.
3. Node kinds: replace rest with reward, remove the shop node, boss pool.
4. The hub screen (map, board, bench, shop modal). DONE (2026-12-12): `game/run_ui/team_hub.tscn`; see architecture.md.
5. Play-test with the balance bot, tune.
