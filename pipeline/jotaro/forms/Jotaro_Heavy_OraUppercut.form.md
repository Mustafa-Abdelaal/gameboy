# Move form: Jotaro_Heavy_OraUppercut

Frames are 60 a second and frame 0 is the first hit. Jotaro does not move from his place: his stand, Star Platinum,
goes, hits and comes back (the `K` rows). This is our plan, made from the story; the owner's own kit replaces it.

One big uppercut that throws the enemy up and back.

```form
MOVE: Jotaro_Heavy_OraUppercut
HERO: jotaro (bare hands, long white coat, cap; his stand Star Platinum fights for him)
KIND: heavy
TARGET: one enemy
SENTENCE: Jotaro stands calm; Star Platinum shoots out low, pulls his fist back for a moment and throws the enemy off its feet with one great uppercut.
FEEL: heavy, final, sure
REFERENCE: JoJo's Bizarre Adventure, the last "Ora!" of Star Platinum
MUST_READ_AS: Jotaro stands still; the stand winds up in front of the enemy; one great uppercut, the enemy leaves the floor
MUST_NOT: Jotaro running or punching; more than one blow; a quick tap
WEAPON: none
COLOUR: violet with a white core
A | -84>-30 | ready | none | none | upright | none | planted | ease | stands calm in his place, arms down, looks at the enemy |
A | -30>30 | ready | none | none | upright | none | planted | ease | stands calm in his place, arms down, looks at the enemy |
A | 30>84 | settle | none | none | upright | none | planted | ease | stands as before |
E | -84>-44 | stand   | in its idle
E | -44>0   | brace   | sees the stand coming, guard comes up
E | 0>12    | launch  | H_LAUNCH_HIGH: thrown off its feet, up and back
E | 12>32   | hang    | hangs in the air, turned over backwards
E | 32>46   | tumble  | L_BOUNCE: falls and lands on its back foot, sliding away
E | 46>64   | recover | gets up
E | 64>84   | stand   | back in its place
K | -76>-40 | rush | front_of_target | 1.0 | shoots out low from behind his shoulder
K | -40>34  | stay | front_of_target | 1.0 clip Shared_mydei_Ani_Skill01 hit 14 on 0 x0.8 | winds up, then one uppercut, fist high
K | 34>74   | go   | home | - | glides back behind him
C | 0 | companion | chin | hit | 0.00 | L3 | 12 | big white burst with violet rays | saber_heavy_hit, the deepest of the three moves
G | -84 | 0.0 | 11.5 | 0.0 | 0.0
G | 0   | 0.0 | 11.5 | 0.0 | 0.0
G | 12  | 0.0 | 12.0 | 1.6 | 0.0
G | 32  | 0.0 | 12.4 | 1.4 | 0.0
G | 46  | 0.0 | 12.7 | 0.0 | 0.0
G | 64  | 0.0 | 12.4 | 0.0 | 0.0
G | 84  | 0.0 | 11.5 | 0.0 | 0.0
F | -84>84 | angry | target | level
V | -76>-52 | dust_puff light S on hero | SMOKE | beside his feet as the stand leaves | 0.8 m
V | 0>20    | spark_shower_snap light L | BODY | target's chest | one great burst at the fist
M | -84>-60 | face    | cut    | still  | from the front, waist to cap: Jotaro calm, the stand at his shoulder
M | -60>-30 | target  | follow | cuts behind the stand, goes with it | the stand, then the whole enemy
M | 44>84 | neutral | return | smooth | battle view
N | -76 | swing_heavy | the stand shoots out
N | -8  | swing_heavy | the fist comes up
D | -76>0 | coat | a light sway as the stand leaves
```
