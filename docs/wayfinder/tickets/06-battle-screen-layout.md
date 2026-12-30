---
id: "06"
title: Prototype the battle screen layout
type: prototype
status: closed
assignee: Mustafa (session 2026-12-11, battle screen layout)
blocked_by: ["03"]
---

## Question

Make a cheap, rough picture or Godot scene of the battle screen and react to it. It must show: up to 5 front-row character icons (click one for its ultimate), three move buttons (Basic, Light, Heavy), the skill point pool, the speed order strip, HP and energy bars, and 5 enemies. Decide where each piece sits and whether the layout still works when the back row (8) and support zone (3) arrive in later phases.

Use the `prototype` skill. Link the prototype from the ticket.

## Passed on from the Basic, Light and Heavy ticket

A move that heals per hit can heal each ally many times in one move. Decide whether the screen groups those healing numbers per ally per move so six hits don't pile up six green numbers.

## Passed on from the damage with many hits ticket (owner's choices, do not ask again)

- Each hit's damage number appears **on the enemy it hit**, one number per hit, crits larger and in the crit color.
- A **move total** sits in a **fixed spot on the screen, top right, under the menu**. It shows the damage dealt this move and counts up as hits land (like the total in Honkai: Star Rail, with our own look). It adds up every hit on every target. Decide how long it stays and how it looks with the rest of the layout.
- Hits spaced by a short delay from `content/presentation/battle_presentation.tres`. A hit can be 0, so the screen must show a 0 clearly.

## Resolution

Decided with the owner on 2026-12-11, in two rounds (first layout, then the revision below). Planning only: no game code or `content/` file was changed.

The prototype is `docs/wayfinder/prototypes/06-battle-screen/index.html` (open it in a browser; layout D is the chosen one, A, B and C are the rejected options). The real game's cards and the scene's camera are build-time work and change `docs/architecture.md` and `content/presentation/battle_presentation.tres` when built. All numbers in it are placeholders.

### The chosen layout (revised the same day, after the owner saw the first version)
- **The scene shows only the hero whose turn it is.** On your turn, one big hero stands in the foreground on the left, seen from a third-person camera like in any RPG, and the enemies (up to 5) stand on the right. The other heroes are not drawn in the scene. They live in the bottom cards. When the turn passes to another hero, the scene swaps to that hero.
- **On an enemy's turn the whole squad shows.** The scene shows every front-row hero lined up, so the player sees who is being hit. Damage and heal numbers for a hero who is not in the scene appear over that hero's bottom card instead.
- **Bottom left, front-row cards:** one wide row of big cards, one per front-row character. Each card has the character's icon with the **energy shown as a ring that fills around the icon** (there is no separate energy bar), the name, and an HP bar. When the ring is full the card glows and shows "ULT", and clicking the card uses the ultimate. Because energy is just a ring on the icon, a character with a different kind of gauge later can change what the ring means without changing the layout.
- **Middle of the bottom bar, skill points:** the skill point pool sits **between the front-row cards and the move buttons**: a big number (7/10) and the diamonds.
- **Bottom right corner, three round move buttons** in an arc, as in Star Rail: **Basic** is the biggest, at the bottom left of the arc; **Light** is smaller, at the right in the middle; **Heavy** is smaller, at the top in the middle. Each circle shows its name, its skill point change and its hit count.
- **Left edge:** the turn order, as a vertical strip. The character acting now is the biggest chip at the top.
- **Right edge:** the support zone (phase 3) as a small column of 3 icons.
- **Back row (phase 2):** a row of **smaller cards at the very bottom**, under the front-row cards. Each shows an icon with its energy ring, a small HP bar and its buff and debuff icons. The front row stays on top and bigger because there are fewer of them (5 against 8). When the back row arrives, the bar gets taller and the scene moves up a little.
- **Enemies:** an HP bar floats over each enemy's head. Choosing a move makes the enemies pickable (red ring) and a hint tells the player to pick one.
- **Top right:** the wave number and how many enemies are still queued. The move total number from the many-hits damage ticket goes just under it (the prototype does not draw it yet), and the menu button sits in this corner too.

### Healing numbers
**One green number per hit, same as damage.** A 6-hit team heal shows six numbers on each ally. The prototype has a toggle to compare it with a grouped total (the grouped version was rejected). If it gets too noisy once real heals exist, the grouped version is the fallback.

### Passed on to other tickets
- Demo screens and flow ticket: the pick-1-of-3-cards screen after each wave (from the endless mode ticket) is a separate screen or overlay on top of this battle layout. Its look is not decided here.

### Still open (not decided here)
- How long the move total (top right, under the menu) stays on screen after the last hit, and how it looks. Its spot is fixed; its timing and look are build-time tuning and go in `content/presentation/battle_presentation.tres`.
- A 0 damage hit must show a clear "0" (rule from the many-hits damage ticket). The prototype does not draw one.
- The exact look of the buff and debuff icons and how many fit on a card. That hangs on the buffs and debuffs list ticket.
- How the back-row cards behave (swapping, assist use). That is the swap and assist tickets.
- The sizes, colors, fonts and animation of the real screen. That is build-time work and goes in `content/presentation/battle_presentation.tres`.
