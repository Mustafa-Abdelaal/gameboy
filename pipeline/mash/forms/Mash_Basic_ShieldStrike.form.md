# Move form: Mash_Basic_ShieldStrike

Replaces `Mash_Basic_ShieldBash` (retired; the old file stays). Frames are 60 a second, frame 0 is the hit. From the owner's design (`mash-output.md`, basic attack). Plan and open points: `docs/plans/mash-moves.md`.

For the builder:
- Shield in her LEFT hand, sword in her RIGHT. Today the shield is in the right hand and there is no sword (slice 2 and 3 of the plan come first).
- Only the shield touches the enemy. The sword stays low and relaxed the whole time.
- The design walks her back and ends 59 frames after the hit. Our game ends a basic 36 frames after it, so she vanishes and stands in her place.
- Voice: her skin already plays it for this move (`mash_vo_basic`), so there is no `N` row for it.
- The `D` rows steer the shield. Today the steering moves only a right-hand weapon (slice 2).

```form
MOVE: Mash_Basic_ShieldStrike
HERO: mash (cross-shaped shield in the left hand, slender sword in the right hand)
KIND: basic
TARGET: one enemy
SENTENCE: She runs in behind her shield, plants, draws it back a little and drives it into the enemy in one compact blow, then is back in her place.
FEEL: protective, firm, short
REFERENCE: the owner's design for Mash, basic attack Shield Bash
MUST_READ_AS: the shield goes first; one short draw back; one compact blow that pushes the enemy
MUST_NOT: a sword cut; a wild swing; an angry face
WEAPON: cross shield: left hand the whole time; slender sword: right hand, held low, never strikes
COLOUR: cold white-blue, a touch of violet; pale dust
A | -104>-98 | ready  | none   | none    | upright | none | planted   | ease  | stands with the shield held in front on her left arm, right hand relaxed holds the sword low | Mix_Idle 0.00-0.10
A | -98>-66  | run    | body   | forward | bent    | lean | run       | even  | dashes in behind the shield, right hand loose trails the sword low | Shared_hsr_maid_FastRun
A | -66>-48  | pounce | body   | forward | air     | lean | off_floor | even  | the run ends in one flat leap behind the shield, right hand loose holds the sword low | Shared_hsr_maid_FastRun
A | -48>-22  | gather | L_hand | back    | bent    | lean | step_L    | build | lands, plants, the left shoulder turns and draws the shield back a hand's width, right hand relaxed holds the sword low | recipe
A | -22>-6   | wait   | L_hand | none    | bent    | lean | planted   | drift | still and coiled behind the shield, eyes on the enemy, right hand relaxed holds the sword low | recipe
A | -6>2     | strike | L_hand | forward | bent    | deep | step_L    | burst | the left shoulder rotates forward and drives the shield's face into the chest, right hand stays low behind her | recipe
A | 2>18     | hold   | L_hand | none    | bent    | lean | planted   | drift | holds the contact, then eases the shield back, right hand relaxed holds the sword low | recipe
A | 18>22    | vanish | body   | back    | upright | none | hidden    | even  | not seen |
A | 22>36    | ready  | none   | none    | upright | none | planted   | ease  | stands in her place, shield in front on her left arm, right hand relaxed holds the sword low | Mix_Idle 0.10-0.33
E | -104>-44 | stand   | in its idle
E | -44>-20  | notice  | head turns to her, weight goes to the back foot
E | -20>0    | brace   | guard comes up in front of the chest
E | 0>16     | skid    | the shield takes it on the chest and pushes it back on both feet
E | 16>36    | stand   | catches itself, guard down
C | 0 | L_hand | chest | hit | 0.00 | L2 | 6 | white-blue ring the width of the shield, a few silver sparks | hit_shield, a dull ring of metal
G | -104 | 0.0  | 11.5 | 0.0 | 0.0
G | -98  | 0.0  | 11.5 | 0.0 | 0.0
G | -66  | 5.0  | 11.5 | 0.0 | 0.0
G | -48  | 9.8  | 11.5 | 0.0 | 0.0
G | -6   | 9.8  | 11.5 | 0.0 | 0.0
G | 0    | 10.4 | 11.5 | 0.0 | 0.0
G | 16   | 10.4 | 11.9 | 0.0 | 0.0
G | 18   | 10.4 | 11.9 | 0.0 | 0.0
G | 22   | 0.0  | 11.8 | 0.0 | 0.0
G | 36   | 0.0  | 11.5 | 0.0 | 0.0
F | -104>36 | focused | target | level, chin a little down
H | -104>36 | grip | grip
V | -50>-36 | dust_puff steel S on hero | SMOKE | under her feet, where she lands | 0.5 m
V | 0>14    | hit_blunt steel M         | CORE  | target's chest                  | 0.75 m, a thin ring, flat like the shield
V | 1>12    | spark_shower steel S      | CORE  | the shield's edge               | 0.35 m, silver
V | 1>12    | dust_puff steel S         | SMOKE | under the enemy's feet          | 0.5 m
M | -104>0 | wide    | follow | from her side, pushes in 0.7 m during the dash | Mash left third, enemy right third, whole shield seen
M | 0>18   | wide    | shake  | small                                          | both fighters
M | 18>36  | neutral | return | smooth                                         | battle view
N | -20 | swing_heavy | the shield rushes forward
N | 0   | hit_shield  | the blow
D | -98>-48 | hair and coat tails | trails behind the run
D | 0>18    | hair and coat tails | swing forward once, then settle
D | -104>-98 | shield | carry
D | -48>-22  | shield | coil
D | -6>-3    | shield | swing in
D | -3>0     | shield | bash linear
D | 18>22    | shield | free cut
```
