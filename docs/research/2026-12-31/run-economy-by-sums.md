# Does the run's money add up?

31 December 2026

> **Read this first**
> 1. Level 10 and a 13-hero team can't be reached in a Short run, and almost never in a Normal run.
> 2. Kiana at 3 gold is always the right buy, and selling heroes back gives endless free shop offers.
> 3. Four number changes at the bottom would fix most of this. They are proposals; nothing has been changed.

This page describes the main version of the game as it is on 31 December.

**What is from the files, and what is mine**

- Prices, rewards and rules are copied from the game's files. The file and line are given each time.
- "Typical" results come from a small calculator script of mine that copies the map and shop rules and plays thousands of pretend runs. No fights were played.
- My assumptions: the player wins every fight, picks a random path, and spends gold as it comes in.
- Line numbers without a file name are in `content/run/run.tres`, the file with all the run's numbers.

## The words used here

- **Stop**: one step on the run's map. You choose one per step.
- **Reward stop**: a stop without a fight. It pays gold and sometimes has an item shop.
- **Item shop**: a shop inside some reward stops. It sells weapons and bonus team slots.
- **XP**: points that raise your player level.
- **Player level**: 1 to 10. A higher level lets you put more heroes on the board.
- **Team limit**: how many heroes may be on the board. It is your level plus 2.
- **Bonus team slot**: one extra place on top of the team limit, bought in an item shop. Two at most.
- **Rarity**: a hero's fixed star count. 17 heroes have one star; only Kiana has three.
- **Rank**: how far you have raised a hero, from 1 to 4. Three equal copies merge into one of the next rank.
- **Refresh**: paying 1 gold for five new offers in the hero shop.
- **Typical**: the middle result. Half of the pretend runs do better and half do worse.

"A three-star copy of a one-star hero" is called **rank 3** on this page, so it isn't mixed up with rarity.

## One typical Short run, stop by stop

This player puts half the gold into XP and half into heroes. XP is sold in presses of 4 gold for 4 XP, so leftover gold waits for the next stop.

| Stop | Gold earned | Gold spent on XP | XP so far (wins included) | Level | Team limit | Gold for heroes so far |
|---|---|---|---|---|---|---|
| 1. Easy fight | 10 | 4 | 6 | 2 | 4 | 5 |
| 2. Easy fight | 10 | 4 | 12 | 3 | 5 | 10 |
| 3. Reward stop | 15 | 8 | 20 | 3 | 5 | 17 |
| 4. Hard fight | 20 | 8 | 30 | 4 | 6 | 27 |
| 5. Easy fight | 10 | 8 | 40 | 5 | 7 | 32 |
| Boss | 50, but the run is over | | | | | |

- The run earns **65 gold** before the boss. 32 goes to XP and about 33 to heroes and refreshes.
- With all 65 gold in XP, the same run reaches level 6 (8 heroes). With none in XP, it reaches level 2 (4 heroes).
- The four fights also drop four weapons. Selling them all would add about 27 gold.

## 1. What do you earn?

| Source | Gold | XP | Weapon | Where |
|---|---|---|---|---|
| Easy fight | 10 | 2 | 1 | lines 374, 368, 406 |
| Hard fight | 20 | 2 | 1 | lines 375, 368, 406 |
| Reward stop | 15 | 0 | none | line 385 |
| Boss | 50 | 2 | 1 | line 376 |
| Start of the run | 0 | | | line 373 |

**Total before the boss**

| | Short | Normal |
|---|---|---|
| Stops before the boss | 4 or 5 | 7 to 9 |
| Lowest path seen | 40 | 70 |
| Typical | 65 | 110 |
| Eight runs out of ten fall between | 50 and 80 | 95 and 130 |
| Highest path | 100 | 180 |

