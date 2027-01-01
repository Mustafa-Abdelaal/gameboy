---
label: ready-for-agent
type: spec
phase: 1 Demo
status: open
---

# Spec: the demo (phase 1), a playable endless mode

> **Read this first.** This spec turns the closed wayfinder tickets for phase 1 into something that can be built. It covers the whole demo: menu, settings, team select, endless-mode fights with Basic, Light, Heavy and ultimate, hit counts, wave rewards, and real models.
> Where things stand: every decision it needs is made. Nothing has been built yet. The one open question is in "Further notes".
> Next step: the owner confirms the test seams (below), then the build runs in the order given in "Further notes". Phases 2 and 3 (back row, support zone) have their own specs later.

## Problem Statement

The game today is one fixed test fight: two heroes against two enemies, with a three-move kit (basic, skill, ultimate), no menu, no way to choose a squad, and no end. The owner has now decided what the real game is like: moves with hit counts, a Basic, Light and Heavy choice every turn, endless waves of enemies, a reward after each wave, and a squad picked from a small roster.

As the person playing, I can't yet pick who I fight with, I can't fight more than one fixed battle, nothing gets harder, I get no reward for winning, nothing records how far I got, and the characters are capsules. As the person building, the combat rules still assume the old single-skill kit, so every new feature would be built on rules that are about to change.

## Solution

A playable demo of **endless mode**. The player opens the game to a main menu, picks 4 of 6 characters, and fights waves of enemies that keep coming and keep getting stronger. Each turn they choose between **Basic** (earns skill points), **Light** (many small hits) and **Heavy** (few big hits), and can fire an **ultimate** from a character's icon once the energy ring is full. After each cleared wave they pick one of three reward cards: a squad heal, a revive, or a permanent squad upgrade. The fight ends when the whole squad is defeated, the end screen shows waves cleared and enemies defeated, and the best result is saved on the computer.

The six characters feel different from each other (a fast knife fighter, a slow hammer bruiser, a crit gambler, a healer, a self-healing fighter, a balanced fire striker), and the four enemy types make different moves worth choosing. The characters and enemies are free humanoid models with animations instead of capsules.

## User Stories

### Starting the game
1. As a player, I want a main menu with Start, Options and Exit, so that I can begin, change settings or leave without hunting for them.
2. As a player, I want Start to go straight to team select, so that I don't have to choose a mode when there is only one.
3. As a player, I want Exit to close the game, so that I can quit from the menu.

### Choosing a squad
4. As a player, I want to see six characters as cards with a picture, a name, a one-line flavor and a few key stats, so that I can tell them apart at a glance.
5. As a player, I want to click or hover a card and see that character's full move list (Basic, Light, Heavy, ultimate, with hit counts and skill point costs), so that I can judge Light against Heavy before picking.
6. As a player, I want to pick exactly 4 different characters, so that my squad is complete and I can't bring the same one twice.
7. As a player, I want the order I pick in to be the order my squad stands in, so that I control the line-up without a separate screen.
8. As a player, I want to click a picked slot to remove that character, so that I can change my mind.
9. As a player, I want the Start battle button to work only when I have picked 4, so that I can't begin with a half squad.
10. As a player, I want my last squad to be pre-selected next time, so that I can play again in two clicks, even after restarting the game.
11. As a player, I want a Back button to the main menu, so that team select is never a dead end.

