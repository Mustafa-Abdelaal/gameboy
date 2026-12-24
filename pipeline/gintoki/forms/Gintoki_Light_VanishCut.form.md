# Move form: Gintoki_Light_VanishCut

Frames are 60 a second and frame 0 is the main hit. Words from the owner: "a sword hero vanishes and appears behind the enemy, already cut". Started from `docs/animation/examples/Unsheathe_Vanish_Cut.form.md`.

```form
MOVE: Gintoki_Light_VanishCut
HERO: gintoki (steel sword and its sheath at the left hip)
KIND: light
TARGET: one enemy
SENTENCE: He pushes out a finger of blade and tips forward; the next moment he stands behind the enemy with the sword out, the enemy is cut, he sheathes and blinks home.
FEEL: calm, then sharp
REFERENCE: samurai quick-draw duel, one cut, a pause before the wound shows; the earlier example form
MUST_READ_AS: a finger of blade shows before he goes; he was in front, now he is behind, sword out; the enemy is cut without seeing it happen
MUST_NOT: a full draw before he vanishes; a visible run; the hero turning to look back
WEAPON: katana: sheathed at hip > finger out (-74) > drawn (-38) > sheathed (+52); bokuto stays at the hip
COLOUR: white-blue, one colour
A | -112>-104 | ready   | none   | none    | upright | none   | planted | ease  | stands side-on, left hand on the sheath |
A | -104>-74 | draw    | R_hand | forward | bent    | slight | planted | ease  | left thumb and right hand push the hilt out 0.06 m, only a finger of blade shows | HSR_Draw_Stand 0.40-0.90
A | -74>-62 | gather  | body   | down_forward | deep | lean  | planted | build | sinks low, chest forward, eyes on the enemy, right hand on the grip | HSR_Saber_LowReady 0.00-0.18
A | -62>-44 | wait    | none   | none    | deep    | lean   | planted | drift | perfectly still in the coiled pose |
A | -44>-36 | strike  | body   | forward | deep    | deep   | step_R  | burst | front knee drives, body tips far forward as the blade starts out | HSR_Follow_LongLunge 1.30-1.44
A | -36>-30 | vanish  | blade  | forward | deep    | deep   | hidden  | even  | not seen |
A | -30>-22  | land    | blade  | forward | deep    | lean   | slide   | brake | behind the enemy, back to it, already in the end pose, slides the last 0.4 m | HSR_Follow_LongLunge 1.77-1.90
A | -22>22   | hold    | blade  | forward | deep    | lean   | planted | drift | long low lunge, sword arm straight, back to the enemy, face calm; for half a second nothing happens, then the cut opens |
A | 22>52   | sheathe | R_hand | back    | bent    | slight | planted | ease  | rises and slides the blade slowly home, the click on the last frame | Mix_Sheathe 0.90-1.45
A | 52>58   | vanish  | body   | back    | upright | none   | hidden  | even  | not seen |
A | 58>80   | settle  | body   | none    | upright | none   | planted | ease  | stands at his place, hands loose |
E | -112>-60 | stand   | in its idle
E | -60>-40  | notice  | head turns to him, guard comes up a little
E | -40>0    | unaware | frozen in the guard pose, looking at the empty spot
E | 0>24    | jolt    | chest thrown back as the cut opens
E | 24>62   | stagger | folds over the cut, one knee drops
E | 62>80   | recover | stands up
C | 0 | blade | chest | hit | 0.00 | L2 | - | slash_arc (missing), one straight line 2.4 m through the enemy | quiet, then a cut and a low boom
G | -112 | 0.0 | 6.3 | 0.0 | 0.0
G | -44 | 0.0 | 6.3 | 0.0 | 0.0
G | -36 | 0.5 | 6.3 | 0.0 | 0.0
G | -30 | 7.6 | 6.3 | 0.0 | 0.0
G | -22  | 8.0 | 6.3 | 0.0 | 0.0
G | 0   | 8.0 | 6.3 | 0.0 | 0.0
G | 24  | 8.0 | 6.5 | 0.0 | 0.0
G | 52  | 8.0 | 6.5 | 0.0 | 0.0
G | 58  | 0.0 | 6.5 | 0.0 | 0.0
G | 80  | 0.0 | 6.3 | 0.0 | 0.0
F | -112>-44 | neutral | target | chin down
F | -30>52  | cold    | down   | back to the enemy, level
F | 58>80   | neutral | target | relaxed
V | -88>-74 | glint light S | CORE | the finger of blade at the hip | 0.2 m
V | -38>-26 | dash_lines light L (missing) | CORE | a straight line through the enemy | 2.5 m
V | -30>-14   | dust_puff light S | SMOKE | at his sliding feet | 0.6 m
V | 0>16    | hit_burst light M across_rl | CORE | target's chest | 1.2 m, one clean line
M | -104>-66 | hand | push   | slow onto the hilt | his hands and the finger of blade
M | 24>72   | neutral | return | smooth       | battle view
D | -30>-4  | coat and hair | trails him, then one swing
```