- **No interest and no streaks.** Interest would be extra gold for saving; a streak would be extra gold for winning in a row. Neither exists.
- **The boss's 50 gold can't be spent.** The run ends at once (`game/run/run_state.gd:756-764`) and nothing carries over.
- **Selling pays back the full price** (line 380). This is true for heroes and weapons (`game/run/run_state.gd:474`, `:596`).
- **Weapons are hidden income.** A dropped weapon sells for 6.3 gold on average, from the team screen (`game/run_ui/weapon_modal.gd`). That is about a third more income than the reward numbers show. An earlier page said weapons can't be sold; that is only true inside the item shop.

## 2. What do things cost?

**Levels.** One press costs 4 gold and gives 4 XP (lines 366-367). The XP needed per level is on line 365.

| To reach level | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|
| Total XP | 4 | 12 | 24 | 40 | 60 | 84 | 112 | 144 | 180 |

- **Level 10 costs 180 XP.** Bought completely, that is 180 gold. Each won fight takes 2 off.

**Heroes.** A one-star hero costs 1 gold. Kiana costs 3 (line 92). A refresh costs 1 (line 379).

| | Copies | One-star hero | Kiana | Stats compared with rank 1 |
|---|---|---|---|---|
| Rank 2 | 3 | 3 gold | 9 gold | 1.3 times |
| Rank 3 | 9 | 9 gold | 27 gold | 1.6 times |
| Rank 4 | 27 | 27 gold | 81 gold | 1.9 times |

- **A rank 3 one-star hero costs 9 gold in copies.** Finding the copies costs more; see answer 5.
- A bonus team slot costs 20 gold (line 370).
- Weapons cost 4, 8 or 15 gold. A refresh in the item shop costs 2 (lines 408, 414).

## 3. What level and team size can you reach?

The columns are one third of the way, two thirds of the way, and just before the boss. Each cell is the typical level, then the team limit.

| Spending style | Short 1/3 | Short 2/3 | Short boss | Normal 1/3 | Normal 2/3 | Normal boss |
|---|---|---|---|---|---|---|
| All into XP | 3 (5 heroes) | 5 (7) | 6 (8) | 5 (7) | 6 (8) | 8 (10) |
| Half and half | 2 (4) | 4 (6) | 4 (6) | 4 (6) | 5 (7) | 6 (8) |
| All into heroes | 1 (3) | 2 (4) | 2 (4) | 2 (4) | 2 (4) | 3 (5) |

"All into XP" shows places, not heroes. You must still pay at least 1 gold for each hero to fill them.

**Is level 10 reachable?**

- **Short: never.** The richest path gives level 7. Selling every weapon as well gives level 8 at best.
- **Normal: practically never.** It takes about 168 gold after the XP from wins. A typical run earns 110 and the very richest path 180.
- If you also sell every weapon and buy only XP, about 1 Normal run in 5 gets there, with nothing left for heroes.

**Is a 13-hero team reachable?**

- Level 10 gives 12 heroes, not 13 (line 364). The spec already lists this as an open question.
- 13 heroes needs level 10 and one bonus slot (about 188 gold), or level 9 and two slots (about 172 gold).
- **Short: never. Normal: practically never.** The cheaper way also needs an item shop on your path, and 38% of Normal paths have none. On Short, 60% have none.

**What changes with the boss-tuning branch (`work/helper-10`)?** As its file stood at 18:27, a press gives 8 XP, a win gives 4 XP, and every reward stop has an item shop. All-into-XP then reaches level 8 on Short and level 10 on almost every Normal run. Gold stays the same.

## 4. Is one choice always best?

I gave each team a rough strength score to compare styles. **This is my own yardstick, not a fight result.** One ordinary front hero counts as 1. A back hero counts as one third, because back heroes only do a small assist move. Kiana counts as 2.3, from the hero power page. Health isn't counted.

| Spending style | Short | Normal |
|---|---|---|
| XP first, then fill the places with 1-gold heroes | 5.3 | 5.9 |
| Half and half, never buying Kiana | 6.1 | 7.0 |
| All into heroes, never buying Kiana | 5.7 | 6.7 |
| Half and half, buying every Kiana | 9.3 | 11.1 |
| All into heroes, buying every Kiana | 10.4 | 10.4 |

