# Move form: Shirou_Light_TraceAgain

Frames are 60 a second and frame 0 is the first hit; the others land on 24 and 48. This is OUR plan, made from the
established story; it is replaced if the owner supplies his own kit.

Story: Shirou's copies are not good yet. "The majority of the swords generated shatter upon impact due to their low
quality", and he answers by making the next one. In the Unlimited Blade Works route, 13 February, his second fight with
Kuzuki, the spoken words are "Trace, again". Sources: https://typemoon.fandom.com/wiki/Shirou_Emiya (Projection) and
http://walachia.web.fc2.com/spell/sirou.html .

Different from Archer: Archer's copies are strong and he breaks them on purpose as a trick. Shirou's break because he
is still learning, and he simply does not stop.

Voice line, no `N` row until it is recorded: 「投影、再開（トレース・オン）」 at frame 24, "Trace, again."

```form
MOVE: Shirou_Light_TraceAgain
HERO: shirou (twin blades: white Bakuya in the right hand, black Kanshou in the left hand; he starts empty-handed)
KIND: light
TARGET: one enemy
SENTENCE: He traces the twin blades on the run and hits three times: the white blade breaks on the first cut, the black one on the second, blue lines draw a new pair in his hands and he brings both down together.
FEEL: fierce, stubborn, quick
REFERENCE: Fate/stay night, Unlimited Blade Works: his copies shatter and he traces them again, second fight with Kuzuki
MUST_READ_AS: a right cut and the white blade bursts; a left cut and the black blade bursts; a new pair, both blades down together, the strongest hit
MUST_NOT: throwing a blade; a spin; a smooth dance like Archer; a pause between the hits
WEAPON: traced_pair: white blade in the right hand, black blade in the left hand
COLOUR: white steel on the cuts, cold blue-white shards and lines
A | -119>-111 | ready  | none       | none    | upright | none   | planted  | ease  | feet apart, both hands empty at his sides, fists closing |
A | -111>-41  | run    | body       | forward | bent    | lean   | run      | even  | runs in low and hard, both blades draw themselves in his fists as he runs, arms trailing behind his hips | Shared_hsr_male_FastRun
A | -41>-21   | gather | R_hand     | back    | bent    | lean   | step_L   | build | plants the front foot, white blade back behind his right shoulder; black blade in front of his chest in the left hand | ual1/Sword_Attack 0.03-0.24
A | -21>-6    | wait   | R_hand     | none    | bent    | slight | planted  | drift | holds the white blade back for a moment; black blade in front of him in the left hand | ual1/Sword_Attack 0.24-0.26
A | -6>2      | strike | R_hand     | down_forward | deep | lean | step_L  | burst | first cut: the white blade comes down across the enemy; left hand with the black blade swings back | ual1/Sword_Attack 0.38-0.51
A | 2>22      | gather | L_hand     | up      | bent    | slight | step_R   | build | the left arm lifts the black blade over his head; the empty right hand drops to his side | recipe
A | 22>26     | strike | L_hand     | down_forward | bent | lean | planted | burst | second cut: the left hand chops the black blade down across the enemy the other way; right hand by his side | recipe
A | 26>46     | gather | both_hands | up      | bent    | none   | planted  | build | both fists go up over his head and a new pair of blades draws itself in them | saber/Ani_Skill03 0.70-1.18
A | 46>50     | strike | both_hands | down_forward | deep | deep | step_L  | burst | third blow: he slams both fists down with both blades and his whole weight | saber/Ani_Skill03 1.40-1.95
A | 50>66     | hold   | both_hands | none    | deep    | deep   | step_R   | drift | stays down where the blow ended, both blades low in front of him, looking up at the enemy | saber/Ani_Skill03 2.00-2.30
A | 66>70     | vanish | body       | back    | upright | none   | hidden   | even  | not seen |
A | 70>80     | ready  | none       | none    | upright | none   | planted  | ease  | stands in his place as at the start, the twin blades fade out of his hands and leave them empty at his sides |
E | -119>-64 | stand   | in its idle
E | -64>-44 | notice  | sees him coming
E | -44>-29 | stand   | weight goes back
E | -29>0    | brace   | guard comes up, leans away from the blades
E | 0>24     | jolt    | knocked to one side, the guard opens
E | 24>48    | jolt    | knocked to the other side
E | 48>64    | skid    | the double blow pushes it back on both feet
E | 64>80    | recover | straightens, back in its place
C | 0  | R_hand     | shoulder | hit | 0.00 | L1 | 4 | one white line down to the left, the white blade bursts into shards | saber_light_hit, a clean blade, then glass, no swing sound
C | 24 | L_hand     | shoulder | hit | 0.00 | L1 | 4 | one white line down to the right, the black blade bursts into shards | saber_light_hit, a little higher, then glass
C | 48 | both_hands | chest    | hit | 0.00 | L2 | 8 | two lines crossing in an X and sparks | saber_heavy_hit, the deepest of the three
G | -119 | 0.0  | 11.5  | 0.0 | 0.0
G | -111 | 0.0  | 11.5  | 0.0 | 0.0
G | -41  | 9.4  | 11.5  | 0.0 | 0.0
G | -21  | 10.2 | 11.5  | 0.0 | 0.0
G | -6   | 10.2 | 11.5  | 0.0 | 0.0
G | 0    | 10.6 | 11.5  | 0.0 | 0.0
G | 48   | 10.6 | 11.5  | 0.0 | 0.0
G | 64   | 10.6 | 11.9  | 0.0 | 0.0
G | 66   | 10.6 | 11.9  | 0.0 | 0.0
G | 70   | 0.0  | 11.85 | 0.0 | 0.0
G | 80   | 0.0  | 11.5  | 0.0 | 0.0
F | -119>66 | angry   | target | level, teeth set
F | 66>80   | neutral | target | level
V | -41>-17 | dust_puff light S on hero         | SMOKE | under his front foot as he plants it | 0.8 m
V | 0>12    | slash_arc steel M down_left  | CORE | target's chest | 1.4 m, one line
V | 24>36   | slash_arc steel M down_right | CORE | target's chest | 1.4 m, one line the other way
V | 48>62   | slash_arc steel L down_left  | CORE | target's chest | 1.9 m, first half of the X
V | 48>62   | slash_arc steel L down_right | CORE | target's chest | 1.9 m, second half of the X
V | 48>66   | spark_shower_snap light M    | BODY | target's chest | sparks, only on the last hit
M | -119>-42 | wide    | follow | smooth | him from the side, running
M | -42>66   | target  | cut    | still  | both fighters from the side, head to knees, all three cuts in one picture
M | 66>80    | neutral | return | smooth | battle view
N | -109 | layer_lattice_hum | the lines run along the blades as he runs
N | -5   | swing | first cut
N | 2    | archer_layer_mark_glass | the white blade breaks
N | 20   | swing | second cut
N | 26   | archer_layer_mark_glass | the black blade breaks
N | 30   | layer_lattice_chime | the new pair draws itself
N | 44   | swing_heavy | both blades down
D | -109>-79 | blades | traced
D | 1>20     | right blade | shatters
D | 25>30    | left blade | shatters
D | 30>46    | blades | traced
D | -111>-41 | hair and coat | blown back by the run
D | 0>60     | hair and coat | one soft swing with each blow
D | 70>80    | blades | fades
```
