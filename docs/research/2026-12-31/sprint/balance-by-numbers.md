# Balance by numbers (worked out on paper, 31 December 2026, 23:5x)

> **Read this first.** This is the game's balance computed from the data files alone, with a small Python script, no playing.
> Verdict: the Flame Reaver boss cannot be beaten on paper (it needs about 66 rounds to kill and a hero lives 3), every hero but Kiana is nearly the same hero, and gold is so plentiful that hero prices mean nothing.
> Next step: apply the "tonight" bundle below (4 numbers), after checking it against what the boss-tuning helper already changed.

These are main's numbers, so read them as "before the boss helper's tuning".

## The damage formula in plain words

From `game/combat/effect_context.gd:146-164` (`deal_damage`) and `:90-94` (`mitigate`):

1. Raw damage = the attacker's attack x the move's multiplier (a move with several hits splits its multiplier over them).
2. A critical hit (a lucky stronger hit) has a 10% chance and multiplies by 1.5 (`content/balance/balance.tres`: `base_crit_chance = 0.1`, `base_crit_multiplier = 1.5`). On average that is x1.05.
3. Defense removes a share: `return raw * (1.0 - defense / denominator)`, where the denominator is defense + 200 (`defense_constant = 200.0`). Defense 60 removes 23%.
4. Then the target's flat cut is subtracted from each hit (`- target.flat_damage_cut`).
5. If the target still has shield layers (a bar of hits it must take on its weak element before it "breaks"), x0.7 (`layer_damage_multiplier`). If it is broken, x1.4.
6. Then the class and type match-ups (x1.2 for a good type match), rounding, and any shield status soaks some.

**Worked example.** Welt (attack 150) uses his light, "Edge of the Void" (multiplier 1.56, 3 hits, `content/moves/welt_light.tres`), on the Flame Reaver (defense 60, flat cut 10, shield layers up).
150 x 1.56 = 234 raw, so 78 per hit. Defense: 78 x (1 - 60/260) = 60. Flat cut: 60 - 10 = 50. Layers: 50 x 0.7 = 35 per hit, **105 in total**, no crit. The boss has about 40,000 health at the end of a Short run. That one turn removes a quarter of one percent.

**Turn order.** Each unit waits 10000 / speed, the lowest goes next (`game/combat/README.md` line 10). So speed 130 gets 30% more turns than speed 100.

## What I assumed (all of it changes the numbers)

- Heroes use the stats in the run's own table (`content/run/run.tres`, the `rc_*` blocks), rank 1, no weapon, no status effects, no type or class bonus.
- Rotation: the loop that costs no skill points overall (skill points are the shared pool that light and heavy attacks spend and basics refill): one basic, then the better of light or heavy. The ultimate fires whenever it is charged.
- Energy: from the moves, plus half a hit taken per own turn (10 energy per hit taken).
- Hero damage is measured against defense 60. "Round" means one turn of a speed-100 unit.
- Typical team: 4 heroes in the front row, each doing the median hero's damage. A typical hero has 900 health and 55 defense.
- A boss's single-target attacks are spread evenly over the 4 front heroes. Only its first-phase move mix is counted: later phases, summoned helpers, the marked "telegraphed" attacks and breaking the boss are NOT counted.
- Boss depth: a Short run has 12 stops laid 2 to 3 wide, so I took the boss at about row 6 after about 5 stops (Normal: row 9, Long: row 13). Not confirmed in the map code. Enemy health grows x1.035 and attack x1.025 per row.
- Gold: stops are picked by the map weights (easy 4, hard 3, reward 2), every fight is won, no shop refreshes or weapons bought.

## Heroes (full table: the script's output)

| Hero | Price | Damage per own turn | Per round (speed counted) | Extra damage per skill point | Turns to charge ultimate |
|---|---|---|---|---|---|
| Kiana | 3 | 460 | 598 | 121 | 3.3 |
| Sonic | 1 | 239 | 311 | 88 | 3.2 |
| Acheron | 1 | 276 | 279 | 133 | 3.3 |
| Welt | 1 | 263 | 263 | 121 | 3.5 |
| Alice, Madara, Phainon, Gilgamesh, Gintoki | 1 | 239 | 239 | 88 | 3.2 |
| Jotaro, Raiden Mei, Archer, Saber, Kenshiro | 1 | 231-239 | 231-237 | 68-88 | 3.2-3.6 |
| Kafka, Himeko | 1 | 214 | 217-226 | 36-79 | 3.5 |
| Mydei | 1 | 194 | 190 | 63 | 3.6 |
| Mash | 1 | 109 | 103 | 47 | 3.6 |
| Shirou | 1 | 58 (not modelled, see below) | 58 | - | 3.8 |

Every ultimate charges in 3.2 to 3.8 turns. Survival against each boss is in the boss table, because 16 of 19 heroes have the same 880-1000 health and 45-65 defense.

## Bosses and enemies

Boss health in a run = base x 5.2 (`boss_hp_mult`, `content/run/run.tres:412`) x growth; attack = base x 2.6 (`boss_attack_mult`, `run.tres:413`) x growth.

| Boss (end of a Short run) | Health | Rounds for 4 typical heroes to kill it | Damage to each front hero per round | A 900-health hero lives |
|---|---|---|---|---|
| Flame Reaver | 40,100 | 66 | 301 | 3.0 rounds |
| Cocolia | 24,700 | 24 | 58 | 15.7 rounds |
| Aml boss | 24,700 | 24 | 91 | 9.9 rounds |

