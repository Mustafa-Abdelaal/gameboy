# Move form: Unsheathe_Vanish_Cut

Frames are 60 a second and frame 0 is the main hit. The words allowed in each row are in `tools/anim/check_form.py`; the rows are explained in
`docs/research/animation/results/G08-description-to-animation.md`, section 6.

```form
MOVE: Unsheathe_Vanish_Cut
HERO: a sword hero (tested stock: Gintoki; Alice carries no weapon)
KIND: heavy
TARGET: one enemy
SENTENCE: He slides a finger of blade out and tips forward; the next moment he stands behind the enemy, sword out, and the enemy is cut.
FEEL: calm, then sharp
REFERENCE: samurai quick-draw duel, one cut, pause before the wound shows; clips HSR_Draw_Stand, HSR_Saber_LowReady, HSR_Follow_LongLunge
MUST_READ_AS: a finger of blade shows before he goes; he was in front, now he is behind; the wound opens late
MUST_NOT: a full draw before the dash; a visible run; the enemy flinching early; the hero turning to look back
WEAPON: sheathed > finger_out (-60) > drawn (-26) > sheathed (+52)
COLOUR: hero's element row, one colour
A | -84>-74  | ready    | none   | none     | upright | none   | planted   | ease  | stands side-on, left hand on the sheath | HSR_Draw_Stand
A | -74>-60  | draw     | R_hand | forward  | bent    | slight | planted   | ease  | thumb and right hand push the hilt out 0.06 m; blade glints | HSR_Draw_Stand
A | -60>-48  | gather   | body   | down_forward | deep | lean  | planted   | build | sinks 0.20 m, chest 20 degrees forward, eyes on the enemy | HSR_Saber_LowReady 0.10-0.15
A | -48>-32  | wait     | none   | none     | deep    | lean   | planted   | drift | the coiled pose, only 1 to 2 degrees of drift | same clip at speed 0.3
A | -32>-26  | strike   | body   | forward  | deep    | deep   | step_R    | burst | front knee drives, body tips to 35 degrees | HSR_Saber_LowReady, next 0.10 s
A | -26>-20  | vanish   | blade  | forward  | deep    | deep   | hidden    | even  | not seen; one straight line of light through the enemy | no clip
A | -20>-10  | land     | blade  | forward  | deep    | lean   | slide     | brake | already in the end pose, slides the last 0.4 m, dust at the feet | HSR_Follow_LongLunge 1.80-1.90
A | -10>22   | hold     | blade  | forward  | deep    | lean   | planted   | drift | long low lunge, sword arm straight ahead, back to the enemy, face calm | HSR_Follow_LongLunge at speed 0.3
A | 22>52    | sheathe  | R_hand | back     | bent    | slight | planted   | ease  | rises, blade slides home; click on the last frame | HSR_Follow_LungeToStand, Mix_Sheathe
A | 52>106   | home     | body   | back     | upright | none   | off_floor | ease  | hop home | C04_HopBack
E | -84>-56 | stand    | in its idle
E | -56>-26  | notice   | head turns to the hero, guard comes up 10 cm
E | -26>0    | unaware  | frozen in the guard pose, looking at the empty spot
E | 0>24     | jolt     | chest thrown back and to its right as the cut line opens
E | 24>60    | stagger  | folds over the cut, one knee drops
E | 60>106   | recover  | stands up, or dissolves if this kills
C | 0 | blade | chest | hit | 0.00 | L3 | - | SLASH_ARC HEAVY, one straight line 2.4 m | quiet 8 frames, then cut + low boom
G | -84 | 0.0 | 6.3 | 0.0 | 0.0
G | -32  | 0.0 | 6.3 | 0.0 | 0.0
G | -26  | 0.5 | 6.3 | 0.0 | 0.0
G | -20  | 7.6 | 6.3 | 0.0 | 0.0
G | -10  | 8.0 | 6.3 | 0.0 | 0.0
G | 0    | 8.0 | 6.3 | 0.0 | 0.0
G | 24   | 8.0 | 6.5 | 0.0 | 0.0
G | 52   | 8.0 | 6.5 | 0.0 | 0.0
G | 106  | 0.0 | 6.3 | 0.0 | 0.0
```
