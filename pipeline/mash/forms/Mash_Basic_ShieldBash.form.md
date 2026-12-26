# Move form: Mash_Basic_ShieldBash

Frames are 60 a second and frame 0 is the hit. Mash runs in behind her shield, sinks low, and drives it into one enemy with her whole body. The body language is taken from her own attack in Fate/Grand Order (the picture sheet `attack_a`): a low crouch with the shield drawn back, then a long low lunge with the shield flat in front, left arm flung back, held for a moment.

For the builder:
- The shield must be in her right hand first, held by its middle grip. Without it this is a push with an empty hand.
- The shield is taller than she is. In the low poses its lower arm would go through the floor: turn the wrist so that the long side lies slanted or level. Keep it out of the enemy too: its front face touches the chest, nothing goes deeper.
- What must reach the enemy is the front face of the shield. The form calls it `R_hand`, because the hand drives it; stop her early enough for the shield's depth.
- Voice: "Hah!" fits on the blow (about frame -6). Her skin already plays it (`mash_vo_basic`), so there is no `N` row for it, or it would sound twice.
- The battle camera stands on her right, the shield's side. Check in the first pictures that the shield does not hide her whole body in the lunge.

```form
MOVE: Mash_Basic_ShieldBash
HERO: mash (huge cross-shaped shield in the right hand, held by its middle grip)
KIND: basic
TARGET: one enemy
SENTENCE: She runs in behind her shield, sinks low with it drawn back at her right side, and drives it flat into the enemy's chest in one long low lunge, then is back in her place.
FEEL: earnest, firm, short
REFERENCE: Mash in Fate/Grand Order, attack_a; Gepard's shield blow in Honkai: Star Rail for the weight
MUST_READ_AS: she sinks low with the shield drawn back; one long lunge with the shield flat in front; the enemy is pushed back
MUST_NOT: a swing like a sword; an angry face; a look at the camera at the end
WEAPON: cross shield: in the right hand the whole time
COLOUR: cold white-blue; pale dust
A | -106>-98 | ready  | none   | none         | upright | none   | planted   | ease  | stands with the shield at her right side, left hand hangs loose | Mix_Idle 0.00-0.13
A | -98>-66  | run    | body   | forward      | bent    | lean   | run       | even  | runs in, the shield carried close in front of her right shoulder, left hand swings loose | Shared_hsr_maid_FastRun
A | -66>-48  | pounce | body   | forward      | air     | lean   | off_floor | even  | the run ends in one flat leap behind the shield, left hand loose by her side | Shared_hsr_maid_FastRun
A | -48>-26  | gather | R_hand | back         | deep    | lean   | step_R    | build | lands low and turns her right shoulder away, the shield goes back beside her right hip, left hand hangs loose in front of her knee | HSR_Saber_LowReady 0.00-0.18
A | -26>-6   | wait   | R_hand | none         | deep    | lean   | planted   | drift | still and coiled, shield back at her right side, eyes on the enemy, left hand hangs loose | HSR_Saber_LowReady 0.18-0.28
A | -6>2     | strike | body | forward      | deep    | deep   | step_R    | burst | back leg pushes straight, the right arm drives the shield flat into the chest, left hand hangs loose behind her | ual2/Shield_Dash 0.02-0.15
A | 2>18     | hold   | body | none         | deep    | lean   | planted   | drift | stays in the long lunge behind the shield, right arm straight, left hand loose behind her | ual2/Shield_Dash 0.15-0.32
A | 18>22    | vanish | body   | back         | upright | none   | hidden    | even  | not seen |
A | 22>28    | ready  | none   | none         | upright | none   | planted   | ease  | stands in her place, shield at her right side, left hand hangs loose | Mix_Idle 0.10-0.20
E | -106>-42 | stand   | in its idle
E | -42>-20  | notice  | head turns to her, weight goes to the back foot
E | -20>0    | brace   | guard comes up in front of the chest
E | 0>16     | skid    | the shield takes it on the chest and pushes it back on both feet
E | 16>28    | stand   | catches itself, guard down
C | 0 | body | chest | hit | 0.00 | L2 | 8 | short white-blue flash the width of the shield | hit_shield, a dull ring of metal
G | -106 | 0.0  | 11.5 | 0.0 | 0.0
G | -98  | 0.0  | 11.5 | 0.0 | 0.0
G | -66  | 5.0  | 11.5 | 0.0 | 0.0
G | -48  | 9.8  | 11.5 | 0.0 | 0.0
G | -26  | 9.9  | 11.5 | 0.0 | 0.0
G | -6   | 9.9  | 11.5 | 0.0 | 0.0
G | 0    | 10.4 | 11.5 | 0.0 | 0.0
G | 16   | 10.4 | 11.9 | 0.0 | 0.0
G | 18   | 10.4 | 11.9 | 0.0 | 0.0
G | 22   | 0.0  | 11.8 | 0.0 | 0.0
G | 28   | 0.0  | 11.5 | 0.0 | 0.0
F | -106>28 | focused | target | level, chin a little down
H | -106>28 | grip | relaxed
V | -50>-36 | dust_puff steel S on hero | SMOKE | under her feet, where she lands | 0.5 m
V | -6>6    | dash_lines steel M        | CORE  | along the lunge                 | 1.5 m, behind the shield
V | 0>16    | hit_blunt steel M         | CORE  | target's chest                  | 1.2 m, flat and wide like the shield
M | -106>-44 | wide     | follow | runs along beside her | both fighters
M | -44>18   | low_wide | cut    | still                 | from the side, low: the crouch and the lunge, head to feet, the enemy beside her
M | 18>28    | neutral  | return | smooth                | battle view
N | -6 | swing_heavy | the shield rushes forward
N | 0  | hit_shield  | the bash
D | -98>-48 | hair and coat tails | trails behind the run
D | 0>18    | hair and coat tails | swing forward once, then settle
D | -104>-94 | shield | carry
D | -54>-36 | shield | coil
D | -8>-4 | shield | swing in
D | -4>0 | shield | bash linear
D | 18>20 | shield | free cut
```
