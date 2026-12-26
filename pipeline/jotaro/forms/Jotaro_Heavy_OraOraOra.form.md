# Jotaro, heavy: ORA ORA ORA!

Frames are 60 a second and frame 0 is the last, big punch. 3.5 seconds and a bit. Jotaro stays in his place; the `K` rows are Star Platinum.
Source: the owner's design, section 4, with the frames of section 7 (ten hits between -48 and -1, the big one at 0).
Replaces `Jotaro_Heavy_OraUppercut` (made up by Claude: one uppercut).

**In plain words:** the stand appears, goes over, pulls both fists back and waits. Then ten punches in a flurry, a sudden stop, and one enormous straight right.

**Where the design is silent, or our game wins**
- It costs 1 skill point, not 2.
- The crossing of the 11.5 metres isn't described ("steps forward"). It starts 24 frames earlier than the design (-144 instead of -120) so that the stand can appear, cross and wind up one after the other.
- Ten hits and the draw-back of the last fist both have to fit before 0, so the punches come 4 frames apart (-48 to -12) and the fist is drawn back from -11. You see a flurry with right and left in turn, you can't count ten. If it looks like flicker at normal speed, the cure is a longer flurry (8 frames apart, from -84, as section 4 had it): the owner decides that.

**Needs first:** slice 1 (stand hidden until called) and slice 6 (many quick hits and then one after a pause) in `docs/plans/jotaro-moves.md`.
**The checker refuses it for now:** the FAIL lines are all the same one, "needs 0.17 s (10 frames)" for a punch of the flurry. It has no word yet for many hits that are meant as one flurry (slice 6). Nothing else fails.
**Body:** works on the Part 4 and the Part 3 model.
**Voice, not recorded yet (no `N` rows):** Star Platinum's Japanese オラオラオラ ("Ora ora ora!") from -48, growing, cut off dead at -11; one last オラァ ("Ora!") at 0.
**Sounds still missing:** the stand appearing and leaving, a low tense tone at -72 and -11.