At the end of a Short run the player can field about 8 heroes (see gold), so two front rows' worth. Team life is about twice a hero's life: 6 rounds against the Flame Reaver (needs 66), 31 against Cocolia (needs 24), 20 against the Aml boss (needs 24). That matches the earlier measurement of 0, 9 and 6 wins in 20, which is a good sign the paper model is roughly right.

Normal enemies: the three small ones (Silvermane gunner, Lycan, Dream figure: 350 health, defense 20) die in a third of a round and do 15 damage per round to each hero. The four big ones (1400 health) take 2 rounds each. A hero loses under 3% of its health per round to any normal enemy, and health is restored after each fight (`restore_hp_after_fight = true`), so normal fights cannot be lost on paper.

## The gold curve

- Average gold per stop: 14.4 (easy fight 10, hard fight 20, reward stop 15). A hero costs 1 gold (18 heroes) or 3 (Kiana). So hero prices never limit anything.
- The real cost is the team limit. Experience can be bought at 1 gold each (`xp_buy_cost = 4` for `xp_buy_amount = 4`), a win gives 2. Reaching level 10 needs 180 in total.
- After 5 stops (Short boss): about 72 gold, enough for level 6 (8 heroes) with 20 gold left. After 8 stops (Normal): level 8, 10 heroes. After 12 (Long): level 10, 12 heroes.
- The 50 gold for beating the boss (`gold_boss`, `run.tres:389`) is paid as the run ends, so it buys nothing.

## Outliers, ranked by how much fixing them gains

1. **Flame Reaver cannot be beaten.** `content/enemies/flame_reaver.tres:82` `max_hp = 6500`, `:84` `attack = 160`, plus `shield_layers = 24` and `flat_damage_cut = 10`. The other two bosses have 4000 health and 100 attack with no layers and no cut. Suggested: `max_hp = 2600`, `attack = 50` (gives about 26 rounds to kill, a hero lives about 9.6 rounds, close to Cocolia). Small. Needs Godot only to re-measure the win rate.
2. **Aml boss is a little too deadly.** `content/enemies/aml_boss.tres:45` `attack = 100`. Suggested 80 (hero lives 12 rounds, team life 25 against 24 needed). Small.
3. **Kiana is 2.5 times a normal hero for 3 gold.** `content/run/run.tres:94` `price = 3`, with `max_hp = 2000`, `attack = 300`, `speed = 130` in the lines below it. One team slot of Kiana is worth 2.5 slots of anyone else, and slots are the scarce thing. Suggested tonight: `attack = 190`, `max_hp = 1300` (about 1.6 times a normal hero). Small.
4. **Hero prices mean nothing.** `price = 1` on 18 rows of `run.tres` against 14.4 gold per stop. Suggested (fuller pass): price 3 for normal heroes, 9 for Kiana's rarity, so a hero costs about a fifth of a stop. Medium, changes the feel of the shop.
5. **Mash does 43% of a normal hero's damage** (`run.tres:237`, attack 105, defense 100). Fine if her shield is worth it: needs play.
6. **Fifteen heroes are the same stat block** (900 / 150 / 55 / 100) with near-identical move multipliers, so the shop choice is only looks. Fuller pass.
7. **Normal enemies are trivial** (see above). The small three: `content/enemies/silvermane_gunner.tres:35`, `lycan.tres:28`, `dream_figure.tres:35`, all `max_hp = 350`. Suggested 600. Or raise `hard_attack_mult` from 1.5 to 2.5 (`run.tres:410`). Small.
8. **Sonic** gets speed 130 at full attack (`run.tres:259` block): 30% above the pack for price 1. Suggested speed 115. Small.

## Three bundles

**Tonight (smallest safe set, 4 numbers, all in data):** Flame Reaver `max_hp` 2600 and `attack` 50; Aml boss `attack` 80; Kiana `attack` 190 (and `max_hp` 1300 if a fifth number is fine). First check these against the boss helper's own changes, so the Flame Reaver is not weakened twice.

**Fuller pass:** hero prices 3 and 9; small enemies to 600 health or hard fights to x2.5 attack; Sonic speed 115; give the 15 same-stat heroes two or three stat shapes (fast and frail, slow and tough); pay part of the boss gold earlier or drop it.

**Needs real play:** whether Mash's shield and Shirou's kit pay for their low damage; whether the Flame Reaver's shield layers and marked attacks are fun once it can be beaten; whether 8 heroes at the Short boss feels right; whether slows and other stacking effects (the owner wants them uncapped) make bosses easy.

## How to rerun

`cd /mnt/f/Projects/gameboy && python3 -I /tmp/claude-1000/s/814705318188/scratchpad/sprint/balance-by-numbers/balance_by_numbers.py`
The script is in a temporary folder that a reboot can clear: `/tmp/claude-1000/s/814705318188/scratchpad/sprint/balance-by-numbers/balance_by_numbers.py` (its last output is `/tmp/claude-1000/s/814705318188/scratchpad/sprint/balance-by-numbers/output.txt`). Copy it into `tools/` to keep it. It only reads text files. The assumptions are constants at its top (`REF_DEF`, `HITS_TAKEN`) and the row numbers in its two loops.

## Not checked

- Shirou: his damage of 58 is the script failing to read his kit (his spender is a stance move), not a finding.
- Statuses (slow, Shock, damage over time, buffs), weapons, ranks from merging 3 copies, back-row assists, the supporter, class and type match-ups, weakness breaks.
- Boss phases, summons, marked attacks. Hollow Tyrant and Time Eater (not in the run's boss list).
- Where exactly the boss sits and how many stops come before it (I assumed row 6 and 5 stops on Short).
- The boss helper's tuned numbers. The exact effect of the flat cut on moves with many hits (I took 2 hits per turn).
- The suggested values were not re-run through the script or the game.
