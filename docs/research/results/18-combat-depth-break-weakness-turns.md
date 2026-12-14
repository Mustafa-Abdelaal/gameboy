# 18 · Combat depth: weakness, break, turn manipulation and statuses

> **Read this first**
> **Answer:** the three systems with the most depth per line are (1) **weakness by weapon class**: only heroes of the right weapon class take an enemy's shield layers (11 lines in the sim, uses the `weapon_class` every hero already has); (2) **one more on break**: breaking an enemy's layers on your own turn gives that hero one extra turn (8 lines, reuses the follow-up turn from ADR 0006); (3) **turn shift**: moves that push a unit's next turn earlier or later (about 50 lines). Build them in that order, after phase E.
> **Confidence:** high that all three are cheap and keep "same seed, same battle" (built and tested in a scratch copy on Godot 4.8). Medium on how much depth they add: the numbers come from simple scripted bots, not people. Weakness was the only system that changed who wins.
> **Next step (after phase E, about one session for the sim part):** apply the weakness part of the lab patch (`18-lab.patch`) for real, behind `weakness_layers_only` (off by default), with two GdUnit tests, then give the wave enemies that have layers their weaknesses in data. Section 3 has the full plan.

Research for brief [`18-combat-depth-break-weakness-turns.md`](../18-combat-depth-break-weakness-turns.md). Written 2026-12-14 against repo `main` at `8188cbd` (the lab started from `5069d6d`; the commits in between touch only presentation and docs, and the lab patch still applies cleanly to `8188cbd`). Engine: Godot **4.8-stable** (`6b1d9928d`, the official Linux build, run headless).

**Nothing in the game, its tools or its content was changed.** All tests ran in a scratch clone outside the repo (`/root/scratch-18/gameboy` on a cloud Linux machine). The four prototype systems and the test script I wrote are kept as one patch file next to this report, [`18-lab.patch`](18-lab.patch), so anyone can repeat the runs (section 5.4). It is a text file, so Godot does not import it. No game files or third-party assets are in this commit. Everything here is free.

