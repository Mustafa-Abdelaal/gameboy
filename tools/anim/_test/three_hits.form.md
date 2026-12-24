# Move form: Phainon_Heavy_Skyfall

Frames are 60 a second and frame 0 is the main hit. Words from the owner's test list: "a heavy hero drags a big weapon overhead and slams the floor".

Repaired on 2026-12-24. What was wrong in the first version, and why:
- **The blow landed early.** In his clip `Ani_Skill01` the sword reaches the floor at 0.45 s. The old plan started the strike at 0.41, so 0.45 fell before frame 0, and the pause before it (0.29-0.41) already showed the sword coming down. Now the strike is 0.35-0.48, which puts 0.45 on frame 0, and the pause stops at 0.33.
- **A foot lifted while he heaved the sword up.** The start of `Ani_Skill01` (0.12-0.20) is a small hop. Now the heave comes from another of his own clips, `Ani_Skill01toSkill02` 0.20-0.60, where both feet stay on the floor. The hold ends at 1.05, because the clip hops again at 1.32.
- **The distance was 6.3 m.** In battle the enemy stands 11.5 m away, so the run now ends in one long low leap.

Check in the first pictures: the sword is in his right hand (the old picture sheet shows him with empty hands), both feet stay down from -72 to 46, and the blade touches the floor on frame 0, not before.
The stones roll for about 2.4 s after the hit and the move is over after 1.2 s. Today the hero stands and waits for them for about a second. If that feels slow, take `debris_rocks` out first.

Two small after-blows (12 and 22) burst out of the floor, because his heavy has 3 hits in the game. They make the move about 4.6 s long, over the usual 4 s.

