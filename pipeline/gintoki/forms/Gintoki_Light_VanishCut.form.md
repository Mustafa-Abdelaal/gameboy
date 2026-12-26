# Move form: Gintoki_Light_VanishCut

Frames are 60 a second and frame 0 is the first cut. Words from the owner: "a sword hero vanishes and appears behind the enemy, already cut".
Brought to today's rules on 2026-12-24: three cuts instead of one (they open one after the other while he stands still, the last one biggest), the real distance in battle (11.5 m), his face at the start, idle again half a second after the last cut.
The move ends at frame 50: 28 frames after the last cut, plus its 8 frames of freeze, is the 36 the owner allows.

For the builder:
- The three cuts come from no blade: he stands behind the enemy, so `watch` says NOT ASKED for "the blade touches". Never move him closer to fix that.
- In `HSR_Saber_LowReady` the right foot steps out until 0.27 s. So the step is in the gather row, and the wait row holds one moment after it: a longer piece lets that foot slide back.
- The stop of the lunge is a `hold` row with only 0.07 s of the clip. A longer piece swings the sword on.
- The game still plays an older clip for this light (`custom/Gintoki_Light`). `build` puts the new one into the skin by itself.
- Both the draw and the coil turn his chest and face to his right. So one camera stands on his right side for both; from the front you see his back.
- Look at `HSR_Draw_Stand 0.40-0.90` in the first pictures: the right hand must be at the grip and only a finger of blade may show.

He no longer puts the sword away in the picture: that alone takes half a second, and a light has to be over quickly. The sword is back in its sheath when he shows up in his place.

