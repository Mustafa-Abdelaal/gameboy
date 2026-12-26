# Move form: Mash_Heavy_GuardiansProtection

Replaces `Mash_Heavy_ShieldSlam` (retired; the old file stays). Frames are 60 a second, frame 0 is when the shields land. No damage: a shield of light on the whole party, Mash included. Plan: `docs/plans/mash-moves.md`.

For the builder:
- She does not move from her place and no enemy reacts.
- `form` warns about a `give` outside a buff move. It is meant: the game has no separate slot for a party buff, this is the heavy. Wire by hand (no damage number, no hit sound, no flash on anyone hit).
- The `E` rows and the second figure in `G` are an ally.
- The voice line "Shield effect, activating!" is 2.3 s, so it starts with the move. Take `mash_vo_heavy` ("Just, fall!") off the skin for this move. The line is already in the game under the name `mash_vo_taunt`.
- No sphere, no dome, no lasting sign on the floor afterwards.

```form
MOVE: Mash_Heavy_GuardiansProtection
HERO: mash (cross-shaped shield in the left hand, slender sword in the right hand)
KIND: heavy
TARGET: all heroes; each gets a shield of light, no enemy is hit
SENTENCE: She plants her feet, raises her shield in front of her, a pattern of light gathers on it and on the floor, and a wave runs out to every hero and leaves an outline of light round each.
FEEL: calm, determined, safe
REFERENCE: the owner's design for Mash, heavy attack Guardian's Protection
MUST_READ_AS: she raises the shield and holds; light spreads from her to the party; every hero is shielded
MUST_NOT: any blow or step toward the enemy; a fortress; an angry face
WEAPON: cross shield: left hand, raised in front; slender sword: right hand, held low
COLOUR: white and pale violet-blue
A | -72>-54 | gather | body   | down | bent    | slight | planted | build | one foot plants wide, knees bend and straighten, right hand relaxed holds the sword low | recipe
A | -54>-36 | cast   | L_hand | up   | upright | none   | planted | ease  | raises the shield in front of her with her left arm, right hand relaxed holds the sword low | recipe
A | -36>-6  | gather | L_hand | up   | upright | none   | planted | build | lifts the shield slowly and holds it while the pattern gathers on it, eyes on the enemy, right hand relaxed holds the sword low | recipe
A | -6>2    | strike | L_hand | down | bent    | slight | planted | burst | sets the foot of the shield down near the floor with her weight behind it, right hand relaxed holds the sword low | recipe
A | 2>58    | hold   | L_hand | none | bent    | slight | planted | drift | holds the guard, calm, as the light runs out past her, right hand relaxed holds the sword low | recipe
A | 58>78   | settle | body   | none | upright | none   | planted | ease  | straightens and lowers the shield a little, right hand relaxed holds the sword low | recipe
A | 78>84   | ready  | none   | none | upright | none   | planted | ease  | her normal stand, right hand relaxed holds the sword low | Mix_Idle 0.00-0.10
E | -72>-20 | stand    | the ally, in its idle
E | -20>0   | notice  | the ally glances at her
E | 0>30    | receive  | the wave reaches them, an outline forms round each
E | 30>72   | power_up | they stand taller inside the outline
E | 72>84   | stand    | in their idle
C | 0 | L_hand | floor | give | 0.00 | L2 | - | a pulse from the shield down into the floor, then a wave along the party line | buff_up, a deep resonant pulse
G | -72 | 0.0 | 2.0 | 0.0 | 0.0
G | 84  | 0.0 | 2.0 | 0.0 | 0.0
F | -72>-36 | focused    | target | level
F | -36>58  | determined | target | level
F | 58>84   | determined | ahead  | level
H | -72>84 | grip | grip
V | -36>2  | magic_circle steel M on hero  | CORE | over the shield's central circle | 0.6 m, thin circles, white centre
V | -12>20 | magic_circle steel XL on floor | BODY | on the floor under her, spreading toward the allies only | 4 to 5 m
V | 0>30   | shock_floor steel XL on hero  | CORE | floor under her, along the party | 4 m, low wave
V | 19>59  | aura steel M                  | BODY | round every hero                 | a thin outline 1.8 m high
M | -72>0  | wide    | push   | 0.3 m toward her            | Mash left third, party on the left half, enemies visible right
M | 0>6    | wide    | shake  | tiny                        | party
M | 6>60   | wide    | pull   | widens to hold every hero   | party, enemies at the right
M | 60>84  | neutral | return | smooth                      | battle view
N | -72 | mash_vo_taunt         | "Shield effect, activating!"
N | -54 | layer_lattice_hum     | low hum rising
N | 0   | buff_up               | the pulse
N | 19  | layer_lattice_chime   | first ally's outline
N | 31  | layer_lattice_bell_b  | the last outline
D | -54>2  | hair and coat tails | stir in the rising light
D | 0>40   | hair and coat tails | one soft swing with the pulse
D | -72>-54 | shield | carry
D | -54>-36 | shield | lift
D | -6>2    | shield | planted
D | 58>78   | shield | free
```
