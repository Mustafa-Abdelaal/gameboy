# Move form: Jotaro_Basic_StarPlatinum

Frames are 60 a second and frame 0 is the first hit. Jotaro does not move from his place: his stand, Star Platinum,
goes, hits and comes back (the `K` rows). This is our plan, made from the story; the owner's own kit replaces it.

One straight punch, the stand's plainest attack: fast, exact, one blow.

```form
MOVE: Jotaro_Basic_StarPlatinum
HERO: jotaro (bare hands, long white coat, cap; his stand Star Platinum fights for him)
KIND: basic
TARGET: one enemy
SENTENCE: Jotaro stands calm; Star Platinum shoots out from behind him, lands one straight right punch and glides back.
FEEL: calm, exact, hard
REFERENCE: JoJo's Bizarre Adventure, Star Platinum's single straight punch
MUST_READ_AS: Jotaro stands still; Star Platinum flies to the enemy; one straight right punch
MUST_NOT: Jotaro running or punching; more than one blow
WEAPON: none
COLOUR: violet with a white core
A | -60>0 | ready | none | none | upright | none | planted | ease | stands calm in his place, arms down, looks at the enemy |
A | 0>36 | settle | none | none | upright | none | planted | ease | stands as before |
E | -60>-24 | stand   | in its idle
E | -24>0   | brace   | sees the stand coming, guard comes up
E | 0>18    | skid    | the punch pushes it back on both feet
E | 18>36   | recover | straightens, back in its place
K | -44>-10 | rush | front_of_target | 1.0 | shoots out from behind his shoulder
K | -10>12  | stay | front_of_target | 1.0 clip Punch_Cross hit 8 | one straight right punch, fist stays out
K | 12>36   | go   | home | - | glides back behind him
C | 0 | companion | chest | hit | 0.00 | L2 | 7 | white burst with violet rays | saber_heavy_hit, one deep dry blow
G | -60 | 0.0 | 11.5 | 0.0 | 0.0
G | 0   | 0.0 | 11.5 | 0.0 | 0.0
G | 18  | 0.0 | 11.9 | 0.0 | 0.0
G | 36  | 0.0 | 11.5 | 0.0 | 0.0
F | -60>36 | focused | target | level
V | -44>-20 | dust_puff light S on hero | SMOKE | beside his feet as the stand leaves | 0.8 m
V | 0>14    | spark_shower_snap light M | BODY | target's chest | one burst at the fist
M | -60>-44 | face    | cut    | still  | from the front, waist to cap: Jotaro calm, the stand at his shoulder
M | -44>-14 | target  | follow | cuts behind the stand, goes with it | the stand, then the whole enemy
M | 16>36 | neutral | return | smooth | battle view
N | -44 | swing_heavy | the stand shoots out
D | -44>0 | coat | a light sway as the stand leaves
```
