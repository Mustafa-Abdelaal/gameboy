# Spec 04: the hub, the character shop and merging

> **Read this first.** The owner's design for what you do between fights in a **run** (the node-map mode: a map of fights and shops with a boss at the end).
> It is built. Its numbers were checked against the data on 1 January 2027; nothing was played or run for that check.
> Next step: the owner plays it and tunes the numbers.

## The idea in one paragraph

Between fights you stand in a **hub**. At the top is the node map, where you pick the next node whenever you are ready. In the middle is your team. At the bottom is your **bench** of 15 slots, where bought characters wait. A **shop** button opens and closes a modal (a window on top of the hub) that sells characters for gold. Merging three copies of a character makes one stronger copy.

## Words used here

| Word | Meaning |
|---|---|
| Rarity | A character's tier: 1 or 3. It is fixed per character. The price and base stats are set in that character's own row in the data. |
| Rank | How many times a character has been merged: rank 1 (base) to rank 4 (`max_rank`). |
| Pool | The shared stock the shop draws from. 27 copies of every character at the start of a run (`pool_copies`). |
| Bench | 15 slots below the team where bought characters wait. Characters on the bench do not fight. |
| Board | The team positions: 4 front row, 10 back row, 1 support, all open from the start. The team limit says how many may be filled (see "Player level and team limit"). |

## Economy

All numbers below are in `content/run/run.tres`, quoted as field names. They are first guesses.

