# Move form: Gintoki_Heavy_KickAndSend

Frames are 60 a second and frame 0 is the main hit (the punch). Words from the owner: "he runs in low like a ninja, arms back, swings two open hands that the enemy evades, kicks the enemy upwards, then punches them out of the air, sending them far". Started from `docs/animation/examples/Pounce_Swipes_Launch_Punch.form.md`.

Cut to come close to 4 seconds: no hop home (he blinks), the enemy does not get up inside the move, short hold after the landing. No blow was cut.

```form
MOVE: Gintoki_Heavy_KickAndSend
HERO: gintoki (bare hands; both swords stay at his left hip)
KIND: heavy
TARGET: one enemy
SENTENCE: He runs in low with both arms streaming back, swipes with one open hand and then the other while the enemy dodges, kicks it straight up, leaps and punches it out of the air so it flies far.
FEEL: wild, sharp, then heavy
REFERENCE: ninja run with the arms back; the earlier example form; the owner's words
MUST_READ_AS: low ninja run, arms back; two open-hand swipes that miss; a kick up, then a punch that sends the enemy far
MUST_NOT: swords drawn; closed fists before the punch; the enemy standing still during the swipes
WEAPON: none; hands open until -22, right fist from -22
COLOUR: white-blue; white only on the two hits
A | -164>-156 | ready  | none   | none         | upright | none   | planted   | ease  | stands loose, eyes on the enemy |
A | -156>-148 | gather | body   | down         | deep    | deep   | planted   | build | drops low, both arms sweep back behind him |
A | -148>-108 | run    | body   | forward      | bent    | deep   | run       | even  | ninja run, chest low, both arms straight back, head up and eyes on the enemy |
A | -108>-88  | gather | R_hand | right        | bent    | lean   | step_L    | build | plants the left foot, right open hand swings out wide to his right | recipe
A | -88>-82   | strike | R_hand | left_forward | bent    | lean   | planted   | burst | open right hand sweeps across at head height, from his right to his left | recipe
A | -82>-70   | gather | L_hand | left         | bent    | lean   | step_R    | build | the miss turns him, which winds the left open hand out to his left | recipe
A | -70>-62   | wait   | L_hand | none         | bent    | lean   | planted   | drift | left hand hangs cocked | recipe
A | -62>-56   | strike | L_hand | right_forward | bent   | lean   | planted   | burst | open left hand sweeps back the other way at chest height | recipe
A | -56>-48   | follow | L_hand | right        | deep    | slight | planted   | brake | turns with the miss and sinks onto the left leg | recipe
A | -48>-40   | gather | R_foot | back         | deep    | lean   | planted   | build | right knee folds, hips turned away |
A | -40>-34   | wait   | R_foot | none         | deep    | lean   | planted   | drift | coiled on the left leg, chin down |
A | -34>-28   | strike | R_foot | up_forward   | upright | back   | planted   | burst | right leg whips straight up under the chin, body leans away | aml_minion02/Ani_Skill03 2.30-2.42
A | -28>-22   | follow | R_foot | down         | bent    | slight | planted   | brake | foot comes straight down into a crouch, eyes up |
A | -22>-14   | gather | both_hands | down     | deep    | lean   | planted   | build | crouches, arms back, looking up at the enemy, right hand closes to a fist |
A | -14>-6    | rise   | body   | up           | air     | back   | off_floor | rise  | leaps, right fist drawn back past the ear, left hand points at the enemy | ual2/Melee_Hook 0.04-0.17
A | -6>2      | strike | R_hand | down_forward | air     | lean   | off_floor | burst | right fist drives through the chest, body snaps straight | ual2/Melee_Hook 0.17-0.31
A | 2>12      | air    | R_hand | down_forward | air     | lean   | off_floor | drift | holds the finished punch, coat and hair catch up | ual2/Melee_Hook 0.31-0.47
A | 12>24     | fall   | body   | down         | air     | slight | off_floor | fall  | feet come under the body |
A | 24>30     | land   | both_hands | down     | kneel   | lean   | planted   | brake | lands low, one hand on the floor |
A | 30>40     | hold   | body   | none         | deep    | lean   | planted   | drift | crouched, watching the enemy land far away |
A | 40>44     | vanish | body   | back         | upright | none   | hidden    | even  | not seen |
A | 44>64     | settle | body   | none         | upright | none   | planted   | ease  | stands at his place |
E | -164>-128 | stand    | in its idle
E | -128>-100 | notice   | head turns, weight goes to the back foot
E | -100>-92  | stand    | guard up
E | -92>-78   | sway     | V_LEAN: upper body leans back, feet stay
E | -78>-66   | stand    | straightening
E | -66>-52   | duck     | V_DUCK: knees bend, head and chest drop under the hand
E | -52>-32   | brace    | comes up off balance into the kick
E | -32>-20   | launch   | H_LAUNCH_HIGH: chin first, back arched, flies straight up
E | -20>0     | hang     | almost stops, turning slowly, belly up
E | 0>28      | fly      | H_BLAST: folded round the fist, shoots far away and down
E | 28>40     | tumble   | L_BOUNCE: hits the floor and bounces once
E | 40>64     | lie      | lies still; gets up after the move
C | -86 | R_hand | head  | miss | 0.12 | none | - | slash_arc (missing), thin and faint | light whoosh
C | -58 | L_hand | chest | miss | 0.10 | none | - | slash_arc (missing), thin and faint | light whoosh, higher
C | -32 | R_foot | chin  | hit  | 0.00 | L2 | - | hit_blunt (missing), spikes up | heavy whoosh, thud
C | 0   | R_hand | chest | hit  | 0.00 | L3 | - | hit_blunt (missing), lines along the flight | crack and boom
G | -164 | 0.0 | 6.3  | 0.0 | 0.0
G | -156 | 0.0 | 6.3  | 0.0 | 0.0
G | -148 | 0.0 | 6.3  | 0.0 | 0.0
G | -108 | 5.2 | 6.3  | 0.0 | 0.0
G | -88  | 5.4 | 6.3  | 0.0 | 0.0
G | -32  | 5.4 | 6.3  | 0.0 | 0.0
G | -20  | 5.4 | 6.4  | 1.8 | 0.0
G | -14  | 5.4 | 6.4  | 1.8 | 0.0
G | -6   | 5.6 | 6.4  | 1.8 | 1.5
G | 0    | 5.7 | 6.4  | 1.8 | 1.5
G | 12   | 5.8 | 10.4 | 1.2 | 1.4
G | 24   | 5.8 | 11.2 | 0.2 | 0.0
G | 28   | 5.8 | 11.4 | 0.0 | 0.0
G | 40   | 5.8 | 12.2 | 0.0 | 0.0
G | 44   | 0.0 | 12.2 | 0.0 | 0.0
G | 64   | 0.0 | 12.2 | 0.0 | 0.0
F | -164>-22 | focused | target | head lifted
F | -22>12   | focused | target | looks up, then down the punch
F | 12>64    | neutral | target | level
V | -148>-112 | dust_puff light M | SMOKE | at his running feet | 0.7 m
V | -32>-16   | hit_burst light M up | CORE | target's chin | 1.2 m
V | 0>18      | hit_burst light L down_right | CORE | target's chest | 1.8 m
V | 28>44     | dust_puff light M | SMOKE | where the enemy lands | 1.0 m
M | -108>-60 | low_wide | push   | small, stays low          | both fighters
M | -34>-2  | wide     | follow | follows the enemy upward  | hero and enemy
M | 0>24    | wide     | shake  | strong, dies out          | the flight
M | 38>60   | neutral  | return | smooth                    | battle view
D | -148>-108 | coat and hair | trails behind the run
D | 0>20     | coat and hair | blown by the punch, then one swing
```
