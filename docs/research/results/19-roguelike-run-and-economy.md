# 19 · The run: node map, shop, rewards and pacing

> **Read this first**
> **Answer:** our map shape is fine and close to Slay the Spire's, but the economy is not tuned yet. Gold pays 10 to 20 times the price of a hero, so a player who rerolls for their own heroes reaches rank 3 or 4 by the boss, while the bot that set the 47% win rate fills its bench, stops rerolling and stays at rank 2; and a merge gives one hero only +30%, so three copies are worth more unmerged. Fix the bot first, then move gold to a TFT-like scale (about 5 a node, interest, reroll 2) and make each rank about ×1.6.
> **Confidence:** high on what the code does (read, and ported to a scratch model); medium on the proposed numbers (economy model only, no combat, no Godot run); the other games' numbers come from official pages, Steam stats and fan wikis.
> **Next step (about half a day, phase E):** make `tools/balance_sim.gd` start from the player's 4-hero roster and reroll for heroes it already owns, then rerun 30 runs per length and log gold left and best rank at the boss.

Research for brief [`19-roguelike-run-and-economy.md`](../19-roguelike-run-and-economy.md). Written 2026-12-14 against repo `main` at `5069d6d`. Engine: Godot **4.8** (from the brief). I did **not** run Godot: running a downloaded engine needs the owner's yes, so every test here comes from a small Python model of the run's rules (section 6) that I wrote outside the repo. Nothing in the game, its tools or its content was changed.

The run is frozen until phase E (`docs/STATE.md`). Nothing here should be built before then; the report is for when phase E opens.