### Fighting: turns and moves
12. As a player, I want turns decided by speed, so that fast characters act more often than slow ones and the choice of squad matters.
13. As a player, I want each character's turn to offer Basic, Light and Heavy as three round buttons in the bottom right, so that the main choice of the game is always in front of me.
14. As a player, I want each button to show its name, its skill point change and its hit count, so that I can compare moves without opening anything.
15. As a player, I want the squad to start each fight with 7 skill points (maximum 10), so that I can use a few Lights or Heavies early.
16. As a player, I want Basic to earn skill points and Light and Heavy to spend them, so that I have a reason to use all three.
17. As a player, I want buttons I can't afford to be visibly disabled, so that I know why I can't click them.
18. As a player, I want a move with several hits to play its hits one after another, each with its own number, so that a Light feels different from a Heavy.
19. As a player, I want each hit to roll its own critical hit, so that many small hits give a steady total and few big hits are swingy.
20. As a player, I want to pick a target for a move that needs one, with red rings on the enemies I can choose, so that I know where the move will land.
21. As a player, I want a move that heals or buffs allies to need at most one pick, so that I am never asked for two targets.
22. As a player, I want the remaining hits of a move to go to a random living enemy when my target dies halfway, so that Light is good against crowds and no hits are wasted.
23. As a player, I want a damage number to appear on the enemy each hit lands on, with crits larger and in a crit color, so that I can read what happened.
24. As a player, I want a hit that deals nothing to show a clear "0", so that I know the enemy's defense stopped it.
25. As a player, I want a move total in the top right, under the menu, that counts up as hits land, so that I can see how much the whole move did.
26. As a player, I want heals to show one green number per hit, so that a healing move reads like a damage move.
27. As a player, I want a hit against an enemy with a flat damage cut to lose that cut every hit, so that Heavy beats Light against such an enemy.

### Fighting: ultimates and energy
28. As a player, I want each character's energy shown as a ring that fills around their icon, so that I can see who is close to their ultimate.
29. As a player, I want a full ring to make the card glow and show "ULT", so that I can't miss it.
30. As a player, I want to click the card to fire the ultimate at any time, without it using up the character's turn, so that I choose the moment.
30a. As a player, I want an ultimate I click in the middle of an animation (an enemy acting, my own move playing out) to wait and fire the moment everything ahead of it is done, so that the click is never lost and nothing is cut off.
30b. As the owner, I want every action to go through one queue from the start, so that follow-up attacks and counters can be added later without reworking the fight.
31. As a player, I want every character to have their own energy bar size, so that a slow character's ultimate is slower to charge.
32. As a player, I want moves to give a set amount of energy and getting hit to give some too, so that tanking and acting both charge.

### The battle screen
33. As a player, I want the scene to show only the hero whose turn it is, large in the foreground, so that the moment of choosing feels personal.
34. As a player, I want the scene to show the whole squad lined up on an enemy's turn, so that I see who is being hit.
35. As a player, I want numbers for a hero who is not in the scene to appear over that hero's bottom card, so that no damage goes unseen.
36. As a player, I want a card per front-row hero at the bottom with their icon, name and HP bar, so that I can read my squad's health at any time.
37. As a player, I want the skill points shown between the cards and the move buttons as a big number and diamonds, so that I can see the shared pool.
38. As a player, I want the turn order as a vertical strip on the left with the current actor biggest, so that I can plan.
39. As a player, I want an HP bar over each enemy, so that I know who is nearly dead.
40. As a player, I want the wave number and how many enemies are still queued in the top right, so that I know how far I am.
41. As a player, I want to see up to 5 enemies at once, with the rest waiting off the field, so that the screen stays readable.

### Waves and difficulty
42. As a player, I want a wave to start small and grow by an enemy every few waves, so that the early fights are easy and the later ones crowded.
43. As a player, I want enemies to get stronger each wave through compounding growth in health and attack, so that the fight keeps getting harder with no end.
44. As a player, I want new enemy types to appear at set waves, so that I meet new problems as I go.
45. As a player, I want a queued enemy to step in when one on the field is defeated and wait its turn like a newcomer, so that it doesn't act the moment it arrives.
46. As a player, I want a short pause after a wave is cleared, so that I can see I did it.
47. As a player, I want the same seed to produce the same fight, so that a bug can be replayed.

### The four enemies
48. As a player, I want the Mire Gnawer, a weak and common swarm enemy, so that early waves have easy targets.
49. As a player, I want the Hollow Sentinel, a tough enemy with a flat damage cut, so that Heavy attacks have a clear use.
50. As a player, I want the Bog Spitter, a fast enemy that chips the whole squad, so that I have to kill something quickly.
51. As a player, I want the Marsh Brute, a slow enemy that goes for my weakest hero, so that I must protect low-health characters.
52. As a player, I want enemies to pick their moves by weighted chance with a named target rule, so that they are varied but still follow the seed.

