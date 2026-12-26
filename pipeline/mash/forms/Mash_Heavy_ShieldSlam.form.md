# Move form: Mash_Heavy_ShieldSlam

Frames are 60 a second and frame 0 is the one big hit. Mash runs, crouches, leaps high with the shield over her head, hangs there for a moment, and comes down on one enemy with the shield's lower edge first. Then we see her face over the rim of the shield. The body language is taken from her Fate/Grand Order attack `attack_b`: the crouch, the very high leap with the shield overhead, the drop with the edge first.

Left out on purpose: in Fate/Grand Order she also does a handstand on the planted shield and jumps off it. That is a second idea after the hit, and it would hide the blow. She stays low behind the shield instead, which leaves time for her face.

For the builder:
- The shield must be in her right hand first. In the leap both hands hold it: the left hand goes to its rim.
- The shield is taller than she is. At the hit its lower edge touches the floor just in front of the enemy and its front presses the enemy down; it must not sink into the floor.
- The face shot: the shield must stand lower or to her right, so that it does not hide her mouth and eyes. Her fringe covers her right eye, so film her straight from the front.
- Voice: her skin already plays "Just, FALL!" (`mash_vo_heavy`) for this move; it belongs on the drop, about frame -16. No `N` row, or it would sound twice.

```form
MOVE: Mash_Heavy_ShieldSlam
HERO: mash (huge cross-shaped shield in the right hand, held by its middle grip)
KIND: heavy
TARGET: one enemy
SENTENCE: She runs, crouches and leaps high with the shield over her head, hangs there for a breath, then brings it down on the enemy with her whole weight, and looks up over its rim, out of breath and determined.
FEEL: brave, heavy, one big blow
REFERENCE: Mash in Fate/Grand Order, attack_b; a hammer blow from a leap
MUST_READ_AS: a deep crouch and a very high leap; the shield over her head, a still moment in the air; one blow from above that presses the enemy down
MUST_NOT: two hits; a sword swing; a cruel or gloating face
WEAPON: cross shield: in the right hand the whole time, both hands on it from -52 to 30
COLOUR: cold white-blue; grey stone and dust
A | -152>-146 | ready   | none       | none         | upright | none   | planted   | ease  | stands with the shield at her right side, left hand hangs loose | Mix_Idle 0.00-0.10
A | -146>-100 | run     | body       | forward      | bent    | lean   | run       | even  | runs in, the shield close in front of her right shoulder, left hand swings loose | Shared_hsr_maid_FastRun
A | -100>-76  | gather  | body       | down         | deep    | deep   | step_R    | build | sinks into a deep crouch, the shield swings back behind her, left hand hangs loose near the floor | HSR_Saber_LowReady 0.00-0.28
A | -76>-52   | rise    | body       | up_forward   | air     | slight | off_floor | rise  | leaps high and forward, the shield swings up over her head, left hand rests on its rim | ual2/NinjaJump_Start 0.10-0.50
A | -52>-24   | gather  | R_hand     | up           | air     | back   | off_floor | build | at the top, knees drawn up, the shield tips back behind her head, left hand rests on its rim | aml_minion02/Ani_Skill02 1.50-1.62
A | -24>-6    | wait    | R_hand     | none         | air     | back   | off_floor | drift | hangs still with the shield over her head as she starts to fall, left hand rests on its rim | aml_minion02/Ani_Skill02 1.62-1.66
A | -6>2      | strike  | R_hand     | down_forward | deep    | deep   | off_floor | burst | body folds, the right arm brings the shield down, left hand rests on its rim | ual2/OverhandThrow 0.32-0.45
A | 2>30      | hold    | none       | none         | deep    | deep   | planted   | drift | stays low behind the shield, its lower edge on the floor, left hand rests on its rim | ual2/OverhandThrow 0.45-0.82
A | 30>62     | hold    | none       | none         | deep    | slight | planted   | drift | lifts her head and looks over the rim, breathing out, left hand rests on its rim | stock/Stock_Sword_And_Shield_Block_Idle 0.00-0.53
A | 62>66     | vanish  | body       | back         | upright | none   | hidden    | even  | not seen |
A | 66>74     | ready   | none       | none         | upright | none   | planted   | ease  | stands in her place, shield at her right side, left hand hangs loose | Mix_Idle 0.10-0.23
E | -152>-106 | stand   | in its idle
E | -106>-82  | notice  | head turns to her, weight goes to the back foot
E | -82>-56   | stand   | looks at the crouching hero
E | -56>-30   | notice  | tips its head back and looks up
E | -30>0     | brace   | arms up over the head, too late
E | 0>14      | jolt    | pressed down, knees fold under the blow
E | 14>50     | stagger | reels back, bent over, two heavy steps
E | 50>74     | recover | straightens and returns to its place
C | 0 | R_hand | chest | hit | 0.00 | L3 | 14 | big white-blue flash, the floor cracks | hit_heavy_body and hit_shield, deep metal and stone
G | -152 | 0.0  | 11.5 | 0.0 | 0.0
G | -146 | 0.0  | 11.5 | 0.0 | 0.0
G | -100 | 5.2  | 11.5 | 0.0 | 0.0
G | -76  | 5.2  | 11.5 | 0.0 | 0.0
G | -52  | 8.6  | 11.5 | 0.0 | 1.8
G | -30  | 9.8  | 11.5 | 0.0 | 2.0
G | -6   | 10.5 | 11.5 | 0.0 | 1.0
G | 0    | 10.6 | 11.5 | 0.0 | 0.0
G | 14   | 10.6 | 11.6 | 0.0 | 0.0
G | 50   | 10.6 | 12.3 | 0.0 | 0.0
G | 62   | 10.6 | 12.0 | 0.0 | 0.0
G | 66   | 0.0  | 11.9 | 0.0 | 0.0
G | 74   | 0.0  | 11.5 | 0.0 | 0.0
F | -152>30 | focused | target | on the enemy, chin down in the leap
F | 30>74   | determined | target | lifted, looks over the rim of the shield
H | -152>-76 | grip | relaxed
H | -76>62   | grip | open
H | 62>74    | grip | relaxed
V | -78>-60 | dust_puff steel M on hero | SMOKE | under her feet, where she leaps | 0.8 m, a ring of dust
V | -10>2   | air_streaks steel L on hero | BODY | round the falling shield      | the air tears past it
V | 0>18    | hit_blunt steel L down    | CORE  | target's chest                  | 1.8 m
V | 0>30    | ground_slam steel L       | CORE  | the floor under the shield's edge | 2.5 m
V | 0>74    | ground_crack steel L      | ROCK  | the floor under the shield's edge | 2.5 m
V | 1>61    | spark_shower steel M      | CORE  | the shield's edge               | white-blue sparks
M | -152>-76 | low_wide | follow | small, stays low      | both fighters
M | -76>-6   | wide     | follow | goes up with her      | hero and enemy
M | 30>62    | face     | cut    | still, close-up       | straight from the front: her face over the rim of the shield
M | 62>74    | neutral  | return | smooth                | battle view
N | -76 | swing                   | she leaps
N | -10 | swing_heavy             | the shield comes down
N | 0   | hit_heavy_body          | the slam
N | 2   | hit_shield              | the ring of the shield on top
N | 8   | mydei_layer_heavy_stone | the floor gives way
D | -146>-100 | hair and coat tails | trails behind the run
D | -76>-6    | hair and coat tails | lift in the leap, stream upward in the fall
D | 0>40      | hair and coat tails | drop, then one swing
D | -146>-138 | shield | carry
D | -100>-76 | shield | coil in_out
D | -68>-52 | shield | lift
D | -40>-24 | shield | high
D | -6>-2 | shield | chop in
D | -2>0 | shield | planted linear
D | 20>32 | shield | peek
D | 62>64 | shield | free cut
```
