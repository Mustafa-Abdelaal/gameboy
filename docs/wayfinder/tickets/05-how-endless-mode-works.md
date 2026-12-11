---
id: "05"
title: Decide how endless mode works
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11, endless mode)
blocked_by: []
---

## Question

Endless mode is the demo's only mode: five enemies on the field, more queued behind them, new ones step in when one is defeated. Decide:
- How do enemies get stronger as waves pass (stats scale by a curve, new enemy types appear at set waves, or both)?
- Is there any healing or skill point refill between waves?
- How does it end: when the whole squad is defeated? Is there a score or a "waves cleared" count?
- Do enemies come from a data table in `content/` (which enemy types in which wave range)?

Read `CONTEXT.md` and `docs/roadmap.md` first.

## Resolution

Decided with the owner on 2026-12-11. Terms are in `CONTEXT.md` (enemy wave, wave reward, endless mode).

### Waves

- A wave is a fixed group of enemies. The first 5 stand on the field, the rest queue behind them and step in as others are defeated. The wave is **cleared** when all its enemies are defeated. A short pause follows, then the next wave starts.
- A queued enemy that steps in joins the turn order with a fresh start, like everyone at the beginning of a battle. It does not act at once. The first 5 of a new wave follow the same rule.
- Wave size starts small (3) and grows by one enemy every few waves, up to a cap (8: 5 on the field and 3 queued). The start, the step and the cap are numbers in `content/`.

### Getting harder

- Both a curve and new enemy types. HP and attack grow by a **compounding** percentage per wave (each wave multiplies the last, for example x1.06). Defense and speed are not scaled.
- Each wave's enemies are picked at random, using the battle's seed (the same seed gives the same run), from a pool table in `content/`. A row says which enemy type, the first wave it can appear in, and its weight (how often it is picked).

### Ending and result

- The run ends only when the whole squad is defeated. There is no winning end.
- The result is **waves cleared** and **enemies defeated**. No points formula.
- The best result is saved on the computer, in the same place as the settings, so the end screen can say "new best".

### Between waves: the wave reward

- After every cleared wave (a number in `content/`, set to 1, lets the owner make it every N waves) the game shows 3 cards and the player must pick one.
- One card is always a heal for the whole squad (a percentage of max HP). The other two are random squad upgrades from a pool table. When a character is defeated, one upgrade card is replaced by a card that revives one character (at a percentage of max HP).
- A squad upgrade is a simple permanent boost for the rest of the run, such as "+10% attack for every squad member" or "+5 speed". It just adds to the stats, with no duration and no battle icon. Picking the same one again stacks it. The real timed buff system (phase 2) stays a separate decision.
- Nothing else recovers by itself: skill points go back to the starting value, energy is kept, HP only comes back through the heal card.

### What goes in `content/`

- One endless-mode file: the pool table, the wave-size numbers, the growth percentage, and the reward settings (cards offered, heal percentage, revive percentage, how often a reward appears).
- One small file per squad upgrade, in its own folder.
- Enemy types stay in `content/enemies/`; the endless file only points at them.

### Passed on to other tickets

- "Decide the demo's screens and flow" (07) must also cover the wave reward screen, the end screen showing both results, and the file where the best result is saved.
- "Prototype the battle screen layout" (06) needs a wave counter on the battle screen.
- The list of squad upgrades (which stats, how big) is left in the fog on the map. It is balance work for the build.
- No ADR: everything here is cheap to change because it is data.
