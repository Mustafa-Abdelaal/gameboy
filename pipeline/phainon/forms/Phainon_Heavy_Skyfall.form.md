# Move form: Phainon_Heavy_Skyfall

Frames are 60 a second and frame 0 is the main hit. Words from the owner's test list: "a heavy hero drags a big weapon overhead and slams the floor".

The blow comes from his own clip `Ani_MazeAttack01` since 2026-12-24. There the sword stands straight up over his head at 0.12-0.133 s, in a deep lunge, and its tip hits the floor **in front of him** at 0.183 s. After 0.19 s the clip swings the sword on behind him, so the hold row stops there and plays only 0.007 s of the clip: the sword stays where it landed. The clip before this one (`Ani_Skill01` 0.38-0.58) ended with the blade on the floor behind his back.

The rules behind this form:
- **One big hit** (the owner: a heavy is one big hit, and his words ask for one slam). `content/moves/phainon_heavy.tres` says 1 hit too. Change nothing there.
- **The sword hangs overhead for half a second** (the wait row, 30 frames), so everybody sees what comes.
- **One camera** from the run to the last picture of the slam.

For the builder:
- His sword **is** attached: `content/skins/phainon_default.tres` puts it in his right hand. The `try` pictures show empty hands, because `try` does not load the skin. Judge the sword only in the film of `watch`.
- `sword held low` in the run row makes `plan` hold the sword arm down with the recipe `Arms_SwordLow`.
- He has no face shapes, so the face never changes.
- Rows that say `step_R`: his right foot moves in those clips.

```form
MOVE: Phainon_Heavy_Skyfall
HERO: phainon (great sword)
KIND: heavy
TARGET: one enemy
SENTENCE: He charges with the great sword held low, leaps the last metres, plants both feet, hauls the sword up over his head, drops into a deep lunge and holds it there with cold eyes, and slams it into the floor in front of him so hard that the enemy is thrown into the air.
FEEL: heavy, power
REFERENCE: Star Rail heavy sword blows, from memory; the owner's words
MUST_READ_AS: a heavy weapon carried low, then hauled overhead; one huge slam into the floor; the floor blow throws the enemy
MUST_NOT: a light quick swing; a sideways slash; a spin; the blade on the floor behind him
WEAPON: great sword in the right hand, both hands on it from the lift
COLOUR: white-gold, dark dust
A | -154>-148 | ready  | none  | none         | upright | none | step_R    | ease  | stands with the sword low in his right hand, left hand hangs loose | Ani_StandBy 0.00-0.10
A | -148>-98  | run    | body  | forward      | bent    | lean | run       | even  | a heavy run at the enemy, the sword held low at his side in his right hand | Shared_hsr_male_Run
A | -98>-80   | pounce | body  | forward      | air     | lean | off_floor | even  | one long low leap over the last metres, the sword still held low at his side | Shared_hsr_male_Run
A | -80>-72   | land   | body  | down         | bent    | lean | step_R    | brake | both feet slam down, wide apart, the sword tip low behind him | Ani_Skill01toSkill02 0.08-0.20
A | -72>-34   | gather | blade | up           | upright | back | step_R    | build | both hands haul the sword from the floor up over his head, back arched | Ani_Skill01toSkill02 0.20-0.45
A | -34>-4    | wait   | blade | none         | deep    | lean | step_R    | drift | a deep lunge, the sword stands straight up over his head in both hands, nothing else moves | Ani_MazeAttack01 0.12-0.133
A | -4>0      | strike | blade | down_forward | deep    | lean | step_R    | burst | slams the sword straight down into the floor in front of him, at the enemy | Ani_MazeAttack01 0.133-0.183
A | 0>40      | hold   | none  | none         | deep    | lean | planted   | drift | the blade lies on the floor in front of him, he stays down over it, both hands on the grip | Ani_MazeAttack01 0.183-0.190
A | 40>42     | vanish | body  | back         | upright | none | hidden    | even  | not seen |
A | 42>70     | ready  | none  | none         | upright | none | planted   | ease  | stands at his place, sword low, left hand hangs loose | Ani_StandBy 0.10-0.40
E | -154>-120 | stand  | in its idle
E | -120>-96  | notice | sees him coming, weight goes back
E | -96>-24   | stand  | guard up
E | -24>0     | brace  | H_BLOCK: looks up at the sword, arms up against the coming blow
E | 0>12     | launch | H_LAUNCH_HIGH: thrown high up and back by the blow
E | 12>32    | hang   | almost stops in the air, turning slowly
E | 32>48    | tumble | L_BOUNCE: drops to the floor and bounces once
E | 48>70    | lie    | lies still; gets up after the move
C | 0 | blade | floor | hit | 0.00 | L3 | 16 | ground_slam; the floor bursts under the blade | deep boom with rock and dust
G | -154 | 0.0  | 11.5 | 0.0 | 0.0
G | -148 | 0.0  | 11.5 | 0.0 | 0.0
G | -98  | 5.2  | 11.5 | 0.0 | 0.0
G | -80  | 10.5 | 11.5 | 0.0 | 0.0
G | 0    | 10.5 | 11.5 | 0.0 | 0.0
G | 12   | 10.5 | 12.0 | 1.6 | 0.0
G | 32   | 10.5 | 12.2 | 1.4 | 0.0
G | 40   | 10.5 | 12.4 | 0.5 | 0.0
G | 42   | 0.0  | 12.4 | 0.3 | 0.0
G | 48   | 0.0  | 12.5 | 0.0 | 0.0
G | 70   | 0.0  | 12.5 | 0.0 | 0.0
F | -154>-36 | focused | target | chin down
F | -36>70   | cold    | target | chin down, eyes on the enemy, then follows the blade down
V | -98>-34 | dash_lines light M     | CORE  | along the leap                       | thin streaks near the floor
V | -80>-64 | dust_puff fire M on hero| SMOKE | under his feet, where he lands       | 0.8 m
V | -70>-10 | charge_gather light L  | BODY  | on the raised blade                  | 1.4 m, flows in from all sides
V | 0>20    | ground_slam light L    | CORE  | floor where the blade lands          | 3 m
V | 0>24    | shock_floor light L    | CORE  | floor, spreading under the enemy     | 4 m
V | 0>18    | hit_blunt light L up   | CORE  | target's chest                       | 1.4 m, spikes up
V | 0>30    | launch_streak light M up | CORE | target, straight up                 | 2 m
V | 2>42    | dust_puff fire L       | SMOKE | round the blade                      | 1.6 m
M | -148>40 | target | follow | goes in with him, stops with him | both fighters
M | 40>70    | neutral  | return | smooth                       | battle view
N | -80 | layer_hit_heavy         | both feet land
N | -36 | saber_layer_gather_tone | the sword hangs, a rising tone
N | -8  | swing_heavy             | the sword comes down
N | 0   | mydei_ult_quake         | the floor breaks
N | 3   | mydei_layer_heavy_stone | stones and dust
W | -34>-4 | dim | the stage goes quiet while the sword hangs
W | 0>30   | light glow, strong | on the enemy, fades out
W | 0>18   | jolt | the arena jumps once
D | -148>-80 | cape and hair | trails behind the run
D | -72>-36  | cape and hair | lifted by the gathering power
D | 0>30     | cape and hair | blown by the slam, then one swing
```
