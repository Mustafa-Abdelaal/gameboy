# Lancer (`lancer`): kit plan

Cu Chulainn, the spearman of Fate/stay night: very fast, loyal, unlucky.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.

## Role and row

Damage against one enemy, very fast. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **No Star Rail kit:** he is not a playable Star Rail hero (checked: not in the game's public hero data). **Every move below is our own invention from the Fate story**, for the owner to approve or change. Gae Bolg and the rune Ansuz are from the story; names marked * are made up.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Spear Thrust* | One straight thrust | +1 / +22 | 1.0x, 1 hit |
| Light | Hundred Thrusts* | A blur of stabs | -1 / +29 | 1.56x, 5 hits |
| Heavy | Rune of Ansuz | A rune of fire erupts under every enemy (the move's element is fire) | -1 / +29 | 1.56x all, 1 hit |
| Ultimate | Gae Bolg | The cursed spear that always finds the heart: defense -0.25 for 3 turns (`lancer_cursed_wound`) | costs 108, +5 back | 3.0x, 1 hit |

No passive, follow-up, back-row or support move.

## First numbers

Health 870, attack 155, defense 48, speed 108, max energy 120. Element wind, class lancer, combat type physical, weapon class shield_spear, tag servant. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. **Check first:** as a story-only character in Star Rail his export may have only talking and walking clips and no attacks (not checked). If so, borrow a spear hero's attacks or wait.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| A wound that blocks healing | Defense down. |
| Surviving a killing blow | Leave out. |
