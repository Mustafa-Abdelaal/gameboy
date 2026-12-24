# Move form: Gintoki_Heavy_KickAndSend

Frames are 60 a second and frame 0 is the main hit (the punch). Words from the owner: "he runs in low like a ninja, arms back, swings two open hands that the enemy evades, kicks the enemy upwards, then punches them out of the air, sending them far".
Brought to today's rules on 2026-12-24: the real distance in battle (11.5 m, so the run ends in a long low leap), the two open-hand swipes come from a real clip instead of hand-posed arms, and a face shot at the end.
Our idea, not the owner's words: the last second. We see only his bored face while the enemy crashes down somewhere behind the camera.
First, once: `tools/anim/move.sh gintoki bring aml_minion02/Ani_Skill01` (the clip with the two swipes). If its arms look wrong on him, bring `cmu/143_23` instead: right hand 2.55-2.82, left hand 3.37-3.63.

```form
MOVE: Gintoki_Heavy_KickAndSend
HERO: gintoki (bare hands; both swords stay at his left hip)
KIND: heavy
TARGET: one enemy
SENTENCE: He runs in low with both arms streaming back, swipes with one open hand and then the other while the enemy dodges, kicks it straight up, leaps and punches it out of the air so it flies far, and is already bored when it lands.
FEEL: wild, sharp, then heavy
REFERENCE: ninja run with the arms back; anime launch-and-chase blows (Naruto Storm); the owner's words
MUST_READ_AS: low ninja run, arms back; two open-hand swipes that miss; a kick up, then a punch that sends the enemy far
MUST_NOT: swords drawn; closed fists before the punch; the enemy standing still during the swipes
WEAPON: none; hands open until -26, right fist from -26
COLOUR: white-blue; white only on the two hits
A | -152>-144 | gather  | body   | down          | deep    | deep   | planted   | build | drops low, both arms sweep straight back behind him |
A | -144>-112 | run     | body   | forward       | bent    | deep   | run       | even  | ninja run, chest low, both arms straight back behind him, head up and eyes on the enemy | Shared_hsr_male_FastRun
A | -112>-94  | pounce  | body   | forward       | air     | deep   | off_floor | even  | the run ends in one long flat leap over the last metres, both arms still back | Shared_hsr_male_FastRun
A | -94>-86   | gather  | L_hand | left          | bent    | lean   | step_L    | build | lands on the left foot, left open hand winds up beside his head | aml_minion02/Ani_Skill01 0.50-0.70
A | -86>-80   | strike  | L_hand | right_forward | deep    | lean   | planted   | burst | open left hand sweeps across at head height, from his left to his right | aml_minion02/Ani_Skill01 0.70-0.85
A | -80>-64   | gather  | R_hand | right         | bent    | lean   | step_R    | build | the miss turns him, which winds the right open hand out to his right | aml_minion02/Ani_Skill01 1.85-2.08
A | -64>-58   | wait    | R_hand | none          | bent    | lean   | planted   | drift | right hand hangs cocked | aml_minion02/Ani_Skill01 2.08-2.12
A | -58>-52   | strike  | R_hand | left_forward  | bent    | lean   | planted   | burst | open right hand sweeps back the other way at chest height | aml_minion02/Ani_Skill01 2.12-2.24
A | -52>-40   | gather  | R_foot | back          | deep    | lean   | planted   | build | right knee folds, hips turned away | aml_minion02/Ani_Skill03 2.13-2.26
A | -40>-32   | wait    | R_foot | none          | deep    | lean   | planted   | drift | coiled on the left leg, chin down | aml_minion02/Ani_Skill03 2.26-2.30
A | -32>-26   | strike  | R_foot | up_forward    | upright | back   | planted   | burst | right leg whips straight up under the chin, body leans away | aml_minion02/Ani_Skill03 2.30-2.42
A | -26>-16   | gather  | both_hands | down      | deep    | lean   | planted   | build | the foot comes down into a crouch, both arms back, looking up at the enemy, right hand closes to a fist | HSR_Cut_KneelBack 1.05-1.18
A | -16>-4    | rise    | body   | up            | air     | back   | off_floor | rise  | leaps, right fist drawn back past the ear, left hand points at the enemy | ual2/Melee_Hook 0.04-0.17
A | -4>2      | strike  | R_hand | down_forward  | air     | lean   | off_floor | burst | right fist drives through the chest, body snaps straight | ual2/Melee_Hook 0.17-0.31
A | 2>12      | air     | R_hand | down_forward  | air     | lean   | off_floor | drift | holds the finished punch, coat and hair catch up | ual2/Melee_Hook 0.31-0.47
A | 12>20     | fall    | body   | down          | air     | slight | off_floor | fall  | feet come under the body | HSR_Cut_KneelBack 1.44-1.60
A | 20>30     | land    | both_hands | down      | deep    | lean   | planted   | brake | lands low | HSR_Cut_KneelBack 1.60-1.75
A | 30>62     | gesture | R_hand | none          | upright | back   | planted   | ease  | straightens up at once, right fist on his hip, looks past us with a bored face while the enemy crashes down somewhere; left hand hangs loose | HSR_Idle_HandOnHip 0.60-1.20
A | 62>64     | vanish  | body   | back          | upright | none   | hidden    | even  | not seen |
A | 64>70     | ready   | none   | none          | upright | none   | planted   | ease  | stands at his place, both hands hang loose | Mix_Idle 0.10-0.20
E | -152>-128 | stand    | in its idle
E | -128>-104 | notice   | head turns, weight goes to the back foot
E | -104>-96  | stand    | guard up
E | -96>-76   | sway     | V_LEAN: upper body leans back, feet stay
E | -76>-70   | stand    | straightening
E | -70>-50   | duck     | V_DUCK: knees bend, head and chest drop under the hand
E | -50>-30   | stand    | comes up off balance, straight into the kick
E | -30>-18   | launch   | H_LAUNCH_HIGH: chin first, back arched, flies straight up
E | -18>0     | hang     | almost stops, turning slowly, belly up
E | 0>28      | fly      | H_BLAST: folded round the fist, shoots far away and down
E | 28>40     | tumble   | L_BOUNCE: hits the floor and bounces once
E | 40>70     | lie      | lies still; gets up after the move
C | -84 | L_hand | head  | miss | 0.12 | none | - | only a thin line of wind behind the hand | light whoosh
C | -56 | R_hand | chest | miss | 0.10 | none | - | only a thin line of wind behind the hand | light whoosh, higher
C | -30 | R_foot | chin  | hit  | 0.00 | L2 | 4  | white star, spikes upward | heavy whoosh, thud
C | 0   | R_hand | chest | hit  | 0.00 | L3 | 14 | IMPACT_DRAWING; big white star, lines along the flight | crack and boom
G | -152 | 0.0  | 11.5 | 0.0 | 0.0
G | -144 | 0.0  | 11.5 | 0.0 | 0.0
G | -112 | 5.0  | 11.5 | 0.0 | 0.0
G | -94  | 10.3 | 11.5 | 0.0 | 0.0
G | -86  | 10.6 | 11.5 | 0.0 | 0.0
G | -30  | 10.6 | 11.5 | 0.0 | 0.0
G | -18  | 10.6 | 11.6 | 1.8 | 0.0
G | -16  | 10.6 | 11.6 | 1.8 | 0.0
G | -4   | 10.8 | 11.6 | 1.8 | 1.5
G | 0    | 10.9 | 11.6 | 1.8 | 1.5
G | 12   | 11.0 | 15.6 | 1.2 | 1.3
G | 20   | 11.0 | 16.2 | 0.5 | 0.0
G | 28   | 11.0 | 16.6 | 0.0 | 0.0
G | 40   | 11.0 | 17.4 | 0.0 | 0.0
G | 62   | 11.0 | 17.4 | 0.0 | 0.0
G | 64   | 0.0  | 17.4 | 0.0 | 0.0
G | 70   | 0.0  | 17.4 | 0.0 | 0.0
F | -152>-26 | focused | target | head lifted
F | -26>30   | focused | target | looks up, then down the punch
F | 30>62    | neutral | camera | level, eyelids low
F | 62>70    | neutral | target | level
H | -152>-26 | open    | open
H | -26>30   | fist    | open
H | 30>70    | fist    | relaxed
V | -144>-112 | dash_lines steel M      | CORE  | along his run                     | thin streaks near the floor
V | -94>-78   | dust_puff light M on hero | SMOKE | under his feet, where he lands    | 0.7 m
V | -32>-20   | blade_trail steel M on R_foot | CORE  | along the kicking foot              | 1.2 m, one upward streak
V | -30>-14   | hit_blunt steel M up    | CORE  | target's chin                     | 1.0 m, spikes up
V | -30>-8    | launch_streak steel M up | CORE | target, straight up               | 2 m
V | -29>-13   | dust_puff light L on hero | SMOKE | under his standing foot           | 1.2 m, a ring of dust
V | 0>18      | hit_blunt steel L auto  | CORE  | target's chest                    | 1.8 m, lines along the flight
V | 0>18      | hit_burst steel L       | CORE  | target's chest                    | 1.8 m
V | 1>61      | spark_shower steel M    | CORE  | target's chest                    | white sparks along the flight
V | 1>30      | launch_streak steel L auto | CORE | target, along its flight         | 5 m
M | -144>-62 | low_wide | follow | small, stays low                    | both fighters
M | -32>0    | wide     | follow | follows the enemy upward            | hero and enemy
M | 0>30     | wide     | shake  | strong, dies out                    | the flight
M | 30>62    | face     | cut    | still, close-up                     | from the front, his bored face alone
M | 62>70    | neutral  | return | smooth                              | battle view
N | -86 | swing                   | first swipe, only wind
N | -58 | swing                   | second swipe, only wind
N | -34 | swing_heavy             | the leg goes up
N | -30 | hit_heavy_body          | the kick
N | -8 | swing_heavy             | the fist
N | 0   | mydei_heavy_hit         | the punch
N | 40  | mydei_layer_heavy_stone | far away, the enemy lands; we only see his face
D | -144>-94 | coat and hair | trails behind the run
D | 0>20     | coat and hair | blown by the punch, then one swing
```