### The six characters
53. As a player, I want Tamsin, a fast skirmisher with a seven-hit Light, so that I have a crowd-clearer.
54. As a player, I want Brann, a slow bruiser with a big Heavy and a weak Light, so that I have the answer to the Sentinel.
55. As a player, I want Dax, a crit gambler with his own crit chance and crit damage, so that I have a high-risk choice.
56. As a player, I want Liora, a healer whose Light also heals the squad and whose Heavy is a pure heal, so that I can keep a squad alive.
57. As a player, I want Mora, a fighter who heals herself from the damage she deals, so that I have a self-sustaining attacker.
58. As a player, I want Kael, a balanced fire striker, so that I have a simple default.
59. As a player, I want every character to have a Basic, a Light, a Heavy and an ultimate, so that every squad plays the same way at the buttons.

### Rewards between waves
60. As a player, I want three cards after each cleared wave and to pick exactly one, so that each wave ends with a choice.
61. As a player, I want one card to always heal the whole squad by a share of max health, so that I always have a way to recover.
62. As a player, I want the other cards to be random permanent squad upgrades, so that my squad grows through the run.
63. As a player, I want one card replaced by a revive for one defeated character when someone is down, so that a lost character isn't gone for good.
64. As a player, I want each card to say in one line what it does with the exact number, so that I can pick without guessing.
65. As a player, I want the cards to appear over the dimmed battle, so that I can still read my squad's health while choosing.
66. As a player, I want one click to pick a card with no confirm step, so that the reward doesn't slow the game down.
67. As a player, I want picking the same upgrade twice to stack it, so that I can build toward something.
68. As a player, I want skill points to reset to the starting value after a wave, energy to be kept, and health to come back only through the heal card, so that every wave starts with a clear rule.

### Pausing, ending, and results
69. As a player, I want Escape to pause with Resume, Options and Give up, so that I can stop for a moment or leave.
70. As a player, I want pausing to freeze animations and timers too, so that nothing happens while I'm away.
71. As a player, I want Escape to work on the reward screen too, so that no screen is a dead end.
72. As a player, I want Give up to end the run at once and count the result so far, so that leaving early can't dodge the best-result check.
73. As a player, I want the run to end only when the whole squad is defeated or I give up, so that endless mode really is endless.
74. As a player, I want an end screen with waves cleared and enemies defeated, so that I see how I did.
75. As a player, I want "new best" shown when I beat my record, so that I feel the improvement.
76. As a player, I want the best result to be the one with more waves cleared, and on a tie more enemies defeated, so that the rule is clear.
77. As a player, I want the end screen to offer Play again (same squad, new seed), Change squad and Main menu, so that I can go straight back in or change.
78. As a player, I want closing the window mid-run to lose the run and record nothing, so that the rule is simple.

### Settings and saving
79. As a player, I want Options in the main menu and in the pause menu to be the same screen, so that settings behave the same everywhere.
80. As a player, I want fullscreen on or off and a short list of window sizes, so that the game fits my screen.
81. As a player, I want a plain text list of controls (mouse-first, plus Escape and F9), so that I know what the keys do.
82. As a player, I want settings to apply the moment I change them and be saved when I close the screen, so that there is no Apply button.
83. As a player, I want a missing or damaged save file to fall back to defaults with no error, so that a bad file never stops the game.

### Looks
84. As a player, I want free humanoid models in place of capsules, with idle, attack, hit and defeat animations, so that the game looks like a game.
85. As the owner, I want each character's look to be separate from their rules, so that a skin can change without touching balance.

### For the owner as a designer and builder
86. As the owner, I want every gameplay number (stats, costs, hit counts, hit weights, wave sizes, growth, reward settings, slot counts) in `content/`, so that I can rebalance without touching code.
87. As the owner, I want each hero, enemy, move and squad upgrade to be its own data file, so that I can edit one in the Godot Inspector and see a clean diff in git.
88. As the owner, I want the content check to refuse data that can't run and only warn about balance guidelines, so that I can make deliberately odd characters.
89. As the owner, I want F9 in a battle to reload the data and restart, so that I can tune quickly.
90. As the owner, I want the whole demo to be playable by an automatic player in a test, so that I can prove a full endless run finishes.
91. As the owner, I want to do each first-time Godot task by hand with Claude explaining the steps, so that I learn the engine instead of watching it get built.

