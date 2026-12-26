# Move form: Mash_Light_ShieldFlurry

Frames are 60 a second and frame 0 is the first of four hits. Mash runs in and hits one enemy four times with the shield, each time from another side so the four can be told apart: a push, a turn like a wheel, a rise from below, and one from above. The last blow ends with the shield standing on the floor in front of her: "here I am, hit me". That pose is the taunt (the enemy must now attack her). The body language is taken from her Fate/Grand Order attack `attack_q`: a low dive behind the shield, then the shield rolls over while she stays low.

Choices made:
- The blows are 24 frames apart (0.4 s). Much closer and the turning shield would only be a blur.
- The taunt is the end pose of the fourth blow, not a gesture of its own. A light must be over about half a second after its last hit.

For the builder:
- The shield must be in her right hand first. Each blow is the shield turning at the wrist while her body stays low; keep both feet where they are between the blows.
- All four hits touch with the front or the rim of the shield. The form calls that `R_hand`.
- The found clips are sword clips for the right hand. Look at the first pictures: the shield must not cut through her own head or legs when it rolls.
- Voice: "Yaaaaaa!" fits over the first blows, "Shield effect initiated." on the end pose. Her skin already plays both (`mash_vo_light`, `mash_vo_taunt`), so there are no `N` rows for them.

