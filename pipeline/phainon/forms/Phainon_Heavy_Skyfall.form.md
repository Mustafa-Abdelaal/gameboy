# Move form: Phainon_Heavy_Skyfall

Frames are 60 a second and frame 0 is the main hit. Words from the owner's test list: "a heavy hero drags a big weapon overhead and slams the floor".

Repaired on 2026-12-24. What was wrong in the first version, and why:
- **The blow landed early.** In his clip `Ani_Skill01` the sword reaches the floor at 0.45 s. The old plan started the strike at 0.41, so 0.45 fell before frame 0, and the pause before it (0.29-0.41) already showed the sword coming down. Now the strike is 0.35-0.48, which puts 0.45 on frame 0, and the pause stops at 0.33.
- **A foot lifted while he heaved the sword up.** The start of `Ani_Skill01` (0.12-0.20) is a small hop. Now the heave comes from another of his own clips, `Ani_Skill01toSkill02` 0.20-0.60, where both feet stay on the floor. The hold ends at 1.05, because the clip hops again at 1.32.
- **The distance was 6.3 m.** In battle the enemy stands 11.5 m away, so the run now ends in one long low leap.

Changed again on 2026-12-24: **one big hit**. The two small bursts out of the floor are gone (the owner's rule: a heavy is one big hit, and his words here ask for one slam). The move is now 4 s. `debris_rocks` is gone too: its stones roll for 2.4 s and kept the hero waiting.
The blow is 0.04 s later in the clip than before (0.38-0.51, which plays on from the pause at 0.33): the third film showed the blade on the floor 2 frames before frame 0, not on it. Not filmed since. The stop after the slam is one `hold` row with 0.07 s of clip, so the sword stays where it landed.

For the builder:
- `content/moves/phainon_heavy.tres` says 1 hit since 2026-12-24 (it was 3), with the same total damage. Change nothing there.
- His sword **is** attached: `content/skins/phainon_default.tres` puts it in his right hand, and the battle and `watch` show it. The `try` pictures show empty hands, because `try` does not load the skin. Attach nothing. Judge the sword only in `watch`.
- `sword held low` in the run row makes `plan` hold the sword arm down with the recipe `Arms_SwordLow`. It was made for a lighter sword: check in `watch` that the blade does not go through the floor or his legs.
- Check in `watch`: both feet stay down from -72 to 40, and the blade touches the floor on frame 0. If it says earlier or later, write the clip seconds it prints.
- He has no face shapes, so the face never changes.
- One camera from the run to the last picture of the slam. The two cuts were taken out: their cameras stand at the hero's home place and look at empty arena once he has run.
- The gather, wait, strike, ready and land rows say `step_R`: his feet move in those clips (up to 0.53 m).

```form
MOVE: Phainon_Heavy_Skyfall
HERO: phainon (great sword)
KIND: heavy
TARGET: one enemy
SENTENCE: He charges with the great sword held low, leaps the last metres, plants both feet, hauls the sword up over his head, hangs there with cold eyes, and slams it into the floor so hard that the enemy is thrown into the air.
FEEL: heavy, power
REFERENCE: Star Rail heavy sword blows, from memory; the owner's words
MUST_READ_AS: a heavy weapon carried low, then hauled overhead; one huge slam into the floor; the floor blow throws the enemy
MUST_NOT: a light quick swing; a sideways slash; a spin; a foot that lifts while the sword goes up
WEAPON: great sword in the right hand, both hands on it from the lift
COLOUR: white-gold, dark dust
A | -154>-148 | ready  | none  | none         | upright | none | step_R    | ease  | stands with the sword low in his right hand, left hand hangs loose | Ani_StandBy 0.00-0.10
A | -148>-98  | run    | body  | forward      | bent    | lean | run       | even  | a heavy run at the enemy, the sword held low at his side in his right hand | Shared_hsr_male_Run
A | -98>-80   | pounce | body  | forward      | air     | lean | off_floor | even  | one long low leap over the last metres, the sword still held low at his side | Shared_hsr_male_Run
A | -80>-72   | land   | body  | down         | bent    | lean | step_R    | brake | both feet slam down, wide apart, the sword tip low behind him | Ani_Skill01toSkill02 0.08-0.20
A | -72>-36   | gather | blade | up           | upright | back | step_R    | build | both hands haul the sword from the floor up over his head, back arched, both feet flat on the floor | Ani_Skill01toSkill02 0.20-0.60
A | -36>-6    | wait   | blade | none         | upright | back | step_R    | drift | the sword hangs high above his head, nothing else moves | Ani_Skill01 0.30-0.33
A | -6>2      | strike | blade | down_forward | deep    | deep | step_R    | burst | slams the sword straight down into the floor, hips dropping | Ani_Skill01 0.38-0.51
A | 2>40      | hold   | none  | none         | deep    | deep | planted   | drift | the blade has stopped on the floor, he stays down behind it, both hands on the grip | Ani_Skill01 0.51-0.58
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
W | -36>-6 | dim | the stage goes quiet while the sword hangs
W | 0>30   | light glow, strong | on the enemy, fades out
W | 0>18   | jolt | the arena jumps once
D | -148>-80 | cape and hair | trails behind the run
D | -72>-36  | cape and hair | lifted by the gathering power
D | 0>30     | cape and hair | blown by the slam, then one swing
```
