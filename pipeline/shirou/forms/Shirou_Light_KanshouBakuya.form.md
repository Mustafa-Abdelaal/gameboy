# Move form: Shirou_Light_KanshouBakuya

Frames are 60 a second and frame 0 is the (first) hit. Built from the owner's design
(docs/handoffs/2026-12-26-owner-review/shirou-output-2.md, with -1 where 2 is silent). Plan and open points:
docs/plans/shirou-moves.md. Retires the old four forms in this folder (listed there).

Light (unlocked by Trace On). Three hits at 0, 27 and 54. Voice: a short effort only, no line. Music: EMIYA carries on.
The design's way back and dismissal (+73 to +135) is cut to our rule (a light is over 36 frames after its last hit).

```form
MOVE: Shirou_Light_KanshouBakuya
HERO: shirou
KIND: light
TARGET: one enemy
SENTENCE: After Trace On: he drops low, the black and white short swords form in his hands, he rushes in and cuts with one, then the other, then crosses both, and is back in his place with empty hands.
FEEL: determined, direct, aggressive, economical
REFERENCE: Fate/stay night: Unlimited Blade Works, Shirou's Kanshou and Bakuya
MUST_READ_AS: two short swords appear in his hands; right cut then left cut; a crossed finishing cut
MUST_NOT: a spin or flip; swords flying to him; Archer's polished routine; a long line; lingering close-up
WEAPON: traced_pair: white blade in the right hand, black blade in the left hand
COLOUR: steel and white-blue trails, warm circuits
A | -162>-142 | ready | none | none | bent | lean | planted | ease | lowers his centre and leans forward, gaze locked on the enemy, both hands empty |
A | -142>-108 | cast | both_hands | none | bent | lean | planted | ease | both hands close on nothing and the two short swords draw themselves in them | recipe
A | -108>-41 | run | body | forward | bent | deep | run | even | rushes in, both blades held back by his hips | Shared_hsr_male_FastRun
A | -41>-21 | gather | R_hand | back | bent | lean | step_L | build | plants the front foot, right blade drawn back; left blade held in front of his chest | find
A | -21>-6 | wait | R_hand | none | bent | lean | planted | drift | holds the right blade cocked; left blade held in front | find
A | -6>2 | strike | R_hand | down_forward | bent | deep | step_L | burst | a fast cut with the right blade; left blade stays in front | find
A | 2>10 | follow | R_hand | down | bent | deep | planted | brake | the right arm carries through low; left blade cocked at his left side | find
A | 10>18 | gather | L_hand | back | bent | lean | planted | build | torso turns into the second cut, left blade drawn back; right blade low | find
A | 18>24 | wait | L_hand | none | bent | lean | planted | drift | holds the left blade cocked; right blade low | find
A | 24>32 | strike | L_hand | down_forward | bent | deep | step_R | burst | a fast cut with the left blade the other way; right blade low | find
A | 32>38 | follow | L_hand | down | bent | lean | planted | brake | torso winds into the finish, arms start to cross | find
A | 38>46 | gather | both_hands | up | bent | slight | planted | build | both blades raised and crossing before his chest | find
A | 46>52 | wait | both_hands | none | bent | slight | planted | drift | holds the crossed blades | find
A | 52>60 | strike | both_hands | down_forward | deep | deep | step_L | burst | slashes both blades outward in one cross cut | find
A | 60>72 | hold | both_hands | none | deep | deep | planted | drift | stays in the finish, both blades low and wide | find
A | 72>76 | vanish | body | back | upright | none | hidden | even | not seen |
A | 76>90 | ready | none | none | bent | slight | planted | ease | stands in his place in the traced idle, hands empty |
E | -162>-96 | stand | in its idle
E | -96>-70 | notice | sees the swords
E | -70>-12 | brace | watches him rush in, guard up
E | -12>0 | stand | holds its guard
E | 0>27 | jolt | brief flinch
E | 27>54 | jolt | second flinch
E | 54>70 | skid | the strongest hit pushes it back
E | 70>90 | recover | straightens, back in its place
C | 0 | R_hand | chest | hit | 0.00 | L1 | - | one thin slash line and sparks | saber_light_hit, no swing sound
C | 27 | L_hand | chest | hit | 0.00 | L1 | - | one thin line the other way | saber_light_hit
C | 54 | both_hands | chest | hit | 0.00 | L3 | - | crossed slash, short freeze | saber_heavy_hit
G | -162 | 0.0 | 11.5 | 0.0 | 0.0
G | -108 | 0.0 | 11.5 | 0.0 | 0.0
G | -41 | 10.4 | 11.5 | 0.0 | 0.0
G | -21 | 10.6 | 11.5 | 0.0 | 0.0
G | -6 | 10.6 | 11.5 | 0.0 | 0.0
G | 0 | 10.6 | 11.5 | 0.0 | 0.0
G | 54 | 10.6 | 11.7 | 0.0 | 0.0
G | 72 | 10.6 | 12.4 | 0.0 | 0.0
G | 76 | 0.0 | 12.3 | 0.0 | 0.0
G | 90 | 0.0 | 11.5 | 0.0 | 0.0
F | -162>90 | focused | target | level
H | -162>90 | grip | grip
V | -140>-118 | charge_gather steel S | CORE | each hand | the two projections, 0.4 m
V | -6>6 | blade_trail steel S | CORE | along the white blade | thin
V | 0>12 | slash_arc steel S down_left | CORE | target's chest | 1.0 m
V | 27>39 | slash_arc steel S down_right | CORE | target's chest | 1.0 m
V | 54>70 | slash_arc steel M down_left | CORE | target's chest | 1.5 m, crossed with the next
V | 54>70 | slash_arc steel M down_right | CORE | target's chest | 1.5 m
M | -162>70 | wide | follow | smooth | hero left, enemy right, tracks the rush, small jolt each hit, the last bigger
M | 70>90 | neutral | return | smooth | battle view
N | -136 | layer_lattice_chime | first sword formed
N | -124 | layer_lattice_chime | second sword formed
N | -5 | swing | first cut
N | 23 | swing | second cut
N | 51 | swing_heavy | cross cut
D | -142>-108 | blades | traced
D | -108>-41 | hair and coat | blown back by the run
D | 56>80 | hair and coat | one soft swing
D | 68>78 | blades | fades
X | hits | owner's design: hits at frames 0, 27 and 54
```