```form
MOVE: Mash_Light_ShieldFlurry
HERO: mash (huge cross-shaped shield in the right hand, held by its middle grip)
KIND: light
TARGET: one enemy
SENTENCE: She dives in low behind her shield and hits four times without stepping back, push, wheel, rise and drop, and the last one leaves the shield standing in front of her like a wall that dares the enemy to come.
FEEL: brave, quick, forceful
REFERENCE: Mash in Fate/Grand Order, attack_q
MUST_READ_AS: four separate blows with the shield, each from another side; the last one from above is the strongest; the shield stands in front of her and she looks over it at the enemy
MUST_NOT: a blur of small hits; a mocking gesture; a look at the camera at the end
WEAPON: cross shield: in the right hand the whole time, its lower edge on the floor from the last hit on
COLOUR: cold white-blue
A | -106>-98 | ready  | none   | none         | upright | none   | planted   | ease  | stands with the shield at her right side, left hand hangs loose | Mix_Idle 0.00-0.13
A | -98>-66  | run    | body   | forward      | bent    | lean   | run       | even  | runs in, the shield close in front of her right shoulder, left hand swings loose | Shared_hsr_maid_FastRun
A | -66>-48  | pounce | body   | forward      | air     | lean   | off_floor | even  | dives the last metres flat behind the shield, left hand loose by her side | Shared_hsr_maid_FastRun
A | -48>-22  | gather | R_hand | back         | deep    | lean   | step_R    | build | lands low, the shield goes back beside her right hip, left hand hangs loose | custom/HeavySlash 0.45-0.53
A | -22>-4   | wait   | R_hand | none         | deep    | lean   | planted   | drift | coiled behind the shield, eyes on the enemy, left hand hangs loose | custom/HeavySlash 0.53-0.65
A | -4>2     | strike | body | forward      | deep    | deep   | step_R    | burst | first blow: pushes the shield flat into the chest, left hand loose behind her | ual2/Shield_Dash 0.05-0.15
A | 2>22   | gather | R_hand | right | deep | lean | planted | build | the shield rolls over like a wheel to her right side, she stays low, left hand hangs loose | ual2/Sword_Dash 0.02-0.12
A | 22>26  | strike | R_hand | left | deep | lean | planted | burst | second blow: the rim swings across from her right to her left, left hand hangs loose | ual2/Sword_Dash 0.12-0.18
A | 26>46   | gather | R_hand | down_forward | deep | lean | planted | build | the shield sinks beside her left knee, eyes on the enemy, left hand hangs loose | ual2/Sword_Dash 0.18-0.35
A | 46>50  | strike | R_hand | up_forward | deep | lean | planted | burst | third blow: the rim comes up from below under the chest, left hand hangs loose | ual2/Sword_Dash 0.35-0.42
A | 50>70   | gather | R_hand | up | bent | slight | planted | build | the shield is over her head now, body stretched, left hand rests on its rim | ual2/OverhandThrow 0.10-0.38
A | 70>74  | strike | R_hand | down_forward | deep | lean | planted | burst | fourth blow: she drops with all her weight, the shield comes down on the enemy and its lower edge hits the floor, left hand rests on its rim | ual2/OverhandThrow 0.38-0.45
A | 74>90  | hold   | none   | none | deep | slight | step_L  | drift | braced behind the standing shield, looks over its edge straight at the enemy, left hand rests on its rim | stock/Stock_Sword_And_Shield_Block_Idle 0.00-0.27
A | 90>94 | vanish | body   | back | upright | none | hidden | even | not seen |
A | 94>100 | ready  | none   | none | upright | none | planted | ease | stands in her place, shield at her right side, left hand hangs loose | Mix_Idle 0.10-0.20
E | -106>-42 | stand  | in its idle
E | -42>-20  | notice | head turns to her, weight goes to the back foot
E | -20>0    | brace  | guard comes up in front of the chest
E | 0>24     | jolt   | chest pushed back, the guard breaks open
E | 24>48    | jolt   | the upper body is knocked round to one side
E | 48>72    | jolt   | chin and chest go up
E | 72>88    | skid   | pressed down and pushed back on both feet
E | 88>100   | stand  | catches itself and glares at her
C | 0 | body | chest | hit | 0.00 | L1 | 4 | short white-blue flash, straight ahead | hit_light, dull metal
C | 24 | R_hand | shoulder | hit | 0.00 | L1 | 4 | flat flash, sideways | hit_light, a little higher
C | 48 | R_hand | chest | hit | 0.00 | L1 | 4 | small flash, upward | hit_light, higher again
C | 72 | R_hand | chest | hit | 0.00 | L2 | 8 | wide white-blue flash and dust from the floor | hit_shield, the deepest one
G | -106 | 0.0 | 11.5 | 0.0 | 0.0
G | -98 | 0.0 | 11.5 | 0.0 | 0.0
G | -66 | 5.0 | 11.5 | 0.0 | 0.0
G | -48 | 9.9 | 11.5 | 0.0 | 0.0
G | -4 | 9.9 | 11.5 | 0.0 | 0.0
G | 0 | 10.4 | 11.5 | 0.0 | 0.0
G | 72 | 10.4 | 11.5 | 0.0 | 0.0
G | 88 | 10.4 | 11.9 | 0.0 | 0.0
G | 90 | 10.4 | 11.9 | 0.0 | 0.0
G | 94 | 0.0 | 11.8 | 0.0 | 0.0
G | 100 | 0.0 | 11.5 | 0.0 | 0.0
F | -106>100 | focused | target | level, chin a little down
H | -106>100 | grip | relaxed
V | -50>-36 | dust_puff steel S on hero | SMOKE | under her feet, where she lands | 0.5 m
V | 0>12    | hit_blunt steel S | CORE | target's chest | 0.8 m, straight ahead
V | 20>32 | slash_arc steel M across_rl | CORE | the path of the rim | 1.4 m, flat
V | 44>56 | slash_arc steel M up | CORE | the path of the rim | 1.4 m, upward
V | 72>88 | hit_blunt steel L down | CORE | target's chest | 1.8 m, the biggest of the four
V | 72>88 | dust_puff steel M on hero | SMOKE | where the lower edge of the shield hits the floor | 0.9 m
V | 76>90 | aura steel M on hero | BODY | round her and the shield | the taunt: a short blue glow
M | -106>-44 | wide | follow | runs along beside her | both fighters
M | -44>84 | low_wide | cut | still | from the side: both fighters, head to feet, all four blows in one picture
M | 84>100 | neutral | return | smooth | battle view
N | -4 | swing_heavy | the first push
N | 0 | hit_light | first hit
N | 20 | swing | the wheel
N | 24 | hit_light | second hit
N | 44 | swing | the rise
N | 48 | hit_light | third hit
N | 68 | swing_heavy | the drop
N | 72 | hit_shield | fourth hit
N | 76 | status_apply | the taunt glow
D | -98>-48 | hair and coat tails | trails behind the run
D | 0>90 | hair and coat tails | one swing with each blow
D | -104>-94 | shield | carry
D | -54>-36 | shield | coil
D | -8>-4 | shield | swing in
D | -4>0 | shield | bash linear
D | 3>14 | shield | wheel_back
D | 16>20 | shield | wheel_swing in
D | 20>24 | shield | wheel_hit linear
D | 27>40 | shield | low
D | 44>48 | shield | rise in
D | 51>66 | shield | overhead
D | 68>72 | shield | planted in
D | 90>92 | shield | free cut
```
