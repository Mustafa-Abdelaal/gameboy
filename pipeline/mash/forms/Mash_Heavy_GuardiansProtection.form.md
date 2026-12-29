# Move form: Mash_Heavy_GuardiansProtection

Replaces `Mash_Heavy_ShieldSlam` (retired; the old file stays). Frames are 60 a second, frame 0 is when the shields land. No damage: a shield of light on the whole party, Mash included. Plan: `docs/plans/mash-moves.md`.

For the builder:
- Round two (28 December): she takes ONE step forward, sets the shield down and stands tall behind it. The set-down is calm, so it is a `cast` here and not a `strike`: nothing is hit. The feet of the step are laid on the clip afterwards by `pipeline/mash/heavy/step.gd`, so run that after every `keep`. No enemy reacts.
- `form` warns about a `give` outside a buff move. It is meant: the game has no separate slot for a party buff, this is the heavy. Wire by hand (no damage number, no hit sound, no flash on anyone hit).
- The `E` rows and the second figure in `G` are an ally.
- The voice line "Shield effect, activating!" is 2.3 s, so it starts with the move. Take `mash_vo_heavy` ("Just, fall!") off the skin for this move. The line is already in the game under the name `mash_vo_taunt`.
- No sphere, no dome, no lasting sign on the floor afterwards.

```form
MOVE: Mash_Heavy_GuardiansProtection
HERO: mash (cross-shaped shield on the right arm, no sword)
KIND: heavy
TARGET: all heroes; each gets a shield of light, no enemy is hit
SENTENCE: She takes one step forward, sets her shield down firmly and stands tall behind it, a pattern of light gathers on it and on the floor, and a wave runs out to every hero and leaves an outline of light round each.
FEEL: calm, determined, safe
REFERENCE: the owner's design for Mash, heavy attack Guardian's Protection
MUST_READ_AS: she steps up, sets the shield down and stands; light spreads from her to the party; every hero is shielded
MUST_NOT: any blow; a deep crouch; her face hidden by the shield; a fortress; an angry face
WEAPON: cross shield: right arm, set down in front of her; the sword stays away
COLOUR: white and pale violet-blue
A | -79>-44 | gather | body   | up   | upright | none | step_R  | ease  | one calm step forward with the right foot, the shield comes with her on her right arm, left hand hangs loose | Shared_mydei_idle
A | -44>-23 | cast   | R_hand | up   | upright | none | planted | ease  | lifts the shield a little, the left foot closes up, left hand comes to the shield's edge | Shared_mydei_idle
A | -23>-14 | cast   | R_hand | down | upright | none | planted | ease  | sets the foot of the shield down firmly, a small give in the knees, left hand on the shield's edge | Shared_mydei_idle
A | -14>80  | hold   | R_hand | none | upright | none | planted | drift | stands tall behind the shield as the light runs out past her, left hand on the shield's edge | Shared_mydei_idle
A | 80>108  | settle | body   | none | upright | none | step_R  | ease  | one step back, the shield comes back to her side, left hand hangs loose | Shared_mydei_idle
A | 108>113 | ready  | none   | none | upright | none | planted | ease  | her normal stand | Mix_Idle 0.00-0.10
E | -79>-20 | stand    | the ally, in its idle
E | -20>0   | notice  | the ally glances at her
E | 0>30    | receive  | the wave reaches them, an outline forms round each
E | 30>72   | power_up | they stand taller inside the outline
E | 72>113  | stand    | in their idle
C | 0 | R_hand | floor | give | 0.00 | L2 | - | a pulse from the shield down into the floor, then a wave along the party line | buff_up, a deep resonant pulse
G | -79 | 0.0 | 2.0 | 0.0 | 0.0
G | 113 | 0.0 | 2.0 | 0.0 | 0.0
F | -79>-36 | focused    | target | level
F | -36>58  | determined | target | level
F | 58>113  | determined | ahead  | level
H | -79>113 | grip | grip
V | -36>2  | magic_circle steel M on hero  | CORE | over the shield's central circle | 0.6 m, thin circles, white centre
V | -14>20 | magic_circle steel XL on floor | BODY | on the floor under her, spreading toward the allies only | 4 to 5 m
V | 0>30   | shock_floor steel XL on hero  | CORE | floor under her, along the party | 4 m, low wave
V | 19>59  | aura steel M                  | BODY | round every hero                 | a thin outline round the upper body, under 1.8 m at the top
M | -79>0  | wide    | push   | 0.3 m toward her            | Mash left third, party on the left half, enemies visible right
M | 0>6    | wide    | shake  | tiny                        | party
M | 6>60   | wide    | pull   | widens to hold every hero   | party, enemies at the right
M | 60>113 | neutral | return | smooth                      | battle view
N | -79 | mash_vo_taunt         | "Shield effect, activating!"
N | -54 | layer_lattice_hum     | low hum rising
N | 0   | buff_up               | the pulse
N | 19  | layer_lattice_chime   | first ally's outline
N | 31  | layer_lattice_bell_b  | the last outline
D | -54>2  | hair and coat tails | stir in the rising light
D | 0>40   | hair and coat tails | one soft swing with the pulse
D | -79>-44 | shield | carry
D | -44>-23 | shield | lift
D | -23>80  | shield | planted
D | 80>108  | shield | free
```
