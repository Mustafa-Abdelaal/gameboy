# Move form: Shirou_Basic_TraceOn

Frames are 60 a second and frame 0 is the hit. This is OUR plan, made from the established story; it is replaced if the
owner supplies his own kit.

Story: the Unlimited Blade Works route, 8 February, the fight against Kuzuki. Shirou stands there with empty hands, says
"Trace, on" and for the first time makes Kanshou and Bakuya, the black and white twin blades he has seen Archer use.
Sources: https://typemoon.fandom.com/wiki/Shirou_Emiya (Projection) and the list of spoken spells by date at
http://walachia.web.fc2.com/spell/sirou.html .

Different from Archer: Archer already holds his blades and moves lightly. Shirou starts with nothing in his hands, runs
the whole way, and puts his whole body into one cut that is a bit too big.

Voice line, no `N` row until it is recorded: 「投影、開始（トレース・オン）」 at frame -119, "Trace, on."

```form
MOVE: Shirou_Basic_TraceOn
HERO: shirou (twin blades: white Bakuya in the right hand, black Kanshou in the left hand; he starts empty-handed)
KIND: basic
TARGET: one enemy
SENTENCE: Blue lines draw the twin blades in his empty hands, he runs in, leaps the last stretch, plants himself, hauls the white blade back and cuts down across the enemy with his whole body, and is back in his place.
FEEL: fierce, stubborn, all in; a schoolboy who was never taught
REFERENCE: Fate/stay night, Unlimited Blade Works, Shirou against Kuzuki: the first time he traces Kanshou and Bakuya
MUST_READ_AS: empty hands, then blue lines become two short swords; he runs there himself; one big honest cut with the white blade
MUST_NOT: a second cut; a spin or flourish; throwing a blade; a calm one-handed Archer pose
WEAPON: traced_pair: white blade in the right hand, black blade in the left hand
COLOUR: cold blue-white lines while the blades are drawn, white steel on the cut
A | -121>-91 | draw   | both_hands | none    | upright | none   | planted  | ease  | feet apart, both forearms held out in front of his belly, fists closing on nothing as the blades draw themselves in them | recipe
A | -91>-59  | run    | body       | forward | bent    | lean   | run      | even  | runs in low and hard, both blades trailing behind his hips | Shared_hsr_male_FastRun
A | -59>-41  | pounce | body       | forward | air     | lean   | off_floor| even  | one flat leap over the last stretch, white blade out to his right, black blade in front of his chest | recipe
A | -41>-21  | gather | R_hand     | back    | bent    | slight | planted  | build | lands on both feet with bent knees and in the same motion the right arm goes far back behind his shoulder; left hand with the black blade points at the enemy | ual1/Sword_Attack 0.03-0.24
A | -21>-6   | wait   | R_hand     | none    | bent    | slight | planted  | drift | holds the white blade back, quite still for a moment; left hand with the black blade stays out in front | ual1/Sword_Attack 0.24-0.26
A | -6>2     | strike | R_hand     | down_forward | deep | deep | step_L  | burst | long lunge, the white blade comes down across the enemy; left arm with the black blade swings back behind him | ual1/Sword_Attack 0.38-0.51
A | 2>18     | hold   | R_hand     | none    | deep    | deep   | planted  | drift | stays down in the lunge at the end of the cut; left arm with the black blade out behind him | ual1/Sword_Attack 0.60-0.67
A | 18>22    | vanish | body       | back    | upright | none   | hidden   | even  | not seen |
A | 22>36    | ready  | none       | none    | upright | none   | planted  | ease  | stands in his place as at the start, the twin blades fade out of his hands and leave them empty at his sides |
E | -121>-66 | stand   | in its idle
E | -66>-38  | notice  | sees him coming, weight goes back
E | -38>0    | brace   | guard comes up, leans away from the blade
E | 0>16     | skid    | the cut pushes it back on both feet
E | 16>36    | recover | straightens, back in its place
C | 0 | R_hand | chest | hit | 0.00 | L2 | - | one white steel line from upper right to lower left and sparks | saber_light_hit, a clean blade on the body, no swing sound
G | -121 | 0.0  | 11.5  | 0.0 | 0.0
G | -91  | 0.0  | 11.5  | 0.0 | 0.0
G | -59  | 5.0  | 11.5  | 0.0 | 0.0
G | -50  | 7.4  | 11.5  | 0.0 | 0.5
G | -41  | 9.8  | 11.5  | 0.0 | 0.0
G | -6   | 9.8  | 11.5  | 0.0 | 0.0
G | 0    | 10.6 | 11.5  | 0.0 | 0.0
G | 16   | 10.6 | 11.9  | 0.0 | 0.0
G | 18   | 10.6 | 11.9  | 0.0 | 0.0
G | 22   | 0.0  | 11.85 | 0.0 | 0.0
G | 36   | 0.0  | 11.5  | 0.0 | 0.0
F | -121>-91 | focused | hand   | chin down a little
F | -91>-12  | focused | target | level
F | 18>36     | neutral | target | level
V | -61>-41 | dust_puff light S        | SMOKE | under his feet as he jumps | 0.8 m
V | -41>-17 | dust_puff light S        | SMOKE | under his feet as he lands | 0.8 m
V | -6>14   | blade_trail steel M      | CORE  | along the white blade      | 1 m
V | 0>14    | slash_arc steel M down_left | CORE | target's chest           | 1.4 m, one line
V | 0>14    | spark_shower_snap light S | BODY | target's chest             | a few sparks
M | -121>-91 | face   | cut    | still  | waist to hair, both hands
M | -91>-39  | wide   | follow | smooth | him from the side, running
M | -39>18    | target | cut    | still  | both fighters from the side, head to knees
M | 18>36     | neutral| return | smooth | battle view
N | -119 | layer_lattice_hum | the lines run along the blades
N | -93 | layer_lattice_chime | the blades are finished
N | -5   | swing | the white blade cuts the air
D | -119>-91 | blades | traced
D | -91>-41  | hair and coat | blown back by the run
D | 2>24      | hair and coat | one soft swing
```