```form
MOVE: Gintoki_Light_VanishCut
HERO: gintoki (steel sword and its sheath at the left hip)
KIND: light
TARGET: one enemy
SENTENCE: He pushes a finger of blade out with a bored face, sinks low and is gone; now he is behind the enemy in a long low lunge, sword out, back to it, and for half a second nothing happens; then three cuts open on the enemy, one after the other.
FEEL: calm, then sharp
REFERENCE: samurai quick-draw duel: a pause before the wound shows; from memory
MUST_READ_AS: a finger of blade shows and he sinks low, then he is gone; he is behind the enemy, sword out, back to it, and nothing happens for half a second; three cuts open by themselves, the last one biggest
MUST_NOT: a full draw before he vanishes; a visible run; the hero turning to look back; a face shot after the cuts
WEAPON: katana: sheathed at hip > finger out (-86) > drawn (-52) > sheathed at hip (34); bokuto stays at the hip
COLOUR: white-blue, one colour
A | -122>-116 | ready   | none   | none         | upright | none   | planted | ease  | stands side-on, left hand on the sheath, right hand hangs loose | Mix_Idle 0.00-0.10
A | -116>-86  | draw    | R_hand | forward      | bent    | slight | step_L  | ease  | turns side-on, left foot steps out, left thumb and right hand push the hilt out 0.06 m, only a finger of blade shows | HSR_Draw_Stand 0.40-0.90
A | -86>-70   | gather  | body   | down_forward | deep    | lean   | step_R  | build | sinks low, right foot steps out in front, chest forward, eyes on the enemy, right hand by the waist, left hand on the sheath | HSR_Saber_LowReady 0.00-0.27
A | -70>-52   | wait    | none   | none         | deep    | lean   | planted | drift | perfectly still in the coiled pose, right hand by the waist, left hand on the sheath | HSR_Saber_LowReady 0.28-0.30
A | -52>-44   | strike  | body   | forward      | deep    | deep   | step_R  | burst | front knee drives, body tips far forward as the blade starts out | HSR_Follow_LongLunge 1.30-1.44
A | -44>-38   | vanish  | blade  | forward      | deep    | deep   | hidden  | even  | not seen |
A | -38>-30  | land    | blade  | forward      | deep    | lean   | slide   | brake | behind the enemy, back to it, already in the end pose, slides the last 0.4 m, left hand on the sheath | HSR_Follow_LongLunge 1.77-1.90
A | -30>34   | hold    | blade  | forward      | deep    | lean   | planted | drift | long low lunge, sword arm straight, back to the enemy, face calm, he doesn't look round; left hand on the sheath | HSR_Follow_LongLunge 1.90-1.97
A | 34>38     | vanish  | body   | back         | upright | none   | hidden  | even  | not seen |
A | 38>50     | ready   | none   | none         | upright | none   | planted | ease  | stands in his place, both hands hang loose | Mix_Idle 0.10-0.30
E | -122>-68 | stand   | in its idle
E | -68>-38  | notice  | head turns to him, guard comes up a little
E | -38>0    | stand   | frozen in the guard pose, looking at the empty spot in front of it
E | 0>11     | jolt    | shoulder jerks back as the first cut opens
E | 11>22    | jolt    | twists the other way as the second cut opens
E | 22>34    | skid    | chest thrown back by the big cut, feet scrape over the floor
E | 34>50    | recover | straightens and returns to its place
C | 0  | blade | shoulder | hit | 0.00 | L1 | 4 | one thin line, down to the right | a dry cut
C | 11 | blade | waist    | hit | 0.00 | L1 | 4 | one thin line, up to the right   | a dry cut, higher than the first
C | 22 | blade | chest    | hit | 0.00 | L2 | 8 | one long flat line and a burst of sparks | a deep cut with a low boom
G | -122 | 0.0  | 11.5 | 0.0 | 0.0
G | -52  | 0.0  | 11.5 | 0.0 | 0.0
G | -44  | 0.6  | 11.5 | 0.0 | 0.0
G | -38  | 13.0 | 11.5 | 0.0 | 0.0
G | -30  | 13.4 | 11.5 | 0.0 | 0.0
G | 22   | 13.4 | 11.5 | 0.0 | 0.0
G | 34   | 13.4 | 11.8 | 0.0 | 0.0
G | 38   | 0.0  | 11.8 | 0.0 | 0.0
G | 50   | 0.0  | 11.5 | 0.0 | 0.0
F | -122>-86 | neutral | target | chin down a little, as if somebody woke him
F | -86>-44  | focused | target | chin down
F | -38>34   | cold    | down   | back to the enemy, level
F | 38>50    | neutral | target | relaxed
V | -98>-86 | glint steel S                 | CORE  | the finger of blade at the hip      | 0.2 m
V | -48>-28 | dash_lines steel L            | CORE  | a straight line through the enemy   | 2.5 m
V | -44>-30 | vanish_mark light M           | SMOKE | where he stood                      | 0.8 m
V | -39>-26 | appear_mark light M           | SMOKE | at his sliding feet                | 0.6 m
V | 0>11    | slash_arc steel S down_right  | CORE  | target's shoulder                   | 1.2 m, thin
V | 11>22   | slash_arc steel S up_right    | CORE  | target's waist                      | 1.2 m, thin
V | 22>40   | slash_arc steel L across_rl   | CORE  | target's chest                      | 2.6 m, one long flat line
V | 22>38   | hit_burst steel M across_rl   | CORE  | target's chest                      | 1.2 m, clean
M | -122>-44 | low_wide | cut    | still  | from his right side, low: his bored face over the finger of blade, then he sinks into the stance
M | -44>34   | target   | cut    | still  | he kneels in front, sword out, facing us; the enemy stands frozen beyond him
M | 34>50    | neutral  | return | smooth | battle view
N | -115 | gintoki_vo_light | Sassato hajimeyouze (Let's get this over with). Over the bored face, before he is gone
N | -50 | swing_heavy             | he leaves, a rush of air
N | 0   | saber_layer_light_slash | the first cut
N | 11  | saber_layer_light_slash | the second cut
N | 22  | saber_light_hit         | the big cut
D | -38>-14  | coat and hair | trails him, then one swing
D | 22>38    | coat and hair | one soft swing from the last cut
```