Marks used on every claim, with a source number [S#] from the list at the end. All sources were read on 2026-12-14.

- **verified**: I read it in the primary source (our repo, the Godot 4.8 docs, a designer's own words), or I ran it myself.
- **reported**: a secondary source says so (a fan wiki, a guide site, a community post, a news article), and I could not check it in the game.
- **guess**: my own judgement, with the reason.

## Words used here

- **Shield layers** (our word; HSR calls it *toughness*, Octopath *shield points*): a counter on an enemy. Hits remove layers; at zero the enemy is **broken**.
- **Break:** what happens at zero layers. Today in our game: the enemy loses its next turn and takes ×1.4 damage, then the layers refill [S2][S5] **verified**.
- **Stun-lock:** breaking an enemy again and again so it never acts. Report 15 found this in our game [S8].
- **Weakness:** a type of attack that an enemy is open to. In HSR only attacks of a weakness type remove toughness [S9].
- **Turn shift (action advance / action delay):** moving a unit's next turn earlier (advance) or later (delay) by a share of its full wait [S10].
- **One more:** an extra turn for the hero who caused a break (the Persona name [S12]).
- **Intent / telegraph:** the enemy shows what it will do on its next turn before it does it [S16][S19].
- **Depth:** here, how often knowing a system changes what a good player does, and how much it changes the result. Section 5 measures both with bots.
- **Bot:** a small script that plays the battle by picking the move with the best score. Not a person.

## 0. What the brief gets wrong, and what is already solved

The brief asks to say this first.

| The brief says | Status | Detail |
|---|---|---|
| "Five statuses (bleed, defense down, shield, attack up, taunt)" | **Out of date** | `content/statuses/` has 17 files: attack up, defense down, defense up, shield, taunt, bleed, heal over time, speed up, speed down, stun, cleanse, Welt's gravity slow, two boss shields and the weapon statuses [S6] **verified**. |
| "No turn manipulation (advance, delay, extra turn)" | **Partly wrong** | Speed up and speed down already move a unit's next turn at once: `rescale_wait()` keeps the same share of the wait at the new speed (`combatant.gd:197`, `effect_context.gd:236`, `:268`) [S2] **verified**, the same rule HSR uses [S10]. Stun skips a turn. A break costs the enemy its next turn. And ADR 0006 already gives an **extra turn**: the hero whose own move breaks a boss's charge gets a follow-up turn (`follow_up_turns_per_break` 1, `follow_up_chain_limit` 1, event `FOLLOW_UP_TURN`) [S4][S5] **verified**. What is missing is a direct advance or delay as a move effect. |
| "No element or weakness types" | **True, but half the data exists** | Every hero already has `CharacterData.weapon_class`: sword, gun, catalyst or shield_spear [S2] **verified**. That is a ready-made weakness type with no new hero data. |
| "No counter or follow-up attacks" | **True** | ADR 0005 put every action in one queue so that counters and follow-up attacks can be added later; it says their rules "are not decided" [S3] **verified**. |
| "Unknown how our deterministic simulation would carry extra systems" | **Now tested** | Section 5: four prototype systems, same seed gives the same battle in 100 of 100 seeds each, and with the systems off every old battle is identical, event for event. |
| Timing | **Frozen** | `docs/STATE.md` lists 18 among the briefs that wait for phase E, and `BUILD-ORDER.md` freezes new systems and "telegraphs for any enemy" until then [S7] **verified**. So this report is a plan for later; nothing here should be built now. |

One more thing the brief could not know: the build order (written the same day) makes the Hollow Sentinel "plated": no shield layers, a flat damage cut of 30 (item D11) [S7] **verified**. Weakness only works on enemies that have layers, so after D11 the Sentinel will ignore it. That is fine (section 4).

## 1. What each game forces the player to do

"Forces" means: what decision the system makes the player take that they would not take without it.

| Game and system | How it works | What it forces the player to do | Mark |
|---|---|---|---|
| **Honkai: Star Rail**: toughness and weakness break | Each enemy shows weakness icons (elements). Only hits of a weakness type reduce its toughness bar. At zero: extra Break damage, the enemy's action is delayed 25 %, and it may get an element debuff. It recovers on its next turn. Unbroken enemies take ×0.9 damage. Elites and bosses have more toughness, some have several bars [S9]. | **Build the team before the fight** to cover weaknesses; in the fight, **choose who breaks which enemy, and when**, so the break lands before a dangerous enemy acts. | reported [S9] |
| **HSR**: action advance and delay | A move can move a unit's next turn earlier or later by a share of the full turn length. A speed change keeps the same share of the remaining wait [S10][S11]. The turn-order strip shows the result. | **Plan turn order on purpose**: pull a healer forward, push a dangerous enemy back, set up two hero turns in a row. | reported [S10][S11] |
| **Honkai Impact 3rd** (an action game, not turn-based) | Type triangle BIO > PSY > MECH > BIO, about 30 % more damage when you have the advantage. A perfect dodge slows time ("Time Fracture"). Some events (time slow, freeze) let the next valkyrie switch in with a special attack (QTE) [S14][S15]. | **Pick the team by type** and **switch characters in the right order**. The type part carries over to us; dodging does not (we are turn-based). The QTE idea carries over as "a back-row hero acts when an enemy breaks" (section 3, rejected option). | reported [S14][S15] |
| **Octopath Traveler**: break and boost | Enemies have shield points and hidden weaknesses, shown as "?" until you hit them with the right type. A broken enemy loses its current and next action and takes more damage. Each turn you gain 1 Boost Point (BP, max 5) and can spend up to 3 to hit harder or more often [S13]. | **Discover weaknesses** by testing, **time the break** for when it costs the enemy the most turns, and **bank or spend BP**: save this turn to burst next turn. | reported [S13] |
| **Persona**: weakness and one more | Hitting a weakness (or a critical) knocks the enemy down and gives the attacker **1 More** turn. In Persona 3 Reload, "Shift" passes that extra turn to an ally. When every enemy is down, the party can do an All-Out Attack [S12]. The director compares turn-based combat to baseball against football: each pitch is its own decision, and "you wouldn't say that baseball is less immersive" [S17]. | **Chain**: find weaknesses so that one turn becomes several, and pass the turn to whoever has the next weakness. Enemies get 1 More on *your* weaknesses too, so **protect** them. | reported [S12]; the quote is the designer's own words in an interview, verified as printed [S17] |
| **Into the Breach**: telegraphs and positioning | Every enemy attack is shown a turn ahead. The player answers by moving and, above all, pushing enemies. The designers call telegraphs a "core mechanic" so that "every death [feels] like your own fault", and say the push side effect is "usually more impactful" than damage [S16]. | **Solve each turn as a puzzle** with full information: what hits where, and how to move it. | verified as the designers' words in an interview [S16]; the GDC talk [S20] is a pointer, not watched |
| **Slay the Spire**: intent | Each enemy shows an icon (and a number) for its next move. The game shipped without it at first; playtesters engaged more once numbers were shown [S18]. The designers balance with play data and try hard to keep "going infinite" rare [S19]. | **Choose each turn between defending and attacking**, by how much damage is coming. | reported [S18]; the "going infinite" quote is the designers' words in an interview [S19] |

**What this means for us (guess, from the table):** every one of these systems turns *information* into a *decision*. HSR, Octopath and Persona put the decision in **who hits whom** (weakness) and **when** (break timing, turn order). Into the Breach and Slay the Spire put it in **how to answer a known threat**. Our game already has the HSR frame (speed order, layers, break, skill points), so the HSR-type systems fit with the least new code. An intent system only adds depth if the player has ways to answer it (block, taunt, delay, kill first); report 15 already plans a telegraph for any enemy and a role badge, and the lab result in section 5 backs the warning.

## 2. The options

Lines are lines of simulation code in my scratch prototype (no presentation, no tests). "Picks differ" and the win and HP numbers come from the lab in section 5 (200 seeds per row, two difficulties).

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| **A. Turn shift** (advance / delay as a move effect) | A new decision on 1 in 4 hero turns (picks differ 25–26 %). Uses the turn strip we already have. | **50 lines** (a new `TurnShiftEffect`, a `TURN_SHIFTED` event, a deferred shift for the turn owner) [S21] verified | Strong for everyone: even the bot that ignores it loses less HP. Delay stacking can lock an enemy out (guess). A bug trap (5.3). |
| **B. Weakness by weapon class** (only matching classes take layers) | The only system where knowing it decides the fight: the bot that knows weaknesses wins 100 % where the bot that ignores them wins 17.5 % (easy) or 1 % (hard). Picks differ 21–23 %. Team choice before the fight starts to matter. | **11 lines** plus one data field per enemy [S21] verified | Six of fourteen heroes are swords [S2]: a sword weakness on many enemies makes it trivial. Must be visible on screen or it reads as "my hits do nothing". |
| **C. One more on break** (extra turn for the hero who broke the layers, own turn only) | A reward that makes breaks feel big, at no new animation cost. Alone it changes few picks (2–4 %): a player who values breaks already chases them. **With B** it doubles the payoff of knowing weaknesses (section 5.2). | **8 lines** (reuses ADR 0006's follow-up turn) [S21] verified | The turn strip is wrong in 45 % of windows until `preview_turns()` learns about follow-up turns (5.3). Makes fights easier; enemy HP needs a retune. Feeds the stun-lock. |
| **D. Intent for every enemy** (enemy picks its move a turn ahead and shows it) | Readability; the Into the Breach and Slay the Spire puzzle. Already planned as "telegraphs for any enemy" by report 15 and the build order. | **65 lines** in the sim (pick the move early, store it, roll again after summons and refills) [S21] verified; plus icons; plus a better enemy AI to be worth reading | My bot did **worse** with it (section 5.2). Information only pays when the player has answers. Changes the random draw order (5.3). |
| **E. Counters and follow-up attacks** (HSR-style: a hero attacks out of turn when a condition is met) | Team synergy, the gap the brief names. | Sim cost low (the ADR 0005 queue was built for it [S3]), but **every hero needs a new attack animation and timeline** | High animation load, the thing the golden battle is spending its time on. Not prototyped. |
| **F. Boost points** (Octopath: bank a resource, spend it to hit more) | A "now or later" decision each turn. | Medium (a new resource, UI, a rule for every move) (guess) | Overlaps our skill points, which already are a "spend now or save" resource [S5]. Little new. |
| **G. Back-row assist on break** (Honkai Impact QTE idea) | Team synergy without new turn types. | Low in the sim (assist turns exist, ADR 0003) (guess) | The back row is frozen until phase E; needs assist animations. |

## 3. Recommendation: B, then C, then A

**Pick: weakness by weapon class (B), with one more on break (C) right after it, and turn shift (A) third.** Intent (D) stays as report 15 planned it, after these. Counters (E) wait until the animation pipeline is cheap.

**Reasons:**

1. **B is the only system the lab showed to be depth, not just power.** With A or C on, the "today" bot (the one that plays well but ignores the new system) still wins every fight with little HP lost. With B on, ignoring the system loses most fights. That is what "forces the player to do something" means (section 5.2) **verified in the lab**.
2. **B is the cheapest** (11 lines) and needs **no new hero data**: `weapon_class` is already on every hero [S2] **verified**.
3. **C makes B feel good.** B alone makes fights harder (the bot that knows weaknesses loses 25.5 % HP where it lost 4.6 % before); B plus C brings that back to 4.3 %, while the bot that ignores weaknesses loses 65.5 %. C costs 8 lines and reuses the follow-up turn the game already shows **verified in the lab**.
4. **A is real but less urgent.** It changes many picks, but in my lab it mostly made the party stronger. It is the most code of the three and has the one bug trap (5.3).

**What I would try first, and how long (guess, from the lab):**

| Step | Work | Time |
|---|---|---|
| 1 | Apply the B part of `18-lab.patch` to `game/combat/` for real: `EnemyData.weaknesses`, `BalanceConfig.weakness_layers_only` (default **false**), the check in `_lose_layer`. Add a `LAYER_RESISTED` event (5.1). Two GdUnit tests: a non-matching hit leaves the layer, a matching hit takes it. | 1 session |
| 2 | Data: give the layered enemies one or two weaknesses in their `.tres` (not sword on most of them). Switch the flag on in `balance.tres`. | 1 hour |
| 3 | Presentation: weakness icons on the enemy nameplate (the same spot as the role badge, build item D12), a "Resist" pop on `LAYER_RESISTED`. | 1 session |
| 4 | C: the 8 lines, plus `preview_turns()` that shows a pending follow-up turn, plus the follow-up notice for any battle, not only boss fights. | 1 session |
| 5 | A: only if the owner wants more after playing B and C. | 1–2 sessions |

The owner judges feel by playing [S1]. So the check after step 3 is not a number: play three fights with the flag on and off and decide.

## 4. The three systems as data fields and simulation events

These follow the number rule: every number in a `.tres`, never in code [S1].

### 4.1 Weakness by weapon class (B)

- **New data:** `EnemyData.weaknesses: Array[StringName]`, values from the existing weapon classes. `BalanceConfig.weakness_layers_only: bool`.
- **Data that already exists:** `CharacterData.weapon_class` [S2]. The `Combatant` copies both at the start of the battle.
- **Rule:** when the flag is on and the enemy lists weaknesses, a hit from a hero whose class is not in the list does not remove a layer. It still does damage at the layer rate (×0.7 today). An enemy with no weaknesses listed works as today, so old content keeps working.
- **Events:** existing `LAYER_LOST` and `LAYERS_BROKEN`. **Add `LAYER_RESISTED`** (my lab did not; today a resisted hit makes no event, so the screen could not show "Resist"). Weakness icons need no event: the nameplate reads them from the data, as the role badge will.
- **Where it touches report 15:** 15 found that layers favour Light (many hits) and the flat cut favours Heavy [S8]. B keeps that, but only for heroes of the right class. So "use Light on the Brute" becomes "use a gun or catalyst hero's Light on the Brute". That is a sharper lesson, and it agrees with 15's goal of making each enemy one-sided.

### 4.2 One more on break (C)

- **New data:** `BalanceConfig.layer_break_follow_ups: int` (0 means off). The existing `follow_up_chain_limit` (1) caps chains [S5].
- **Rule:** a `LAYERS_BROKEN` caused by the hero whose own turn it is (not an ultimate fired out of turn, not a back-row assist) gives that hero the follow-up turn from ADR 0006. A follow-up turn cannot earn another one while the chain limit is 1.
- **Events:** existing `FOLLOW_UP_TURN`. Nothing new.
- **Two fixes it needs** (section 5.3): `preview_turns()` must put the pending follow-up turn at the front of the strip, and `battle.gd` shows the follow-up notice only when a boss HUD exists (around line 1201) [S2] **verified**, so a normal wave shows nothing today.

### 4.3 Turn shift (A)

- **New data:** a new effect type `TurnShiftEffect` (moves are lists of effects, ADR 0002) with one field `share: float` from -1 to 1. Positive pulls the target's turn earlier by that share of its full wait; negative pushes it later. It goes on moves in their `.tres`, like any other effect.
- **Rule:** for any other unit, change its waiting time now. For the unit whose turn it is, keep the shift and apply it after its wait resets at the end of the turn (5.3).
- **Events:** **`TURN_SHIFTED`** (target, amount = share × 100). The turn strip slides; no character animation.
- **Note:** speed up and speed down already shift turns as a side effect [S2]. A shift is the one-time version of the same thing.

## 5. The lab: what I tested and what came out

### 5.1 Set-up

- A git clone of `main` in a scratch folder. Godot 4.8-stable Linux, headless, imported once [S22] **verified**.
- Each system was one commit on top, behind a `BalanceConfig` switch that is **off by default**, so with all switches off the scratch sim is the same as `main`.
- Squad: Ashbrand, Dax, Tamsin, Mora (one hero of each weapon class). Wave: Mire Gnawer, Marsh Brute, Hollow Sentinel, Bog Spitter.
- **Lab changes to the wave** (not real data): enemy HP ×2.4 and attack ×1.6 (and a harder ×3.5 / ×2.4 set), so a fight lasts about 29 to 40 hero turns. All four enemies were given layers (2, 4, 3, 2; today only the Brute (2) and the Sentinel (3) have them [S2]) so every system had something to act on. Lab weaknesses: Gnawer shield_spear, Brute gun and catalyst, Sentinel sword, Spitter catalyst.
- For A, Tamsin's heavy delays its target by 30 % and Mora's light advances every ally by 40 %.
- **Three bots** play each set-up, each picking the best-scoring move one step ahead:
  - **naive**: most damage, kill when it can;
  - **today**: naive plus "a break is worth the damage the enemy would have done", the best play under today's rules;
  - **system**: today plus a value for the system under test (it knows weaknesses, values the extra turn, values shifts, or reads intents).
- "Picks differ" is the share of hero turns where the system bot picks a different move or target than the today bot would in the same position.

### 5.2 Results

200 seeds per row. Win rate / HP the party lost, in %.

**Easier set (enemy HP ×2.4, attack ×1.6):**

| System on | naive | today | system | picks differ | system bot: enemy turns lost to break, per fight |
|---|---|---|---|---|---|
| none (today) | 100 / 28.8 | 100 / 4.6 | (same as today) | 0 % | 11.0 |
| A turn shift | 100 / 19.2 | 100 / 0.8 | 100 / 0.5 | 26.3 % | 6.0 |
| B weakness | 26.0 / 91.9 | **17.5 / 94.7** | **100 / 25.5** | 21.5 % | 10.3 |
| C one more | 100 / 19.4 | 100 / 0.0 | 100 / 0.0 | 4.4 % | 7.3 |
| B + C | 61.0 / 73.6 | **76.5 / 65.5** | **100 / 4.3** | 29.7 % | 4.7 |
| D intent | 100 / 26.9 | 100 / 3.9 | 100 / 16.3 | 23.6 % | 8.2 |
| A + D | 100 / 18.4 | 100 / 0.7 | 100 / 5.6 | 35.3 % | 5.1 |

**Harder set (enemy HP ×3.5, attack ×2.4):**

| System on | naive | today | system | picks differ |
|---|---|---|---|---|
| none (today) | 27.5 / 89.5 | 100 / 10.3 | (same) | 0 % |
| A turn shift | 72.0 / 59.9 | 100 / 0.3 | 100 / 0.4 | 25.2 % |
| B weakness | 0 / 100 | **1.0 / 99.7** | **54.5 / 63.5** | 23.0 % |
| C one more | 94.0 / 44.6 | 100 / 0.0 | 100 / 0.0 | 2.7 % |
| B + C | 0 / 100 | **36.5 / 84.8** | **100 / 13.0** | 26.2 % |
| D intent | 38.5 / 82.6 | 100 / 10.3 | 96.5 / 29.4 | 32.0 % |
| A + D | 75.0 / 56.8 | 100 / 0.3 | 100 / 8.5 | 41.7 % |

A third set (×3.5 / ×3.5) gave the same picture: B is the only system where the today bot loses (0 % wins) and the system bot does not (35.5 %, and 100 % with B + C).

**What the numbers say (verified in the lab; the reading is mine):**

1. **Today's game has a dominant strategy.** The bot that values breaks goes from 28.8 % HP lost to 4.6 % and wins every fight even when the naive bot wins 1 %. Enemies lose 11 to 17 turns per fight to breaks. That is report 15's stun-lock, confirmed from another angle.
2. **A and C add power more than depth.** They help every bot, including the ones that ignore them. C changes only 2–4 % of picks: a player who already chases breaks gets the extra turn for free.
3. **B is depth.** It is the only switch that makes the "today" player lose. The naive bot even beats the today bot at the easier set, because chasing breaks with the wrong class wastes turns.
4. **B + C is the best pair.** C turns B's harder fights back into fair ones for a player who knows the weaknesses, and leaves the player who doesn't far behind.
5. **D did not pay off for my bot**, alone or with A. It reads the intent and focuses the enemy about to hit hardest, which is worse than breaking. I think this is the bot's fault, not the idea's (guess): the squad has few ways to answer an intent (no block, one taunt), and a one-step bot can't plan. Into the Breach and Slay the Spire pair intent with direct answers (push, block) [S16][S18]. So this agrees with report 15: give intents with answers, not alone.
6. **None of A, B or C fixes the stun-lock.** The system bot still costs enemies 5 to 15 turns per fight. B only makes the lock depend on bringing the right classes. Report 15's fix (fewer layers, telegraph enemies without layers) is still needed.

### 5.3 Determinism, the turn strip and the bug traps

**Same seed, same battle (verified, lab `det` mode):**

- For each of the six set-ups, the same seed played twice gave an identical event log in **100 of 100** seeds, and the next seed gave a different one in 100 of 100.
- With every switch off, the patched sim gave **the same event log as the unpatched sim in 100 of 100 seeds** (SHA-256 of each seed's full log, compared against a baseline file written before any patch). So old battles and old tests do not move.
- The existing combat tests on the patched copy: 56 cases, 1 failure, `test_tweak_hero_attack_in_data_raises_damage`. It fails the same way on unpatched `main` and is one of the known failures in `docs/STATE.md` [S7] **verified**.

**Random draws:** A, B and C draw no random numbers, which is why they can't change old seeds. D does: an enemy picks its move a turn early, so the order of draws changes once it is on (it is still deterministic). If that matters, give intents their own random stream seeded from the battle seed, the way the run already seeds the boss from `hash([seed, "boss"])`. In Godot 4.8 two `RandomNumberGenerator`s with the same seed give the same numbers, and saving and restoring `.state` repeats the same draws [S22][S23] **verified by a run on 4.8**.

**The turn strip (`preview_turns()`, lab `preview` mode):**

| Set-up | 4-turn windows checked | Strip wrong |
|---|---|---|
| today | 269 | 2 (not traced; guess: a break in the middle of the window) |
| A turn shift | 81 | 0 (windows with a shift in them were left out, so this shows only that shifts don't break the strip afterwards) |
| C one more | 364 | **164 (45 %)** |

`preview_turns()` reads each unit's waiting time [S2], so a shift shows up on the strip the moment it happens. It does not know about follow-up turns, so C (and today's boss follow-up) shows the wrong next turn until it is taught to.

**Bug trap found while building A (verified in the lab):** if a hero advances *their own* turn during that turn, the change is wiped when their wait resets at the end of the turn. The prototype keeps it in `pending_shift` and applies it after the reset. HSR-style "advance yourself" effects need this.

**How to keep it testable (guess, from the lab):**

1. Every new system behind a `BalanceConfig` switch that defaults to off, so the baseline test keeps passing while it is built.
2. Turn the lab's baseline check into a GdUnit test: hash the event log of 20 fixed seeds and compare with a committed file. It catches any change to old battles in seconds. (The lab ran 100 seeds in about 4 seconds.)
3. One event for every state change (`LAYER_RESISTED`, `TURN_SHIFTED`), so presentation only plays events back and tests can assert on them.
4. A new system draws no random numbers unless it has to, and if it has to, from its own stream.

### 5.4 How to repeat the lab

```bash
git clone <repo> scratch && cd scratch
git am ../docs/research/results/18-lab.patch     # or: git apply
godot --headless --path . --import
godot --headless --path . -s res://tools/_scratch/lab18.gd -- --mode=det --runs=100
godot --headless --path . -s res://tools/_scratch/lab18.gd -- --mode=depth --runs=200 --hp=2.4 --atk=1.6
godot --headless --path . -s res://tools/_scratch/lab18.gd -- --mode=preview
```

Do this in a scratch clone, never in the real repo: the patch changes game code. Write a baseline first on an unpatched clone with `--mode=baseline --out=...` to repeat the back-compat check.

## 6. Risks of each system

| | Readability | Animation load | Balance |
|---|---|---|---|
| **B weakness** | Needs weakness icons on each enemy from the start (HSR shows them; Octopath hides them as "?" until found [S9][S13]). Without a "Resist" pop, a resisted hit looks like a bug. | None new: an icon and a pop. | Six of fourteen heroes are swords, three guns, three catalysts, two shield_spear [S2] **verified**: keep sword weaknesses rare. Only applies to enemies with layers. Makes fights harder until C is in. |
| **C one more** | Needs the turn strip fix and the follow-up notice outside boss fights (4.2). A "One more" banner is the Persona way [S12]. | None new: it uses the follow-up turn the game already plays. | Adds power; retune enemy HP. Feeds the stun-lock; keep the chain limit at 1. |
| **A turn shift** | The strip already shows it; add a slide so the player sees the change. | Low: the strip only. | Strong. Stacked delays can keep one enemy from ever acting (guess); cap or give bosses a resist. |
| D intent (later) | High benefit; this is report 15's telegraph. | Icons; each enemy move needs a clear icon. | Only deep with answers (block, taunt, delay). |
| E counters, follow-up attacks (not now) | Medium. | **High**: a new attack per hero. | Loops need guards (ADR 0005 already says so [S3]). |

How these meet the earlier reports: a break is the natural moment for report 10's impact frame, and C's extra turn plays through the existing follow-up path, so neither needs report 12's ultimate cinematic work. I found nothing in 10 or 12 that disagrees with this plan.

## 7. Where I agree and disagree with report 15

- **Agree:** the stun-lock is real and is still the first balance problem. My bots confirm it (5.2, point 1), and none of the systems here fixes it.
- **Agree:** intents need answers to be worth it, and they belong with the telegraph-for-any-enemy plan.
- **Disagree on cost:** report 15 called full intents a "core sim change, several days" [S8]. The sim part was about 65 lines and an afternoon in the lab. The real cost is the icons and an enemy AI worth reading, not the sim.
- **Builds on 15:** 15 left elemental and hidden weaknesses to this brief. Weapon-class weakness is cheaper than elements (no new hero data) and visible weaknesses are better for a first version than hidden ones (guess: hidden weaknesses add a discovery step the owner would have to teach).

## 8. What I could not check

- **Real players.** All depth numbers come from one-step bots on one squad and one wave with lab-tuned layers and HP. They show direction, not size.
- **HSR, Octopath, Persona and Honkai Impact rules** come from wikis, guides and press articles, not the games' own data (marked reported). Persona 3 Reload's rules are from Atlus's announcement as printed by Gematsu.
- **GDC talks** (Into the Breach postmortem, Slay the Spire metrics talk) were used as pointers only; I did not watch them.
- **The Rock Paper Shotgun article** on Slay the Spire's interface was blocked; I used Wikipedia's summary of it.
- **The 2 wrong windows** in today's turn strip were not traced.
- Presentation (icons, pops, strip slide) was not built or captured.

## Sources

| # | Source | Mark | Read |
|---|---|---|---|
| S1 | Our brief 18: `docs/research/18-combat-depth-break-weakness-turns.md` | verified | 2026-12-14 |
| S2 | Our code at `8188cbd`: `game/combat/battle_sim.gd` (`preview_turns` :214, `_track_charge_damage` :807, `_end_turn` :978), `effect_context.gd` (`_lose_layer` :151, `rescale_wait` calls :236, :268), `combatant.gd` (`rescale_wait` :197), `battle_event.gd`, `game/battle/battle.gd` (:1201), `content/characters` weapon classes, `content/enemies` | verified | 2026-12-14 |
| S3 | `docs/adr/0005-actions-resolve-through-a-queue.md` | verified | 2026-12-14 |
| S4 | `docs/adr/0006-follow-up-turn-on-break.md`, `0002`, `0003` | verified | 2026-12-14 |
| S5 | `content/balance/balance.tres` | verified | 2026-12-14 |
| S6 | `content/statuses/` (17 files) | verified | 2026-12-14 |
| S7 | `docs/STATE.md`, `docs/research/BUILD-ORDER.md` | verified | 2026-12-14 |
| S8 | Report 15: `docs/research/results/15-enemy-design.md` | verified | 2026-12-14 |
| S9 | Honkai: Star Rail Wiki (fandom), "Toughness": https://honkai-star-rail.fandom.com/wiki/Toughness | reported | 2026-12-14 |
| S10 | Honkai: Star Rail Wiki (fandom), "Speed": https://honkai-star-rail.fandom.com/wiki/Speed | reported | 2026-12-14 |
| S11 | HoYoLAB community post on action value (March 2023, not official): https://www.hoyolab.com/article/17142030 | reported | 2026-12-14 |
| S12 | Gematsu, "Persona 3 Reload details Strega, supporting characters, battle system, and new scenes" (2023-09-20, Atlus's announcement): https://www.gematsu.com/2023/09/persona-3-reload-details-strega-supporting-characters-battle-system-and-new-scenes | reported | 2026-12-14 |
| S13 | GamerGuides, Octopath Traveler battle system: https://www.gamerguides.com/octopath-traveler/guide/the-basics/game-mechanics/battle-system | reported | 2026-12-14 |
| S14 | TheGamer, "Honkai Impact 3rd beginner's guide" (2021-11-30): https://www.thegamer.com/honkai-impact-3rd-beginners-guide/ | reported | 2026-12-14 |
| S15 | HoYoLAB community guide to Honkai Impact 3rd combat: https://www.hoyolab.com/article/8870773 | reported | 2026-12-14 |
| S16 | Game Developer, "Road to the IGF: Subset Games' Into the Breach" (2018-02-23): https://gamedeveloper.com/game-platforms/road-to-the-igf-subset-games-i-into-the-breach-i- | verified (designers' words) | 2026-12-14 |
| S17 | TechRadar, "Persona 5 director talks combat systems, defends turn-based games" (Cat Bussell, 2023-05-02): https://techradar.com/news/persona-5-director-talks-combat-systems-defends-turn-based-games | verified (designer's words) | 2026-12-14 |
| S18 | Wikipedia, "Slay the Spire" (development section, citing Rock Paper Shotgun 2018): https://en.wikipedia.org/wiki/Slay_the_Spire | reported | 2026-12-14 |
| S19 | Game Developer, "How Slay the Spire's devs use data to balance their roguelike deck-builder" (2018-02-27): https://gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder | verified (designers' words) | 2026-12-14 |
| S20 | GDC Vault, "'Into the Breach' Design Postmortem" (GDC 2019): https://www.gdcvault.com/play/1026333/ and "Slay the Spire: Metrics Driven Design and Balance" (GDC 2019): https://gdcvault.com/play/1025731/ | pointer only, not watched | 2026-12-14 |
| S21 | My lab patch `docs/research/results/18-lab.patch` (line counts from `git show --stat` of each commit) | verified (my own run) | 2026-12-14 |
| S22 | Godot 4.8-stable official Linux build, `6b1d9928d`, from https://github.com/godotengine/godot/releases/tag/4.8-stable; my runs of the lab and of a two-generator seed and `.state` test | verified (my own run) | 2026-12-14 |
| S23 | Godot docs, `RandomNumberGenerator` (PCG32, `seed`, `state`): https://docs.godotengine.org/en/stable/classes/class_randomnumbergenerator.html | verified | 2026-12-14 |
