# Move form: Madara_Heavy_AshenWarden

Frames are 60 a second and frame 0 is the first blade's hit. From the owner's design
(`pipeline/madara/briefs/Madara_design.md`, "Heavy Attack"): he summons a four-armed spirit behind himself and it
strikes one enemy with four blades, one after another, while he barely moves. "Know your place."
His spoken line (Japanese) starts at frame -110 and is over before the first blade.

The spirit is our own guardian, the Ashen Warden: ember-red and dark-bronze layered plate, a blank mask with one
upright glowing slit under a crescent crest, hanging armour slabs that burn away into smoke instead of legs, and four
broad straight cleavers. (The design file still names another character's giant; the Warden stands in its place.)

The Warden is five props that stand in one place: the body (`warden`) and one per arm with its cleaver
(`warden_arm1` its upper left, `arm2` upper right, `arm3` lower left, `arm4` lower right, the giant's own sides).
They are built by `make_warden.py` and `make_warden_props.gd` in `assets/props/madara_warden/`; the size is always 5.00 m (at that
size the giant is about 14 m to the tips of its crest). `lock` is an arm's strike, `held` its draw back.

```form
MOVE: Madara_Heavy_AshenWarden
HERO: madara (a war fan in the right hand)
KIND: heavy
TARGET: one enemy
SENTENCE: He faintly smiles and raises his left hand, a giant four-armed ember guardian rises behind him, and its four blades come down on one enemy one after another while he only watches.
FEEL: cool, arrogant, composed, then huge power behind him
REFERENCE: the owner's design; our own guardian, the Ashen Warden (pictures in trash/madara_warden/)
MUST_READ_AS: a giant four-armed ember guardian rises behind him; four blades strike the enemy one by one; he hardly moves
MUST_NOT: him turning into the giant; all blades at once; shouting or a big swing of his own
WEAPON: gunbai: in the right hand
COLOUR: ember red, dark bronze and orange fire, white-gold flashes on the hits
X | hits | the owner's design asks for four blade strikes, one from each arm
A | -138>-126 | ready   | none   | none | upright | none | planted | ease  | stands at ease, the war fan rests low in his right hand at his side, left hand hangs loose by his side, eyes on the enemy |
A | -126>-96  | gesture | L_hand | up   | upright | none | planted | ease  | turns his left palm up and holds it up, on the raised palm, at chest height; the war fan rests low in his right hand at his side | recipe
A | -96>-24   | hold    | none   | none | upright | back | planted | drift | holds it up, on the raised left palm, chin tipped a little; the war fan rests low in his right hand at his side | recipe
A | -24>66    | hold    | none   | none | upright | back | planted | drift | still holds it up, on the raised left palm, quite still; the war fan rests low in his right hand at his side | recipe
A | 66>78     | hold    | none   | none | upright | none | planted | drift | holds it up, on the raised left palm, looks at the enemy; the war fan rests low in his right hand at his side | recipe
A | 78>132    | settle  | body   | none | upright | none | planted | ease  | the left hand comes down and hangs loose by his side; the war fan rests low in his right hand at his side |
E | -138>-76 | stand   | in its idle
E | -76>-50  | notice  | looks up at the guardian that rises behind him
E | -50>0    | brace   | guard comes up under the raised blades, leans back
E | 0>22     | jolt    | the first blade lands on its head and it jolts down
E | 22>44    | jolt    | the second blade cuts in slantwise and rocks it
E | 44>66    | jolt    | the third blade lands overhead and buckles its knees
E | 66>92    | skid    | the fourth blade crashes down and drives it back
E | 92>132   | recover | gets up slowly, back to its place
C | 0  | warden_arm1 | head  | hit | 0.00 | L2 | 8 | a white-gold slash from above, a heavy flash | saber_light_hit, deep metal and crystal; no swing sound
C | 22 | warden_arm2 | chest | hit | 0.00 | L2 | 8 | a slanted slash and an ember ring around the body | saber_light_hit
C | 44 | warden_arm3 | chest | hit | 0.00 | L2 | 10 | a brighter flash, the ground cracks | mydei_heavy_hit
C | 66 | warden_arm4 | body  | hit | 0.00 | L3 | - | the biggest blast, stones thrown up | saber_heavy_hit, deep boom
G | -138 | 0.0 | 11.5 | 0.0 | 0.0
G | 66   | 0.0 | 11.5 | 0.0 | 0.0
G | 92   | 0.0 | 12.1 | 0.0 | 0.0
G | 132  | 0.0 | 11.5 | 0.0 | 0.0
F | -138>96  | half_smile | target | eyes narrowed, chin down a little, head tilts 6 degrees to his left
F | 96>132   | neutral    | target | level
H | -138>-126 | grip | relaxed
H | -126>90   | grip | open
H | 90>132    | grip | relaxed
P | -120>-90 | warden      | appear | behind_hero | 5.00 m | smoke and embers rise behind him, then the plates, the mask and the crest
P | -90>90   | warden      | hover  | behind_hero | 5.00 m | towers over him, breathing
P | 90>120   | warden      | fade   | behind_hero | 5.00 m | dissolves
P | -90>-60  | warden_arm1 | appear | behind_hero | 5.00 m | the upper left arm grows out, its cleaver after
P | -60>-24  | warden_arm1 | hover  | behind_hero | 5.00 m | cleaver raised, pointing at the enemy
P | -24>0    | warden_arm1 | lock   | behind_hero | 5.00 m | winds back over the head and slams straight down
P | 0>24     | warden_arm1 | held   | behind_hero | 5.00 m | the blade stays in, then lifts away
P | 24>96    | warden_arm1 | hover  | behind_hero | 5.00 m | waits again
P | 90>120   | warden_arm1 | fade   | behind_hero | 5.00 m | dissolves
P | -86>-56  | warden_arm2 | appear | behind_hero | 5.00 m | the upper right arm
P | -56>-2   | warden_arm2 | hover  | behind_hero | 5.00 m | cleaver pointing at the enemy from its own side
P | -2>22    | warden_arm2 | lock   | behind_hero | 5.00 m | cuts down slantwise
P | 22>46    | warden_arm2 | held   | behind_hero | 5.00 m | the blade stays in, then lifts away
P | 46>96    | warden_arm2 | hover  | behind_hero | 5.00 m | waits again
P | 90>120   | warden_arm2 | fade   | behind_hero | 5.00 m | dissolves
P | -82>-52  | warden_arm3 | appear | behind_hero | 5.00 m | the lower left arm
P | -52>20   | warden_arm3 | hover  | behind_hero | 5.00 m | cleaver low, pointing at the enemy
P | 20>44    | warden_arm3 | lock   | behind_hero | 5.00 m | dips, swings up and comes down overhead
P | 44>68    | warden_arm3 | held   | behind_hero | 5.00 m | the blade stays in, then lifts away
P | 68>96    | warden_arm3 | hover  | behind_hero | 5.00 m | waits again
P | 90>120   | warden_arm3 | fade   | behind_hero | 5.00 m | dissolves
P | -78>-48  | warden_arm4 | appear | behind_hero | 5.00 m | the lower right arm
P | -48>40   | warden_arm4 | hover  | behind_hero | 5.00 m | cleaver low, waits longest
P | 40>66    | warden_arm4 | lock   | behind_hero | 5.00 m | the blade widens, goes far back and comes down hardest
P | 66>90    | warden_arm4 | held   | behind_hero | 5.00 m | stays buried in the ground at the enemy
P | 90>120   | warden_arm4 | fade   | behind_hero | 5.00 m | dissolves
V | -126>-76 | aura fire M                 | BODY  | the hero            | a deep ember glow around him
V | -122>-90 | dust_puff fire L on hero    | SMOKE | under the hero's feet | 1.6 m, the ground is blown away
V | 0>16     | slash_arc fire L down       | CORE  | target's head       | 2 m
V | 0>20     | hit_burst fire L            | CORE  | target's chest      | 1.8 m
V | 22>38    | slash_arc fire L down_left  | CORE  | target's chest      | 2 m
V | 23>52    | shock_floor fire M          | BODY  | under the target    | an ember ring along the floor
V | 44>62    | hit_burst fire L            | CORE  | target's chest      | 2 m, brighter
V | 45>100   | ground_crack fire L         | ROCK  | under the target    | cracks
V | 66>110   | blast fire XL               | CORE  | target's waist      | 3 m
V | 67>130   | lump_burst fire L           | BODY  | target's chest      | burning pieces
V | 68>140   | debris_rocks fire L         | ROCK  | under the target    | stones thrown up
M | -138>-24 | low_wide | cut | still | the whole guardian rising, him small before it
M | -24>120 | wide | cut | still | the guardian's blades and the whole enemy under them
M | 120>132 | neutral | return | smooth | battle view
W | -54>66 | dim         | the arena goes a little darker while the giant stands
W | -96>24 | fire glow  | ember light on the floor and on him, around his hand
W | 0>40    | fire light | around the enemy, fades
W | 66>100  | jolt        | strong: the floor jumps
N | -122 | layer_lattice_hum  | a low hum as the smoke rises
N | -110 | madara_vo_heavy    | a calm threat before the first blade (Japanese, one of three)
N | -88  | layer_lattice_chime | the blades form with a crystal sound
N | -16  | swing_heavy | the first blade
N | 8    | swing_heavy | the second blade
N | 30   | swing_heavy | the third blade
N | 50   | swing_heavy | the fourth blade
D | -122>-84 | hair and coat | lifted by the air rushing up
D | 66>96    | hair and coat | blown back by the blast
```