## Implementation Decisions

### Moves and the combat rules
- The old "skill" becomes a **move**. A move is a list of effects. Each effect names its own target (the one the player picked, all enemies, all allies, or the caster) and says whether it fires **per hit** or **once per move** (after the last hit). A move asks the player for at most one pick. This is recorded in the decision record on moves as lists of effects.
- Move kinds for the demo: Basic, Light, Heavy, Ultimate. A character carries one of each. Assist and support kinds arrive in phases 2 and 3.
- Every move has a **hit count**, Basic included. A damage effect may list **hit weights**; an empty list means equal hits, and the hit count is the length of the list. Total damage is split by the weights.
- The effects the demo needs are **damage, heal, heal from damage dealt, and energy**. Damage and damage-based heals fire per hit. Plain heals and energy fire once per move.
- One hit goes through these steps in order: its share of the move's multiplier, the crit roll, percentage defense, the enemy's **flat damage cut**, rounding. Each hit is rounded on its own and the result is the **damage dealt** shown on screen. The minimum per hit is **0**, so very high defense can stop small hits. A 0 hit gives 0 to anything that depends on damage dealt.
- Overkill is not reduced: damage dealt counts in full for heals that depend on it.
- When an enemy dies halfway through a move, the remaining hits go to a **random living enemy on the field**, chosen through the battle's seeded random generator. If none is left, the rest are lost. Queued enemies are never hit. The event list gets a "hit changed target" step so the screen can show the jump.
- A team heal gives each ally the full amount, not a share of it.
- Energy from attacking comes from the move, not from each hit. Getting hit gives energy for every hit taken, so a five-hit move gives its target five lots. Each character has their own energy bar size, which is what their ultimate costs.
- Skill points: the squad starts at 7, the cap is 10. Basic earns, Light and Heavy spend. Heavy may cost more for a given character. These are guidelines: the content check **warns** about breaks and **refuses** only data that cannot run.
- The **ultimate** is fired from the character's card when their energy is full, at any time. It does not use up their turn. Everything else about ultimates (cost, effects) is ordinary move data.
- **Every action goes through one action queue owned by the battle simulation** (decision record on the action queue). Moves on a turn, enemy moves and clicked ultimates are all queued and resolved one at a time, in order, each returning its events. The scene plays an action's events and only then asks for the next one, so a click during any animation just joins the queue and fires when it reaches the front. When it reaches the front it is checked again: if the character has been defeated or their energy is no longer full, it is dropped and costs nothing. The queue is built to take triggered actions (follow-up attacks, counters) later; their rules are not decided and are not in the demo. The queue needs a guard against endless loops.
- Characters get optional crit chance and crit damage fields. Empty means the global numbers apply. Only Dax sets them.
- Enemies get a **flat damage cut** field (0 or more) and moves with a **weight** (above 0) and a target rule (a random hero, or the hero with the lowest health). The enemy picks a move by weighted random through the seeded generator.
- Turn order stays speed-based (see the decision record on speed order). A queued enemy that steps in joins the order with a fresh start and does not act at once.

### The endless run
- A new plain class (no nodes) owns the run: building each wave, applying growth, offering rewards, applying the chosen reward, counting the result, and ending on defeat or give up. The battle simulation handles one wave's fight; the run wraps it. This keeps the rules testable without a scene.
- A **wave** is a fixed group of enemies. The first 5 stand on the field and the rest queue. A wave is cleared when all its enemies are defeated, then a short pause, then the next wave.
- Wave size starts at 3 and grows by one every few waves up to 8. Enemy health and attack grow by a compounding percentage per wave; defense and speed are not scaled. Each wave's enemies are drawn through the seeded generator from a pool table where a row says the enemy, the first wave it can appear in, and its weight.
- The **wave reward** appears after a cleared wave (a number in data sets how often, 1 for every wave). It offers 3 cards: always a squad heal (a share of max health), and otherwise random squad upgrades from a pool; when a character is defeated one upgrade card is replaced by a revive for one character (at a share of max health). A squad upgrade is a simple permanent stat boost for the rest of the run with no duration and no battle icon. Picking the same upgrade again stacks it. It is not part of the timed buff system, which is phase 2.
- Between waves: skill points go back to the starting value, energy is kept, health recovers only through the heal card.
- The run's **result** is waves cleared and enemies defeated. **Give up** ends the run at once with the result so far. The best result is one overall record: more waves cleared wins, and on a tie, more enemies defeated.

