# Move form: Phainon_Heavy_Skyfall

Frames are 60 a second and frame 0 is the main hit. Words from the owner's test list: "a heavy hero drags a big weapon overhead and slams the floor".

Rewritten on 2026-12-25. The owner about the version before: it "doesn't look good with big enemies at all (and also feel janky)". Two causes:

- His sword was fixed in his hand back to front (the blade came out at the little finger). It now sits as in Star Rail, with the blade forward and down. The old form had picked its clips around the wrong grip.
- He ran all the way in, stood right under the enemy and lifted the sword there. Now he stops a good leap before it (nearer would hide the leap, further away puts him outside the picture), hauls the sword up where everybody can see it, and leaps: the height of the leap makes it work on a giant too.

Where the pictures are in his own clips (blade seen with the right grip):

| Clip | Seconds | What it shows |
|---|---|---|
| `Ani_Skill01toSkill02` | 0.30 to 0.60 | the sword comes from low in front to high over his head |
| `Ani_Skill02` | 0.90 to 1.04 | sword up, he sinks into a crouch |
| `Ani_Skill02` | 1.10 to 1.75 | his own leap, stretched out in the air, the sword raised behind him |
| `Ani_Skill01` | 0.33 to 0.42 | the sword comes over his head and down to the floor in front, in a deep lunge. After 0.44 it swings on behind him: never play past 0.425 |

The rules behind this form:
- **One big hit** (the owner: a heavy is one big hit). `content/moves/phainon_heavy.tres` says 1 hit too. Change nothing there.
- **The sword hangs overhead for half a second** (the wait row), so everybody sees what comes.
- **One camera** from the run to the last picture of the slam.
- He has no face shapes, so the face never changes.
- **After every `wire`, set the `hide` cue in `content/presentation/timelines/phainon_heavy.tres` from 28 to 26.** The blade lands 0.07 s earlier in the clip than planned, so the clip starts to stand up just before the vanish row; hidden two pictures sooner, nobody sees it.

