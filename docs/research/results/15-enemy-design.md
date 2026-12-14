# 15 · Enemy design: types, readability, telegraphs and weaknesses

> **Read this first**
> **Answer:** keep the weakness system we already have (shield layers punish few big hits, flat damage cut punishes many small hits) and give every enemy *one* side of it, one gimmick and one role. Seven of the eight proposed enemies are plain `.tres` data today (tested in Godot 4.8). The eighth, an elite with a telegraphed big hit, works in the sim but is invisible on screen until the boss telegraph is shown for any enemy. For the golden battle: two Gnawers and one one-sided Sentinel, and spend the effort on their looks.
> **Confidence:** high on what the code can and cannot do (read and run in 4.8); medium on the numbers (bot sims, not play); the design rules come from first-party talks plus fan wikis.
> **Next step (about 1 to 2 h):** in a scratch branch set the Hollow Sentinel to `shield_layers = 0`, `flat_damage_cut = 30`, put two Gnawers beside it, and play the sandbox battle to feel whether "this one wants Heavy" reads.

Research for brief [`15-enemy-design.md`](../15-enemy-design.md). Written 2026-12-14 against repo `main` at `b11a3e6`. Engine: Godot **4.8-stable** (`6b1d9928d`), Linux headless build, used only to run the battle sim and the content check.

Nothing in the game, its tools or its content was changed. All tests ran in a separate scratch copy of the repo outside this checkout (`/root/scratch-15/gameboy` on a cloud Linux machine). The test enemies and the lab script stayed there. Everything named here is free: no tool or service costs money.