Marks used on every claim, with a source number [S#] from the list at the end:

- **verified**: I read it in the primary source (our repo, a developer's own words, an official page, Steam's own stats page) or ran it myself on 2026-12-14.
- **reported**: a secondary source says so (fan wiki, guide site, press), or a primary source says it but I could not check it in the game.
- **guess**: my own judgement, with the reason.

Briefs 15 (enemies) and 18 (combat depth) overlap with this one. This report stops at the run around the fights.

## Words used here

- **Run:** one attempt from the squad pick to the boss or a loss.
- **Node:** one stop on the map: an easy fight, a hard fight, a reward, or the boss.
- **Layer:** one column of the map. You pick one node in each layer, so the number of layers is the number of nodes you actually play.
- **Door:** one of the nodes you can move to next. A choice is **real** when the doors lead to different kinds of node.
- **Hub:** the shop screen between nodes where you buy heroes and rearrange the squad.
- **Reroll (refresh):** paying to swap the shop's offers for new ones.
- **Interest:** extra gold paid for gold you keep, such as 1 per 10 held. It makes saving a choice.
- **Pool:** the shared stack of copies of each hero the shop draws from (27 copies each here).
- **Rank (star-up):** buying copies of a hero you own. Three copies of one rank merge into one copy of the next rank (our max is rank 4, which takes 27 copies).
- **Bench:** where bought heroes wait (10 slots). The board holds the squad that fights (4 front, 4 back, 1 support).
- **Power index:** my rough measure of a hero's strength: HP × attack. Rank multiplies both by (1 + 0.3 × (rank − 1)), so the index grows with that factor squared.
- **Meta progression:** anything that carries over between runs.
- **Funnel:** how many players reach each step (from Steam's global achievement percentages).

## 1. What the brief gets wrong or already has

1. **"Random starters" is not what is built.** The player picks exactly 3 of 4 fixed heroes (Ashbrand, Liora, Tamsin, Brann) from `content/meta/meta.tres`; the Random button only picks among those 4, so there are 4 possible squads [S6] **verified**. The vision still says the run "starts with random starter characters" [S7] **verified**. One of the two needs to change; see option G.
2. **The bot does not start like the player.** `tools/balance_sim.gd` picks a random 3 of all 14 heroes, Kiana included (the only rarity-3 hero, 1600 HP and 220 attack against about 900 and 150 for the rest) [S1][S4] **verified**. The balance log says Kiana was in 29 of 30 runs [S5] **verified**. The 47% Short win rate in the brief is therefore measured with a squad the player cannot pick.
3. **The bot plays the shop much worse than a person would, so the 47% is not a human win rate.** It buys the cheapest offer of any hero, never sells, and refreshes only while the bench has room [S4] **verified**. In my model of its rules it fills the bench with single copies early in the run, never rerolls (0 rerolls per run) and reaches rank 2 at best, with 31 to 133 gold unused before the boss. A player who only buys copies of their own heroes reaches rank 3 or 4 (section 6) [S10] **verified in the model**. The balance log's "gold unspent 38 / 40 / 24" fits this [S5] **verified**.
4. **`node_count` is the size of the map, not the length of the run.** Short has 12 map nodes but you play 4 or 5 of them plus the boss; Normal 7 to 9; Long 10 to 14 [S2][S10] **verified**. Report 15 says the same for Short [S9]. The old run spec says "12 to 30 nodes depending on difficulty" [S7] **verified**, which reads as nodes played. If that was the intent, today's runs are less than half as long as planned. Ask the owner which was meant.
5. **The map does have a shop, but not as a node.** The hero shop opens before every node and refreshes for free after every node; the item (weapon) shop appears at half of the reward nodes [S1][S3] **verified**. So the "shop node" decision of Slay the Spire does not exist here: the shop is always on.
6. **Enemy count never grows.** Extra enemies come every `enemy_step_layers` = 15 layers [S1][S3], but the longest map has 14 layers before the boss [S10] **verified**. The setting does nothing today.
7. **Stale notes:** the phase-4 checklist in `docs/roadmap.md` still lists a heal item, rest cards and stars, which no longer exist, and `offer_price` comments mention a "permanent discount" that was removed [S3][S7] **verified**. Harmless, but they will confuse the next person to tune the run.
8. **A merge makes the squad weaker while the board has room.** Merging is automatic the moment you own a third copy [S3][S7] **verified**. Each rank adds 30% to HP and attack (`stat_bonus_per_rank` = 0.3) [S1] **verified**, so one rank-2 hero has 1.3 × 1.3 = 1.69 times the HP × attack of a rank-1 copy, while the three copies it ate had 3 times as much between them. Each merge keeps only about half (rank 2: 56%, rank 3: 50%, rank 4: 47%) [S10] **verified** (arithmetic). In TFT a 2-star has 150% attack and 180% health (2.7 times, 90% of three 1-stars), a 3-star 225% and 324% [S12] **reported**. With 9 board slots and a start of 3 heroes, keeping copies apart is stronger for most of a run, and in a turn-based game three heroes also get three turns **guess** (combat not run). The model shows it: on Long, three rank-3 Kianas merge into one rank-4, and the best-four power index ends *lower* than on Normal (section 6.2).
9. **Already solved:** upgrade by duplicates works (3 merge into 1, max rank 4, sell value is price × 3^(rank − 1)), the rarity-3 boost from reward nodes works, the map is seeded and every node has 1 or 2 links [S2][S3] **verified**.

## 2. How the games build a run (question 1)

### 2.1 Comparison

| Game | Map shape | Shop | Choices per run | How often a choice is real |
|---|---|---|---|---|
| **Slay the Spire** | 3 acts of 15 floors on a 7×15 grid with 6 paths; floor 1 all monsters, floor 9 treasure, rest site before the boss; boss shown on the map [S21][S22] **reported** | Merchant node: 5 class cards (one at half price), 2 colourless, 3 potions, 3 relics, card removal [S20] **reported** | About 15 path picks an act, plus a card pick after most fights | Always at a split: rooms that split lead to different kinds, and elites, shops and rest sites are never back to back [S21] **reported** |
| **Hades** | 4 regions; boss at chamber 14, 24 and 36 (Tartarus, Asphodel, Elysium); each door shows its reward before you go in [S27] **reported** | Charon's shop, 3 items [S27] **reported** | One door pick per chamber (1 to 3 doors), plus boon picks | Most: rewards differ in kind (run power vs. permanent currency) [S27] **reported** |
| **Arknights IS** | 6 floors, a fixed hard boss on floor 5; Operation, Emergency, Face-Off, Trader and boss nodes; some nodes need a key item [S32] **reported** | Trader node, paid in Originium Ingots; recruiting uses a second currency (Hope) [S32] **reported** | Several node picks per floor plus recruit picks | Most: node kinds differ in risk and reward [S32] **reported** |
| **HSR Currency Wars** (v3.7, 5 Nov 2025) | Stages of combat, reward and event nodes, 3 random bosses a run; losing a stage costs squad HP (start 100) instead of ending the run [S17][S18] **reported** | Shop after every battle, lockable; heroes cost 1 to 5 by colour [S18] **reported** | Shop every stage, plus node and "investment" picks | Every shop visit (TFT-style) [S18] **reported** |
| **TFT** | No map: rounds of PvE and PvP until one player is left [S11] **verified** | 5 offers every round, free refresh each round, reroll 2 [S11] **verified** | A shop and positioning decision every round | Every round: buy, reroll, save for interest, or level [S11] **verified** |
| **Monster Train** | 8 battles; major bosses on rings 3, 6, 8; minor bosses on 1, 2, 4, 5, 7 [S33] **reported** | Merchants on the paths [S34] **verified** | One path pick between battles | Always: one path has spell upgrades, Pyre heal and purge, the other unit upgrades, money and card copy [S34] **verified** |
| **Ours** | Layers of 2 to 3 nodes, one pick per layer, reward forced every 5th layer, layer 1 fights only, boss last [S2] **verified** | Hero shop before every node (5 offers), weapon shop at half the reward nodes [S1][S3] **verified** | 4 to 14 node picks | **34 to 38%** of steps offer doors of different kinds; 42 to 48% of steps have only one door (section 6.1) [S10] **verified in the model** |

### 2.2 What to copy, what to avoid

- **Copy: every split is a real choice.** Slay the Spire and Monster Train make the doors differ by rule [S21][S34]. Ours leaves it to chance, so about two steps in three are not a choice. A rule "two doors never lead to the same kind" is a few lines in `RunMap` **guess**.
- **Copy: show what is behind the door.** Hades shows the reward on every door [S27], Slay the Spire shows the whole map and the boss [S22]. Report 15 already asks to show the boss on the map [S9]; I agree.
- **Copy: a hard optional node.** Elites (Slay the Spire), Emergency (Arknights) and minor bosses (Monster Train) give a risk-for-reward pick [S21][S32][S33]. Our "hard" fight is that node, but with full HP after every fight it has no risk (section 4.3). Report 15's elite fits here [S9].
- **Avoid: a shop that is always open and always cheap.** TFT can keep the shop open every round because gold is tight (5 a round, reroll 2) [S11]. Ours keeps it open with gold that is not tight (section 3), so the shop decision mostly disappears **guess**, backed by section 6.
- **Avoid: settings that cannot trigger** (enemy step, section 1.6).

## 3. Economy (question 2)

### 3.1 Comparison

| Game | Income | Prices | Reroll | Interest | Duplicates |
|---|---|---|---|---|---|
| **TFT** | 5 a round (less early), +1 per PvP win, streak +1 to +3 [S11] **verified** | Champions 1 to 5 gold [S12] **reported** | 2 gold, plus one free each round [S11] **verified** | 1 per 10 held, max 5 [S11] **verified** | 3 = 2-star, 9 = 3-star; pool 30/25/18/10/9 copies by cost (changes by set) [S12] **reported** |
| **TFT Hyper Roll** | Fast mode built to finish "in 20 minutes (or sooner…)": no interest, no streak gold, no buying XP [S13] **verified** | Same | Same | **None** | Same |
| **Currency Wars** | Coins per stage [S18] **reported** | 1 to 5 coins [S18] **reported** | Refresh after each battle unless locked [S18] **reported** | 1 per 10, max 5 [S18] **reported** | 3 = 2-star, 3 of those = 3-star (max) [S18] **reported** |
| **Slay the Spire** | Normal fight 10 to 20, elite 25 to 35, boss 95 to 105 [S19] **reported** | Card 45 to 165, relic 143 to 315, removal 75 then +25 [S20] **reported** | None | None | None (removal is the "upgrade") |
| **Balatro** | Blind $3 to $5, +$1 per hand left [S36] **reported** | Voucher $10 [S36] **reported** | $5, +$1 each time in one shop [S36] **reported** | $1 per $5 held, max $5 [S36] **reported** | None |
| **Arknights IS** | Hope (start 6) and Ingots from nodes [S32] **reported** | 6★ operator costs 6 Hope, 5★ 2 to 4, 4★ 0 to 2 [S32] **reported** | None | None | Promotion costs Hope [S32] **reported** |
| **Ours** | Easy 10, hard 20, reward 15, boss 50; start 0 [S1] **verified** | Hero 1 (rarity 1) or 3 (Kiana); weapons 4 / 8 / 15 [S1] **verified** | 1, plus a free one after every node and when all 5 are bought [S1][S3] **verified** | None | 3 = next rank, max 4; +30% HP and attack per rank [S1] **verified** |

### 3.2 The number that matters: income against price

- **TFT:** a round pays about 5, a cheap champion costs 1 to 3, and a reroll costs 2, which is **40%** of a round's pay. Every reroll is a real cost [S11] **verified**.
- **Slay the Spire:** a normal fight pays 10 to 20 and a common card costs 45 to 55, so it takes **3 or more fights** to buy one card [S19][S20] **reported**.
- **Ours:** a fight pays 10 to 20 and a hero costs 1, so one fight buys **10 to 20 heroes**, and a reroll is **5 to 10%** of one fight's pay [S1] **verified**. Gold is almost never the limit; the bench (10 slots) and the shop draw are. That is why gold piles up [S5].

### 3.3 Interest and saving

Interest (TFT, Currency Wars, Balatro) adds a choice between spending now and saving for more later [S11][S18][S36]. Riot names managing luck ("fortune") as a mastery skill [S14] **verified**. Hyper Roll removes interest on purpose to make the game simpler and faster [S13] **verified**. For a "chill" turn-based game [S7], a small interest (cap 2) is enough to make saving a choice without turning the hub into maths **guess**; section 6.3 tests it.

## 4. Pacing (question 3)

### 4.1 Length

| Game | Run length | Source |
|---|---|---|
| Slay the Spire | Winning runs average 31 min (Ironclad) to 43 min (Defect); 20 winning runs per character from one experienced player | [S26] **reported** |
| Hades | About 25 hours for about 36 to 39 runs to a first clear, so roughly 40 min a run | [S31] **reported**, the per-run figure is my division (**guess**) |
| TFT | Average 35 min, 20 to 40 by when you are knocked out; top players play over 20 games a day | [S15][S16] **reported** |
| TFT Hyper Roll | Built for 20 min or less | [S13] **verified** |
| Monster Train | 8 battles [S33]; I found no reliable run length | not found |
| **Ours (estimate)** | **Short about 18 min, Normal about 25, Long about 35** | **guess**, below |

My estimate: an easy fight about 1.5 min and a hard one 2.5 (report 15 counts about 9 to 13 hero turns a fight [S9]; the art target is 1.6 to 1.8 s for a basic attack and 1.2 to 1.5 s for an enemy turn [S8]; I add about 4 s of thinking per hero turn), the boss about 6 min, a reward node 0.5 min and a hub stop 1 min. With the node counts in section 6.1, that gives the figures above **guess**. If "12 to 30 nodes" was meant as nodes played (section 1.4), Long would take well over an hour, longer than a Slay the Spire win **guess**.

### 4.2 Boss timing and the difficulty ramp

- Others put bosses at fixed, known points: Slay the Spire floors 16, 33, 50 [S22]; Hades chambers 14, 24, 36 [S27]; Monster Train rings 3, 6, 8 with minor bosses between [S33]; Arknights a fixed boss on floor 5 [S32] **reported**. All have more than one boss-like check per run. Ours has one boss at the very end [S2] **verified**, so a run is easy fights then one wall, as the balance log says [S5].
- Our enemy growth is small: by the last layer of a Long run, enemies have about ×1.5 HP and ×1.3 attack [S1][S10] **verified**. A player who rerolls for their own heroes grows their best four heroes' power index about 7 times over the same run (section 6.2) **verified in the model**. So for a person, a longer run is *easier* compared to the enemies, while the bot finds Long the hardest (13%) because it stops growing at rank 2 [S5][S10]. The difficulty ramp is upside down for humans **guess** (the power index is rough; combat was not simulated).

### 4.3 Attrition

`restore_hp_after_fight = true` heals every hero to full after every fight [S1][S3] **verified**. Slay the Spire and Simulated Universe carry HP between fights and heal at rest or respite stops [S38] **reported**; Currency Wars and Arknights carry a squad HP or Life Points total that losses take from [S18][S32] **reported**. With full heals, a hard fight can only fail or pass; the HP it costs is gone at the next node. That is why report 15 found easy and hard fights both won 100% and only the boss matters [S9]. Turning the flag off already works in code (fallen heroes come back at 50%) [S3] **verified**, but there is no heal node yet.

### 4.4 Where players quit (Steam funnels)

Steam shows the share of all owners who earned each achievement [S24][S30][S37] **verified**, read 2026-12-14:

| Step | Slay the Spire | Hades | Balatro |
|---|---|---|---|
| Early milestone | Unlock Ascension (any first win) 66.3% | Clear Tartarus 81.7% | Reach Ante 4 89.7% |
| Middle | Win with the 2nd to 4th character 50.3 / 44.0 / 26.0% | Clear Asphodel 72.1%, Elysium 58.7% | Reach Ante 8 74.4% |
| First full win | Ironclad 55.9% | Escape 46.6% | Win a run 71.4% |
| Hard tiers | Ascension 10: 14.9%, Ascension 20: 7.3% | | Red Stake 43.6%, Black 30.2%, Gold 12.2% |

What it shows:

- **The biggest drop is before the first win.** A third of Slay the Spire owners never win once; half of Hades owners never escape [S24][S30] **verified**. These counts include owners who barely played, so the real drop among active players is smaller **guess**.
- **Hard tiers are for a few.** Only 7 to 12% reach the top tier in Slay the Spire or Balatro [S24][S37] **verified**. Ascension-style tiers are worth having for the long tail but not as the main reward **guess**.
- **For us:** the first Short win is the most important moment. Short should be winnable in the first few tries by a careful player, and Normal and Long unlock after it (which our difficulty locks already do) [S1] **verified** for the locks, **guess** for the target.

## 5. Meta progression for later (question 4)

The owner removed account-wide progression on 2026-12-12; what remains is unlocking Normal and Long by winning, and remembering the last squad [S7] **verified**. Options that keep "no global progression" for stats:

| Option | Seen in | What it gives us | Cost | Risk |
|---|---|---|---|---|
| A. Difficulty tiers after Long (one new rule per tier) | Slay the Spire Ascension 20, Monster Train 25 covenants, Balatro stakes [S24][S35][S37] | A goal for players who have won everything | Data plus small rules per tier | Only about 10% reach the top (section 4.4); low value early |
| B. Unlock heroes into the shop pool by winning | Monster Train clan levels unlock cards [S35]; Slay the Spire unlocks from score [S25] | New content, no stat power; each win changes the next run | Data: a list of unlocks per win | Low; needs heroes to unlock |
| C. Unlock starter squads (themed packs) | Arknights picks 3 operators from one of 6 themed recruit packs [S32] | Variety at the start, and fixes the "random starters" gap (section 1.1) | Data plus the pick screen | Low |
| D. Run history and records | Common; Hades rewards narrative progress even on a loss [S28][S29] | Every run leaves a trace; zero balance risk | Small UI | Low; small reward feeling |
| E. Assist that grows with losses | Hades God Mode: 20% damage resistance, +2% per death, max 80% [S40] **verified** | Keeps a "chill" player moving | Small rule | Changes balance for those who turn it on; must be opt-in |
| F. Stat upgrades (old Shards and buffs) | Rogue Legacy style | Strong reward feeling | Large | Breaks "no global progression"; already removed |

Kasavin's aim for Hades was that "every run counts" and that roguelikes should "reward the player's time somehow" [S28] **verified**; for Hades II, "if you don't finish the run, it doesn't mean that you failed" [S29] **verified**. LaGrasta argues "a slightly weakened core loop is preferable to a player disengaging" [S39] **verified**.

**Which small unlocks feel best:** B and C. They change what the next run looks like without making anyone stronger, which is what Monster Train's clan levels and Arknights' packs do [S32][S35] **guess** that they give the most feeling per cost; I found no study that measures it.

## 6. Tests in the scratch model

### 6.1 What I built

A Python port of `RunMap.generate`, `CharacterShop` (rarity first by weight, then a hero weighted by copies left), `CharacterPool`, the merge rule of `RunTeam`, the hub's free refreshes and the gold rules of `RunState`, with every number from `run.tres` [S1][S2][S3]. It ran 1000 to 4000 seeds per case. It leaves out combat (every fight is a win), weapons and the weapon shop, and Python's random replaces Godot's, so single seeds differ from the game [S10] **verified**. The script is next to this report: [`19-run-economy-model.py`](19-run-economy-model.py) (`python3 -I 19-run-economy-model.py`).

Two hub players:

- **Repo bot:** the rules of `_hub` in `tools/balance_sim.gd`: buys the cheapest offer, prefers heroes it owns on a tie, at most 4 shop rounds, refreshes only with more than 3 gold and a free bench slot [S4] **verified**. Like the real bot, it picks reward nodes first, then easy, then hard.
- **Focused player:** buys only copies of its own 3 starters and Kiana, refreshes while gold lasts (or keeps a reserve for interest). My stand-in for a person who builds around their squad **guess**.

### 6.2 Today's numbers

Map (4000 maps per length):

| Length | Map nodes | Nodes played before the boss | Fights on the bot's path | Rewards on the bot's path | Steps with 2+ doors | Steps where the doors differ in kind |
|---|---|---|---|---|---|---|
| Short | 12 | 4.5 (4 to 5) | 3.2 | 1.3 | 58% | 38% |
| Normal | 20 | 7.7 (7 to 9) | 5.3 | 2.5 | 54% | 36% |
| Long | 30 | 11.7 (10 to 14) | 7.6 | 4.1 | 52% | 34% |

Economy (1000 runs each, no combat):

| Length | Player | Gold earned | Spent on heroes | Spent on rerolls | Gold left before boss | Best rank at boss (1/2/3/4) | Power index of best 4, × start |
|---|---|---|---|---|---|---|---|
| Short | Repo bot | 110 | 29 | 0 | 31 | 3/97/0/0% | 3.5 |
| Normal | Repo bot | 155 | 29 | 0 | 76 | 3/97/0/0% | 3.5 |
| Long | Repo bot | 212 | 29 | 0 | 133 | 3/97/0/0% | 3.5 |
| Short | Focused | 110 | 45 | 16 | 0 | 0/21/79/0% | 5.7 |
| Normal | Focused | 155 | 80 | 25 | 0 | 0/0/96/4% | 7.7 |
| Long | Focused | 212 | 116 | 45 | 0 | 0/0/12/88% | 7.1 |

All **verified in the model** [S10]. The bot spends 29 gold in every run length: it buys singletons until the bench is full and then can neither buy nor reroll. A focused player gets about twice its power. The focused player's Long number is *below* Normal: on Normal its best four often hold two rank-3 Kianas (2 × 2.56 = 5.1 Kiana units), on Long the automatic merge turns three of them into one rank-4 Kiana (3.61 units). That is section 1.8 in action [S10] **verified in the model**.

### 6.3 Proposed numbers

Three candidate economies, each with a focused player who spends everything, a focused player who keeps gold for interest, and the repo bot:

- **P1, TFT scale:** start 2, easy 3, hard 5, reward 4, boss 10, reroll 1, interest 1 per 5 (max 2), prices 1 / 3.
- **P2, raise prices:** income as today, prices 4 / 10, reroll 2, interest 1 per 10 (max 3).
- **P3, flat about 5 a node:** start 3, easy 5, hard 6, reward 5, boss 10, reroll 2, interest 1 per 10 (max 2), prices 1 / 3.

Best rank at the boss for the focused player (spending / saving for interest), and gold left before the boss:

| | Short | Normal | Long |
|---|---|---|---|
| Today | rank 3 in 79% / n.a.; 0 left | rank 3 in 96%; 0 left | rank 4 in 88%; 0 left |
| P1 | rank 2 in 100% / 99% | rank 3 in 3% / 19% | rank 3 in 44% / 98% |
| P2 | rank 2 in 100% / 96% | rank 3 in 3% / 17% | rank 3 in 54% / 96% |
| P3 | rank 2 in 100% / 98% | rank 3 in 14% / 42% | rank 3 in 89% / 100%; gold left 0 / 12 |

All **verified in the model** [S10]. What the numbers say:

- Every proposal makes gold the limit (0 to 15 left before the boss), and rank 4 disappears. Rank 3 becomes a Normal-to-Long goal, which matches the 27-copy cost of rank 4 being an end-of-Long feat **guess** that this is the right shape.
- With interest, saving beats spending on Normal and Long (P3 Normal: 42% against 14% reach rank 3), and changes nothing on Short. That is a real choice that grows with run length, the TFT pattern [S11] **guess** that it is a good thing here.
- **P3 is my pick of the three**: it keeps small, readable numbers (5ish a node, reroll 2) like TFT and Currency Wars [S11][S18], and gives the widest spread between Short, Normal and Long.
- The repo bot is stuck at rank 2 under every proposal. Tuning with it would push the enemies too weak for a person **guess**, based on section 6.2.

### 6.4 What was not tested

- **Combat:** no win rates here. Rank and power index are a stand-in. The real test is `tools/balance_sim.sh --mode=run` in Godot 4.8, which I did not run (needs the owner's yes to download Godot).
- **Weapons:** the weapon shop (prices 4 / 8 / 15, at half the reward nodes) is also a gold sink and would lower "gold left" a little [S1].
- **Selling:** neither model player sells; a person might sell singletons for gold.
- **HP carry-over (option D below):** needs combat.
- **Interest needs code:** `RunState` has no interest today [S3] **verified**, so P1 to P3 need a small rule change plus two numbers in `RunConfig`.

## 7. Options

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| **A. Make the bot play like a person** (start from the player's 4-hero roster; reroll for owned heroes; sell singletons when the bench is full; log gold left, rerolls and best rank per node) | Win rates we can trust; every other option depends on it | About half a day in `tools/` only | Low |
| **B. Gold to a TFT-like scale (P3) plus small interest** | Gold becomes a choice; reroll, save or buy every stop; rank 3 is earned | Numbers in `run.tres` plus a small interest rule (1 to 2 h) | Medium: enemies must be retuned after |
| C. Raise prices instead (P2) | Same effect with bigger numbers | Numbers only, plus interest | Medium: big prices read worse on small heroes |
| D. Carry HP between fights; heal at reward nodes | Hard fights cost something; the boss stops being the only wall | Flag exists; heal at reward is a small rule | Medium: more mid-run losses, needs retuning |
| E. Map rules: doors always differ in kind, boss and next layer visible, one elite (report 15) | Two in three steps become real choices | Small `RunMap` change plus UI | Low |
| F. Decide what `node_count` means (map size or nodes played) | Run length matches the owner's plan | Rename or new numbers | Low; but nodes played of 12 / 20 / 30 means runs of about 45 to 90 min (guess) |
| G. Random starters: offer 3 of 5 random rarity-1 heroes, or themed packs | Matches the vision; more variety | Pick screen change | Low |
| H. Meta: unlock heroes or starter packs by winning (section 5 B and C) | Reward feeling with no stat creep | Data plus a list | Low; later |
| **I. Stronger ranks:** a per-rank multiplier list for heroes, like the weapons' `weapon_rank_multipliers` [1.0, 1.4, 1.8, 2.4] [S1], set to about [1.0, 1.6, 2.6, 4.1] (×1.6 a rank, so a merge keeps about 85% of the three copies' HP × attack, near TFT's 90%) | Merging becomes worth it; duplicates feel like an upgrade | Small: a list in `RunConfig` and one line in `make_combatant` (1 to 2 h) | Medium: rank-4 heroes get 4× stats, so enemy and boss numbers must be retuned with it |

## 8. Recommendation

**Pick: A first, then B, I and D together, tuned with the targets below. E when the map UI is touched. F and G need the owner's word. H later.**

Reason: every number we tune today is tuned against a bot that plays a different game from the player (section 1.2, 1.3, 6.2). Fixing the bot is cheap and only touches `tools/`. Once it plays like a person, the gold surplus becomes visible in its own logs, and P3 is the smallest change that turns the shop into a decision, using the same scale as TFT and Currency Wars, the games the vision names [S7][S11][S18]. Stronger ranks (I) make the duplicates the player is paying for an actual upgrade, which is the core of "upgrade by duplicates" (section 1.8). HP carry-over (D) is what makes the hard-fight door mean something, which report 15 also needs.

### 8.1 Tuning plan with the bot simulation (question 5)

Run 100 runs per length per change. With 30 runs, one standard error on a 50% win rate is about 9 points; with 100 it is 5 **verified** (binomial arithmetic). Measure, per length:

| What to measure | Target (focused bot) | Why |
|---|---|---|
| Win rate | Short 65 to 75%, Normal 45 to 55%, Long 30 to 40% | First win early (section 4.4); each length a step harder **guess** |
| Gap between focused bot and today's bot | 15 to 25 points | Skill in the shop should matter **guess** |
| Where lost runs die | Boss no more than 60% of losses; the rest in hard fights of the last third | One wall at the end feels unfair; Slay the Spire spreads its checks [S22] **guess** |
| Gold left before the boss | Under one node's income (about 5) | Gold should run out [S11] **guess** |
| Rerolls per hub stop | 1 to 3 | A reroll should be a decision, not free or impossible **guess** |
| Best rank at boss | Rank 3 in about half of Normal runs; rank 4 under 10% even on Long | Matches the 27-copy cost **guess** |
| Merge value (HP × attack of the merged hero ÷ the three copies) | 0.8 to 0.9 | TFT's 2-star keeps 0.9 [S12] **reported**; ours keeps about 0.5 |
| Steps with doors of different kinds | 60% or more | Real choices (section 2) **guess** |
| HP lost (if D) | Easy 10 to 20%, hard 25 to 40% | Hard doors cost something [S9] **guess** |

Slay the Spire balanced from pick rate and how often a card shows up in winning decks, and grew from "three graphs" to "at least 90" [S23] **verified**. The same idea fits our bot logs: log, per hero, how often it is in a winning squad.

### 8.2 Where I agree and disagree with report 15

- **Agree:** the boss is the wall and the difficulty curve comes first [S9]; an elite node and showing the boss on the map fit the run.
- **Disagree in part:** report 15's step 7 says to tune hard fights "so they cost real HP". With full heals after every fight, HP lost only matters inside that fight, so that target needs option D first. Its run numbers also come from today's bot, which section 6.2 shows is about half as strong as a person in the shop; the boss's 50% may be too low for a human.

### 8.3 What to try first and how long it takes

1. **About half a day (phase E, `tools/` only):** in `tools/balance_sim.gd`, start the run squad from `meta.tres`'s `starting_roster` (3 of 4) instead of all 14; in `_hub`, buy only heroes it owns (or Kiana), reroll while it has gold, and sell a singleton when the bench is full; print gold left before the boss, rerolls per stop and best rank at the boss. Rerun `tools/balance_sim.sh --mode=run --runs=100` for each length. Expect wins to rise well above 47% on Short.
2. **About 2 to 4 hours:** add interest to `RunState` (two numbers in `RunConfig`) and a hero rank multiplier list (option I), set the P3 numbers in `run.tres`, rerun, and compare with the table in 8.1.
3. **About 2 hours:** set `restore_hp_after_fight = false`, add a heal at reward nodes, rerun.

## 9. What I could not check

- **Godot runs.** No real win rates; everything in section 6 is an economy model without combat.
- **How people play.** The focused player is my guess at a person; the owner has not played the run [S7].
- **Fan wiki facts** (Slay the Spire prices and map rules, Hades chambers, Arknights, Currency Wars, Balatro numbers, TFT pool sizes) are **reported**: not checked in the games. The Slay the Spire map rules come from a fan's reverse engineering [S21] and a paper's description [S22].
- **Steam funnels** count all owners, including those who barely played; they are not per-run rates.
- **Monster Train run length** and **Currency Wars stage income**: no reliable source found.
- **Run time in minutes** for our game is an estimate from the pace budget, not a measurement.

## Sources

All read 2026-12-14 unless noted. Repo paths are at `main` `5069d6d`.

- [S1] `content/run/run.tres` (RunConfig: map, gold, shop, pool, enemy scaling, weapons, character rows). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/content/run/run.tres
- [S2] `game/run/run_map.gd` (`generate`: layers of 2 to 3, forced reward layers, links). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/game/run/run_map.gd
- [S3] `game/run/run_state.gd` (gold, `finish_node` free refresh, `open_reward`, `start_battle` enemy scaling at lines 580 to 590, `_save_hp` at 655 to 668, sell value), plus `character_shop.gd`, `character_pool.gd`, `run_team.gd`, `run_config.gd`. https://github.com/Mustafa-Abdelaal/gameboy/tree/main/game/run
- [S4] `tools/balance_sim.gd` (`_hub` lines 218 to 250, `_pick_starting_squad`, `_smart_node`). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/tools/balance_sim.gd
- [S5] `docs/testing.md`, balance log 2026-12-12 (30 runs, seed 1). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/testing.md
- [S6] `content/meta/meta.tres` (`starting_roster`) and `game/run_ui/run_squad_pick.gd`. https://github.com/Mustafa-Abdelaal/gameboy/tree/main/content/meta
- [S7] `docs/STATE.md`, `docs/roadmap.md`, `docs/product/vision.md`, `docs/archive/specs/02-run.md`, `03-meta.md`, `04-hub-and-shops.md`, `docs/wayfinder/map.md`. https://github.com/Mustafa-Abdelaal/gameboy/tree/main/docs
- [S8] `docs/art/target.md` (pace budget, lines 48 to 55). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/art/target.md
- [S9] `docs/research/results/15-enemy-design.md` (sections 5 and 8). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/research/results/15-enemy-design.md
- [S10] My scratch model, run 2026-12-14 with Python 3 on a cloud Linux machine: [`19-run-economy-model.py`](19-run-economy-model.py), 4000 maps and 1000 economy runs per case.
- [S11] League of Legends Wiki (fan), "TFT:Gold": income, interest, streaks, reroll. https://wiki.leagueoflegends.com/en-us/TFT:Gold
- [S12] League of Legends Wiki (fan), "TFT:Champion": costs, pool sizes, star-up (2-star 150% attack, 180% health; 3-star 225% and 324%), selling. https://wiki.leagueoflegends.com/en-us/TFT:Champion
- [S13] Riot Games, "Teamfight Tactics: Hyper Roll" (official). https://teamfighttactics.leagueoflegends.com/en-sg/news/game-updates/teamfight-tactics-hyper-roll
- [S14] Riot Games, "/dev: Design Pillars of TFT", 2019-06-18 (official). https://teamfighttactics.leagueoflegends.com/en-gb/news/dev/dev-design-pillars-of-tft
- [S15] MetaTFT, "TFT Frequently Asked Questions" (average game 35 min). https://ghost.metatft.com/tft-faqs
- [S16] Dexerto, "Riot devs reveal top ranked TFT players have been playing over 20 games a day". https://dexerto.com/league-of-legends/riot-devs-reveal-top-ranked-tft-players-have-been-playing-over-20-games-a-day-2189400
- [S17] GosuGamers, "Honkai: Star Rail version 3.7 drops on 5 November with Cyrene, new Currency Wars game mode and more". https://www.gosugamers.net/news/77514-honkai-star-rail-version-3-7-drops-on-5-november-with-cyrene-new-currency-wars-game-mode-and-more
- [S18] Prydwen (fan guide), "Currency Wars". https://www.prydwen.gg/star-rail/guides/currency-wars
- [S19] Slay the Spire Wiki (fan), "Gold". https://slaythespire.wiki.gg/wiki/Gold
- [S20] Slay the Spire Wiki (fan), "Shop". https://slaythespire.wiki.gg/wiki/Shop
- [S21] KosGames, "Slay the Spire: Map Generation Guide" (fan, worked out from the game). https://kosgames.com/slay-the-spire-map-generation-guide-26769/
- [S22] Mahsa Bazzaz and Seth Cooper, "Analysis of Uncertainty in Procedural Maps in Slay the Spire", arXiv 2504.03918, 2025 (ACM, DOI 10.1145/3723498.3723846). Boss floors, rest site before the boss and unknown-room odds are from the paper's description of the game. https://arxiv.org/abs/2504.03918
- [S23] Game Developer staff, "How Slay the Spire's devs use data to balance their roguelike deck-builder", 2018-02-27. https://gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder
- [S24] Steam, Slay the Spire global achievements. https://steamcommunity.com/stats/646570/achievements
- [S25] Slay the Spire Wiki (fan), "Score". https://slaythespire.wiki.gg/wiki/Score
- [S26] Tegaki no Hito, "I looked into the time required for a single run, broken down by character", Slay the Spire Labo (fan). https://slaythespire.info/en/i-looked-into-the-time-required-for-a-single-run-broken-down-by-character/
- [S27] Hades Wiki (fan), "Chambers and Encounters". https://hades.fandom.com/wiki/Chambers_and_Encounters
- [S28] Marshall Honorof, "Hades exclusive: Supergiant explains why we love (and hate) roguelikes", Tom's Guide, 2021-09-05. https://www.tomsguide.com/features/hades-exclusive-interview-supergiant
- [S29] Anna Koselke, "Hades 2 director challenges roguelike convention", GamesRadar+, 2024-05-20. https://gamesradar.com/games/hades/hades-2-director-challenges-roguelike-convention-if-you-dont-finish-the-run-it-doesnt-mean-that-you-failed
- [S30] Steam, Hades global achievements. https://steamcommunity.com/stats/1145360/achievements
- [S31] Ari Notis, "Everything you need to know to beat Hades for the first time", Kotaku, 2020-09-22 (updated 2021-08-16). https://kotaku.com/everything-you-need-to-know-to-beat-hades-for-the-firs-1845142723
- [S32] Arknights Wiki (fan), "Integrated Strategies". https://arknights.wiki.gg/wiki/Integrated_Strategies
- [S33] Monster Train Wiki (fan), "Battle". https://monster-train.fandom.com/wiki/Battle
- [S34] Jody Macgregor, "Monster Train review", PC Gamer, 2020-06-03. https://pcgamer.com/monster-train-review
- [S35] Steam store, Monster Train (25 covenant levels; 10 levels per clan that unlock cards). https://store.steampowered.com/app/1102190/Monster_Train/
- [S36] saschb2b, "Balatro: shop economy" (fan mechanics notes). https://saschb2b.github.io/game-mechanics/games/balatro/shop-economy
- [S37] Steam, Balatro global achievements. https://steamcommunity.com/stats/2379780/achievements
- [S38] Prydwen (fan guide), "Simulated Universe". https://www.prydwen.gg/star-rail/guides/simulated-universe
- [S39] Scott LaGrasta, "On Roguelikes and Metagames", Game Developer, 2015-05-28. https://gamedeveloper.com/design/on-roguelikes-and-metagames
- [S40] Tomas Franzese, Hades God Mode interview with Greg Kasavin, Inverse, 2021-08-11 (updated 2024-02-20). https://inverse.com/gaming/hades-god-mode-interview
