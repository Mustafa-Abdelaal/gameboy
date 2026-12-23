# Move form: Pounce_Swipes_Launch_Punch

Frames are 60 a second and frame 0 is the main hit. The words allowed in each row are in `tools/anim/check_form.py`; the rows are explained in
`docs/research/animation/results/G08-description-to-animation.md`, section 6.

```form
MOVE: Pounce_Swipes_Launch_Punch
HERO: alice (unarmed, open hands)
KIND: ultimate
TARGET: one enemy
SENTENCE: She runs low with both hands reaching out in front of her face like catching a bug, swipes twice at the head and misses, kicks the enemy into the air, jumps and punches it far away.
FEEL: wild, playful, then heavy
REFERENCE: a cat chasing a moth; ninja run with the arms in front; clips Male2_C3_Run, mydei/Ani_Skill21, Male2_E4_CrossRight, Male2_G11_RoundhouseLeadingRight, mydei/Ani_Skill01
MUST_READ_AS: hunting run, hands first; two misses by a hair; one kick up, one punch away
MUST_NOT: arms swinging in the run; closed fists before the punch; the enemy standing still during the swipes; the enemy hanging after the punch
WEAPON: none; hands claw (curl 0.3) until +18, right fist (curl 1.0) from +18
COLOUR: Alice's element row; white only on the two hits
A | -152>-138 | gather | body       | down     | deep    | deep   | planted   | build | drops low, both hands rise in front of the face, eyes between them | recipe
A | -138>-84  | run    | both_hands | forward  | bent    | deep   | run       | even  | three steps, hands held 0.45 m ahead of the face, palms facing, head still | legs Male2_C3_Run at 1.2, arms recipe
A | -84>-74   | pounce | both_hands | forward  | air     | deep   | off_floor | even  | last leap, right arm opens to the side | mydei/Ani_Skill21 leap
A | -74>-66   | land   | L_foot     | down     | bent    | lean   | step_L    | brake | left foot lands, right hand is back beside the ear | recipe
A | -66>-60   | strike | R_hand     | left_forward | bent | lean  | planted   | burst | open right palm sweeps across at head height | Male2_E4_CrossRight, hand open
A | -60>-46   | follow | R_hand     | left     | bent    | lean   | step_R    | brake | arm carries past, which winds the left arm up | same clip
A | -46>-40   | strike | L_hand     | right_forward | bent | lean | planted   | burst | open left palm sweeps back the other way | the same piece mirrored
A | -40>-26   | follow | L_hand     | right    | deep    | slight | planted   | brake | turns with the miss, sinks onto the left leg | same clip
A | -26>-14   | gather | R_foot     | back     | deep    | lean   | planted   | build | right knee folds, hips turned 40 degrees away | Male2_G11 0.85-1.05
A | -14>-6    | wait   | R_foot     | none     | deep    | lean   | planted   | drift | coiled on the left leg, chin down | same clip at speed 0.35
A | -6>2      | strike | R_foot     | up_forward | upright | back | planted   | burst | leg whips straight up under the chin, body leans away | Male2_G11 1.05-1.20
A | 2>10      | follow | R_foot     | down     | bent    | slight | planted   | brake | foot comes straight down into a crouch, eyes up | Male2_G11 1.20-1.45
A | 10>18     | gather | both_hands | down     | deep    | lean   | planted   | build | crouch, arms back, looking up at the enemy | C04_LeapIn 0-8
A | 18>34     | rise   | body       | up       | air     | back   | off_floor | rise  | leaps, right fist drawn back past the ear, left hand points at the enemy | mydei/Ani_Skill01, body stretched
A | 34>40     | strike | R_hand     | down_forward | air | lean   | off_floor | burst | fist drives through the chest, body snaps straight | mydei/Ani_Skill03_Full near 6.2
A | 40>50     | air    | R_hand     | down_forward | air | lean   | off_floor | drift | holds the finished punch, hair and skirt catch up | freeze of the same clip
A | 50>74     | fall   | body       | down     | air     | slight | off_floor | fall  | feet come under the body | recipe
A | 74>82     | land   | both_hands | down     | kneel   | lean   | planted   | brake | lands low, one hand on the floor | recipe
A | 82>112    | hold   | body       | none     | deep    | lean   | planted   | drift | crouched like a cat, watching the enemy land | recipe
A | 112>166   | home   | body       | back     | upright | none   | off_floor | ease  | hop home | C04_HopBack
E | -152>-84  | stand  | in its idle
E | -84>-70   | notice | head turns, weight goes to the back foot
E | -70>-52   | sway   | upper body leans back 25 degrees, feet stay
E | -52>-34   | duck   | knees bend, head drops 0.30 m under the palm
E | -34>0     | brace  | comes up into the kick, off balance
E | 0>24      | launch | chin first, back arched, arms and legs trail behind
E | 24>38     | hang   | almost stops, turning slowly, belly up
E | 38>65     | fly    | folded around the punch, shoots away and falls
E | 65>85     | skid   | hits the floor on its back, slides, dust
E | 85>166    | lie    | lies still, then dissolves or gets up off screen
C | -63 | R_hand | head  | miss | 0.12 | none | - | thin arc, opacity 0.4 | light whoosh
C | -43 | L_hand | head  | miss | 0.10 | none | - | thin arc, opacity 0.4 | light whoosh, higher
C | 0   | R_foot | chin  | hit  | 0.00 | L2 | - | BLUNT_HIT HEAVY, spikes up | heavy whoosh, thud, enemy grunt
C | 38  | R_hand | chest | hit  | 0.00 | L4 | - | BLUNT_HIT FINISHER, lines along the flight | 8 quiet frames, crack + boom
G | -152 | 0.0 | 6.3 | 0.0 | 0.0
G | -138 | 0.0 | 6.3 | 0.0 | 0.0
G | -84  | 3.4 | 6.3 | 0.0 | 0.0
G | -74  | 5.4 | 6.3 | 0.0 | 0.0
G | 0    | 5.4 | 6.3 | 0.0 | 0.0
G | 18   | 5.4 | 6.4 | 1.9 | 0.0
G | 34   | 5.8 | 6.4 | 2.0 | 1.6
G | 38   | 5.9 | 6.4 | 2.0 | 1.6
G | 50   | 5.9 | 8.6 | 1.6 | 1.6
G | 65   | 5.9 | 11.4 | 0.0 | 1.0
G | 74   | 5.9 | 12.1 | 0.0 | 0.0
G | 85   | 5.9 | 12.4 | 0.0 | 0.0
G | 112  | 5.9 | 12.4 | 0.0 | 0.0
G | 166  | 0.0 | 12.4 | 0.0 | 0.0
```