**Choices that are always right, so they are boring:**

- **Buy Kiana every time.** One Kiana for 3 gold has more health and attack than a rank 4 one-star hero, which costs 27 gold. She also acts more often. You can even pick her for free in your starting squad.
- **Never pay for a refresh.** The selling trick in answer 6 gives the same thing for free.
- **Never rush levels alone.** The front row holds only 4 heroes and is full at level 2. Every later level adds a weaker back or support place.
- **Prefer fights to reward stops, if you can win them.** An easy fight is worth about 18 (10 gold, a 6-gold weapon, 2 XP). A reward stop pays 15. Only its better rare odds and possible item shop speak for it.

**A choice that works:** half and half against all into heroes. They score close together, so neither is clearly right.

**A small trap:** merging happens by itself. Three copies fighting side by side are worth 3; merged they are worth 1.3. Merging only helps once your places are full.

## 5. How does the shop choose, and how long is a hunt?

- The shop shows 5 heroes (line 378). Each offer first rolls a rarity: 90% one star, 10% three stars (lines 381-382).
- **Your player level doesn't change these odds.** Each reward stop raises the rare weight by 10, up to 40 extra (lines 383-384).
- It then picks a hero of that rarity. Heroes with more copies left are picked more often. Each hero starts with 27 copies (line 377).
- The same hero can appear twice in one shop. Bought copies leave the stock and never return, even when sold.
- You get free new offers after every stop.

The average hunt, with no reward stops yet. The first shop is free, so refreshes are one fewer than shops.

| You want | Shops to look at | Gold, with paid refreshes |
|---|---|---|
| One named one-star hero | 4 | 4 |
| Any one-star hero at rank 2, buying all you see | 3 to 4 | about 16 |
| A named one-star hero at rank 2 | 12 | 14 |
| **A named one-star hero at rank 3** | **40** | **48** |
| A named one-star hero at rank 4 | about 385 | about 410 |
| One Kiana | 2 to 3 | 4 |
| Kiana at rank 2 | 6 | 14 |
| Kiana at rank 3 | 18 | 44 |
| Kiana at rank 4 | 54 | 134 |

- One rank 3 one-star hero takes most of a Short run's 65 gold.
- Rank 4 of a chosen one-star hero is out of reach unless you use the free-offer trick.
- After two reward stops, Kiana at rank 3 takes 8 shops and 34 gold. A named one-star hero gets harder to find: 48 shops.

## 6. Tricks and traps

**Confirmed: endless free offers**

1. Buy all five heroes. When the last one is bought, the shop refreshes for free (`game/run/run_state.gd:388-389`).
2. Sell each one for exactly what you paid (`:474-485`).
3. Repeat.

- **Gold effect: exactly zero.** You don't earn gold, but each round saves the 1-gold refresh.
- You need only 1 gold in hand, or 3 when Kiana is shown.
- Sold copies don't return to the stock. After about 100 rounds the one-star heroes are gone and only Kiana is offered. That is about 500 purchases, so few people would do it all.

**Trap in the obvious fix.** Paying back half the price doesn't stop it. Half of 1 gold is 0.5, and the game rounds that up to 1. The share must be **below** 0.5.

**Other faults and traps**

- **A full bench blocks a useful purchase.** With 15 heroes on the bench you can't buy a third copy, even though it would merge at once and free up space (`:374`).
- **Selling one copy ends that hero's rank 4** for the whole run, because rank 4 needs all 27.
- **Leftover XP at level 10 is lost.** That is 3 XP at most, so it hardly matters.

**Checked and fine**

- Gold can't go below zero. Every purchase checks first.
- XP can't be bought past level 10 (`:445-446`).
- Buying and then selling never makes a profit.
- A reward stop pays once. You can skip it by taking another path, but you can't repeat it.

## 7. Four proposals for the owner

All of them are in `content/run/run.tres`. They change how strong the player is, so the boss needs a new check after any of them.