### Data in `content/`
- New data types and files: one endless-mode file (pool table, wave-size start, step and cap, the growth percentage, reward settings: cards offered, heal share, revive share, how often), one small file per squad upgrade in its own folder, the six character files, the four enemy files and all their move files (four per character, the enemy moves), plus any new enemy type rows.
- Balance changes: skill-point start 7 and cap 10, minimum damage 0, the demo's front row holds 4 slots (a number in data).
- Presentation data grows: the delay between hit numbers, the move total's spot and timing, the wave reward card look, and the pause overlay dim level, all in the existing battle presentation file.
- The content check gains rules for the new fields: crit range, flat damage cut at or above 0, enemy move weights above 0, every character has Basic, Light, Heavy and an ultimate, every endless pool row points at an existing enemy, every reward and upgrade file loads. Balance guidelines (Light and Heavy about equal, Basic earns) produce warnings.
- The first list of squad upgrades is not decided. The build proposes a short list from the examples already given (for example, more attack for every squad member, more speed) and the owner approves the values. These are balance numbers, so they live in data.

### Screens and flow
- Flow: main menu, team select, battle (with the wave reward over it between waves), end screen. The pause menu opens over the battle and the reward screen. Options is one screen opened from the main menu and from the pause menu.
- Team select shows the six characters, picks 4 with no duplicates, uses the order as the standing order, saves the last squad, and starts the battle only with 4 picked.
- The battle screen follows the chosen layout: the scene shows only the acting hero on the player's turn and the whole squad on an enemy's turn; front-row cards at the bottom-left with the energy ring; skill points between the cards and the buttons; three round move buttons in the bottom-right arc with Basic biggest; the turn strip on the left; the wave counter and move total top right under the menu button; HP bars over enemies; one number per hit on the enemy it hit. The right-edge support zone and the back-row cards are left out until phases 2 and 3.
- The end screen offers Play again (same squad, new seed), Change squad and Main menu.

### Saving
- One file in the per-user data folder, in Godot's text config format, with a settings part, the best result and the last squad. A missing or damaged file means defaults and no error. Nothing else is saved; there are no saved runs. Closing the window mid-run records nothing.
- A small module reads and writes it, so the rest of the game never touches the file directly.

### Models and animations
- Heroes use Quaternius character and outfit packs on one shared humanoid skeleton; enemies use the Bestiary pack; animations come from the shared animation libraries, with gaps filled from Mixamo. Each model is imported with a bone map on Godot's humanoid profile, shared animations are imported once into one animation library, and each character view plays them with an animation player. The battle scene still never works out gameplay: it plays back the events, now with animations as well as lunges and flashes.
- Capsules stay as the fallback until a model exists for a character, so the demo is playable before the models land.

### Existing code that changes
- The M1 battle simulation, its events, its effect context and its tests change to match the above. The sandbox battle and the two existing heroes get new Light and Heavy moves and then become the first of the six. The scene's code is reworked for the new layout. The no-numbers-in-code check keeps running and must still pass.

## Testing Decisions

- **A good test checks what the player or the content author can observe**: the events a move produces, the numbers on screen, the result of a run, the warnings a content check gives. It does not check how the code is arranged inside. Tests build their own small data (as the existing combat tests do) so that tuning shipped balance never breaks them.
- **Test seams, highest first:**
  1. **The battle simulation and the endless run, headless.** One seam: drive a run through its public calls with a fixed seed and read the events and results. Most tests live here: per-hit math and the minimum of 0, the flat damage cut, hit weights, redirected hits, effects per hit and once per move, heals from damage dealt, skill-point and energy rules, ultimates clicked at any moment joining the queue (including while an enemy acts, and dropped when no longer valid), queue order and loop guard, queued enemies stepping in, wave sizes and growth, the reward cards (always a heal, revive when someone is down, stacking), the reset between waves, results and best-result comparison, give up, and that the same seed replays the same run.
  2. **The whole game through the battle scene, headless, with the automatic player.** One test plays a full endless run to defeat and checks it finishes and the end screen has a result. This is the existing scene test, extended.
  3. **The save module on a temporary file**, including the missing file and damaged file cases.