Marks used on every claim, with a source number [S#] from the list at the end:

- **verified**: I read it in the primary source (our repo, a developer's own words in an interview, the paper itself) or ran it myself on 2026-12-14.
- **reported**: a secondary source says so (fan wiki, guide site), or a primary source says it but I could not check it in the game.
- **guess**: my own judgement, with the reason.

Briefs 16 (models) and 18 (combat depth, break and weakness) overlap with this one. This report stops at what enemies need; deeper break and weakness design is left to 18.

## Words used here

- **Archetype (role):** the job an enemy does in a fight: grunt, tank, glass cannon, healer, summoner, debuffer, assassin, elite, boss.
- **Gimmick:** the one rule that makes an enemy different from a plain hitter, such as "slows whoever it bites".
- **Telegraph:** showing the player what an enemy will do before it does it. In our game: the boss's charge, with an aura and a marker on the targeted hero.
- **Intent:** Slay the Spire's word for an icon over each enemy that shows its next action.
- **Shield layers:** a count on an enemy. Every hit removes one. When the last goes, the enemy is **broken**: it loses its next turn and takes ×1.4 damage, then the layers refill (`CONTEXT.md`).
- **Flat damage cut:** a number taken off every hit after defense. Many small hits lose more to it than a few big ones.
- **Stun-lock:** an enemy that never gets to act because it is stopped every round.
- **Elite:** a stronger single enemy that is not a boss, a mid-run test.
- **Silhouette:** the outline of a character filled in black. A good one tells you what it is with no colour or detail.
- **Chunk:** one thing a person holds in mind at once ("the Spitter will bleed us").

---

## 1. What the brief gets wrong or already has

1. **A weakness system already exists, and it is two-sided.** Shield layers (every hit takes one; damage ×0.7 while layers stand) reward *Light* (many hits), and the flat damage cut rewards *Heavy* (few big hits) [S1][S2] **verified**. The wayfinder map already lists "Enemy shields that lose one layer per hit (good against Light), and other enemy defenses that punish many hits" [S8] **verified**. Question 3 does not need a new system to start: it needs each enemy to show one side clearly (section 4).
2. **The Hollow Sentinel shows both sides at once, so it reads as neither.** It has 3 layers *and* a cut of 25 [S6] **verified**. In my counter test (section 4.3), Heavy beat Light on it for Tamsin, Zephyra and Brann, and Light beat Heavy for Dax, Ashbrand and Welt [S10] **verified**. A player cannot learn one rule from it.
3. **The telegraph aura, marker and break meter exist only for one enemy per battle: the boss.** `battle.gd` picks as "the boss" the first enemy that has phases (`_setup_boss`, lines 888 to 900) and `_present_telegraph` returns early when there is no boss HUD (line 1371) [S3] **verified**. The sim itself lets *any* enemy charge a telegraphed move: the content check allows it, and my test elite (no phases) charged, was broken and lost its turn exactly like the boss [S1][S5][S10] **verified**. So an elite with a telegraph is one presentation change away, not a sim change.
4. **Summons only come from boss phases.** `_summon` is called from phase changes only (battle_sim lines 874 to 885) [S1] **verified**. A summoner that is not a boss needs a new mechanic (a summon effect on a move).
5. **The brief lists Time Eater with the normal enemies; it is a second boss** (three phases at 66% and 33%, a telegraphed 3.5× move) [S6] **verified**.
6. **"No enemy that interacts with statuses" is not quite right.** The Gnawer's bite lowers speed, the Spitter's spray bleeds, the Sentinel's stomp taunts the heroes onto itself, the Brute's crush hunts the lowest-HP hero, the Sentinel's slam stuns [S6] **verified**. What is missing is a *role* for each, not mechanics.
7. **Normal fights are not a threat; the boss is the wall.** My 20-run check with the repo's bot gave: easy fights won 100% with 7% HP lost, hard fights won 100% with 12% lost, boss won 50% with 87% lost (`tools/balance_sim.sh --mode=run --runs=20 --seed=1`) [S9][S10] **verified**. The brief's 47% boss number is in the same range.
8. **The freeze matters.** `docs/STATE.md`: "No new waves, bosses, systems, run or shop work until phase E of the roadmap is proven" [S8] **verified**. So the run roster in section 6 is a plan for after the freeze; only the golden battle part is for now.

## 2. Archetypes: what other games use and what each teaches

Each row is one role. "Teaches" is the player habit the role trains. Marks per cell.

| Role | Examples | What it teaches the player | Our version |
|---|---|---|---|
| **Grunt** | HSR normal enemies, the lowest toughness tier **reported** [S19]; StS first fights of each act drawn from a separate group of weak encounters **reported** [S16] | The baseline: how much damage is normal, how turns flow | Mire Gnawer (exists) |
| **Tank / guard** | HSR Automaton Grizzly taunts all targets (50% base chance) **reported** [S20]; Into the Breach Psion "Hardened Carapace": other Vek take 1 less damage **reported** [S13] | Pick the right attack type; don't waste big hits | Hollow Sentinel, made one-sided (plated, Heavy-weak) |
| **Glass cannon / assassin** | Darkest Dungeon Bone Arbalist: back-rank sniper, extra damage to marked heroes, weak melee if pulled forward **reported** [S24] | Kill priority: the fragile dangerous one first; protect the weak hero | Reed Stalker (new) |
| **Healer** | Into the Breach Psion "Regeneration": other Vek heal 1 HP each turn **reported** [S13] | Kill priority; burst instead of chip damage | Bog Mender (new) |
| **Buffer** | Into the Breach Psion "Raging Hormones" (+1 attack to all Vek), "Invigorating Spores" (+1 HP while alive) **reported** [S13] | Remove the source, and the whole group gets weaker at once | Hollow Herald (new) |
| **Summoner** | HSR Automaton Grizzly summons 2 Automaton Spiders that act at the top of the queue **reported** [S20]; our Hollow Tyrant **verified** [S6] | Race the clock: kill the source or drown in adds | Boss only for now (needs a mechanic for others) |
| **Debuffer** | StS "Debuff" and "Strong Debuff" intents **reported** [S15]; our Bog Spitter (area bleed) **verified** [S6] | Cleanse, heal, or end the fight fast | Bog Spitter (exists) |
| **Elite** | StS elite nodes on the map **reported** [S18]; HSR elite toughness tier, much higher than normal **reported** [S19]; Into the Breach Alpha Vek (more HP, stronger attacks) **reported** [S13]; Arknights Normal / Elite / Boss enemy types **reported** [S26] | A mid-run exam of the build; a reward for risk | Mire Warden (new) |
| **Boss** | StS boss portrait shown at the top of the map so you plan for it **reported** [S17]; HSR boss with multiple toughness bars **reported** [S19] | The run's final test; plan ahead | Hollow Tyrant, Time Eater (exist) |

What the designers themselves say about why roles exist:

- Slay the Spire: "We wanted a wide gamut of enemies that would challenge different strategies in unique ways" and "there would not just be a single dominant strategy that the player could always do" (Anthony Giovannetti, Game Developer, 2020-01-22) [S14] **verified**. A role exists to break one specific easy plan.
- Into the Breach: "we would sacrifice cool ideas for the sake of clarity every time" (Justin Ma, Game Developer, 2018-03-05) [S11] **verified**.
- Into the Breach: flooding the board with enemies "becomes needlessly complex and hard to parse", and "The most frustrating thing that can happen is to have situation where you have no options whatsoever to resolve" (Ma); "You need to always be able to manipulate them" (Matthew Davis) (Game Developer, 2018-02-28) [S12] **verified**.
- Darkest Dungeon: Chris Bourassa lists "a stun-lock exploit that can ruin the tension of the game" among the things they watch for, and says enemy crit chance is designed to carry the game's message (Game Developer, 2015-02-24) [S25] **verified**. This matters to us: section 5.2 found a stun-lock in our own rules.

**Lesson for us (guess, from the above):** every role must (1) change what the player does this turn, (2) be visible on sight, and (3) have at least one answer. A role that only adds HP teaches nothing.

## 3. Telegraphs and readability

### 3.1 How the games show the next enemy action

| Game | What is shown | Mark |
|---|---|---|
| Slay the Spire | An intent icon over every enemy, every turn: attack in five sizes (Attack1 to Attack5), Buff, Debuff, Strong Debuff, Defend, Heal, Summon, Escape, Sleep, Stun, Unknown and more | **reported** [S15] (the wiki's icon list) |
| Into the Breach | Every enemy attack is aimed one turn ahead, with the target tile shown; it resolves unless cancelled or the enemy dies | **reported** [S13], designers confirm "players always know where the enemy are attacking next" **verified** [S12] |
| HSR | Big moves only: the Automaton Grizzly enters a "Charging" state (damage +50%, 1 turn) before its area attack; if broken while charging, it charges again after recovering | **reported** [S20] |
| Octopath Traveler | No intent; instead each enemy shows a shield number and its weaknesses as "?" until found | **reported** [S21] |
| Persona | No intent; the readable part is the weakness hit, which knocks the enemy down and gives "One More" turn | **reported** [S22] |
| **Our game** | Boss only: a charge with an aura, a marker on the hero and a break meter. Normal enemies show nothing beyond their place on the turn rail | **verified** [S3] |

### 3.2 How much a player can track

- Cowan's review of short-term memory finds "a central capacity limit averaging about four chunks", with most estimates in the range of three to five (Cowan 2001, *Behavioral and Brain Sciences*) [S27] **verified** (read in the author's PDF).
- Into the Breach's team found that more enemies made the game "hard to parse" rather than harder in a good way [S12] **verified**.
- **Guess:** with a 4-hero squad, a turn rail and skill points already in the player's head, an enemy wave should ask them to track at most **three** things at once: one telegraph, one priority target (healer, buffer or assassin) and one weakness tag. My test of a 5-enemy wave with five different roles (wave G in section 5.1) was the only one that killed the bot squad, and both bots lost most of their HP.

### 3.3 Rules I suggest (guess, from 3.1 and 3.2)

1. **At most one telegraph on screen at a time.** Telegraph only big hits (HSR and the boss do this), not every move (Slay the Spire does every move, but it has no 3D animation time to spend).
2. **Every telegraph has an answer**: enough damage to break it, a shield, a taunt, or a swap out of the mark. The sim already supports all four (taunt wins over the mark; a swapped-out marked hero makes the attack miss) [S1] **verified**.
3. **The role must be readable before the first turn**: by silhouette and colour (section 7), not by reading numbers.
4. **The weakness must be readable after one hit**: the layer pips and "BROKEN!" already show for every enemy [S3] **verified**; a plated enemy needs a matching cue (a "clang" and a small damage number), which is presentation work only.
5. **The art budget agrees**: `docs/art/target.md` wants 1.2 to 1.5 s per standard enemy turn with a "short telegraph flash", and the polish checklist wants a boss telegraph to read in under a second with colour, sound and a marker [S8] **verified**.

### 3.4 Options for showing intent

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. Keep today's turn rail only | Nothing new | Free | Normal enemies stay unreadable |
| B. Static role badge per enemy (icon or colour on the nameplate, from data) | Player knows "healer", "assassin" on sight | Half a day of UI work; one new field on `EnemyData` or the skin | Low; a badge can lie if an enemy has two jobs |
| C. Show the existing boss telegraph for any enemy with a telegraphed move | Elites become possible | About a day in `battle.gd` (aura, marker, small meter per charging enemy); against the boss-presentation freeze until phase D [S8] | Low to medium: `_boss` is assumed single in several places [S3] |
| D. Slay-the-Spire intent for every enemy | Full planning, every turn | Core sim change: the enemy's next move must be rolled one turn early and stored; the battle's seeded results change; several days | High: touches the deterministic sim and every enemy turn |

**Pick: B now (cheap, data-driven), C when phase D opens the boss presentation, D not at all for now.** Reason: our enemy turns are short and animated; one big readable telegraph plus a role badge gives most of the planning for a small part of the cost. **Guess**, based on 3.1 to 3.3.

## 4. Weakness and break systems compared

### 4.1 How the others work

| System | How it works | Mark |
|---|---|---|
| HSR toughness | Enemies have a toughness bar; only hits of a weakness type lower it. Emptying it is a Weakness Break: the enemy's action is delayed 25%, takes Break damage and gets an element debuff (bleed, burn, freeze…). It recovers on its next turn with full toughness. While not broken, all damage to it is ×0.9. Elites and bosses have much more toughness; some have several bars. | **reported** [S19] |
| Octopath shields | A shield number = hits of a weakness type needed to break. Weaknesses show as "?" until found. A broken enemy loses a full turn, acts first after, and takes double damage. From chapter 2, bosses add break-linked rules. | **reported** [S21] |
| Persona | Hitting a weakness or a critical knocks the enemy down and gives the attacker One More action; all enemies down allows an All-Out Attack (or a Hold Up in Persona 5). | **reported** [S22] |
| Pokemon types | 18 regular types; ×2, ×½ or ×0 per type; two types on one Pokemon multiply (up to ×4 or ×¼). | **reported** [S23] |
| Slay the Spire block | Enemies with a "Defend" intent gain block that absorbs damage this turn. | **reported** [S15] |
| **Ours** | Shield layers: every hit removes one, damage ×0.7 while layers stand, last layer → broken for 1 turn with ×1.4 damage, then refill. Flat damage cut: a fixed number off every hit. A hero with a big Light (many hits) and a Heavy (few hits) can pick the right side each turn. | **verified** [S1][S2][S7] |

Our layers are closest to Octopath's shields, without the "which type" part: any hit counts. That is the right size for a game whose damage types are "many small hits" or "a few big ones".

### 4.2 Options for growing it

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. **One side per enemy** (layers *or* cut, never both), plus a matching hit sound or number cue | A clear rule per enemy: "shell → Light", "plate → Heavy" | Data only (minutes per enemy); cue is presentation work | Low. Some heroes are nearly useless against plate (section 4.3), which is the point but needs tuning |
| B. Enemy self-shield as a "Defend" move (Slay the Spire block) using the existing `ShieldEffect` with target CASTER | A turn-to-turn change: "hit it now before it shields" | Data only **guess**: `ShieldEffect` exists and the content check accepts it, but I did not run an enemy using it on itself | Low |
| C. Elemental weaknesses like HSR or Pokemon | Deep team building | A damage type on every move, weakness data on every enemy, new UI, new balance; weeks | High, and it belongs to brief 18 |
| D. Hidden weaknesses revealed by hitting (Octopath "?") | Discovery | New UI and state per enemy; days | Medium; works against "readable on sight" |

**Pick: A now, B as the first extension.** Reason: both are content, no code; the game already has the two sides; Into the Breach's "clarity every time" rule [S11] fits. C and D go to brief 18.

### 4.3 Test: who should hit what (counter table)

Scratch lab, Godot 4.8, 300 seeds each. One hero uses the same move three times in a row on a fresh enemy with huge HP; the number is total damage. "L" is the Light total, "H" the Heavy total, and "×" is H divided by L (above 1 means Heavy wins). Hit counts per hero are (Light, Heavy). "Plated" is the Sentinel with `shield_layers 0, flat_damage_cut 40`; "Shelled" is the Sentinel with `shield_layers 4, flat_damage_cut 0`; "Warden" is the test elite (4 layers). [S10] **verified**.

| Hero (L, H hits) | Gnawer L / H | Sentinel today L / H | Brute L / H | Plated L / H | Shelled L / H |
|---|---|---|---|---|---|
| Tamsin (7, 2) | 420 / 239 | 0 / 22 | 479 / 200 | 0 / 2 | 393 / 80 |
| Zephyra (8, 2) | 630 / 630 | 17 / 165 | 713 / 520 | 0 / 138 | 604 / 209 |
| Dax (5, 1) | 902 / 1081 | 356 / 238 | 971 / 879 | 82 / 320 | 623 / 260 |
| Ashbrand (4, 2) | 654 / 659 | 215 / 148 | 680 / 544 | 27 / 132 | 378 / 188 |
| Welt (3, 1) | 645 / 822 | 285 / 182 | 618 / 510 | 83 / 239 | 229 / 204 |
| Brann (3, 2) | 292 / 792 | 16 / 197 | 243 / 489 | 0 / 178 | 93 / 226 |

What it shows:

- **Shelled** (layers only) favours Light for 5 of 6 heroes; **Plated** (cut only) favours Heavy for all 6. One-sided enemies give one rule.
- **The Sentinel today** splits the heroes 3 / 3, so it teaches nothing (section 1, point 2).
- **A cut of 40 is too harsh**: three heroes' Light did 0 to 27 damage. **Guess:** 25 to 30 keeps Light weak but not dead. Tune in play.
- Brann's Light is weak everywhere: a hero-tuning note for the owner, not an enemy one.

## 5. Waves and encounters for short runs

### 5.1 Test: encounters with the proposed roles

Scratch lab, 300 seeds each. Squad: Ashbrand, Tamsin, Brann, Dax. Enemies scaled like the run's hard fights (×1.9 HP, ×1.5 attack, from `run.tres`) [S7]. Two bots: "naive" plays like the repo's `balance_sim` bot (ultimate when ready; biggest total-multiplier move; target the strongest attacker) [S9]; "aware" goes after a charging enemy, then the healer or buffer, then the fastest, and values Light and Heavy with layers, cut and break counted. "Lost" is the share of the squad's total HP lost. [S10] **verified**.

| Wave | Enemies | Naive win / HP lost | Aware win / HP lost | Note |
|---|---|---|---|---|
| A | Gnawer ×3 | 100% / 14% | 100% / 14% | Baseline |
| B | Gnawer, Sentinel, Gnawer (close to today's `bog_ambush` plus one) | 100% / 17% | 100% / 16% | Sentinel lost 1.2 turns per fight to breaks |
| C | Brute, Mender, Gnawer | 100% / 9% | 100% / 15% | Mender healed 2.5 times per fight; killing it first was *worse* |
| D | Gnawer, Herald, Gnawer, Spitter | 100% / 30% | 100% / 33% | Area bleed plus war cry is the most dangerous normal wave |
| E | Stalker ×2, Gnawer | 100% / 22% | 100% / 22% | Fast, short fights (8.8 hero turns) |
| F | Warden (elite), Gnawer ×2 | 100% / 25% | 100% / 24% | The Warden never got to telegraph; see 5.2 |
| G | Plated, Shelled, Mender, Herald, Stalker | 74% / 68% | 20% / 94% | Five roles at once: the only wave that killed the squad |

Findings:

- **The healer as I built it is weak** (heals 15% of max HP to all allies, weight 2 of 3). The bot that killed the strongest attacker first did better than the one that killed the healer first. So "kill the healer" only becomes the right answer if the heal is big. **verified** for these numbers; how a person plays is a **guess**.
- **The healer AI heals even when nobody is hurt.** The enemy AI picks moves by weight only; it has no "only if an ally is hurt" rule [S1] **verified**. That is the one small new mechanic the healer needs.
- **Five roles in one wave is past what players (and my bot) can track.** Wave G fits the "about four chunks" limit [S27]: **guess** that the limit, not the stats, is the problem, since the aware bot did worse by chasing priorities.
- **The aware bot was not better.** My priority rules are a guess at a smart player and lost to "hit the strongest attacker" in C and G. Treat the aware column as a check of the roles, not of player skill.

### 5.2 Test: layers and telegraphs on an elite

The test elite, Mire Warden (2,200 HP, attack 130, a 1.0 bash at weight 2 and a telegraphed 3.0 cleave at weight 1), with two Gnawers, naive bot, 300 seeds [S10] **verified**:

| Warden layers | Break line (share of max HP) | Telegraphs started | Broken | Fired | Warden turns lost to breaks |
|---|---|---|---|---|---|
| 4 | 0.15 | 0 | 0 | 0 | 2.7 per fight (never acted) |
| 8 | 0.15 | 9 | 7 | 0 | 2.8 |
| 10 | 0.15 | 115 | 106 | 0 | 1.7 |
| 0 | 0.15 | 231 | 191 | 7 | 0.5 |
| 0 | 0.25 | 255 | 120 | 73 | |
| 0 | 0.35 | 260 | 14 | 171 | |
| 0 | 0.50 | 262 | 1 | 180 | |
| 10 | 0.50 | 116 | 95 | 7 | |

What it shows:

- **Stun-lock.** With 4 to 8 layers, a lone tough enemy facing four heroes is broken every round and never acts. Every hit takes a layer, so one many-hit Light empties it. This is the Darkest Dungeon "stun-lock exploit" [S25] in our rules. The Brute (2 layers) and Sentinel (3) lose turns the same way in waves B and C.
- **Layers break telegraphs too.** While broken, the charging enemy skips turns and keeps taking ×1.4 damage, which fills its break line; with layers on, the cleave almost never fired, whatever the break line.
- **The break line sets the choice.** At 0.15 the squad breaks the telegraph 83% of the time without trying; at 0.25 it is close to half and half; at 0.35 and above it almost always lands. The bosses use 0.12 and 0.10 [S6], but on far more HP (×5.2 in the run) [S7].
- **Rules (guess, from the numbers):** an enemy with a telegraph gets **no layers**, and a break line of **0.25 to 0.30**. An enemy with layers should have **at least about as many layers as the squad lands in one round of Light** (around 12 to 20 for four heroes) if it should act at all, or be a support enemy whose lost turns are the reward.

### 5.3 What the run games do

- Slay the Spire: Act 1 lists its first 3 fights apart from the rest, and Acts 2 and 3 their first 2, so each act opens with easier fights [S16] **reported**. Elites start from about floor 6, a treasure room is fixed at floor 9 and a rest site at floor 15 [S18] **reported**, before the boss at floor 16 [S17] **reported**. The boss is shown on the map from the start, so you build toward it [S17] **reported**.
- Into the Breach: more enemies is not the same as harder; the designers moved difficulty into choices [S12] **verified**.
- Ours: a short run has 2 easy and 3 hard fights before the boss, with hard fights ×1.9 HP and ×1.5 attack and the boss ×5.2 HP and ×2.6 attack [S7] **verified**. Endless mode grows waves from 3 to 8 enemies at ×1.06 per wave [S7] **verified**.

### 5.4 Encounter rules I suggest (guess, from 5.1 to 5.3)

1. **Easy fights:** grunts plus at most one role, one model type plus at most one more. Teach one rule per fight.
2. **Hard fights:** at most two roles plus grunts; at most three distinct enemy types.
3. **Elite node:** one elite plus two grunts, with one telegraph. Give it a reward the run can see (gold or a squad upgrade).
4. **Boss:** shown on the map from the start, as Slay the Spire does, so the hard fights become practice for it.
5. **No repeat of an encounter in the next two fights**, so each fight feels new in a run of six.
6. **Fix the difficulty curve before adding roles.** Today, normal fights barely hurt and the boss decides the run (section 1, point 7). Roles that force choices (D, E, F in the table) are the cheap way to give the middle of the run some danger.

## 6. Roster proposal: eight enemies

Four exist and four are new. All eight use only today's mechanics, except where flagged. The four new ones were written as `.tres` in the scratch copy and passed `tools/validate_content.gd` ("290 files checked, 0 problems") in Godot 4.8 [S5][S10] **verified**. Numbers are starting points, not tuned.

| # | Enemy | Role | One gimmick | Weak to | Status | Needs code? |
|---|---|---|---|---|---|---|
| 1 | **Mire Gnawer** | Grunt | Bite lowers the target's speed | Neutral | Exists | No |
| 2 | **Hollow Sentinel** | Guard (tank) | Plated: flat cut, and Stomp taunts the squad onto itself | Heavy | Exists, change to one side | No |
| 3 | **Marsh Brute** | Bruiser | Shelled: layers; Crush hunts the lowest-HP hero | Light | Exists, raise layers | No |
| 4 | **Bog Spitter** | Debuffer | Area spray that bleeds everyone; fragile | Anything, fast | Exists | No |
| 5 | **Reed Stalker** | Assassin (glass cannon) | Very fast (135); big single hit on the lowest-HP hero | Anything, it has 300 HP | New | No |
| 6 | **Bog Mender** | Healer | Heals all its allies 15% (tune up to about 25%) of their max HP | Burst | New | **Yes, small:** "use only if an ally is hurt" |
| 7 | **Hollow Herald** | Buffer | War cry: +30% attack to all its allies for 2 turns | Burst | New | No (one new status file) |
| 8 | **Mire Warden** | Elite | Telegraphed Grave Cleave (3.0×) on a marked hero; break line 0.25 to 0.30; no layers | Damage on the charge; taunt; swap | New | **Yes, presentation:** show the telegraph for non-boss enemies (section 3.4 C) |

Not in the eight, and why:

- **Summoner:** only bosses can summon today (section 1, point 4). A "summon" effect on a move is a new mechanic. Keep it for the Hollow Tyrant.
- **Back-row sniper** (Darkest Dungeon style): enemy back rows are "not planned now" in the wayfinder map [S8] **verified**.
- **Enemies that cannot be stunned, skill-point or energy drain, on-death effects:** none exist. `SkillPointsEffect` and `EnergyEffect` must give a positive amount [S4] **verified**; stun immunity is listed as future work [S8] **verified**.

### 6.1 The data, as written in the scratch test

Sketches of the parts that matter. Full files follow the format of `content/enemies/marsh_brute.tres`. Moves use `MoveData` with `DamageEffect`, `HealEffect` or a status; the target codes are from `EffectData.Target` (0 picked, 1 all enemies, 2 all allies, 3 caster) [S4] **verified**.

```
# 2. Hollow Sentinel (change only these two lines; tested values 0 and 40, suggested 30)
shield_layers = 0
flat_damage_cut = 30

# 3. Marsh Brute (suggested; not tested at this value)
shield_layers = 6

# 5. lab_reed_stalker.tres
max_hp = 300, attack = 120, defense = 10, speed = 135
moves: [ rend (DamageEffect multiplier 1.6), weight 1, target_rule = 1 (LOWEST_HP_HERO) ]

# 6. lab_bog_mender.tres
max_hp = 450, attack = 60, defense = 30, speed = 100
moves: [ mend (pick NONE; HealEffect target 2 ALL_ALLIES, scale_with 1 TARGET_MAX_HP, amount 0.15), weight 2,
         jab (DamageEffect 0.6), weight 1 ]

# 7. lab_hollow_herald.tres  + content/statuses/lab_warcry.tres
lab_warcry: StatChangeEffect target 2 (ALL_ALLIES), stat ATTACK, share 0.3, duration 2, max_stacks 1, good = true
max_hp = 400, attack = 60, defense = 30, speed = 90
moves: [ warcry (pick NONE; applies lab_warcry), weight 2, peck (DamageEffect 0.7), weight 1 ]

# 8. lab_mire_warden.tres
max_hp = 2200, attack = 130, defense = 60, speed = 85, shield_layers = 0 (tested 0 to 16; 0 is the pick)
moves: [ bash (DamageEffect 1.0), weight 2,
         cleave (DamageEffect 3.0, kind HEAVY), weight 1, telegraphed = true, break_threshold = 0.25, delay_turns = 1 ]
skin = marsh_brute_default (placeholder until it has its own model)
```

## 7. Enemy looks

### 7.1 What the sources say

- Valve's Team Fortress 2 paper: the classes were designed to be "readable in silhouette only", with distinct shapes and rim highlights that separate characters from the background (Mitchell, Francke, Eng, NPAR 2007) [S28] **verified**.
- Valve's GDC 2008 talk sets a reading order: team (colour) first, then class (silhouette), then weapon (the highest-contrast detail, at chest height); and a value gradient from dark feet to a light chest [S29] **verified** (slides).
- Our own art target: effects must "never" hide "character poses or telegraphs", enemy turns 1.2 to 1.5 s with a "short telegraph flash", and a light hit is a quick snap back with a white flash for 1 to 2 frames [S8] **verified**.

### 7.2 Where our enemies stand

- All seven enemies are shape-built placeholders with procedural motion [S6] **verified**.
- The Gnawer and the Brute use nearly the same brown placeholder colour (0.45, 0.35, 0.2 and 0.3, 0.25, 0.2) [S6] **verified**. Two roles, one colour.
- Animation slots exist for idle, basic, light, heavy, ultimate, signature, support, assist, hit, death, victory and block; "victory" and "block" have nothing that plays them yet [S4] **verified**.

### 7.3 Rules I suggest (guess, from 7.1 and 7.2)

1. **One silhouette per role**: grunt low and wide; guard tall with a big front plate; bruiser huge and round; assassin thin, leaning forward, with a long blade; healer upright with a staff or lantern; buffer with a raised drum, horn or banner; elite a grunt's shape scaled up with one unique part.
2. **Colour by role on a shared dark base** (the obsidian look): one accent per role, used on the weapon and chest, where Valve puts the brightest value. For example: grunt dull bronze, guard steel blue, debuffer sickly green, healer pale teal, buffer amber, assassin crimson. Keep gold and white for the heroes and the boss so they stay on top.
3. **Minimum animation set per enemy: four clips.** Idle, attack, hit, death. Add **charge** (a loop) for an enemy with a telegraph and **broken** (a stagger loop) for an enemy with layers. Light, heavy and ultimate slots fall back to "attack" for enemies.
4. **One model can serve two enemies** with a different accent and scale: the Warden can be a scaled-up Brute, as in the test. That halves the model work for the elite.

## 8. Recommendation

**Keep our two-sided weakness system and make every enemy one-sided; build the eight-enemy roster as data when the freeze lifts; for the golden battle now, use two Mire Gnawers and a plated Hollow Sentinel, and put the work into their silhouettes, accent colours and the four-clip animation set.**

Reason: the code already has the system (section 4), the tests show one-sided enemies give a clear rule and mixed ones do not (4.3), seven of eight roles are data only (6), and the golden battle needs looks, not systems (the freeze, section 1). Two enemy types and three bodies keep the model work small and the screen readable (sections 3.2 and 7).

What not to do now: elemental weaknesses (brief 18), full Slay-the-Spire intents (a core sim change), summoners outside bosses, back rows.

**Try first (about 1 to 2 h):** in a scratch branch, set the Sentinel to `shield_layers = 0`, `flat_damage_cut = 30`, change `bog_ambush` to Gnawer, Sentinel, Gnawer, and play the sandbox battle a few times. Check: does "use Heavy on the Sentinel" become obvious within two turns? If 30 feels harsh, try 25.

**Then, in this order:**

| Step | What | Time | When |
|---|---|---|---|
| 1 | The Sentinel test above | 1 to 2 h | Now |
| 2 | Silhouette and accent colour for Gnawer and Sentinel; four clips each | Part of the golden battle art work (brief 16) | Now |
| 3 | Role badge on enemy nameplates (section 3.4 B) | Half a day | Golden battle UI polish |
| 4 | Show the telegraph for any charging enemy (section 3.4 C) | About a day | Phase D, when the boss presentation opens |
| 5 | Add Stalker, Herald, Mender and Warden as `.tres`; easy and hard pools by section 5.4 | About a day | After the freeze |
| 6 | "Only if an ally is hurt" condition on enemy moves (for the Mender) | Half a day plus tests | After the freeze |
| 7 | Re-run `tools/balance_sim.sh` and tune hard fights so they cost real HP | Half a day | With step 5 |

## 9. What I could not check

- **How people play.** All numbers come from bots; the owner judges feel by playing (`docs/research/15-enemy-design.md`). My "aware" bot did worse than the simple one, so I do not trust it as a model of a skilled player.
- **Enemy self-shield ("Defend" move)** with `ShieldEffect` on the caster: not run.
- **Marsh Brute with 6 layers, Sentinel with cut 30, Mender with a 25% heal:** suggested, not run.
- **The visual rules** in section 7.3 were not tried on screen; no models were made.
- **Fan wiki facts** (HSR, Octopath, Persona, Pokemon, Darkest Dungeon, Arknights, Into the Breach unit lists) are **reported**: they were not checked in the games.
- The Slay the Spire wiki's intent page did not load on 2026-12-14; the intent list comes from the wiki's icon module instead [S15], and I could not confirm the damage amount behind each of the five attack icon sizes.
- I could not confirm the claim that Slay the Spire never repeats an encounter within two fights; rule 5 in section 5.4 is my own.

## Sources

All read 2026-12-13 or 2026-12-14. Repo paths are at `main` `b11a3e6`.

- [S1] `game/combat/battle_sim.gd`: enemy AI `_resolve_enemy_turn` (lines 708 to 748), `_start_charge` (754), `_resolve_charge_turn` (779 to 803), summons from phases (874 to 885). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/game/combat/battle_sim.gd
- [S2] `game/combat/effect_context.gd`: `deal_damage` with flat cut, layer and break multipliers (lines 101 to 114), layer loss and break (154 to 168). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/game/combat/effect_context.gd
- [S3] `game/battle/battle.gd`: `_setup_boss` (888 to 900), `_is_boss` (902), `_present_telegraph` early return without a boss HUD (1368 to 1371), layer events (1215 to 1218). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/game/battle/battle.gd
- [S4] `game/content_types/`: `enemy_data.gd`, `enemy_move_entry.gd`, `boss_phase.gd`, `effect_data.gd`, `skill_points_effect.gd` and `energy_effect.gd` (amount must be above 0), `animation_rule.gd` (slot list). https://github.com/Mustafa-Abdelaal/gameboy/tree/main/game/content_types
- [S5] `game/content/content_validator.gd` (`_check_telegraph`, lines 656 to 669) and `tools/validate_content.gd`. https://github.com/Mustafa-Abdelaal/gameboy/blob/main/game/content/content_validator.gd
- [S6] `content/enemies/*.tres`, `content/moves/`, `content/skins/*_default.tres`, `content/encounters/bog_ambush.tres`, `content/sandbox.tres`. https://github.com/Mustafa-Abdelaal/gameboy/tree/main/content
- [S7] `content/balance/`, `content/run/run.tres`, `content/endless/`. https://github.com/Mustafa-Abdelaal/gameboy/tree/main/content
- [S8] `CONTEXT.md`, `docs/STATE.md`, `docs/wayfinder/map.md` (lines 75, 81, 85), `docs/specs/07-golden-stage.md` (line 91), `docs/art/target.md` (lines 48, 55, 71), `docs/polish-checklist.md` (line 34). https://github.com/Mustafa-Abdelaal/gameboy/tree/main/docs
- [S9] `tools/balance_sim.gd` and `tools/balance_sim.sh`. https://github.com/Mustafa-Abdelaal/gameboy/tree/main/tools
- [S10] My own runs on 2026-12-14 in a scratch copy of the repo: Godot 4.8-stable (`6b1d9928d`) headless on Linux; `tools/balance_sim.sh --mode=run --runs=20 --seed=1 --difficulty=short`; `tools/validate_content.gd`; a lab script (`tools/_scratch/enemy_lab.gd`, scratch only, not committed) driving `BattleSim` for the counter table (300 seeds), the encounter table (300 seeds) and the elite tables (300 seeds).
- [S11] Alex Wawro, "Into the Breach dev on UI design: Sacrifice cool ideas for the sake of clarity every time", Game Developer, 2018-03-05. https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-
- [S12] Alex Wiltshire, "Reimagining failure in strategy game design in Into the Breach", Game Developer, 2018-02-28. https://www.gamedeveloper.com/design/reimagining-failure-in-strategy-game-design-in-i-into-the-breach-i-
- [S13] Into the Breach Wiki (fan), "Vek": Psions, Alpha Vek, telegraphed attacks. https://intothebreach.fandom.com/wiki/Vek
- [S14] Joel Couture, "Road to the IGF: Mega Crit Games' Slay the Spire", Game Developer, 2020-01-22. https://www.gamedeveloper.com/disciplines/road-to-the-igf-mega-crit-games-i-slay-the-spire-i-
- [S15] Slay the Spire Wiki (fan), intent icon module. https://slaythespire.wiki.gg/wiki/Module:Enemies/intent_tooltip
- [S16] Slay the Spire Wiki (fan), "Monsters": first encounters per act. https://slay-the-spire.fandom.com/wiki/Monsters
- [S17] Slay the Spire Wiki (fan), "Bosses": boss portrait on the map, boss floors. https://slay-the-spire.fandom.com/wiki/Bosses
- [S18] "Slay the Spire: Map Generation Guide", KosGames (fan guide, worked out from the game). https://kosgames.com/slay-the-spire-map-generation-guide-26769/
- [S19] Honkai: Star Rail Wiki (fan), "Toughness". https://honkai-star-rail.fandom.com/wiki/Toughness
- [S20] Honkai: Star Rail Wiki (fan), "Automaton Grizzly". https://honkai-star-rail.fandom.com/wiki/Automaton_Grizzly
- [S21] GamerGuides, "Octopath Traveler: Battle System". https://www.gamerguides.com/octopath-traveler/guide/the-basics/game-mechanics/battle-system
- [S22] Megami Tensei Wiki (fan), "All-Out Attack". https://megatenwiki.com/wiki/All-Out_Attack
- [S23] Bulbapedia (fan), "Type". https://bulbapedia.bulbagarden.net/wiki/Type
- [S24] Darkest Dungeon Wiki (fan), "Bone Arbalist". https://darkestdungeon.wiki.gg/wiki/Bone_Arbalist
- [S25] Phill Cameron, "Darkest Dungeon: Designing for despair and kicking you when you're down", Game Developer, 2015-02-24. https://gamedeveloper.com/business/-i-darkest-dungeon-i-designing-for-despair-and-kicking-you-when-you-re-down
- [S26] Arknights Wiki (fan), "Enemy": Normal, Elite, Boss and special properties. https://arknights.wiki.gg/wiki/Enemy
- [S27] Nelson Cowan, "The magical number 4 in short-term memory: A reconsideration of mental storage capacity", *Behavioral and Brain Sciences* 24 (2001). Author's PDF: https://memory.psych.missouri.edu/assets/doc/articles/2001/cowan-bbs-2001.pdf
- [S28] Jason Mitchell, Moby Francke, Dhabih Eng, "Illustrative Rendering in Team Fortress 2", NPAR 2007. https://www.cs.princeton.edu/courses/archive/fall07/cos597B/papers/mitchell-team-fortress.pdf
- [S29] Valve, "Stylization with a Purpose: The Illustrative World of Team Fortress 2", GDC 2008 slides. https://cdn.fastly.steamstatic.com/apps/valve/2008/GDC2008_StylizationWithAPurpose_TF2.pdf
