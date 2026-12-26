# Move form: Jotaro_Light_Ora

Frames are 60 a second and frame 0 is the first hit. Jotaro does not move from his place: his stand, Star Platinum,
goes, hits and comes back (the `K` rows). This is our plan, made from the story; the owner's own kit replaces it.

The rush of punches ("Ora ora ora!"): five blows you can count, right and left in turn, the last the hardest.

```form
MOVE: Jotaro_Light_Ora
HERO: jotaro (bare hands, long white coat, cap; his stand Star Platinum fights for him)
KIND: light
TARGET: one enemy
SENTENCE: Jotaro stands calm; Star Platinum shoots out and beats the enemy with five quick punches, right and left in turn, then glides straight back.
FEEL: fast, relentless, sure
REFERENCE: JoJo's Bizarre Adventure, Star Platinum's "Ora ora" rush
MUST_READ_AS: Jotaro stands still; fists right and left in turn, five hits; the last one is the hardest
MUST_NOT: Jotaro running or punching; one slow blow; a long pause at the end
WEAPON: none
COLOUR: violet with a white core
A | -56>0 | ready | none | none | upright | none | planted | ease | stands calm in his place, arms down, looks at the enemy |
A | 0>40 | ready | none | none | upright | none | planted | ease | stands calm in his place, arms down, looks at the enemy |
A | 40>76 | settle | none | none | upright | none | planted | ease | stands as before |
E | -56>-24 | stand   | in its idle
E | -24>0   | brace   | sees the stand coming, guard comes up
E | 0>10    | jolt    | knocked to one side
E | 10>20   | jolt    | knocked to the other side
E | 20>30   | jolt    | knocked to one side
E | 30>40   | jolt    | knocked to the other side
E | 40>58   | skid    | the last punch pushes it back on both feet
E | 58>76   | recover | straightens, back in its place
K | -40>-6 | rush | front_of_target | 1.0 | shoots out from behind his shoulder
K | -6>5 | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on 0 x1.8 | right fist
K | 5>15 | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on 10 x1.8 | left fist
K | 15>25 | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on 20 x1.8 | right fist
K | 25>35 | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on 30 x1.8 | left fist
K | 35>52 | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on 40 x1.2 | last blow, right fist, stays out
K | 52>76 | go | home | - | glides straight back behind him
C | 0 | companion | chest | hit | 0.00 | L1 | 2 | small violet spark | saber_light_hit, short and dry
C | 10 | companion | shoulder | hit | 0.00 | L1 | 2 | small violet spark | saber_light_hit, short and dry
C | 20 | companion | chest | hit | 0.00 | L1 | 2 | small violet spark | saber_light_hit, short and dry
C | 30 | companion | shoulder | hit | 0.00 | L1 | 2 | small violet spark | saber_light_hit, short and dry
C | 40 | companion | chest | hit | 0.00 | L2 | 8 | white burst with violet rays | saber_heavy_hit, the deepest
G | -56 | 0.0 | 11.5 | 0.0 | 0.0
G | 40  | 0.0 | 11.5 | 0.0 | 0.0
G | 58  | 0.0 | 11.9 | 0.0 | 0.0
G | 76  | 0.0 | 11.5 | 0.0 | 0.0
F | -56>76 | angry | target | level
V | -40>-16 | dust_puff light S on hero | SMOKE | beside his feet as the stand leaves | 0.8 m
V | 0>9 | spark_shower_snap light S | BODY | target's chest | one spark per fist
V | 10>19 | spark_shower_snap light S | BODY | target's chest | one spark per fist
V | 20>29 | spark_shower_snap light S | BODY | target's chest | one spark per fist
V | 30>39 | spark_shower_snap light S | BODY | target's chest | one spark per fist
V | 40>56 | spark_shower_snap light M | BODY | target's chest | the last blow
M | -56>-42 | face    | cut    | still  | from the front, waist to cap: Jotaro calm, the stand at his shoulder
M | -42>-12 | target  | follow | cuts behind the stand, goes with it | the stand, then the whole enemy
M | 56>76 | neutral | return | smooth | battle view
N | -40 | swing_heavy | the stand shoots out
D | -40>0 | coat | a light sway as the stand leaves
```