- **Content check tests** for each new rule, in the style of the existing validator tests.
- **Visual checks are not unit tests.** Each visual slice is reviewed by the `visual-qa` agent with screenshots, because passing tests don't prove it looks right. The scene tests do not click buttons (headless Godot delivers no input events), so button behavior is checked through the simulation and by screenshots.
- **Prior art:** the combat tests and their fixture helper, the content validator tests, the registry test, and the existing battle-scene test that plays a whole battle with autoplay.
- `tools/verify.sh` must say `RESULT: PASSED` before any slice is called done.

## Out of Scope

- The back row, assists, swapping, buffs and debuffs, and the support zone (phases 2 and 3). The tickets for them are closed and each gets its own spec.
- The run mode (node map, shop, buying and upgrading characters), accounts and slot growth (phase 4).
- Stock moves and filler characters, the character pipeline and tuning tools (phase 5).
- The owner's original characters, art, sound and skins (phase 6). The demo has no sound, so there is no volume setting.
- Multiplayer and the friend trial (phase 7).
- Saved runs. A run is lost if the window closes.
- Enemy shields that lose a layer per hit, enemy rows, bosses, and any enemy design beyond the four.
- More statuses (stun, speed or crit changes, heal over time, cleanse) and a new unique turn mechanic.
- Balance beyond a first playable pass. All numbers in the tickets are first guesses.

## Further Notes

- **Where the decisions come from.** The closed wayfinder tickets: the rules for Basic, Light and Heavy; damage with many hits; how endless mode works; the battle screen layout (with its prototype); the demo screens and flow; the six characters and four enemies (with every first-guess number and move shape); and the two research notes on free models and on importing models into Godot. The glossary is `CONTEXT.md`.
- **The learning rule applies.** The owner has not yet done these by hand: importing a model, setting up an animation player, building a UI scene, saving and loading settings, and running the checks. For each one, Claude explains the steps and why, the owner does it, and only then does the owner unlock it for Claude. So the build splits in two kinds of slices:
  - **Agent slices** (ready now): the combat rule changes, the endless run class, the data types, the content files, the content check, and the tests for all of it.
  - **Guided slices** (owner does the first one by hand): the menus and team select screens, the options and save file, the reworked battle screen, and the model and animation import. These are not marked ready for an agent until the owner unlocks the matching row.
- **Suggested order.** (1) combat rules, the action queue and the data types, with tests; (2) the six characters, four enemies and the endless run, with tests; (3) save module and options; (4) menu, team select, end screen and pause; (5) the reworked battle screen with the wave reward overlay; (6) models and animations. After (2) the whole game can already be played by the automatic player.
- **Decided after the first draft (11 Dec 2026).** An ultimate can be clicked at any time. If something is mid-animation, it waits in the queue and fires when it is done. The queue exists from the start because follow-up attacks and counters are planned. Recorded in the decision record on the action queue.
- **One small assumption to confirm.** A queued ultimate that is no longer valid when it reaches the front (the character was defeated, or energy dropped) is dropped with no cost. Say so if you want something else.
- **Risks to watch.** The free Quaternius animation packs may lack a spell cast, a victory pose or a good hit reaction; check them first in Godot. Mora's ultimate heals everyone from the damage she deals per hit and may be too strong; the share is a number in data. Godot 4.8 is newer than GdUnit4 officially lists, but it ran fine when tried.
- **Lean mode (owner, 11 Dec 2026).** This is a hobby project the owner may drop. Build the quickest playable version first, with few new tests, no heavy review, and the cheapest agent that works. The testing section above describes the target if the owner later decides to keep and harden the game; until then, only `tools/verify.sh` passing and one autoplay smoke test are required. Two habits stay strict because they make hardening cheap: rules stay out of the scene code, and gameplay numbers stay in `content/`.
- **Triage label.** This repo has no issue tracker set up, so the label `ready-for-agent` sits in this file's front matter instead of on a ticket.
