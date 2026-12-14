# 17 · Power and skill design: kits, ultimates, archetypes and numbers

> **Read this first**
> **Answer:** give every hero one role, one signature mechanic and one resource loop, and price every move in "basic attack equivalents". Our 15 effect types already cover 7 of the 10 power types. Four small new ones cover the rest: turn shift, passive triggers, conditional damage and detonate. I built and ran all four in a Godot 4.8 scratch copy. Passive triggers changed fights the most.
> **Confidence:** high on what the repo does and on the HSR, Arknights and FGO data (read in game data or its docs). Medium on the starting numbers: they are measured with a simple bot and still need tuning by hand.
> **Next step (about 2 h, data and docs only, no new system):** write the one-line kit sheet in section 7 for all 14 heroes, and fix `ashbrand_basic`'s multiplier of 3.25. That basic hits twice as hard as Ashbrand's own heavy.

Research for brief [`17-power-and-skill-design.md`](../17-power-and-skill-design.md). Written 2026-12-14 against repo `main` at `5069d6d`. Report 18 (combat depth) landed while I worked; I read it at `c8937bf` and section 7.3 says where we meet. Engine: Godot **4.8-stable** (`6b1d9928d`), GDScript. Everything here applies to that version.

Nothing in the game, its tools or its content was changed. Every test ran in a scratch copy of the repo outside this checkout (a cloud Linux machine, Godot 4.8-stable headless). That covers the four prototype effect types, the six sample kits and the lab script. They are kept as one text patch next to this report, [`17-lab.patch`](17-lab.patch), so anyone can repeat the runs (Appendix B). It is a text file, so Godot does not import it. Short code sketches are in Appendix A. No extracted game data was added to the repo. Everything named here is free.

