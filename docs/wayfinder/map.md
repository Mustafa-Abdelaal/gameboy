---
label: wayfinder:map
---

# Map: the plan for the whole game, phase by phase

> **Read this first.** This is the index of the planning effort. Each decision is a ticket file in `docs/archive/wayfinder/tickets/` (archived, frozen).
> Where we are: all 12 charted tickets are closed. The last one, the support zone rules, was decided on 2026-12-11.
> Next step: the frontier is empty. The demo spec is written (`docs/specs/01-demo.md`). Specs for phase 2 (back row) and phase 3 (support zone) come next with `to-spec`, or chart new tickets for the fog below when a later phase comes close.

## Destination

A **phase plan**: an ordered list of phases, each one a playable game that adds something substantial to the last, each split into features. The big rules (combat, the three roles, the two modes) are decided at sketch level. The first phase, the demo, is decided in enough detail to write a spec and build it. Later phases stay low-detail and sharpen as the frontier reaches them.

## Notes

- Domain: a turn-based roguelike RPG in Godot 4.8, built by one person to learn game development. Glossary: `CONTEXT.md` (always read it first). Older decisions: `docs/decisions/`; new ones: `docs/adr/`.
- The repo is private and the game is a local learning project, never published or shared. Do not raise license or redistribution concerns; still note each asset's source in `docs/assets/` (the rule is in `docs/assets.md`).
- Never invent design the owner hasn't decided. Raise a ticket instead.
- **Learning rule.** Anything the owner has not yet done by hand is explained step by step, with why; the owner does it; only then does it move to the "unlocked for Claude" list in `docs/learning/unlocked.md`. The owner tells Claude when to unlock something. Planning tickets are not affected.
- No Star Rail names, art, models, music or mode names. Original names only.
- All gameplay numbers live in `content/`, never in code.
- The existing M1 battle code (`game/combat/`) already has a speed timeline, skill points, energy and an ultimate. It stays; it will change for Basic, Light and Heavy and for hit counts.

### Settled while charting

These came out of the opening conversation. There is no ticket for them because they are decided. The reason for the turn order is in `docs/adr/0001-speed-order-turns.md`.

- **Turn order: by speed**, not "pick 3 actions per side". A slow heavy hitter and a fast light hitter feel different. The "more actions per turn" idea is dropped; the unique turn mechanic is the follow-up turn on a break (see Decisions so far).
- **Front-row moves: Basic, Light, Heavy.** Basic earns a skill point. Light and Heavy have about the same total damage, split over more or fewer hits. The ultimate is clicked on the character's icon and can be used any time. Each hit rolls its own critical hit.
- **Three roles for every character:** front row (Basic, Light, Heavy, ultimate), back row (an assist move, and the ultimate still works), support zone (a support skill). Back-row and support moves are optional: a character may do nothing there, and then can't be usefully placed there.
- **Slot limits:** 5 front row, 8 back row, 3 support zone. They are normal limits that can grow. A new account starts with only the front row (3 characters); the rest unlocks through progression.
- **Enemies:** 5 on the field at once, no rows for now, more queued behind them as a wave.
- **Camera:** third person, fixed, 3D characters, like the current battle scene.
- **Two modes, in this order.** First endless mode (choose characters, fight endless waves; this is the demo). Later the run: a node map, with a shop where characters are bought and upgraded, and random starter characters.
- **Demo content:** menu (Start, Options/Settings, Exit), team select (6 offered, pick 4), 4 front-row characters, 3 or 4 enemy types, damage numbers on every hit. Models are free humanoid placeholders.
- **Filler characters.** Characters can use stock moves with randomized multipliers, so a big roster can be added without every character being unique. Balance numbers are tuned later.

### The phases (sketch)