```form
MOVE: Jotaro_Heavy_OraOraOra
HERO: jotaro (bare hands, long coat, cap; his stand Star Platinum fights for him)
KIND: heavy
TARGET: one enemy
SENTENCE: Star Platinum appears beside a calm Jotaro, goes to the enemy, pulls both fists back, beats it with ten fast punches, right and left in turn, stops dead, and ends it with one huge straight right.
FEEL: tense, then overwhelming, then cold and still
REFERENCE: Star Platinum's "Ora ora" rush in Stardust Crusaders; the owner's design, section 4
MUST_READ_AS: both fists go back and wait; a flurry of right and left fists; a sudden stop, then one far bigger straight right
MUST_NOT: an uppercut; Jotaro punching; the stand sliding about during the flurry; a red flash; a victory pose
WEAPON: none
COLOUR: white with a dark outline; purple-blue at the edges
A | -144>-108 | ready | none | none | upright | none | planted | ease  | his shoulders square up as the stand appears, head slightly lowered; both hands hang loose |
A | -108>-48  | hold  | none | none | upright | none | planted | drift | stands still, eyes locked on the enemy; both hands hang loose |
A | -48>0     | hold  | none | none | upright | none | planted | drift | does not move while the stand punches; both hands hang loose |
A | 0>60      | hold  | none | none | upright | none | planted | drift | still, looks at what is left; both hands hang loose |
A | 60>90     | ready | none | none | upright | none | planted | ease  | his normal stand, coat settles; both hands hang loose |
E | -144>-108 | stand   | in its idle
E | -108>-78  | notice  | sees the stand come, weight goes back
E | -78>-48   | brace   | sees both fists go back, guard comes up
E | -48>-44 | jolt | the chest jerks under punch 1, feet stay
E | -44>-40 | jolt | the chest jerks under punch 2, feet stay
E | -40>-36 | jolt | the chest jerks under punch 3, feet stay
E | -36>-32 | jolt | the chest jerks under punch 4, feet stay
E | -32>-28 | jolt | the chest jerks under punch 5, feet stay
E | -28>-24 | jolt | the chest jerks under punch 6, feet stay
E | -24>-20 | jolt | the chest jerks under punch 7, feet stay
E | -20>-16 | jolt | the chest jerks under punch 8, feet stay
E | -16>-12 | jolt | the chest jerks under punch 9, feet stay
E | -12>0 | jolt | the tenth punch; hangs there, bent, off balance
E | 0>30      | skid    | the big one: thrown back on both feet, bent over the blow (a boss: only the chest is thrown back)
E | 30>66     | recover | straightens slowly, back in its place
E | 66>90     | stand   | in its idle
K | -144>-108 | stay | home | - | comes out of the air beside and a little behind Jotaro, whole before it moves
K | -108>-80  | rush | front_of_target | 1.0 | past his shoulder to the enemy, fists up, lands in a wide firm stance
K | -80>-51   | stay | front_of_target | 1.0 clip Punch_Cross x0.15 | both fists pull back, shoulders tense, weight on the rear foot
K | -51>-47 | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -48 x5 | punch 1, right fist, short and straight
K | -47>-43 | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -44 x4 | punch 2, left fist, short and straight
K | -43>-39 | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -40 x5 | punch 3, right fist, short and straight
K | -39>-35 | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -36 x4 | punch 4, left fist, short and straight
K | -35>-31 | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -32 x5 | punch 5, right fist, short and straight
K | -31>-27 | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -28 x4 | punch 6, left fist, short and straight
K | -27>-23 | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -24 x5 | punch 7, right fist, short and straight
K | -23>-19 | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -20 x4 | punch 8, left fist, short and straight
K | -19>-15 | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -16 x5 | punch 9, right fist, short and straight
K | -15>-11 | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -12 x4 | punch 10, left fist, short and straight
K | -11>-6    | stay | front_of_target | 1.0 clip Punch_Cross x0.15 | the flurry stops dead; right arm all the way back
K | -6>42     | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on 0 x2.5 | the last punch, straight right, whole body behind it; the arm stays out
K | 42>72     | go   | home | - | draws back beside Jotaro and fades
K | 72>90     | stay | home | - | gone
C | -48 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.6 m | hit_heavy_body, short and dry
C | -44 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.7 m | hit_heavy_body, short and dry
C | -40 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.8 m | hit_heavy_body, short and dry
C | -36 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.6 m | hit_heavy_body, short and dry
C | -32 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.7 m | hit_heavy_body, short and dry
C | -28 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.8 m | hit_heavy_body, short and dry
C | -24 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.6 m | hit_heavy_body, short and dry
C | -20 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.7 m | hit_heavy_body, short and dry
C | -16 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.8 m | hit_heavy_body, short and dry
C | -12 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.6 m | hit_heavy_body, short and dry
C | 0 | companion | chest | hit | 0.00 | L3 | 2 | white burst with a dark outline and purple-blue edge, 1.8 m, brief white light, never red | hit_heavy with a deep bass under it
G | -144 | 0.0 | 11.5 | 0.0 | 0.0
G | 0    | 0.0 | 11.5 | 0.0 | 0.0
G | 30   | 0.0 | 13.0 | 0.0 | 0.0
G | 66   | 0.0 | 11.5 | 0.0 | 0.0
G | 90   | 0.0 | 11.5 | 0.0 | 0.0
F | -144>90 | focused | target | slightly lowered, stern, the same before and after
V | -48>-8 | hit_blunt light S | CORE | target's chest | one 0.6 to 0.8 m burst per punch, dark outline (missing)
V | -2>12  | hit_burst light L | CORE | target's chest | 1.8 m, dark outline and purple-blue edge (missing)
V | 0>30   | dust_puff light M | SMOKE | floor under the enemy | small
M | -144>-108 | shoulder | push   | slow | Jotaro and the stand appearing, the enemy beyond
M | -108>8    | target   | follow | goes over with the stand, stops with it, then still, no cut | the stand and the whole enemy
M | 8>42      | target   | pull   | a little | the outstretched arm and the enemy pushed back
M | 60>90     | neutral  | return | smooth | battle view
N | -6 | swing_heavy | the big fist comes
D | -136>-90 | coat | a light sway as the stand appears and leaves
D | 0>40     | coat | one push of air from the last punch, then settles
```
