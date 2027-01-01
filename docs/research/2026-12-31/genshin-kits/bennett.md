# Bennett (`bennett`): kit plan

Healer and support: the unlucky, cheerful young adventurer from Genshin Impact whose fire circle heals and powers up friends.

## Words used here

- **Basic attack**: the free move. **Light / heavy**: the two stronger moves that cost a shared point.
- **Ultimate**: the big cinematic move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP** (skill points): the pool the whole team shares. Basic adds 1, light or heavy spends 1.
- **Energy**: the bar that fills as a hero acts, up to the ultimate's cost.
- **Multiplier (x)**: damage as a share of attack. 1.5x with 125 attack is about 188 before defense.
- **Status**: a timed effect on a unit. It lasts a number of that unit's own turns.
- **Heal over time**: a status that gives health back at each of the holder's turns.
- **Support buff**: a permanent team bonus from a hero standing in the support place.

## Role and row

Healer (also makes allies hit harder). Likes the back row or the support place; comes forward to fire the ultimate.

## Real Genshin kit

Source: the in-game talent text, as copied by the public GitHub project theBowja/genshin-db (read 31 December 2026).
"Pyro" is Genshin's fire element. The "elemental skill" is a hero's special move; the "elemental burst" is the ultimate.

- **Strike of Fortune** (normal attack): up to 5 quick sword strikes. Charged: 2 swings.
  Looks: eager, scrappy sword swings with plain white trails; goggles on his head.
- **Passion Overload** (skill): a tap is one flame strike. Held longer it is 2 strikes, or 3 where the last explodes
  and throws him and the enemy apart. Looks: the sword glows orange; the last strike is a round fire blast that
  knocks him backwards.
- **Fantastic Voyage** (burst): a leaping fire slam that leaves an **Inspiration Field**. Inside it, hurt allies
  (70% health or less) heal; healthy allies get more attack; weapons catch fire. Looks: he jumps, slams the sword
  down, and a red-orange ring with a rising glow spreads across the ground.
- **Passives** (always-on talents): the skill comes back sooner, much sooner inside his own field.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Strike of Fortune | One sword strike | +1 / +22 | 0.95x, one enemy |
| Light | Passion Overload: Double Strike | Two flame strikes and a follow-through | -1 / +29 | 1.5x over 3 hits, one enemy |
| Heavy | Passion Overload: Explosion | The fully held strike that blows up | -1 / +29 | 2.0x, one enemy |
| Ultimate | Fantastic Voyage | Slam on all enemies. All allies heal 15% of max health now and 8% a turn for 2 turns, and get attack +25% for 2 turns | costs 100, +5 back | 1.2x to all |

**Support only:** support buff, team attack +10% (first guess).

## First numbers

Health 950, attack 125, defense 60, speed 101, max energy 100. Element fire, class saber, combat type physical,
weapon class sword. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| A field that stays on the ground (needs a field that works on whoever stands in it) | Statuses put on all allies at once |
| Heal below 70% health, attack above it (needs a health condition) | Every ally gets both |
| Heal and attack boost that grow with Bennett's own stats (needs scaling from the caster's max health and attack) | Heal by each ally's max health; flat attack share |
| Fire on allies' weapons (needs element change on a status) | Left out, or a glow on screen only |
| His passives (our moves have no waiting time) | Left out |

## Open points

- The looks above are from memory, not checked against a video or wiki. Check them before animating.
- Should the fire ring stay drawn on screen while the boost lasts? It would help the player read it.
- The self-launch after the big strike is a nice joke to animate; he takes no damage from it in Genshin either.
- All numbers are first guesses. Heal plus attack on the whole team may turn out too strong.
