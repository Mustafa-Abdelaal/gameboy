# Jotaro, light: Star Platinum Strike

Frames are 60 a second and frame 0 is the first hit. 3 seconds, as designed. Jotaro stays in his place; the `K` rows are Star Platinum.
Source: the owner's design, section 3, with the length of section 7.
Replaces `Jotaro_Light_Ora` (made up by Claude: five hits and "Ora").

**In plain words:** the stand appears beside him, goes to the enemy, lands three exact punches you can count (right, left, right), and is gone.

**Where the design is silent, or our game wins**
- The design never says how the stand crosses the 11.5 metres. It glides over fast (-72 to -40) after it has fully appeared.
- The design starts at -84 and ends at +95. Our lights must end 36 frames after the last hit, so it ends at 72. The 24 frames saved went to the front, for the crossing: still 180 frames.
- Hits stay at 0, 18 and 36.

**Needs first:** the stand hidden until a move calls it (slice 1 in `docs/plans/jotaro-moves.md`). Today it stands beside him all fight.
**Body:** works on the Part 4 and the Part 3 model; Star Platinum is the Part 3 one already.
**Voice:** none, no ORA. **Sounds still missing:** the stand appearing (low) and leaving (the same backwards); body punches in three depths.
**Look at first:** the pose before the first punch is the opening of `Punch_Cross` played very slowly. If the fist isn't drawn back in it, the stand needs its own guard clip.

```form
MOVE: Jotaro_Light_StarPlatinumStrike
HERO: jotaro (bare hands, long coat, cap; his stand Star Platinum fights for him)
KIND: light
TARGET: one enemy
SENTENCE: Star Platinum appears at the shoulder of a calm Jotaro, goes to the enemy and lands three separate punches, right, left, and the hardest with the right, then fades away.
FEEL: calm, exact, controlled
REFERENCE: Star Platinum's ordinary punches against DIO in Stardust Crusaders; the owner's design, section 3
MUST_READ_AS: the stand appears beside Jotaro, who doesn't move; three punches you can count, right, left, right; the third is the hardest
MUST_NOT: a flurry; a shout; Jotaro punching or waving the stand on; an aura or lightning
WEAPON: none
COLOUR: white with a dark outline; a little purple-blue on the third hit
A | -108>-72 | ready | none | none | upright | none | planted | ease  | stands a little turned, head slightly lowered, only his shoulders square up a little; both hands hang loose |
A | -72>0    | hold  | none | none | upright | none | planted | drift | stands still, eyes on the enemy; both hands hang loose |
A | 0>48     | hold  | none | none | upright | none | planted | drift | stands still, eyes on the enemy; both hands hang loose |
A | 48>72    | ready | none | none | upright | none | planted | ease  | his normal stand; both hands hang loose |
E | -108>-72 | stand   | in its idle
E | -72>-42  | notice  | sees the stand come, weight goes back
E | -42>0    | brace   | guard comes up, leans away
E | 0>18     | jolt    | the upper body is knocked back a little
E | 18>36    | jolt    | knocked to the other side, a little further
E | 36>54    | skid    | the strongest one: staggers back on both feet
E | 54>72    | recover | straightens, back in its place
K | -108>-72 | stay | home | - | comes out of the air beside and a little behind Jotaro: head and chest first, then arms, then legs
K | -72>-40  | rush | front_of_target | 1.0 | glides past his shoulder to the enemy, fists come up
K | -40>-8   | stay | front_of_target | 1.0 clip Punch_Cross x0.15 | weight forward, right shoulder back a little, right fist ready
K | -8>9     | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on 0 x2 | first punch, right fist, straight to the upper chest
K | 9>25     | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on 18 x1.4 | second punch, left fist
K | 25>48    | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on 36 x1.5 | third punch, right fist, drawn back further, the fist stays out for a moment
K | 48>72    | go   | home | - | draws back and fades out completely
C | 0  | companion | chest | hit | 0.00 | L1 | 2 | white burst with a dark outline, 0.7 m | hit_heavy_body, firm
C | 18 | companion | chest | hit | 0.00 | L1 | 2 | white burst with a dark outline, 0.75 m | hit_heavy_body, a little deeper
C | 36 | companion | chest | hit | 0.00 | L2 | 6 | white burst with a dark outline and a purple-blue edge, 1 m | hit_heavy, the deepest
G | -108 | 0.0 | 11.5 | 0.0 | 0.0
G | 36   | 0.0 | 11.5 | 0.0 | 0.0
G | 54   | 0.0 | 12.0 | 0.0 | 0.0
G | 72   | 0.0 | 11.5 | 0.0 | 0.0
F | -108>72 | focused | target | slightly lowered, stern
V | 0>12  | hit_blunt light S | CORE | target's chest | 0.7 m, dark outline (missing)
V | 18>30 | hit_blunt light S | CORE | target's chest | 0.75 m
V | 36>52 | hit_blunt light M | CORE | target's chest | 1 m, purple-blue edge (missing)
M | -108>-72 | shoulder | push   | slow | Jotaro, the stand appearing beside him, the enemy beyond
M | -72>18   | target   | follow | goes over with the stand, stops with it, then still | the stand and the whole enemy
M | 18>48    | target   | push   | very small and slow | the same picture, a little tighter
M | 48>72    | neutral  | return | smooth | battle view
D | -100>-60 | coat | a light sway as the stand appears and leaves his side
```
