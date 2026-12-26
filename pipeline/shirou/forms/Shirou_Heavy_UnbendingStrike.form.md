# Move form: Shirou_Heavy_UnbendingStrike

Frames are 60 a second and frame 0 is the hit. This is OUR plan, made from the established story; it is replaced if the
owner supplies his own kit.

Story: the Unlimited Blade Works route, the duel with Archer. Shirou is slower, weaker and already hurt, his copies keep
breaking, and he will not stop. He wins with one straight blow with everything he has in it, which Archer sees coming and
does not turn away. Sources: https://typemoon.fandom.com/wiki/Shirou_Emiya and the quotes of that duel at
https://typemoon.wiki.cre.jp/wiki/衛宮士郎 .

Different from Archer: no technique, no bigger blade (Overedge is Archer's), no trick. He runs straight at the enemy and
pushes the white blade forward with his whole body. Afterwards he is out of breath and the copies fall to pieces in his hands.

Voice line, no `N` row until it is recorded: 「けど、自分には負けられない！」 at frame -60, "But I can't lose to myself!"

```form
MOVE: Shirou_Heavy_UnbendingStrike
HERO: shirou (twin blades: white Bakuya in the right hand, black Kanshou in the left hand; he starts empty-handed)
KIND: heavy
TARGET: one enemy
SENTENCE: He draws the twin blades, runs straight at the enemy without any guard, pulls the white blade back beside his hip and drives it forward with his whole body; the light goes right through the enemy, and only then do the blades fall to pieces in his hands.
FEEL: fierce, desperate, stubborn; it hurts and he does it anyway
REFERENCE: Fate/stay night, Unlimited Blade Works, the last blow of Shirou's duel with Archer
MUST_READ_AS: he runs straight in with no guard; one thrust with the white blade and all his weight behind it; the blades break afterwards and he stands there out of breath
MUST_NOT: a second blow; a bigger or longer blade; a jump or a spin; a cool pose at the end
WEAPON: traced_pair: white blade in the right hand, black blade in the left hand
COLOUR: cold blue-white, one white flash on the hit
A | -125>-95 | cast   | both_hands | none    | bent    | slight | planted  | ease  | feet wide, both hands in front of his belly, he draws both hands apart hard, each fist closing on nothing as a blade draws itself in it | recipe
A | -95>-41  | run    | body       | forward | bent    | deep   | run      | even  | runs straight in, body far forward, both blades trailing behind his hips, no guard at all | Shared_hsr_male_FastRun
A | -41>-21  | gather | R_hand     | back    | deep    | lean   | step_L   | build | the left foot stamps down in front, the white blade is pulled back beside his right hip; black blade in front of his chest in the left hand | acheron/Ani_Skill03_01 0.00-0.18
A | -21>-6   | wait   | R_hand     | none    | deep    | lean   | planted  | drift | coiled behind the white blade, quite still for a moment; black blade in front of his chest in the left hand | acheron/Ani_Skill03_01 0.18-0.20
A | -6>2     | strike | R_hand     | forward | deep    | deep   | step_R   | burst | one straight thrust, right arm long, hips and shoulders behind it; left arm with the black blade swings back behind him | acheron/Ani_Skill03_01 0.20-0.31
A | 2>48     | hold   | R_hand     | none    | deep    | deep   | planted  | drift | stays in the thrust, arm straight, still pushing, eyes on the enemy; left arm with the black blade out behind him | acheron/Ani_Skill03_01 0.31-0.33
A | 48>78    | settle | none       | none    | bent    | slight | planted  | ease  | straightens slowly, both arms sink, shoulders heave, the blades fall to pieces in his hands |
A | 78>82    | vanish | body       | back    | upright | none   | hidden   | even  | not seen |
A | 82>92   | ready  | none       | none    | upright | none   | planted  | ease  | stands in his place as at the start, both hands empty at his sides |
E | -125>-64 | stand   | in its idle
E | -64>-44 | notice  | sees him coming straight at it
E | -44>-29 | stand   | weight goes back
E | -29>0    | brace   | guard comes up, leans away from the blade
E | 0>24     | launch  | the thrust lifts it off its feet and throws it back
E | 24>38    | tumble  | comes down on its back and rolls
E | 38>66    | lie     | lies on the ground
E | 66>92   | recover | gets up, back in its place
C | 0 | R_hand | chest | hit | 0.00 | L3 | - | one white flash on the chest and a hard cold line out through the back | saber_heavy_hit, a deep blade blow with a low boom, no swing sound
G | -125 | 0.0  | 11.5 | 0.0 | 0.0
G | -95  | 0.0  | 11.5 | 0.0 | 0.0
G | -41  | 8.4  | 11.5 | 0.0 | 0.0
G | -21  | 9.6  | 11.5 | 0.0 | 0.0
G | -6   | 9.6  | 11.5 | 0.0 | 0.0
G | 0    | 10.5 | 11.5 | 0.0 | 0.0
G | 12   | 10.5 | 13.0 | 1.0 | 0.0
G | 24   | 10.5 | 14.3 | 0.0 | 0.0
G | 38   | 10.5 | 14.9 | 0.0 | 0.0
G | 66   | 10.5 | 14.9 | 0.0 | 0.0
G | 78   | 10.5 | 13.3 | 0.0 | 0.0
G | 82   | 0.0  | 12.7 | 0.0 | 0.0
G | 92   | 0.0  | 11.5 | 0.0 | 0.0
F | -125>48 | angry   | target | chin down, teeth set
F | 48>78   | pain    | target | mouth open, breathing hard
F | 78>92  | neutral | target | level
V | -41>-17 | dust_puff light M on hero      | SMOKE | under his left foot as it stamps down | 1 m
V | -21>-4  | air_streaks steel M      | BODY  | round him                              | thin lines pulled toward the white blade
V | -6>16   | blade_trail steel L      | CORE  | along the white blade                  | 1.5 m
V | 0>30    | hit_burst steel L        | CORE  | target's chest                         | 1.8 m
V | 0>24    | launch_streak steel L    | CORE  | from the target's chest out behind it  | 4 m, straight and flat
V | 2>62    | spark_shower light M     | BODY  | target's chest                         | sparks fly on with the enemy
V | 2>90    | ground_crack steel M on hero   | ROCK  | under his front foot                   | 1.5 m
M | -125>-95 | face    | cut    | still  | waist to hair, both blades drawing themselves
M | -95>-43  | target  | cut    | still  | both fighters from the side, he runs into the picture with no guard
M | -43>78   | target  | cut    | still  | both fighters from the side, head to feet, the enemy flies out to the right
M | 78>92   | neutral | return | smooth | battle view
W | 0>16     | jolt | strong
N | -123 | layer_lattice_hum | the lines run along the blades
N | -97 | layer_lattice_chime | the blades are finished
N | -21  | layer_lattice_suck | the breath before the blow
N | -5   | swing_heavy | the thrust
N | 2    | mydei_layer_heavy_stone | the floor cracks under his foot
N | 54   | archer_layer_mark_glass | the blades fall to pieces
D | -123>-95 | blades | traced
D | -95>-41  | hair and coat | blown back by the run
D | 0>30     | hair and coat | pushed back by the blast of the hit
D | 54>78    | blades | shatters
```
