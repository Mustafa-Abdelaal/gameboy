# Move form: Madara_Light_GreatFireAnnihilation

Frames are 60 a second and frame 0 is the first burst landing. From the owner's design (`pipeline/madara/briefs/Madara_design.md`,
"Light Attack"): a quick hand sign, a breath, and fire that covers the whole enemy side, with him planted and never looking like he tries.
Changed from the design, by the owner's rule that a light attack hits 2 to 5 times with the last one biggest and ends quickly:

- Three fire bursts instead of one wall. The first two are short, the third is the wall.
- One hand makes the sign and then stays there; the war fan hangs still in the other. No two-hand signs.
- The camera shows him from the front, then the whole arena, then goes home. No slow pan, and no last shot of the burning ground.
- He ends straight back in idle: no closing smirk (and his model has no face shapes yet, so eyes and mouth do not move).
- One voice line, the name of the technique in Japanese ("Katon: Gouka Mekkyaku"). The planned "Burn." is left out: there is no room for both. There is no music swell yet.

The number of hits also stands in `content/moves/madara_light.tres`: it needs 3 hits, aimed at all enemies.

```form
MOVE: Madara_Light_GreatFireAnnihilation
HERO: madara (a war fan in the right hand)
KIND: light
TARGET: all enemies; each of the three bursts washes over every one of them
SENTENCE: He brings one hand up in a quiet sign at his chest, draws a breath, and breathes three bursts of fire across all the enemies, the last one far the biggest, without moving from his place.
FEEL: cool, calm, arrogant, effortless
REFERENCE: the owner's design; the hand sign and the breath of fire of the Great Fire Annihilation technique in Naruto, from memory
MUST_READ_AS: one small hand sign and he is not trying; the fire comes out of his mouth; three bursts, the last one swallows the whole enemy line
MUST_NOT: a walk or a run; both hands waving; a swing of the fan; a throw of the arm
WEAPON: gunbai: in the right hand, held low and still
COLOUR: deep orange and red flames, a white-yellow middle
A | -100>-76 | ready   | none   | none    | upright | none   | planted | ease  | stands at ease, the war fan hangs low at his right side, left hand loose by his side, only his eyes move to the enemies |
A | -76>-40  | gesture | L_hand | none    | upright | none   | planted | ease  | holds the left hand up chest high in a quiet one-hand sign, well below his mouth; the fan stays low at his right side | recipe
A | -40>-20  | gather  | head   | back    | upright | back   | planted | build | draws one breath, chest rising and chin lifting a little; still holds the left hand up at his chest | recipe
A | -20>-2   | wait    | head   | none    | upright | back   | planted | drift | holds the breath, quite still, eyes on the enemies; still holds the left hand up at his chest | recipe
A | -2>2     | strike  | head   | forward | upright | slight | planted | burst | the head comes forward and he breathes the first burst, shoulders level; still holds the left hand up at his chest | recipe
A | 2>14     | follow  | head   | back    | upright | none   | planted | brake | the head eases back, drawing the next breath; still holds the left hand up at his chest | recipe
A | 14>22    | wait    | head   | none    | upright | none   | planted | drift | quite still behind the first fire; still holds the left hand up at his chest | recipe
A | 22>26    | strike  | head   | forward | upright | slight | planted | burst | breathes the second burst with a short push of the head; still holds the left hand up at his chest | recipe
A | 26>32    | follow  | head   | back    | upright | none   | planted | brake | the head eases back again; still holds the left hand up at his chest | recipe
A | 32>40    | gather  | head   | back    | upright | back   | planted | build | one deeper breath, the chin lifts; still holds the left hand up at his chest | recipe
A | 40>46    | wait    | head   | none    | upright | back   | planted | drift | holds it for an instant; still holds the left hand up at his chest | recipe
A | 46>50    | strike  | head   | forward | upright | lean   | planted | burst | breathes the third burst, far the biggest, and leans in from the waist; still holds the left hand up at his chest | recipe
A | 50>58    | follow  | head   | none    | upright | lean   | planted | brake | stays leaning in behind the fire; still holds the left hand up at his chest | recipe
A | 58>84    | settle  | body   | none    | upright | none   | planted | ease  | closes his mouth and straightens, left hand sinks and hangs loose by his side, the fan still low at his right side |
E | -100>-24 | stand   | in its idle
E | -24>0    | brace   | throws an arm up before its face, leans away from the heat
E | 0>24     | jolt    | the fire washes over it, head and chest snap back
E | 24>48    | jolt    | washed again, knees give a little
E | 48>62    | skid    | the big burst drives it back a step, feet scraping
E | 62>84    | recover | straightens, back in its place
C | 0  | head | body | hit | 0.00 | L1 | 4  | orange flash | light roar of flame, no swing sound
C | 24 | head | body | hit | 0.00 | L1 | 4  | orange flash | light roar of flame
C | 48 | head | body | hit | 0.00 | L2 | 12 | white-yellow flash, the whole enemy line in flame | heavy roaring blast
G | -100 | 0.0 | 11.5 | 0.0 | 0.0
G | 48   | 0.0 | 11.5 | 0.0 | 0.0
G | 62   | 0.0 | 12.0 | 0.0 | 0.0
G | 84   | 0.0 | 11.5 | 0.0 | 0.0
F | -100>-82 | neutral | target | level
F | -82>-40  | focused | target | chin down a little, eyes narrow
F | -40>-2   | focused | target | chin up a little for the breath
F | -2>14    | focused | target | chin down, behind the first fire
F | 14>22    | focused | target | level
F | 22>32    | focused | target | chin down, behind the second fire
F | 32>46    | focused | target | chin up a little for the deeper breath
F | 46>58    | focused | target | chin down, behind the great fire
F | 58>84    | focused | target | level
H | -76>58 | grip | point
V | -30>-2  | charge_gather fire S            | CORE  | his hand at his mouth               | 0.4 m, small glow before the breath
V | -6>18   | twin_fire_breath fire M | CORE | from the hero's mouth to the enemies | 11 m long, 3 m wide at the end
V | 44>72   | fire_wall fire M | CORE | from the hero's mouth to the enemies | 11 m long, 7 m wide at the end, 3 m high
V | 0>20    | hit_burst fire M up             | CORE  | every enemy's chest                 | 1.2 m
V | 24>44   | hit_burst fire M up             | CORE  | every enemy's chest                 | 1.2 m
V | 48>70   | blast fire XL                   | BODY  | the middle of the enemy line        | 4 m
V | 48>80   | dust_puff fire L                | SMOKE | under the enemies' feet             | 2 m
V | 50>84   | embers fire L                   | BODY  | over the enemy line                 | they drift down
M | -100>-40 | face    | cut    | still  | from the front, waist to head: his eyes and the hand sign
M | -40>84 | neutral | return | smooth | battle view
W | -70>-6 | fire glow | weak, around his hand and face
W | -6>60 | fire light | on the floor and the bodies, strong on the last burst
N | -100 | madara_vo_light | the name of the fire technique, spoken through the sign and into the first burst
N | -2  | fr_cast_sweep | the roar of the first burst
N | 44  | fr_hit_fall | the big burst
D | -40>0  | hair and coat | lift
D | 0>58   | hair and coat | blown back by the heat
```