```form
MOVE: Phainon_Heavy_Skyfall
HERO: phainon (great sword)
KIND: heavy
TARGET: one enemy
SENTENCE: He charges with the great sword dragging behind him, leaps the last metres, plants both feet, hauls the sword up over his head, hangs there with cold eyes, and slams it into the floor so hard that the enemy is thrown into the air.
FEEL: heavy, power
REFERENCE: Star Rail heavy sword blows, from memory; the owner's words
MUST_READ_AS: a heavy weapon dragged, then hauled overhead; one huge slam into the floor; the floor blow throws the enemy
MUST_NOT: a light quick swing; a sideways slash; a spin; a foot that lifts while the sword goes up
WEAPON: great sword in the right hand, both hands on it from the lift
COLOUR: white-gold, dark dust
A | -154>-148 | ready  | none  | none         | upright | none | planted   | ease  | stands with the sword low in his right hand, left hand hangs loose | Ani_StandBy 0.00-0.10
A | -148>-98  | run    | body  | forward      | bent    | lean | run       | even  | a heavy run at the enemy, the sword dragging behind him in his right hand | Shared_hsr_male_Run
A | -98>-80   | pounce | body  | forward      | air     | lean | off_floor | even  | one long low leap over the last metres, the sword still trailing behind | Shared_hsr_male_Run
A | -80>-72   | land   | body  | down         | bent    | lean | planted   | brake | both feet slam down, wide apart, the sword tip behind him | Ani_Skill01toSkill02 0.08-0.20
A | -72>-36   | gather | blade | up           | upright | back | planted   | build | both hands haul the sword from the floor up over his head, back arched, both feet flat on the floor | Ani_Skill01toSkill02 0.20-0.60
A | -36>-6    | wait   | blade | none         | upright | back | planted   | drift | the sword hangs high above his head, nothing else moves | Ani_Skill01 0.28-0.33
A | -6>2      | strike | blade | down_forward | deep    | deep | planted   | burst | slams the sword straight down into the floor, hips dropping | Ani_Skill01 0.35-0.48
A | 2>14      | follow | blade | down         | deep    | deep | planted   | brake | the blade bites the floor, he sinks behind it | Ani_Skill01 0.48-0.70
A | 14>50     | hold   | none  | none         | deep    | deep | planted   | drift | stays down behind the sword, both hands on the grip, breathing once | Ani_Skill01 0.77-1.05
A | 50>52     | vanish | body  | back         | upright | none | hidden    | even  | not seen |
A | 52>102    | ready  | none  | none         | upright | none | planted   | ease  | stands at his place, sword low, left hand hangs loose | Ani_StandBy 0.10-0.40
E | -154>-120 | stand  | in its idle
E | -120>-96  | notice | sees him coming, weight goes back
E | -96>-24   | stand  | guard up
E | -24>0     | brace  | H_BLOCK: looks up at the sword, arms up against the coming blow
E | 0>12      | launch | H_LAUNCH_LOW: thrown up and a little back by the blow
E | 12>22     | jolt   | the first burst out of the ground knocks it higher
E | 22>32     | jolt   | the second burst twists it the other way
E | 32>54     | tumble | L_BOUNCE: drops to the floor and bounces once
E | 54>102    | lie    | lies still; gets up after the move
C | 0 | blade | floor | hit | 0.00 | L3 | 16 | ground_slam; the floor bursts under the blade | deep boom with rock and dust
C | 12 | rubble_one | chest | hit | 0.00 | L1 | 3 | rock bursts out of the ground under the enemy | a short crack
C | 22 | rubble_two | chest | hit | 0.00 | L2 | 4 | a second, bigger burst out of the ground | a heavier crack
G | -154 | 0.0  | 11.5 | 0.0 | 0.0
G | -148 | 0.0  | 11.5 | 0.0 | 0.0
G | -98  | 5.2  | 11.5 | 0.0 | 0.0
G | -80  | 10.0 | 11.5 | 0.0 | 0.0
G | 0    | 10.0 | 11.5 | 0.0 | 0.0
G | 12   | 10.0 | 11.8 | 1.2 | 0.0
G | 32   | 10.0 | 12.0 | 1.2 | 0.0
G | 44   | 10.0 | 12.2 | 0.0 | 0.0
G | 50   | 10.0 | 12.3 | 0.0 | 0.0
G | 52   | 0.0  | 12.3 | 0.0 | 0.0
G | 102  | 0.0  | 12.3 | 0.0 | 0.0
F | -154>-36 | focused | target | chin down
F | -36>102  | cold    | target | chin down, eyes on the enemy, then follows the blade down
V | -98>-34 | dash_lines light M     | CORE  | along the leap                       | thin streaks near the floor
V | -80>-64 | dust_puff fire M       | SMOKE | under his feet, where he lands       | 0.8 m
V | -70>-10 | charge_gather light L  | BODY  | on the raised blade                  | 1.4 m, flows in from all sides
P | 2>12    | rubble_one | lock  | on_target | 0.3 > 0.8 m | stones shoot up out of the floor
P | 12>22   | rubble_two | lock  | on_target | 0.4 > 1.0 m | a second, bigger burst of stones
V | 12>30   | hit_blunt light M up on floor | CORE  | floor under the enemy                | 1.0 m, spikes up
V | 22>40   | hit_burst light M up on floor | CORE  | floor under the enemy                | 1.4 m
V | 0>20    | ground_slam light L    | CORE  | floor where the blade lands          | 3 m
V | 0>24    | shock_floor light L    | CORE  | floor, spreading under the enemy     | 4 m
V | 0>18    | hit_blunt light L up   | CORE  | target's chest                       | 1.4 m, spikes up
V | 0>30    | launch_streak light M up | CORE | target, straight up                 | 2 m
V | 1>70    | debris_rocks light L   | SMOKE | floor round the blade                | stones thrown outward
V | 2>42    | dust_puff fire L       | SMOKE | round the blade                      | 1.6 m
M | -148>-40 | low_wide | follow | small, stays low             | hero and enemy
M | -36>-4   | face     | cut    | still, close-up              | from the front, his cold face under the raised sword
M | -4>52    | wide     | cut    | shakes hard at the hit, then still | the floor, the sword and the enemy in the air
M | 52>102   | neutral  | return | smooth                       | battle view
N | -80 | layer_hit_heavy         | both feet land
N | -36 | saber_layer_gather_tone | the sword hangs, a rising tone
N | -8  | swing_heavy             | the sword comes down
N | 0   | mydei_ult_quake         | the floor breaks
N | 3   | mydei_layer_heavy_stone | stones and dust
N | 12  | hit_heavy_body          | the first burst from below
N | 22  | hit_heavy_body          | the second burst
W | -36>-6 | dim | the stage goes quiet while the sword hangs
W | 0>30   | gold light, strong | on the enemy, fades out
W | 0>18   | jolt | the arena jumps once
D | -148>-80 | cape and hair | trails behind the run
D | -72>-36  | cape and hair | lifted by the gathering power
D | 0>30     | cape and hair | blown by the slam, then one swing
```
