# Tartaglia (`tartaglia`): kit plan

**Damage dealer.** A cheerful Fatui Harbinger who loves a fight: a bow from afar, then two blades made of water up close.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Damage over time:** a status that hurts its holder at the start of each of their turns.

## Role and row

Damage, best against one enemy, with a water mark that keeps hurting. Front row.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**. A **passive** is an always-on extra. A **charged attack** is the held version of the normal attack.

- **Normal attack, Cutting Torrent:** up to six bow shots; a held, fully aimed shot is water and marks the target with **Riptide**.
- **Skill, Foul Legacy: Raging Tide:** water bursts around him and he switches to two water blades for a while, with fast slashes that also mark Riptide. Hitting a marked enemy sets off extra water damage (a **Riptide Slash**).
- **Burst, Havoc: Obliteration:** with the bow, a water arrow that explodes; with the blades, a huge sweeping slash around him that sets off the marks.
- **Passives:** Never Ending (Riptide lasts longer); Sword of Torrents (lucky hits with the blades also mark).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Cutting Torrent | One aimed water arrow | +1 / +22 | 1.0x, 1 hit |
| Light | Foul Legacy: Raging Tide | Draws the water blades and slashes one enemy in a flurry; marks it Riptide (`tartaglia_riptide`: 0.2x damage each of its turns, 3 turns) | -1 / +29 | 1.4x, 6 hits |
| Heavy | Riptide Slash | One great two-blade cut; marks Riptide; own attack +0.2 for 2 turns (`tartaglia_legacy`) | -1 / +29 | 1.8x, 1 hit |
| Ultimate | Havoc: Obliteration | A wave of water cuts the whole enemy side and marks everyone Riptide | costs 110, +5 back | 2.0x, 1 hit |

Riptide piles up with no limit. No back-row or support move.

## What it looks like in Genshin

Looks are from general knowledge of the game, not checked against footage. Watch a video of him before animating.

- **Basic:** side-on archer's stance, a pale blue arrow gathering water at the tip, a thin blue streak.
- **Light:** a ring of water splashes out as he pulls the blades from nothing; low, spinning slashes with bright blue ribbons of water.
- **Heavy:** both blades swung in a wide crossing cut, a sharp blue X with spray.
- **Ultimate:** he gathers himself, the screen fills with deep blue water, and one broad sweeping slash throws a wave outward.

## First numbers

Health 900, attack 155, defense 50, speed 102, max energy 120. Element water, class archer, combat type magical, weapon class gun (our nearest to a bow). Set `pending_roster = true`.

## Animation clips

His own clips, once the Genshin converter works. To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in | Full version would need |
|---|---|---|
| A mark that other hits set off | Riptide is plain damage over time. | A follow-up: hitting a marked enemy fires one Riptide Slash straight away, which can't set off another. |
| Switching bow and blades for a few turns | Light and heavy are simply blade moves. | A changed set of moves that runs out after some turns (ours lasts the rest of the battle). |
