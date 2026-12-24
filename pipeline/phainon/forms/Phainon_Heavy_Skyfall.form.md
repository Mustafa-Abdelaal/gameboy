# Move form: Phainon_Heavy_Skyfall

Frames are 60 a second and frame 0 is the main hit. Words from the owner's test list: "a heavy hero drags a big weapon overhead and slams the floor".

```form
MOVE: Phainon_Heavy_Skyfall
HERO: phainon (great sword)
KIND: heavy
TARGET: one enemy
SENTENCE: He comes in at a heavy run, dragging the great sword behind him, heaves it over his head, hangs there, and slams it into the floor in front of the enemy, which is thrown up by the blow.
FEEL: heavy, power
REFERENCE: Star Rail heavy sword blows, from memory; the owner's words
MUST_READ_AS: a heavy weapon dragged, then hauled overhead; one huge slam into the floor; the floor blow throws the enemy
MUST_NOT: a light quick swing; a sideways slash; a spin
WEAPON: great sword in the right hand, both hands on it from the lift
COLOUR: white-gold, dark dust
A | -132>-124 | ready  | none       | none         | upright | none   | planted | ease  | stands with the sword low |
A | -124>-76 | run    | body       | forward      | upright | lean   | run     | even  | a heavy run at the enemy, the sword dragging behind him in his right hand |
A | -76>-58 | step   | R_foot     | forward      | bent    | lean   | step_R  | ease  | one last long step, the sword tip still dragging behind |
A | -58>-24 | gather | blade      | up           | upright | back   | planted | build | both hands haul the sword from the floor up over his head, back arched |
A | -24>-4  | wait   | blade      | none         | upright | back   | planted | drift | the sword hangs high above his head |
A | -4>2    | strike | blade      | down_forward | deep    | deep   | planted | burst | slams the sword straight down into the floor, hips dropping | Ani_Skill01 0.41-0.51
A | 2>14    | follow | blade      | down         | kneel   | deep   | planted | brake | the blade bites the floor, he sinks behind it |
A | 14>44   | hold   | none       | none         | kneel   | deep   | planted | drift | stays down, both hands on the grip, breathing |
A | 44>88   | home   | body       | back         | upright | none   | off_floor | ease | heaves the sword up and hops back to his place |
E | -132>-64 | stand  | in its idle
E | -64>-44 | notice | looks up at him
E | -44>0   | brace  | arms up against the coming blow
E | 0>12    | launch | H_LAUNCH_LOW: thrown up and a little back by the blow
E | 12>36   | hang   | barely moves in the air
E | 36>48   | tumble | L_BOUNCE: drops to the floor
E | 48>88   | recover | gets up and returns to its place
C | 0 | blade | floor | hit | 0.00 | L3 | - | ground_slam | deep boom with rock and dust
G | -132 | 0.0 | 6.3 | 0.0 | 0.0
G | -124 | 0.0 | 6.3 | 0.0 | 0.0
G | -76 | 3.9 | 6.3 | 0.0 | 0.0
G | -58 | 4.8 | 6.3 | 0.0 | 0.0
G | 0   | 4.8 | 6.3 | 0.0 | 0.0
G | 12  | 4.8 | 6.6 | 0.7 | 0.0
G | 36  | 4.8 | 6.7 | 0.7 | 0.0
G | 44  | 4.8 | 6.8 | 0.2 | 0.0
G | 48  | 4.4 | 6.8 | 0.0 | 0.0
G | 88  | 0.0 | 6.3 | 0.0 | 0.0
F | -132>-34 | focused | target | chin down
F | -34>14  | angry   | target | follows the blade down
F | 14>88   | cold    | target | level
V | -58>-6  | charge_gather light L | BODY | round the raised blade | 1.4 m
V | 0>20    | ground_slam light L | CORE | floor where the blade lands | 3 m
V | 0>24    | shock_floor light L | CORE | floor, spreading under the enemy | 4 m
V | 0>40    | dust_puff fire L | SMOKE | round the blade | 1.6 m
M | -58>-6 | low_wide | push   | slow, from low down     | raised sword and enemy
M | 0>24   | wide     | shake  | kill strength, dies out | the floor and the enemy
M | 48>84  | neutral  | return | smooth                  | battle view
W | 0>24 | gold light on the floor and bodies, fades out |
D | -58>-24 | cape and hair | lifted by the gathering power
D | 0>30    | cape and hair | blown by the slam, then one swing
```