```form
MOVE: Phainon_Heavy_Skyfall
HERO: phainon (great sword)
KIND: heavy
TARGET: one enemy
SENTENCE: He charges with the great sword held low, plants his feet a leap away, hauls the sword up over his head, sinks into a crouch, leaps high at the enemy with the sword raised behind him, and comes down with it, smashing it into the floor so hard that the enemy is thrown into the air.
FEEL: heavy, power
REFERENCE: Star Rail, his own skill (the leap with the raised sword); the owner's words
MUST_READ_AS: a heavy weapon hauled overhead; a high leap; one huge slam into the floor from above
MUST_NOT: a light quick swing; a sideways slash; a spin; the blade on the floor behind him; lifting the sword right under the enemy
WEAPON: great sword in the right hand
COLOUR: white-gold, dark dust
A | -150>-144 | ready  | none  | none         | upright | none | step_R    | ease  | stands with the sword in his right hand, left hand hangs loose | Ani_StandBy 0.00-0.10
A | -144>-88  | run    | body  | forward      | bent    | lean | run       | even  | a heavy run at the enemy, the sword held low at his side in his right hand | Shared_hsr_male_Run
A | -88>-57   | gather | blade | up           | upright | back | step_R    | build | plants his feet and hauls the sword from low in front up over his head | Ani_Skill01toSkill02 0.30-0.60
A | -57>-27   | wait   | blade | none         | bent    | lean | step_R    | drift | the sword stands high over his head, his right foot steps back and he slowly sinks into a crouch, nothing else moves | Ani_Skill02 0.90-1.04
A | -27>-7    | pounce | body  | forward      | air     | lean | off_floor | even  | leaps high and far at the enemy, stretched out in the air, the sword raised behind him | Ani_Skill02 1.10-1.75
A | -7>0      | strike | blade | down_forward | deep    | lean | step_R    | burst | comes down with the sword and slams it into the floor in front of him, at the enemy | Ani_Skill01 0.33-0.42
A | 0>40      | hold   | none  | none         | deep    | lean | planted   | drift | the blade is down on the floor in front of him, he stays low over it | Ani_Skill01 0.42-0.425
A | 40>42     | vanish | body  | back         | upright | none | hidden    | even  | not seen | Ani_Skill01 0.42-0.425
A | 42>70     | ready  | none  | none         | upright | none | planted   | ease  | stands at his place, sword in his right hand, left hand hangs loose | Ani_StandBy 0.10-0.40
E | -150>-116 | stand  | in its idle
E | -116>-88  | notice | sees him coming, weight goes back
E | -88>-24   | stand  | guard up
E | -24>0     | brace  | H_BLOCK: looks up at the sword, arms up against the coming blow
E | 0>12      | launch | H_LAUNCH_HIGH: thrown high up and back by the blow
E | 12>32     | hang   | almost stops in the air, turning slowly
E | 32>48     | tumble | L_BOUNCE: drops to the floor and bounces once
E | 48>70     | lie    | lies still; gets up after the move
C | 0 | blade | floor | hit | 0.00 | L3 | 16 | ground_slam; the floor bursts under the blade | deep boom with rock and dust
G | -150 | 0.0  | 11.5 | 0.0 | 0.0
G | -144 | 0.0  | 11.5 | 0.0 | 0.0
G | -88  | 6.7  | 11.5 | 0.0 | 0.0
G | -27  | 6.7  | 11.5 | 0.0 | 0.0
G | -14  | 9.1  | 11.5 | 0.0 | 1.9
G | -7   | 9.9  | 11.5 | 0.0 | 1.6
G | 0    | 10.2 | 11.5 | 0.0 | 0.0
G | 12   | 10.2 | 12.0 | 1.6 | 0.0
G | 32   | 10.2 | 12.2 | 1.4 | 0.0
G | 40   | 10.2 | 12.4 | 0.5 | 0.0
G | 42   | 0.0  | 12.4 | 0.3 | 0.0
G | 48   | 0.0  | 12.5 | 0.0 | 0.0
G | 70   | 0.0  | 12.5 | 0.0 | 0.0
F | -150>-38 | focused | target | chin down
F | -38>70   | cold    | target | chin down, eyes on the enemy, then follows the blade down
V | -88>-76 | dust_puff fire M on hero| SMOKE | under his feet, where he stops       | 0.8 m
V | -76>-27 | charge_gather light L  | BODY  | on the raised blade                  | 1.4 m, flows in from all sides
V | -27>-12 | dust_puff fire M on hero| SMOKE | under his feet, where he leaps       | 0.8 m
V | 0>20    | ground_slam light L    | CORE  | floor where the blade lands          | 3 m
V | 0>24    | shock_floor light L    | CORE  | floor, spreading under the enemy     | 4 m
V | 0>18    | hit_blunt light L up   | CORE  | target's chest                       | 1.4 m, spikes up
V | 0>30    | launch_streak light M up | CORE | target, straight up                 | 2 m
V | 2>42    | dust_puff fire L       | SMOKE | round the blade                      | 1.6 m
M | -144>40 | target | follow | goes in with him, stops with him | both fighters
M | 40>70   | neutral  | return | smooth                       | battle view
N | -88 | layer_hit_heavy         | both feet stop
N | -57 | saber_layer_gather_tone | the sword hangs, a rising tone
N | -27 | swing_heavy             | he leaps
N | -7  | swing_heavy             | the sword comes down
N | 0   | mydei_ult_quake         | the floor breaks
N | 3   | mydei_layer_heavy_stone | stones and dust
W | -57>-27 | dim | the stage goes quiet while the sword hangs
W | 0>30   | light glow, strong | on the enemy, fades out
W | 0>18   | jolt | the arena jumps once
D | -144>-88 | cape and hair | trails behind the run
D | -90>-30  | cape and hair | lifted by the gathering power
D | 0>30     | cape and hair | blown by the slam, then one swing
```