1. **Demo.** Menu, settings, team select, front-row fights in endless mode with Basic, Light, Heavy and ultimate, hit counts, damage numbers, real models and animations.
2. **Back row.** Assist moves, ultimates from the back row, swapping rows, buffs and debuffs.
3. **Support zone.** Permanent-buff supports and charging supports, including supports that reward Light or Heavy moves. Slot limits reach 5, 8 and 3.
4. **The run.** Node map, shop, upgrading and buying characters, random starters, account progression that unlocks slots, saving a run.
5. **Roster and content pipeline.** The tools to design a character and add it to the game, stock moves, tuning tools.
6. **Original characters and polish.** The owner's own models, art and sound.
7. **Friend trial by code.** A limited multiplayer: send a friend a code so they can join and try the game. For one friend, not a public service.

## Decisions so far

- [Unique turn mechanic: follow-up turn on a break](../adr/0006-follow-up-turn-on-break.md): the hero whose own turn move lands the hit that breaks a boss's charge immediately takes one extra turn (ADR 0006), without losing their normal place on the timeline; set in data, 0 = off.

<!-- one line per closed ticket: [title](../archive/wayfinder/tickets/NN-slug.md): one-line gist -->

- [Decide how the support zone works](../archive/wayfinder/tickets/12-support-zone-rules.md): a supporter has one kind of skill, a permanent buff or a charging skill; supporters take no turns, have no ultimate, are never hit and are fixed during a fight; a support buff is not a status (whole squad, attack, defense or max HP as a percentage of base, adds up with statuses, never cleared, warning but no cap); a charging skill names one source (hits landed, moves used by kind, damage dealt, enemies defeated), fires by itself after the move that filled it, leftover charge carries over with no limit so it can fire several times, no chains, the bar survives waves; its skill is a normal effect list plus "give skill points" with assist-style targets; a character with no support skill cannot be placed there.
- [Decide how a back-row assist works](../archive/wayfinder/tickets/10-assist-rules.md): an assist is a turn on the speed timeline (the back-row character has their own speed, one speed in every role, and no assist means no turns); it plays itself with an automatic target (the enemy the squad hit last, else a seeded random one; the lowest-HP-percentage ally for a heal); it gives energy from the move and never costs or earns skill points; no cooldown or cap; a content number can stretch assist turns; no valid target means the turn is skipped; enemies never hit the back row; a back-row ultimate works like a front-row one.
- [Decide which buffs and debuffs the game has](../archive/wayfinder/tickets/11-buffs-and-debuffs-list.md): a status is a timed effect on one character; first list is attack/defense up or down, damage over time, shield and taunt; lasts a number of the affected character's own turns; stacks up to a max set in the data; a 0-damage hit applies nothing; damage over time ignores defense and the flat cut but a shield absorbs it; taunt works both ways; statuses stay on a swap, vanish on defeat and at the end of a wave.
- [Decide how swapping front and back row works](../archive/wayfinder/tickets/09-swapping-between-rows.md): a swap is a one-for-one trade that uses the acting hero's turn (no skill points, no limit); the newcomer gets a fresh full countdown from their own speed; a character with no assist can still go to the back; a defeated front-row character is replaced for free by a back-row one; HP, energy and shields stay with the character, timed effects wait for the buffs ticket.
- [Design the demo's 6 characters and 3 or 4 enemies](../archive/wayfinder/tickets/08-demo-characters-and-enemies.md): Kael and Liora stay plus four new ones (Tamsin the fast skirmisher, Brann the slow bruiser, Dax the crit gambler, Mora the leech fighter) with speed, move shapes and ultimates for each; four enemies (Mire Gnawer, Hollow Sentinel with a flat damage cut, Bog Spitter, Marsh Brute) with weighted random moves; demo effects are damage, heal, heal from damage and energy only; no stock moves yet.
- [Decide the demo's screens and flow](../archive/wayfinder/tickets/07-demo-screens-and-flow.md): main menu to team select (pick 4 of 6, no duplicates, pick order is standing order, last squad remembered) to battle to end screen (Play again, Change squad, Main menu); Escape pauses with Resume, Options, Give up; settings are fullscreen, window size and a controls list; one save file holds settings, last squad and one overall best (waves cleared, then enemies defeated); wave reward cards show over the dimmed battle, one click picks; the demo front row is 4 slots.
- [Decide how endless mode works](../archive/wayfinder/tickets/05-how-endless-mode-works.md): waves cleared in groups (5 on the field, rest queued, sizes grow 3 to 8); compounding HP and attack growth plus new enemy types from a seeded pool table; ends only when the squad is defeated, result is waves cleared and enemies defeated, best saved; after each wave pick 1 of 3 cards (always a squad heal, otherwise random permanent squad upgrades, or a revive when someone is down).
- [Decide how damage works when a move has many hits](../archive/wayfinder/tickets/04-damage-rules-with-many-hits.md): each hit does its own math and rounding with a minimum of 0; hit weights allow a big last hit; effects fire per hit or once per move; hits left after a kill go to a random living enemy; a number on the enemy for each hit plus a move total top right under the menu.
- [Decide the rules for Basic, Light and Heavy attacks](../archive/wayfinder/tickets/03-rules-for-basic-light-heavy.md): squad starts at 7 skill points (max 10); Basic earns, Light and Heavy cost; energy comes from the move; every move has a hit count; a move is a list of effects with their own targets; the rules about the three slots are guidelines with warnings, not hard rules.
- [Find free humanoid 3D models and animations](../archive/wayfinder/tickets/01-find-free-models-and-animations.md): use Quaternius packs on one shared skeleton; the owner set the repo private and does not want license concerns raised.
- [How Godot 4.8 imports a model and plays animations on it](../archive/wayfinder/tickets/02-godot-model-and-animation-import.md): import .glb, retarget with a BoneMap on the humanoid profile, share one AnimationLibrary, play with `AnimationPlayer`.
- [Prototype the battle screen layout](../archive/wayfinder/tickets/06-battle-screen-layout.md): the scene shows only the active hero on your turn (whole squad on enemy turns); front-row cards at the bottom with energy as a ring around the icon; skill points between the cards and the moves; Basic, Light and Heavy as three round buttons in an arc at the bottom right; turn order down the left edge, support zone down the right edge, back-row cards in a smaller row under the front row; one heal number per hit.

## Frontier (open tickets you can take now)

Nothing is open. All charted tickets are closed.

## Not yet specified
- More charge sources for charging supports (being hit, healing done, skill points spent) and supports that weaken enemies. Add them when a character needs one.
- Balance of uncapped charge carry-over: how much one big move may fire a skill. Tuning work, with the content check warning.
- More statuses beyond the first five: stun (and enemies that cannot be stunned), speed up/down, crit up/down, heal over time, cleanse and dispel. Each is one new class; add them when a character or enemy needs one.
- The run: shop economy and currency, how characters are upgraded or merged, node types, random starters, how slots grow during a run, saving.
- Account progression: what unlocks, in what order, how slot limits grow. (A first lean version is built, see `docs/archive/specs/03-meta.md`; numbers are placeholders.)
- Gear and weapons for characters: item slots per character? what effects? where are they bought (the hub, a run shop, drops)? The hub has a greyed "Coming soon" tab for it.
- The character creation pipeline and stock moves: how a character is described, how random multipliers are chosen, tooling.
- Skins, audio, original art, the look of 16 squad members on screen.
- Enemy design beyond the demo: roles, bosses, enemy back rows (not planned now).
- Friend trial by code: what "join and try it out" means exactly (watch, co-op, or play their own copy?).
- Balance and tuning across hit counts and speeds.
- The list of wave-reward squad upgrades (which stats, how big, how often each shows up). Balance work for the build of endless mode.
- Enemy shields that lose one layer per hit (good against Light), and other enemy defenses that punish many hits. Comes from the Basic, Light and Heavy ticket; hangs on how enemies are designed.

## Out of scope

- Phone and console versions. Not a commercial game, desktop only.
- Real-money purchases or gacha pulls. Not a commercial game.
- A story with cutscenes.
- Public online multiplayer. Only the friend trial by code is planned.
