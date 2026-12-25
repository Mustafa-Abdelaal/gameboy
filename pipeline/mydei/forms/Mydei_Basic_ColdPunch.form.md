# Move form: Mydei_Basic_ColdPunch

Frames are 60 a second and frame 0 is the hit. Words from the owner: "Give Mydei a basic attack. He walks up to the enemy without hurry, cracks his knuckles, and drives one heavy straight punch into its chest. Cold and sure of himself. Then he is back at his place."

```form
MOVE: Mydei_Basic_ColdPunch
HERO: mydei (bare fists in clawed gauntlets, no weapon)
KIND: basic
TARGET: one enemy
SENTENCE: He is gone from his place and already strolling the last steps up to the enemy, stops in front of it, presses his right fist into his left palm until the knuckles crack, and drives one heavy straight right punch into its chest; then he is back in his place.
FEEL: cool, cold, sure of himself, then one heavy punch
REFERENCE: the owner's words; a heavy straight punch as in boxing, from memory
MUST_READ_AS: he walks up without any hurry; he cracks his knuckles right in front of the enemy; one heavy straight punch into the chest
MUST_NOT: a run or a dash; a second punch; a swing from the side or from below; a leap
WEAPON: none
COLOUR: white-gold like his other effects, only on the punch
A | -130>-122 | ready   | none       | none    | upright | none   | planted | ease  | stands tall, both hands hang loose by his sides, eyes on the enemy |
A | -122>-118 | vanish  | body       | forward | upright | none   | hidden  | even  | not seen |
A | -118>-68  | walk    | body       | forward | upright | none   | run     | even  | strolls up to the enemy, back straight, chin up, eyes on the enemy; both hands hang loose by his sides | ual1/Walk_Formal_Loop
A | -68>-38   | gesture | both_hands | none    | upright | none   | planted | ease  | stands still before the enemy and cracks his knuckles, right fist pressed into the left palm at chest height | recipe
A | -38>-23   | gather  | R_hand     | back    | bent    | slight | planted | build | the right fist goes back low beside his ribs, right shoulder and hips turn away; left hand stays up in front of his chest | stock/Stock_Hook_Punch 0.45-0.70
A | -23>-7    | wait    | R_hand     | none    | bent    | slight | planted | drift | holds the drawn-back fist still, eyes on the enemy; left hand stays up in front of his chest | stock/Stock_Hook_Punch 0.70-0.77
A | -7>1      | strike  | R_hand     | forward | bent    | lean   | planted | burst | one straight punch at chest height, hips and shoulder behind it; left hand stays close to his chest | stock/Stock_Hook_Punch 0.92-1.10
A | 1>18      | hold    | R_hand     | none    | bent    | lean   | planted | drift | the arm stays straight out, fist where it landed, body quite still; left hand loose by his side | stock/Stock_Hook_Punch 1.10-1.17
A | 18>21     | vanish  | body       | back    | upright | none   | hidden  | even  | not seen |
A | 21>36     | ready   | none       | none    | upright | none   | planted | ease  | stands tall in his place, both hands hang loose by his sides |
E | -130>-106 | stand   | in its idle
E | -106>-86 | notice  | sees him standing there, weight goes back
E | -86>-56  | stand   | stands its ground, eyes on him
E | -56>0     | brace   | hears the knuckles, guard comes up, leans away
E | 0>14      | skid    | the chest caves in, pushed straight back on both feet
E | 14>36    | recover | straightens, back in its place
C | 0 | R_hand | chest | hit | 0.00 | L2 | - | a short hard burst on the chest, straight ahead | heavy dull thud; no swing sound
G | -130 | 0.0  | 11.5 | 0.0 | 0.0
G | -122 | 0.0  | 11.5 | 0.0 | 0.0
G | -118 | 9.66 | 11.5 | 0.0 | 0.0
G | -68  | 10.6 | 11.5 | 0.0 | 0.0
G | 0    | 10.6 | 11.5 | 0.0 | 0.0
G | 18   | 10.6 | 11.9 | 0.0 | 0.0
G | 21   | 0.0  | 11.85 | 0.0 | 0.0
G | 36   | 0.0  | 11.5 | 0.0 | 0.0
F | -130>-68 | cold    | target | level, chin up a little
F | -68>18   | cold    | target | chin down a little
F | 18>36    | cold    | target | level
V | -122>-96 | vanish_mark light S on hero | CORE  | his place in the row     | 1 m, thin
V | -119>-93 | appear_mark light S on hero | CORE  | two steps before the enemy | 1 m, thin
V | -7>14    | blade_trail light S on R_hand | CORE | behind the right fist    | 0.6 m, thin
V | 0>24     | hit_blunt light M           | CORE  | target's chest           | 1 m, short and hard
M | -118>18  | target  | cut    | still  | both fighters from the side, head to knees
M | 18>36    | neutral | return | smooth | battle view
N | -52 | knuckle_crack | a dry crack of the knuckles
N | -7  | swing_heavy | the fist cuts the air
N | -6  | mydei_vo_attack | his short shout, with the punch (not at the start: he walks up silent)
D | -118>-68 | skirt and scarf | trails the walk
D | 0>18     | hair and scarf  | one soft swing
```