**Proposal 1: selling pays less.** `sell_share` (line 380) from 1.0 to **0.4**.

- A one-star hero then sells for 0, Kiana for 1, and weapons for 2, 3 or 6. The free-offer trick costs up to 5 gold a round, more than a refresh.
- Buying becomes a real decision, because a wrong buy costs something.
- Weapon sales drop from 6.3 to 2.7 gold on average.
- The queue already has a code fix for the free offers. That one is the proper cure; this number works without code.
- One test expects full price (`tests/unit/run/test_run_economy.gd:287`) and must be updated with it.

**Proposal 2: levels become reachable.** `xp_buy_amount` (line 367) from 4 to **6**, and `xp_per_win` (line 368) from 2 to **4**.

| All into XP, typical level at the boss | Short | Normal | Normal runs that reach level 10 |
|---|---|---|---|
| Today | 6 | 8 | almost none |
| 6 and 4 (my pick) | 7 | 10 | 67% |
| 8 and 4 (the boss-tuning branch) | 8 | 10 | nearly all |

- Half and half ends at level 6 on Short and 7 on Normal with my pick.
- I prefer 6 because level 10 then costs almost a whole Normal run's gold. With 8 it costs about 80 of 110 gold, so there is plenty left for heroes too.
- This clashes with the branch. Choose one of the two, not both.

**Proposal 3: Kiana costs what she is worth.** Her `price` (line 92) from 3 to **9**.

- In my strength score, half and half with Kiana is about 59% stronger than without her on Normal today. At 9 gold that falls to about 31%.
- Rank 2 Kiana then costs 27 gold and rank 3 costs 81, so a player gets a few copies, not a full row.
- She stays the best buy. Picking her free at the start also stays, and matters more.

**Proposal 4: reward stops are worth choosing.** `reward_gold` (line 385) from 15 to **25**.

- It then sits between an easy fight (about 18) and a hard one (about 28).
- A typical Short run goes from 65 to 75 gold, and a Normal run from about 112 to 130.
- If proposal 1 is accepted, use **20** instead, because weapons then sell for less.

## 8. Work rows

| Work | State | What to do |
|---|---|---|
| EC1 Stop the endless free offers | READY | Already in the queue as "Stop the free shop refresh". Add this warning to it: paying back half doesn't work, because 0.5 gold rounds up to 1 |
| EC2 Let a full bench buy a copy that merges at once | READY | `game/run/run_state.gd:374`, with a test: 15 on the bench, two copies owned, the third can be bought |
| EC3 Correct the run's spec | READY | `docs/specs/04-hub-and-shops.md`, line 22: it says every stop pays 10 gold; the game pays 10, 15, 20 or 50. Line 20 says the first squad is random; the player picks it |
| EC4 How much should selling pay? | FOR OWNER | Proposal 1. My pick: 0.4 |
| EC5 How fast should levels come? | FOR OWNER | Proposal 2. My pick: 6 XP a press and 4 a win. Decide before the boss-tuning branch joins |
| EC6 What should Kiana cost? | FOR OWNER | Proposal 3. My pick: 9 gold. Also decide whether she may be a free starting hero |
| EC7 What should a reward stop pay? | FOR OWNER | Proposal 4. My pick: 25, or 20 together with proposal 1 |
| EC8 12 or 13 heroes at level 10? | FOR OWNER | You wrote 13; the game gives 12. For 13, change the last number on line 364 from 12 to 13. The board has room |
| EC9 Should merging be worth more, or be a choice? | FOR OWNER | Three heroes become one that is 1.3 times as strong, by itself. My pick: leave it until someone has played with the new prices |

## 9. What these sums can't tell

- Which style really wins fights. That needs played runs or the balance bot (a program that plays by itself).
- How real players choose their path. A careful player earns more than my random one.
- Whether keeping weapons is better than selling them.
- The boss-tuning branch's final numbers. It wasn't finished when I read it.

**Bottom line:** the run pays enough to build a small strong team, but not to see the top levels, and Kiana's price makes the most important choice for you.