- A run starts with **0 gold** (`gold_start`).
- You also start with **3 heroes** (`starting_squad_size`). You can choose them before the run, or take a random three. The random pick comes from the heroes that have a row in the run's data, and the run's seed (the number all its random choices grow from) decides it.
- Winning a fight pays gold: easy **10** (`gold_easy`), hard **20** (`gold_hard`), boss **50** (`gold_boss`).
- A reward stop (no fight) pays **25** gold (`reward_gold`).
- A hero costs **1 gold**. Kiana, the only rarity 3 hero, costs **9** (the price field in each hero's row).
- Selling a hero pays back the full price (`sell_share` 1.0, see "Decided").
- Your team is healed to full after every fight (`restore_hp_after_fight`), so there is no heal item.

## The character shop

1. It always exists. You can open it in the hub at any time between nodes.
2. It shows **5 random offers** drawn from the pool. Each offer is one copy of one character. Rarity 3 heroes show up less often: weight 10 against 90 for rarity 1 (`weight_rarity_3`, `weight_rarity_1`). The number of offers is `shop_size`.
3. Buying an offer moves one copy from the pool to your bench and empties that offer slot.
4. **Refresh**: the shop gets 5 new offers for free after every node, and also the first time at a stop that you buy all 5 (`free_refreshes_per_stop` in `content/run/run.tres`; after that the slots stay empty until you pay or finish a node). An extra refresh in between is optional and costs 1 gold (`refresh_cost`). The item shop (weapons) follows the same rule with its own number, `free_weapon_refreshes_per_stop` (1): after that it stays empty until a paid refresh (`item_shop_refresh_cost`).
5. A bought copy needs a free bench slot. With a full bench you can only buy a copy that merges straight away.

## Merging

1. Three copies of the same character at the same rank (on the bench or the board, any mix) merge into one copy of the next rank. It happens automatically the moment you own the third copy.
2. Rank 4 is the top. It needs 27 copies in total (3 x 3 x 3, from `merge_copies` 3 and `max_rank` 4), which is exactly the pool size, so it is possible but takes the whole pool.
3. Each rank adds a stat bonus of 0.3 of the base stats (`stat_bonus_per_rank`).
4. Merged-away copies do not go back to the pool; selling the merged hero returns all the copies in it.

## Stats in run mode

Run mode has its own base stats per character, because the Endless mode stats are nearly equal for everyone. Each character gets a row in `content/run/` with rarity, shop price, and run base stats. **Kiana is rarity 3, costs 9 gold per copy, and has much higher base stats** than the rarity 1 characters (2000 health, 300 attack, 45 defence, 130 speed; placeholders for the owner to tune).

## Node kinds

| Node | What it does |
|---|---|
| Easy fight / hard fight | A fight. Pays gold. Hard pays more. A won fight also drops 1 weapon (`weapon_drops_per_node`, spec 05). |
| Reward node | No fight. Gives 25 gold. Reward nodes (decided when the map is made, chance `reward_item_shop_chance`, now 1.0 so every one; marked "+ Item shop" on the map) also hold a special item shop (weapons, spec 05) on its own screen, reached with a "Visit item shop" button. It is gone when you leave the node. Raises the chance of higher-rarity offers in both shops, for the rest of the run. |
| Boss | The last node. One boss picked from a pool of three (`bosses`: Flame Reaver, Cocolia and a third, `e_aml_boss`; its on-screen name was not checked). |

There is no shop node: the character shop is always open.

## The hub screen

- Top: the node map with the next choices highlighted. Picking one starts that node.
- Middle: the team on the board: front row, back row and support.
- Bottom: the bench of 15 slots. Drag a character between bench and board, or between board slots.
- A shop button opens the shop modal. A gold counter is always visible.

## Decided (owner, 2026-12-12)

1. **Selling is allowed.** A character on the bench or board sells for what it cost to buy; a merged one sells for price x the base copies in it (rank 2 = 3 copies, rank 3 = 9, rank 4 = 27). Sold copies go back to the pool (changed 2027-01-01 to stop the free shop refresh). You cannot sell your last character. How (built 2026-12-31): drop the character on the Shop button (or on Sell), press Backspace or the gamepad's X while it is highlighted, or pick it and press Sell; a window then asks "Sell ... for N gold?" with the highlight on Keep (not checked). The share of the price that comes back is `sell_share` in `content/run/run.tres` (1 = all of it).
2. **The rarity boost is permanent** for the rest of the run (each reward node adds an amount, up to a cap, both in `content/run/`); it is not cleared when a fight starts. **The item shop is not permanent**: it exists only at the reward nodes marked with it, only while you stand in that node, with fresh offers each visit. The character shop modal has no item tab any more.
3. Merged-away copies do **not** return to the pool until the hero holding them is sold.
4. A bench character can swap with a character in a full board slot.

## Player level and team limit (owner, 31 December 2026)

The owner's words: "let's have levels from 1 to 10, at 1 you can have team limit of 3 and you get extra team slot for each level so now the max is 13 normally at max level with 2 you can get in special reward shops (where there's weapons also). And keep all slots available but you should have at least 1 character in front row (the team slots are max with min 1 in front so you can have just 1 character and it's fine). So now the gold you get can buy XP to increase your level or buy new heroes or refresh hero store, it's a mix of HSR currancy wars with TFT with some of my personal preferences". XP and heroes are bought in the same hero shop. The bench holds 15.

- **Player level:** every run starts at level 1 and can reach level 10. It belongs to the run and is kept in its save.
- **Team limit:** how many heroes may stand on the board in total. One hero too many is refused with a message; swapping with a hero on the board always works. A full team never loses a hero.
- **XP:** the hero shop sells it (the button beside Refresh), and every won fight gives a little. XP left over after a level counts towards the next.
- **Bonus team slots:** the item shop of a reward node sells them, 2 at most in a run.
- **Front row:** a fight starts only with at least one hero in front. One hero alone may fight. Reward nodes open either way.
- **Old saves:** a save from before levels gets the lowest level whose limit holds the heroes on its board.

The numbers are in `content/run/run.tres`:

| Field | Now | Meaning |
|---|---|---|
| `team_limits` | 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 | Heroes allowed at each level. 3 plus one per level gives 12 at level 10, and 14 with both bonus slots (settled; the quote above says 13). |
| `xp_to_next` | 4, 8, 12, ... 36 | XP from each level to the next (placeholder) |
| `xp_buy_cost`, `xp_buy_amount` | 4 and 8 | Gold for one press of Buy XP, and the XP it gives (placeholder) |
| `xp_per_win` | 4 | XP for a won fight, 0 turns it off (placeholder) |
| `bonus_team_slots_max`, `bonus_team_slot_price` | 2 and 20 | Bonus slots in a run, and gold for each (price is a placeholder) |
| `front_size`, `back_size`, `support_size`, `bench_size` | 4, 10, 1, 15 | Places |

## Build order (steps 1 to 4 are built)

1. Run data: rarity, price, run base stats, pool size, shop size, refresh cost, gold per node, in `content/run/`. Kiana as rarity 3.
2. Plain classes in `game/run/`: the pool, the shop (5 offers, weights, refresh, auto-refresh), the bench, merging. Saving them in the run save.
3. Node kinds: replace rest with reward, remove the shop node, boss pool.
4. The hub screen (map, board, bench, shop modal). DONE (2026-12-12): `game/run_ui/team_hub.tscn`; see architecture.md.
5. Play-test with the balance bot (a computer player that plays many runs), tune. Not checked how far this has gone.