Every claim carries a mark and a source number [S#] from the list at the end:
- **verified**: I read the primary source, or ran it myself.
- **reported**: a secondary source said so.
- **guess**: my own judgement.

All sources were read on 2026-12-14.

---

## 0. What the brief gets wrong or already has

1. **"Many small hits vs few big ones, so crit rate matters differently" is wrong as stated.** Crit is rolled once per hit [S1]. So the *expected* damage of a move is the same whatever its hit count; only the spread changes.
   - My lab ran 4,000 casts per row. A 1.6× move at 35% crit and ×2.0 crit damage averaged 249 damage, whether it was 1 hit or 10 hits. The spread (standard deviation) fell from 88 to 29 [S5] **verified**.
   - Hit count matters for damage only through enemy defenses. Against a flat cut of 25, the same move fell from 225 (1 hit) to 42 (10 hits) [S5] **verified**. Report 15 found the same thing for shield layers.
   - For hit count to matter for crit or for a hero's identity, the game needs per-hit *triggers*: a status stacked on every hit, or an effect on a crit. FGO does exactly this: it computes NP gain and critical stars per hit [S14] **verified**.
2. **"Kits are made from templates, not identity" is true for about half the roster.**
   - Archer, Mydei, Vexa and Welt all use 1.56 single-target Light and Heavy moves that differ mostly in hit count (Welt's heavy is a 2.0 area hit), a 108-energy ultimate (2.34 area for three of them) and the same +11% support buff [S2] **verified**.
   - Dax (crit gambler), Mora (heals from damage), Liora (healer), Tamsin (many hits, skill points from the support zone) and Brann (heavy costs 2 skill points) already have identities [S2] **verified**.
   - The move templates can only make four effect kinds: damage, heal, skill points and support buff (`effect_template.gd`) [S1] **verified**. That is why template heroes look alike.
3. **Some power types already exist as data, with no code needed.**
   - Energy and skill-point gifts already exist: `EnergyEffect` and `SkillPointsEffect`, so a "battery" hero needs no code.
   - Speed buffs and debuffs already move a unit's place in the turn order at once (`Combatant.rescale_wait`).
   - Permanent statuses already exist for weapons, through `normal_effects` [S1] **verified**.
   - What is missing: action advance or delay as a one-off push, passives that react to events (follow-ups, counters), and summons.
4. **Two data bugs.**
   - `ashbrand_basic` has a multiplier of **3.25**. That is stronger than Ashbrand's own heavy (1.6) and makes Ashbrand 37% of a squad's damage in the lab [S2][S5] **verified**.
   - Kiana has an attack of **1100** (others have 90 to 175). It looks like a placeholder [S2] **verified**.
5. **The rule the brief describes is already a validator guideline.** `content_validator.gd` warns when Light and Heavy differ in skill points, energy or total damage (lines 558 to 563) [S1] **verified**. That guideline only counts `DamageEffect`, so any new damage-like effect type needs its own line there (section 5).

## 1. Terms used here

- **Kit:** a hero's full set of moves: basic, light, heavy, ultimate, assist and support skill, plus a passive if we add one.
- **Role:** what the hero is for in a squad: damage, support or defense. HSR calls this a Path, and Arknights calls it a class.
- **Signature mechanic:** the one rule that makes a hero play unlike the others, such as "every hit stacks rot" or "fires after each ally attack".
- **Resource loop:** how a hero makes and spends skill points (shared by the squad) and energy (their own, for the ultimate).
- **Passive / talent:** a rule that works without being chosen, such as "when hit, hit back". HSR calls it a Talent. We have no slot for one today.
- **Trigger:** the event that sets off a passive: an ally attacks, the hero is hit, the hero lands a crit, an enemy dies.
- **Follow-up:** an extra attack set off by a trigger. It uses no turn.
- **Counter:** a follow-up set off by being hit.
- **Action advance / delay:** moving a unit's next turn closer or further away, as a share of its full wait. 100% advance means it acts next.
- **Multiplier (MV):** damage as a multiple of the caster's attack. A basic attack is 1.0 here.
- **BAE (basic attack equivalent):** the damage of one basic attack by the same hero. Used to price moves (section 4.4).
- **Hit spread:** how much the damage of a move swings between casts. Shown as a standard deviation.
- **Setup and payoff:** one move puts something on a target (marks, rot), and another move cashes it in.

## 2. Kit design principles (question 1)

### 2.1 What each game does

| Game | Role | Resource loop | Signature mechanic | How kits combine | Mark |
|---|---|---|---|---|---|
| **HSR** | 8 Paths. Path sets how often enemies target you: Preservation 150, Destruction 125, Hunt and Erudition 75, others 100 | Shared skill points (max 5, start 3). Basic +1 SP and +20 energy, skill −1 SP and +30 energy, ultimate +5 energy. Ultimate cost is 100 to 160 for most heroes, median 130 across 98 heroes | Mostly in the Talent (passive). Of 89 heroes: 26 have follow-ups (23 of them in the Talent), 33 use stacks, 16 action advance, 14 extra turns, 16 summons or countdowns, 4 counters, 4 action delay | Buffers and batteries feed carries; follow-ups fire off allies' attacks; debuffs raise everyone's damage | [S6][S7] **verified** (game data, my counts by keyword) |
| **Genshin** | Element plus weapon | Skill makes energy particles. Same element gives 3× the energy of a different one. Off-field heroes get 60% in a party of four. Bursts spend it | Element reactions | One hero's skill charges another's burst; reactions need two elements | [S15] **reported** |
| **FGO** | Class | NP gauge filled **per hit** by cards; critical stars dropped per hit | Noble Phantasm (ultimate) per servant | Hit count changes NP and stars, so "many hits" is a real build choice | [S14] **verified** (Atlas Academy docs) |
| **Arknights** | 8 classes | Each skill charges in one of three ways. Of 773 operator skills: 608 charge with time, 100 per attack (medic heals count), 15 per hit taken; 50 are passive. 662 hold one charge, 75 can store 2 or 3. The median skill starts half charged | One skill set per operator | Charge source matches role: tanks charge by being hit | [S12] **verified**; rules [S13] **reported** |
| **Slay the Spire** | Character, then deck archetype | Energy per turn, cards | Cards and relics | Designers watch each card's pick rate. A card nobody takes "is basically not a card in our game". "Going infinite is the number one thing we try to make really rare." Whole archetypes were cut | [S16] **verified** |
| **Hades** | God (boon family) | Boons per room | Each god's family of boons | "Having archetypal personalities as a starting point is important so you can immediately tell everyone apart." Ideas too close to another god's, or too complex, were dropped | [S17] **verified** |
| **MTG colour pie** (outside the brief, used as the clearest written method) | Colour | Mana | Each colour has primary, secondary and tertiary abilities, and explicit **limitations** (things it never does) | Pairs of colours share secondary abilities | [S18] **verified** |

### 2.2 Six rules that follow

1. **One role, one signature, one loop.** Write a hero as "a [role] who [signature mechanic], fed by [loop]". HSR and Hades both start from an archetype the player can read at once [S6][S17] **verified**. If one line can't say it, the kit is too complex (Hades drops such ideas) [S17] **verified**.
2. **The signature mechanic lives in the passive or in the heavy.** In HSR it is mostly the Talent [S6] **verified**. We have no passive slot, so today the heavy (or the light) has to carry it. That is the strongest reason for passive triggers (section 5) **guess**.
3. **Give each hero limitations, not only strengths.** MTG writes down what each colour never does [S18] **verified**. Example: a healer never deals area damage, and a shielder's light never deals damage. Limitations are what make a squad choice matter **guess**.
4. **Make the hit-count choice mean something on our side, not only the enemy's.** Report 15 makes Light vs Heavy matter through enemy defenses (layers favour Light, a flat cut favours Heavy). A kit can also make it matter: a status stacked per hit (Corvin's rot, Mirelle's marks) makes the many-hit move the setup and the few-hit move the payoff (section 6) [S5] **verified** in the lab.
5. **Cross-synergy comes from four kinds of link:**
   - resources given to others (energy, skill points),
   - turn order (advance or delay),
   - setup and payoff (marks, then cashing them in),
   - triggers on allies' actions (follow-ups).

   Our current effects express only the first one [S1] **verified**.
6. **Cut by data.** StS watches pick rates and cuts what nobody takes [S16] **verified**. Our `tools/balance_sim.gd` and a per-move damage-share print (my lab, section 6.3) can do the same for moves nobody uses. Example: the bot used Light for only about 5% of damage, because Light and Heavy are equal unless an enemy has layers [S5] **verified**.

## 3. Power types and our data fields (question 2)

"Today" means it can be done with existing `.tres` fields and no code [S1][S2] **verified**. HSR counts are from my keyword search of 89 hero kits [S6] **verified** (keyword counts are approximate).

| Power type | How it looks in our data today | What is missing | New type that fills it (section 5) |
|---|---|---|---|
| Single-target burst | `DamageEffect` on `PICKED`, few hits, high multiplier (Dax) | Nothing | None |
| Area (AoE) | `DamageEffect` on `ALL_ENEMIES` (Archer's ultimate) | A "blast" target (picked plus neighbours), which HSR uses widely (median blast skill 1.5× basic on the main target) [S6] | `Target.ADJACENT` (not built, guess about 15 lines) |
| Damage over time | `DamageOverTimeEffect`, stacks up to `max_stacks`, ticks at turn start | A payoff that cashes it in; HSR has 10 kits with DoT | `DetonateEffect` (built) |
| Buffer | `StatChangeEffect` (attack, defense, speed) on allies; `SupportBuff` in the support zone | Crit and damage-dealt stats | More `Stat` values (not built, guess about 15 lines) |
| Debuffer | `StatChangeEffect` with a negative share, `StunEffect` | A "takes more damage" stat (vulnerability) | Same as above |
| Shielder | `ShieldEffect`, `TauntEffect` | Nothing for the basic role | None |
| Healer | `HealEffect`, `HealOverTimeEffect`, `HealFromDamageEffect`, `CleanseEffect` | Nothing | None |
| Battery (added) | `EnergyEffect` and `SkillPointsEffect` with any target | Nothing (both must be above 0, so no drain) | None |
| Summoner | Enemy side only: boss phases call `_summon` [S1] | A summoned unit on the hero's side, with its own turn and UI; 16 HSR kits use summons or countdowns | Not recommended now (large: new combatant kind, UI, animation) **guess** |
| Counter | Nothing | A reaction to being hit; 4 HSR kits | `TriggerData` with `SELF_HIT` (built) |
| Follow-up attacker (added) | Nothing (ADR 0005 left room for it in the action queue) | A reaction to allies; 26 HSR kits | `TriggerData` with `ALLY_ATTACKS` (built) |
| Speed manipulator | Speed `StatChangeEffect` (Welt's gravity slow, −30%) | A one-off push of the turn: 16 HSR kits advance, 4 delay | `TurnShiftEffect` (built) |

So **7 of the brief's 10 types work today**:
- single-target burst,
- AoE,
- DoT,
- buffer,
- debuffer,
- shielder,
- healer.

Speed manipulation works in part, through speed statuses. Counter and summoner are missing, and so are the two types I added: battery (which exists) and follow-up (which is missing) [S1][S2] **verified**.

## 4. Numbers (questions 3 and 4)

### 4.1 The HSR damage formula, next to ours

HSR's outgoing damage, as documented by the community [S8][S9] **reported**. The same shape appears in the `starrail_damage_cal` 4.6.0 source [S10] **verified** (I read the code; its values are reported):

```
Damage = (MV × scaling stat + flat) × crit (1 + crit damage, on a crit)
       × (1 + damage boosts) × DEF mult × RES mult × vulnerability × 0.9 if toughness unbroken × weaken
DEF mult = 1 − DEF / (DEF + 200 + 10 × attacker level)      (enemy DEF = 200 + 10 × level)
RES mult = 1 − (RES − RES penetration)
Break damage = level multiplier (3767.55 at level 80) × element factor × (toughness + 2)/4 × (1 + break effect)
```

Ours, per hit, in `EffectContext.deal_damage` [S1] **verified**:

```
attack × multiplier × hit share → ×crit damage on a crit (rolled per hit)
→ × (1 − DEF/(DEF + 200)) → − flat_damage_cut → ×0.7 while layers stand, ×1.4 while broken → at least minimum_damage
```

What matches:
- **The defense curve is the same shape.** Our constant 200 equals HSR's at level 0 [S1][S8] **verified**.
- **The layer ×0.7 and break ×1.4 play the role of HSR's 0.9 "toughness unbroken" reduction.** Ours is much steeper: broken vs unbroken is ×2.0 for us against ×1.11 in HSR **verified** (arithmetic).

What HSR has that we don't, and whether to add it:
- **Damage boost % and vulnerability as separate multipliers.** Worth adding as stats only when a buffer or debuffer needs it (section 5) **guess**.
- **Elemental resistance.** Out of scope here; brief 18 owns weakness.
- **Break damage that scales with a "break effect" stat.** Not needed: our break already pays out through ×1.4 and the follow-up turn (ADR 0006) **guess**.

**Crit.**
- HSR gives every hero 5% crit chance and +50% crit damage at base (all 89 in the data) [S6] **verified**.
- Ours: 10% and ×1.5 by default, and Dax 35% and ×2.2 [S2] **verified**.
- Crit raises *expected* damage by chance × (crit multiplier − 1): +5% by default, +42% for Dax. Hit count does not change that (section 0) [S5] **verified**.

**Speed.**
- HSR base speed is 90 to 115, median 101 [S6] **verified**. Ours is 80 to 130 [S2] **verified**.
- A turn's wait is 10000 / speed, so turns scale with speed. In the lab squad Archer, Mydei, Dax and Tamsin, Tamsin (speed 130) took 8.6 turns a fight and Archer (100) took 8.0 [S5] **verified**. (Dax at 110 took 4.5, because Dax often dies.) Turns also depend on how long each hero survives, so this is a rough check only.
- Each action also makes energy and changes skill points, so +10% speed is roughly +10% of everything the hero does. That makes speed the strongest stat per point in this kind of system **guess** (follows from the formula).
- So keep heroes within about ±15% of 100 unless speed *is* their identity **guess**.

### 4.2 Typical multipliers (ratios to the same hero's basic attack)

From HSR's own data (StarRailRes): basic at level 6, skill and ultimate at level 10, as a ratio to the basic [S6] **verified** (my computation; n = kits of that shape):

| Move shape | HSR median ratio | Ours today [S2] | Suggested start **guess** |
|---|---|---|---|
| Basic, single target | 1.0 | 1.0 (Ashbrand 3.25, a bug) | 1.0, +1 SP, +20 energy |
| Skill, single target (our Light/Heavy) | 2.0 (n=13) | 1.4 to 1.6 | 1.6 total, −1 SP, +30 energy |
| Skill, blast (main target) | 1.5 | none | 1.2 main + 0.5 each side |
| Skill, all enemies (per target) | 1.1 | Welt's AoE heavy 2.0 | 0.8 to 1.0 per target |
| Bounce, per hit | 0.71 | none | n/a |
| Ultimate, single target | 3.6 to 4.0 (n=8) | 2.5 to 3.31 | 3.4 to 3.6 |
| Ultimate, all enemies (per target) | 1.9 (n=20) | 1.56 to 2.34 | 1.6 to 1.9 |
| Ultimate energy cost | median 130, most 100 to 160 (98 heroes) | 100 to 140 | 110 to 140 |

The interesting gap:
- Our AoE ultimates are *relatively* stronger than HSR's. HSR's single/AoE ultimate ratio is about 2 (3.6 to 4.0 vs 1.9). Ours is about 1.4 (3.0 to 3.3 vs 2.0 to 2.34). Example: Archer's ultimate (2.34 on each enemy) hits five enemies for 11.7 basics in total, while Dax's single-target ultimate does 3.0 [S2] **verified**.
- In wave fights with five enemies on the field, AoE ultimates will dominate unless single-target ones move up or AoE ones move down **guess**.

### 4.3 What the lab measured on today's rules

The lab bot plays like this:
- It fires an ultimate as soon as one is ready.
- It spends a skill point whenever it has one.
- It uses Light on a layered enemy and Heavy otherwise.
- It targets the weakest enemy.

Each squad played 300 fights against 8 enemies (Gnawers, Sentinels, Brutes, Spitters), five on the field at a time [S5] **verified**:

| Squad | Wins | HP lost | Player turns | Ultimates per fight | Damage share by move |
|---|---|---|---|---|---|
| Archer, Ashbrand, Dax, Tamsin (SP max 10, start 7) | 299 | 61% | 26.3 | 5.6 | Ultimate 37%, Heavy 32%, Basic 25%, Light 5% |
| Same squad, SP max 5, start 3 | 293 | 66% | 26.6 | 5.5 | Ultimate 37%, Basic 31%, Heavy 26%, Light 6% |
| Archer, Mydei, Dax, Tamsin (10/7) | 277 | 69% | 29.2 | 6.6 | Ultimate 43%, Heavy 35%, Basic 17%, Light 6% |

What this says:
- **Skill points settle at 0 to 1 whatever the cap.** One basic earns one point and one Light or Heavy spends one, so a bot that spends at once ends up near 50/50 (37% to 45% of turns began at 0 SP).
  - The cap and start mostly set the *opening burst*. Starting at 7 gives about 7 free skills in a fight of about 26 player turns. That shows up as Heavy 32% vs 26% of damage.
  - HSR uses 5 and 3 [S7] **verified**. Our 10 and 7 is generous, but the lab shows only a small effect on outcomes (299 vs 293 wins).
  - Leave it until the golden battle is judged by hand **guess**.
- **Ultimates are 37% to 43% of all damage**, at about one ultimate per 4 to 5 of a hero's own turns. That is high for something that also costs a 6-second cinematic (see section 4.5 and the note on report 12) **verified** (lab) / **guess** (the judgement).
- **Light is almost never the better move without layers.** Light and Heavy have equal totals, so the bot only takes Light against layers. This is the point report 15 makes about enemies. Section 6 makes it a hero-side choice too [S5] **verified**.

### 4.4 How to pick starting numbers: price everything in BAE

A simple cost curve. Ian Schreiber's *Game Balance Concepts* describes this method, but I used it only as a pointer and did not read it here, so it is **reported** at best.

1. **A turn plus a skill point.**
   - A basic gives 1.0 damage and +1 SP. A heavy gives 1.6 damage and −1 SP.
   - If both are equally good choices, 1.0 + v = 1.6 − v, so **one skill point is worth 0.3 BAE** today.
   - In HSR, with a 2.0 skill, a point is worth 0.5 BAE **verified** (arithmetic on section 4.2).
   - So our skill points are cheap, which fits the generous 10/7 economy. If Light/Heavy rise toward 2.0, cut the starting points.
2. **Energy.**
   - An ultimate of about 3.6 BAE for 120 energy, minus the +5 it refunds, makes **1 energy about 0.03 BAE**.
   - So `EnergyEffect` +20 on an ally is worth about 0.6 BAE **guess**.
3. **Turn order.**
   - Advancing an ally by 50% gives them about half a turn: about 0.5 × 1.3 BAE of *their* damage. A turn is worth 1.3 BAE: 1.0 from the basic plus 0.3 from its skill point.
   - Sella's light (advance 50% plus +25% attack) is worth roughly 1.0 to 1.3 BAE on a hero with the same attack, which is close to a heavy's 1.6 **guess**.
4. **Statuses.** A status is worth its effect × the number of turns it lasts × the turns its target takes in that time. Example: +20% attack for 2 turns on a hero who deals 1.6 a turn is about 0.6 BAE **guess**.
5. **Follow-ups.**
   - A trigger allowed once per round adds one extra action per round. At 0.6× it is about 0.6 BAE per round *on top of* the hero's turn.
   - The lab shows this is the easiest thing to make too strong: Pell's cover shot made Pell 42% to 58% of squad damage (section 6.3) [S5] **verified**.
   - Price a once-per-round trigger at most 0.3 to 0.5 BAE **guess**.

Write these as a table in `content/balance/` or a doc, not in code. The same numbers can then go to brief 20's balance tooling **guess**.

### 4.5 Ultimates: cost, power, feel (question 3)

- **Cost matches value.** HSR: most ultimates cost 100 to 160, and the ultimate refunds only +5 [S6][S7] **verified**. Our 100 to 140 is in range. Give utility ultimates (team shield, team advance) the same cost band as damage ones, and let the battery hero be the way to fire them more often **guess**.
- **Stop "dominant" ultimates in three places:**
  1. **AoE ultimates in wave fights.** Their total scales with enemy count (section 4.2).
  2. **Battery loops.**
     - In the lab, the team with Oda fired 10 ultimates a fight against 5.6 to 7.9 without a battery [S5] **verified**.
     - Rules: energy gifts only to *other* heroes, never to the caster. An ultimate refunds only +5. A battery's ultimate costs more (Oda 140).
     - StS: going infinite "is the number one thing we try to make really rare" [S16] **verified**.
  3. **Self-advance on an ultimate.**
     - An ultimate can be fired off-turn, so an ultimate that advances its own caster (Pell's Quick Reload, 100%) gives a free turn.
     - That is fine once, but it must not refund energy beyond the +5 **guess**.
     - My prototype makes self-advance on one's own turn do nothing, because `_end_turn` resets the wait [S1] **verified**.
- **Cinematic vs power.**
  - Riot's clarity rule: how much attention an effect takes should match how important it is [S19] **verified**.
  - I measured 5.6 to 10 ultimates per fight. At report 12's 6-second template that is **34 to 60 seconds of cut-ins per fight** **verified** (lab × report 12's length).
  - So I **disagree in part with report 12**. Keep its single seven-beat template, but play the full takeover only on a hero's *first* ultimate in a fight, or only on damage ultimates. Utility ultimates get a short variant of about 1.5 to 2 s, and every ultimate gets a skip **guess**.
  - HSR's own ultimates are unskippable (report 12, reported), but HSR fights fire far fewer of them per wave.

## 5. New effect types, ranked (question 5)

I built the first four in the scratch copy. They loaded in Godot 4.8 and passed `tools/validate_content.gd`. The only problems left were "has no run row" and "must own a signature weapon" for the six test heroes; adding a hero needs those anyway. They also ran in 300-fight batches with no loops or stalls [S5] **verified**.

Line counts are for the simulation only: data class plus `BattleSim` wiring. They do not include tests, validator lines or presentation.

| Rank | Effect type | What it unlocks | Code (measured) | Presentation cost | Risk |
|---|---|---|---|---|---|
| 1 | **`TurnShiftEffect`**: advance (+) or delay (−) a target's next turn by a share of its full wait | Speed manipulator, the advance buffer, enemy delay; turn preview already reads `action_value` | 21 lines, no sim change. Report 18 built a fuller one (about 50 lines, with a `TURN_SHIFTED` event and a deferred shift so self-advance on one's own turn works): **use 18's version** | Small: turn strip already redraws; one pop text | Low. In my version self-advance on one's own turn does nothing; 18's fixes that. Stacked delays can lock an enemy out, so cap them or let bosses resist (18 agrees) |
| 2 | **`TriggerData` passives** (`ALLY_ATTACKS`, `SELF_HIT`, `SELF_CRITS`, `ENEMY_DEFEATED`) queuing a follow-up move; `triggers` array on `CharacterData` | Follow-up attacker, counter, on-kill and on-crit heroes, the passive slot most HSR signatures live in | 17 lines data + ~60 lines sim (new `FOLLOW_UP` queue kind, one check after each top-level move, per-round counter) | Medium: a follow-up plays like an off-turn move (no cinematic); report 10 says multi-hit pace already costs time | Medium. Loops are guarded (a follow-up never sets off triggers; queue cap); balance risk is real (section 6.3) |
| 3 | **`ConditionalDamageEffect`**: damage + bonus per stack of a named status on the target, optional consume | Setup and payoff across heroes (marks, then cash in); makes many-hit moves the setup | 32 lines | None new (normal damage numbers) | Low. Needs a validator line so the guideline counts its base damage |
| 4 | `Target.ADJACENT` (picked + neighbours by slot) | Blast moves, HSR's common middle ground between single and AoE | Not built; guess ~15 lines in `targets_for` and `_affected` | Small | Low |
| 5 | More `StatChangeEffect.Stat` values: `CRIT_CHANCE`, `DAMAGE_TAKEN` | Crit buffer, vulnerability debuffer | Not built; guess ~15 lines in `deal_damage` and `_stat_with_statuses` | None | Low |
| 6 | **`DetonateEffect`**: a DoT deals a share of its next tick now | DoT payoff (Kafka style) | 39 lines | Reuses `DOT_TICK` | Low, but small payoff at current DoT numbers (DoT was 2.5% to 3.4% of damage in the lab) |
| — | Summons on the hero side | Summoner | Not built; large | Large (a new unit on screen) | High for now |

Why this order:
- **Turn shift is first on cost.** It is the cheapest change, and it completes a type the roster already half has.
- **Triggers are first on variety.** They opened the most kits, and removing them from the test squad dropped wins from 299 to 255 of 300 (section 6.3).
- **Conditional damage is the cheapest cross-synergy.**

The prototype code is in Appendix A.

A bigger effect architecture, like Unreal's Gameplay Effects, is a later option:
- what it has: duration policies, periodic effects, stacking rules, tag requirements, conditional components and custom calculations [S20] **verified**;
- why not now: it would take weeks and our `EffectData` subclass pattern (ADR 0002) already covers what we need. Revisit only if triggers multiply past a handful **guess**.

## 6. Six sample kits (question 6)

Each kit has one role, one signature and one loop. Names are original. Numbers follow section 4.2, so light and heavy total about 1.6 unless the guideline is broken on purpose. Every kit below was written as `.tres` in the scratch copy and run in the lab [S5] **verified**.

Field-list notation:
- `Kind`: B basic, L light, H heavy, U ultimate, A assist, S support.
- `pick`: OPP opponent, ALLY ally, NONE no pick.
- Effect `target`: PICKED, ALL_EN all enemies, ALL_AL all allies, CASTER.
- `*` marks a new effect type from section 5.

Shared new statuses:
- `lab_rot`: `DamageOverTimeEffect`; target PICKED, timing PER_HIT; multiplier 0.10, duration 3, max_stacks 6.
- `lab_mark`: `StatChangeEffect`; target PICKED, timing PER_HIT; stat DEFENSE, share −0.06, duration 3, max_stacks 4.
- `lab_ally_atk_up`: `StatChangeEffect`; target PICKED; stat ATTACK, share 0.25, duration 2.
- `lab_team_atk_up`: `StatChangeEffect`; target ALL_AL; stat ATTACK, share 0.15, duration 2.
- `lab_ally_shield`: `ShieldEffect`; target PICKED; scale_with TARGET_MAX_HP, multiplier 0.18, duration 2.
- `lab_team_shield`: `ShieldEffect`; target ALL_AL; scale_with TARGET_MAX_HP, multiplier 0.12, duration 2.
- `lab_team_hot`: `HealOverTimeEffect`; target ALL_AL; share 0.05, duration 3.

### 6.1 Sella, the Lamplighter: speed manipulator and buffer

"Pulls allies' turns forward, pushes enemies back."
- **Loop:** spends skill points on allies.
- **Limitation:** weak damage of her own.

```
lab_sella (CharacterData): max_hp 950, attack 110, defense 60, speed 112, max_energy 130
basic   lab_sella_basic   B  pick OPP  SP +1  energy +20  [DamageEffect 1.0 ×1]
light   lab_sella_light   L  pick ALLY SP −1  energy +30  [*TurnShiftEffect PICKED share 0.5, lab_ally_atk_up]
heavy   lab_sella_heavy   H  pick OPP  SP −1  energy +30  [DamageEffect 1.6 ×2, *TurnShiftEffect PICKED share −0.3]
ult     lab_sella_ult     U  pick NONE cost 130 energy +5  [*TurnShiftEffect ALL_AL share 0.35, lab_team_atk_up]
assist  lab_sella_assist  A  pick ALLY energy +15          [*TurnShiftEffect PICKED share 0.2]
support lab_sella_support S  charge BASIC_USED ×1, needs 4 [*TurnShiftEffect ALL_AL share 0.25]
```

### 6.2 Corvin, the Hexblade: damage over time

"Stacks rot with many hits, then makes it burst."
- **Loop:** Light is the setup (6 hits, so 6 stacks) and Heavy is the payoff.
- **Limitation:** no burst on a fresh target.

```
lab_corvin: max_hp 880, attack 140, defense 50, speed 104, max_energy 120
basic  lab_corvin_basic  B pick OPP SP +1 en +20 [DamageEffect 1.0 ×1, lab_rot]
light  lab_corvin_light  L pick OPP SP −1 en +30 [DamageEffect 1.6 ×6, lab_rot]          ← rot per hit
heavy  lab_corvin_heavy  H pick OPP SP −1 en +30 [DamageEffect 1.2 ×2, *DetonateEffect PICKED lab_rot share 1.0]
ult    lab_corvin_ult    U pick NONE cost 120     [DamageEffect ALL_EN 1.2 ×1, *DetonateEffect ALL_EN lab_rot share 2.0]
assist lab_corvin_assist A pick OPP en +15        [DamageEffect 0.6 ×2, lab_rot]
```

### 6.3 Pell, the Quickdraw: follow-up attacker

"Fires a cover shot after an ally attacks, once per round."
- **Loop:** ordinary. The identity is in the passive.
- **Limitation:** no area damage.

```
lab_pell: max_hp 820, attack 150, defense 50, speed 106, max_energy 120, crit_chance 0.2, crit_damage 1.8
basic  lab_pell_basic   B pick OPP SP +1 en +20 [DamageEffect 1.0 ×1]
light  lab_pell_light   L pick OPP SP −1 en +30 [DamageEffect 1.6 ×5]
heavy  lab_pell_heavy   H pick OPP SP −1 en +30 [DamageEffect 1.6 ×1]
ult    lab_pell_ult     U pick OPP cost 120     [DamageEffect 3.4 ×2, *TurnShiftEffect CASTER share 1.0]
assist lab_pell_assist  A pick OPP en +15       [DamageEffect 0.8 ×2]
triggers [*TriggerData on ALLY_ATTACKS, move lab_pell_cover (DamageEffect 0.6 ×1, en +10), max_per_round 1]
```

### 6.4 Brakka, the Bulwark: shielder and counter

"Draws hits with taunt and hits back each time."
- **Loop:** gains energy by being hit (+10 per hit, already in the rules).
- **Limitation:** his light deals no damage.

```
lab_brakka: max_hp 1500, attack 100, defense 120, speed 88, max_energy 120
basic  lab_brakka_basic  B pick OPP  SP +1 en +20 [DamageEffect 1.0 ×1]
light  lab_brakka_light  L pick ALLY SP −1 en +30 [lab_ally_shield]
heavy  lab_brakka_heavy  H pick OPP  SP −1 en +30 [DamageEffect 1.6 ×1, placeholder_taunt (on caster)]
ult    lab_brakka_ult    U pick NONE cost 120     [lab_team_shield, placeholder_taunt]
assist lab_brakka_assist A pick ALLY en +15       [lab_ally_shield]
triggers [*TriggerData on SELF_HIT, move lab_brakka_retort (DamageEffect 0.7 ×1), max_per_round 2]
```

### 6.5 Mirelle, the Marked Hunter: debuffer and exploiter

"Marks lower defense; her heavy and ultimate cash the marks in."
- **Loop:** Light sets up (4 hits, so up to 4 marks); Heavy and the ultimate consume the marks.
- **Cross-synergy:** any ally gains from the defense loss while the marks stand.

```
lab_mirelle: max_hp 900, attack 145, defense 55, speed 102, max_energy 110
basic  lab_mirelle_basic  B pick OPP SP +1 en +20 [DamageEffect 1.0 ×1, lab_mark]
light  lab_mirelle_light  L pick OPP SP −1 en +30 [DamageEffect 1.6 ×4, lab_mark]          ← mark per hit
heavy  lab_mirelle_heavy  H pick OPP SP −1 en +30 [*ConditionalDamageEffect 1.6 ×1, status lab_mark, bonus_per_stack 0.4, consume]
ult    lab_mirelle_ult    U pick OPP cost 110     [*ConditionalDamageEffect 3.2 ×2, status lab_mark, bonus_per_stack 0.6, consume]
assist lab_mirelle_assist A pick OPP en +15       [DamageEffect 0.5 ×2, lab_mark]
```

### 6.6 Oda, the Wellspring: healer and battery

"Heals, and gives allies energy and the squad skill points."
- **Limitation:** deals no damage at all. The basic heals, which `CONTEXT.md` allows: a basic "does not have to deal damage".

```
lab_oda: max_hp 1100, attack 90, defense 70, speed 100, max_energy 140
basic  lab_oda_basic_fix B pick ALLY SP +1 en +20 [HealEffect PICKED TARGET_MAX_HP 0.08]
light  lab_oda_light   L pick ALLY SP −1 en +30 [HealEffect PICKED 0.20, EnergyEffect PICKED +20]
heavy  lab_oda_heavy   H pick NONE SP −1 en +30 [lab_team_hot, CleanseEffect ALL_AL]
ult    lab_oda_ult     U pick NONE cost 140     [HealEffect ALL_AL 0.20, EnergyEffect ALL_AL +15, SkillPointsEffect +2]
assist lab_oda_assist  A pick ALLY en +15       [HealEffect PICKED 0.06]
support lab_oda_support S charge ENEMIES_DEFEATED ×1, needs 3 [SkillPointsEffect +1]
```

Oda needs no new code. A battery is possible today [S1] **verified**.

### 6.7 What the six kits did in the lab

300 fights each, same rules as section 4.3 [S5] **verified**:

| Squad | Wins | HP lost | Ultimates per fight | Follow-ups per fight | Damage share by hero |
|---|---|---|---|---|---|
| Sella, Pell, Mirelle, Brakka | 299 | 50% | 7.9 | 14.6 | Pell 42%, Mirelle 37%, Sella 13%, Brakka 8% |
| Same, **triggers removed** | 255 | 70% | 9.7 | 0 | Mirelle 46%, Pell 31%, Sella 16%, Brakka 6% |
| Same, Pell's cover shot halved (0.3) | 299 | 52% | 8.3 | 14.8 | Mirelle 40%, Pell 38%, Sella 14%, Brakka 9% |
| Corvin, Oda, Pell, Brakka | 300 | 9% | 10.0 | 16.0 | Pell 58%, Corvin 34%, Brakka 8% |
| Corvin, Mirelle, Pell, Oda | 297 | 34% | 10.0 | 6.5 | Pell 42%, Mirelle 32%, Corvin 26% |
| Sella in place of Archer (Sella, Mydei, Dax, Tamsin) | 142 | 88% | 7.1 | 0 | Mydei 44%, Dax 33%, Tamsin 12%, Sella 12% |

Findings:
- **Triggers carry the most identity and the most power.** Removing them cost 44 wins of 300 and made fights 23% longer (44.6 vs 36.3 player turns) [S5] **verified**.
- **A once-per-round follow-up at 0.6 is too strong.** Pell does 42% to 58% of the damage, and halving it only moved Pell to 38%. Start follow-ups around 0.3 and limit them per round **guess** from the measurement.
- **The battery works and needs a cap.** Oda's teams fired 10 ultimates a fight and lost the least HP (9%) [S5] **verified**.
- **The support kit failed with this bot, not necessarily in the game.**
  - Sella in place of Archer halved the wins: the squad lost Archer's damage.
  - Sella's advance did work: Mydei took 10.2 turns a fight against 8.1 without her.
  - A bot that plays a buffer badly undersells it. This is a warning for brief 20's bot, and it means a speed buffer must target a carry to pay off **verified** (lab) / **guess** (the reason).
- **DoT and detonate made only 2.5% to 3.4% of damage.** At 0.10 per stack the rot numbers are too low to carry Corvin's identity. Try 0.2 per stack with 4 stacks max **guess**.
- **Mark-consume worked as a pair.** Mirelle was the top or second damage dealer in every squad she joined [S5] **verified**.
- **Follow-ups count as "Basic used" for support charging.** The prototype runs them as kind BASIC. A real build needs its own move kind or a flag, so that follow-ups don't charge `BASIC_USED` supports **verified** (code read).

## 7. Recommendation

### 7.1 Options

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. **Kit sheet plus data only**: one line per hero (role, signature, loop, limitation), re-author template heroes with today's 15 effect types, fix Ashbrand's basic and Kiana's attack | Distinct kits for 7 of 10 power types, no code, fits the freeze | About 2 h for the sheet, then about 1 h per hero for data | Low. Counters, follow-ups and advance still missing |
| B. A + `TurnShiftEffect` + `ConditionalDamageEffect` | Speed manipulator and setup-payoff pairs | About half a day with tests and validator lines **guess** | Low |
| C. B + `TriggerData` passives (follow-up, counter) | The passive slot where most HSR signatures live; biggest measured effect | About 1.5 to 2 days including presentation of off-turn follow-ups and tests **guess** | Medium: pace (more actions per round) and balance (section 6.7) |
| D. A full effect system like Unreal's Gameplay Effects | Everything, generalised | Weeks | High: over-built for 14 heroes |

### 7.2 Recommendation

**Do A now, then C in phase E (built in the order B, then triggers).**
- **Why A now:** it is data and docs only, so it respects the golden-battle freeze in `docs/roadmap.md`. It also fixes two real bugs.
- **Why C later:** the lab shows passive triggers are where identity and power come from, and the action queue was built for them (ADR 0005).

**Kit sheet format (step A).** One row per hero:

| Hero | Role | Signature (one line) | Loop | Never does | Light / Heavy split |
|---|---|---|---|---|---|
| Welt (example) | Debuffer | Slows, and (with B) delays enemies | Normal | Heals | Light 2 hits / Heavy area |

Fill the rest from `CONTEXT.md`, the current `.tres` files and section 3.

**First step and time:** the kit sheet for all 14 heroes, plus the Ashbrand and Kiana fixes. About 2 hours, no code.

**Then, in phase E, after report 18's weakness and "one more on break" steps:**
1. `TurnShiftEffect`: take report 18's version from `18-lab.patch` (it already handles self-advance), with tests. About 2 h.
2. `ConditionalDamageEffect` with a validator line, about 2 h.
3. `TriggerData` with `FOLLOW_UP` queue kind and a short off-turn presentation, about 1 to 1.5 days. To keep the animation cost down, let a follow-up play the hero's existing basic or light animation at a shorter length instead of a new one **guess**.
4. Re-run the lab on all 14 heroes before tuning by hand.

### 7.3 Where I agree and disagree with reports 10, 12 and 15

- **Report 15 (enemies): agree.** Enemy defenses should make Light vs Heavy a real choice. I add the hero side: per-hit stacks (rot, marks) make the many-hit move the setup, even against an enemy with no defenses.
- **Report 12 (ultimate cinematics): agree on one shared template; disagree on playing it every time.** The lab fires 5.6 to 10 ultimates per fight, which at 6 s each is 34 to 60 s. Play the full template on a hero's first ultimate of the fight, or only on damage ultimates. Use a short variant and a skip otherwise (section 4.5) **guess**.
- **Report 18 (combat depth): agree on turn shift, disagree in part on follow-ups.**
  - We both found that speed statuses already shift turns, and we both built a `TurnShiftEffect`. 18's version is better (it handles self-advance), so use it.
  - 18 puts counters and follow-ups last because every hero would need a new attack animation. My lab shows they are where most kit identity and power come from (299 vs 255 wins with and without them). Reusing a hero's existing basic or light animation for a follow-up would cut most of that cost **guess**. So I keep them in phase E, but after 18's three steps.
  - 18's "one more on break" is a kind of follow-up turn. With trigger follow-ups as well, keep `follow_up_chain_limit` at 1 and make sure a follow-up never earns another turn **guess**.
- **Report 10 (game feel): agree, and follow-ups make its point stronger.** Report 10 notes that multi-hit moves add hit-stop time. Follow-ups add about 15 extra actions per fight in my lab. Each needs a short presentation (light hit tier on middle hits, as report 10 suggests). Budget it before adding triggers **guess**.

## 8. Self-review: what this report did not do

- **The bot is simple.** It spends skill points at once and buffs crudely. Win rates for support kits (Sella) are probably too low. Brief 20 owns a better bot.
- **The lab fights use base enemy numbers** (×1.0 HP and attack). An earlier run at the run's hard-fight scaling (×1.9 HP, ×1.5 attack) lost every fight with no back row, so I used base numbers. Shares and rates are more trustworthy than win counts.
- **Not measured:** presentation cost of follow-ups and turn shifts, the `ADJACENT` target, extra stat types, and summons.
- **Genshin numbers are reported, not verified** (a community library). The Arknights charge rules are wiki-reported; the counts from `skill_table.json` are verified.
- **HSR start energy for endgame modes:** I found no primary source for a general rule. The wiki lists only per-hero effects, such as one hero being raised to 50% at battle start [S11] **reported**. Ours starts every hero at 0 (`combatant.gd` line 89) [S1] **verified**. Starting at about 30% to 50% (Arknights' median skill starts half charged [S12]) would bring the first ultimate forward. That is a tuning option, not tested **guess**.
- **Ian Schreiber's cost-curve chapter:** found by search but not read; it is used only as a pointer.

## Appendix A. Prototype code (my own, scratch only)

```gdscript
class_name TurnShiftEffect
extends EffectData
## Advance (share > 0) or delay (share < 0) each target's next turn by a share of its full wait.
@export var share: float = 0.0
func _init() -> void:
	timing = Timing.ONCE
func apply(ctx: EffectContext, _hit_index: int) -> void:
	for t in ctx.targets_for(self):
		var full := ctx.balance.action_value_base / t.effective_speed()
		t.action_value = clampf(t.action_value - full * share, 0.0, full * 2.0)
```

```gdscript
class_name TriggerData
extends Resource
enum On { ALLY_ATTACKS, SELF_HIT, SELF_CRITS, ENEMY_DEFEATED }
@export var on: On = On.ALLY_ATTACKS
@export var move: MoveData
@export var max_per_round: int = 1
# BattleSim (sketch): after a top-level _execute_move (not itself a follow-up), scan the new events;
# for each front-row unit whose trigger matches and has uses left this round, enqueue
# QueuedAction(FOLLOW_UP, unit, trigger.move, target). FOLLOW_UP resolves like an ultimate
# (no turn used, auto target if the old one died). Uses reset when the holder's turn starts.
```

```gdscript
class_name ConditionalDamageEffect
extends DamageEffect
@export var status: StatusEffect
@export var bonus_per_stack: float = 0.0
@export var consume: bool = false
# apply(): multiplier + bonus_per_stack × stacks of `status` on the target; remove it after the last hit when consume.
```

`DetonateEffect` (39 lines) deals `share` × the DoT's current tick through `Combatant.soak`. It records a `DOT_TICK` event, plus `UNIT_DEFEATED` on a kill.

## Appendix B. Repeating the lab

On a scratch copy of the repo (never the real checkout):

```sh
patch -p1 < docs/research/results/17-lab.patch     # applies cleanly to main at c8937bf
python3 tools/_scratch/make_kits.py .              # writes the six lab_* kits and their statuses
GODOT_BIN=/path/to/Godot_v4.8-stable tools/godot.sh import
$GODOT_BIN --headless -s tools/_scratch/kit_lab.gd -- --runs=300 --hp=1 --atk=1 --squad=lab_sella,lab_pell,lab_mirelle,lab_brakka
#   add --notrig, --covermult=0.3, --sp=5,3, or --mode=crit --cut=25 for the other rows
```

The validator then reports 12 problems: run rows and signature weapons for the six lab heroes, which a real hero would need anyway.

## Sources

All read on 2026-12-14.
- [S1] This repo at `5069d6d`: `game/combat/battle_sim.gd` (`_execute_move` line 572, `_end_turn` 978, `_advance_time`), `game/combat/effect_context.gd` (`deal_damage` line 101), `game/combat/combatant.gd` (energy starts at 0, line 89; `rescale_wait`), `game/combat/queued_action.gd`, `game/content_types/` (`effect_data.gd`, `damage_effect.gd`, `status_effect.gd`, `effect_template.gd`, `character_data.gd`, `weapon_data.gd`), `game/content/content_validator.gd` (lines 558 to 563), `CONTEXT.md`, `docs/specs/01-demo.md`, `docs/adr/0002`, `0005`, `0006`. https://github.com/Mustafa-Abdelaal/gameboy **verified**
- [S2] This repo's content: `content/balance/balance.tres`, `content/characters/*.tres`, `content/moves/*.tres`, `content/statuses/*.tres`. https://github.com/Mustafa-Abdelaal/gameboy/tree/main/content **verified**
- [S3] Reports 10, 12 and 15 in `docs/research/results/`. **verified**
- [S5] My own runs, 2026-12-14, in a scratch copy of the repo with Godot 4.8-stable (`6b1d9928d`) headless on Linux:
  - `tools/godot.sh import`;
  - `tools/validate_content.gd` (325 files checked; the 12 problems were run rows and signature weapons for the six test heroes);
  - a lab script (`tools/_scratch/kit_lab.gd`, kept in `17-lab.patch`) driving `BattleSim`: a crit test with 4,000 casts per row, and fight tests with 300 seeds per squad;
  - a generator for the sample kits (`make_kits.py`, in the same patch). **verified**
- [S6] StarRailRes (Mar-7th), English index: `characters.json`, `character_skills.json`, `character_ranks.json`, `paths.json`. https://raw.githubusercontent.com/Mar-7th/StarRailRes/master/index_new/en/characters.json **verified** (community extraction of game data; my counts and medians)
- [S7] TurnBasedGameData (DimbreathBot), `ExcelOutput/AvatarSkillConfig.json`: skill-point change, energy gain and toughness per skill. https://raw.githubusercontent.com/DimbreathBot/TurnBasedGameData/main/ExcelOutput/AvatarSkillConfig.json **verified** (game data dump)
- [S8] Prydwen, "Damage formula" (Honkai: Star Rail). https://prydwen.gg/star-rail/guides/damage-formula **reported**
- [S9] KQM Star Rail library, "Damage formula". https://srl.keqingmains.com/combat-mechanics/damage/damage-formula **reported** (search pointer; formula matches S8 and S10)
- [S10] `starrail-damage-cal` 4.6.0 (PyPI), source read for the damage and break code. https://pypi.org/project/starrail-damage-cal/4.6.0/ **verified** (code), values **reported** (its element table looks off)
- [S11] Honkai: Star Rail Wiki (Fandom), "Energy". https://honkai-star-rail.fandom.com/wiki/Energy **reported**
- [S12] ArknightsGameData_YoStar, `en_US/gamedata/excel/skill_table.json`. https://raw.githubusercontent.com/Kengxxiao/ArknightsGameData_YoStar/main/en_US/gamedata/excel/skill_table.json **verified** (game data dump; my counts)
- [S13] Arknights Wiki (wiki.gg), "Skill Point". https://arknights.wiki.gg/wiki/Skill_Point **reported**
- [S14] Atlas Academy, fgo-docs, "NP gain" (per-hit NP and stars). https://apps.atlasacademy.io/fgo-docs/deeper/battle/np.html and https://github.com/atlasacademy/fgo-docs **verified** (docs written from game data by the Atlas Academy community)
- [S15] KQM Genshin library, "Energy". https://library.keqingmains.com/combat-mechanics/energy **reported**
- [S16] Game Developer, "How Slay the Spire's devs use data to balance their roguelike deck-builder" (2018-02-27, Mega Crit quotes). https://gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder **verified** (designer quotes)
- [S17] Game Developer, "How Supergiant added new goddess Demeter to Hades' pantheon" (2020-02-28, Kasavin and Lai quotes). https://gamedeveloper.com/design/how-supergiant-added-new-goddess-demeter-to-i-hades-i-pantheon **verified** (designer quotes)
- [S18] Mark Rosewater, "Mechanical Color Pie 2021", Making Magic (2021-10-18). https://magic.wizards.com/en/news/making-magic/mechanical-color-pie-2021 **verified**
- [S19] Riot Games, "Clarity in League" (dev blog, 2021). https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/ **verified**
- [S20] Epic Games, "Gameplay Effects for the Gameplay Ability System in Unreal Engine". https://dev.epicgames.com/documentation/en-us/unreal-engine/gameplay-effects-for-the-gameplay-ability-system-in-unreal-engine **verified**
