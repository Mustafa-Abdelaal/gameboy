# Move form: Madara_Basic_GunbaiStrike

Frames are 60 a second and frame 0 is the hit. From the owner's design (`pipeline/madara/briefs/Madara_design.md`, "Basic Attack"):
one effortless, brutally efficient strike with his war fan (gunbai). No hand signs, no chakra, no spirit guardian. "Hmph."
His spoken line (Japanese, one of three) starts when he is beside the enemy.

```form
MOVE: Madara_Basic_GunbaiStrike
HERO: madara (a war fan in the right hand)
KIND: basic
TARGET: one enemy
SENTENCE: He tips his head at the enemy, is suddenly beside it, takes one short step, draws the war fan back, sweeps it flat from his right to his left, and is back in his place.
FEEL: cool, bored, arrogant, then one heavy sweep
REFERENCE: the owner's design; a flat two-metre fan swung from the hips, from memory
MUST_READ_AS: he is not trying at all; the big fan is drawn back and waits; one flat sweep that knocks the enemy back
MUST_NOT: a second swing; an overhead chop; a run; a spin
WEAPON: gunbai: in the right hand
COLOUR: white-blue on the sweep, one white flash on the hit
A | -126>-92 | ready  | none   | none    | upright | none   | planted | ease  | stands at ease, the war fan hangs low at his right side, left hand hangs loose by his side, his head tips a little forward as he eyes the enemy |
A | -92>-88  | vanish | body   | forward | upright | none   | hidden  | even  | not seen |
A | -88>-58  | ready  | none   | none    | upright | none   | planted | ease  | stands beside the enemy as if he had always been there, fan low at his right side, left hand loose by his side |
A | -58>-40  | step   | R_foot | forward | bent    | slight | step_R  | ease  | one short unhurried step in, the fan still low at his right side; left hand loose by his side |
A | -40>-22  | gather | blade  | back    | bent    | slight | planted | build | the right elbow bends and the fan goes back behind him, right shoulder and hips turn away; left hand loose by his side |
A | -22>-4   | wait   | blade  | none    | bent    | slight | planted | drift | holds the fan back, quite still, eyes on the enemy; left hand loose by his side |
A | -4>2     | strike | blade  | left    | bent    | lean   | planted | burst | one flat sweep at chest height from his right to his left, hips and shoulders first; left hand loose by his side |
A | 2>18     | hold   | blade  | none    | bent    | lean   | planted | drift | lets the fan finish its arc and rests in it, chin level; left hand loose by his side |
A | 18>22    | vanish | body   | back    | upright | none   | hidden  | even  | not seen |
A | 22>36    | ready  | none   | none    | upright | none   | planted | ease  | stands in his place as at the start, fan low at his right side, left hand loose by his side |
E | -126>-46 | stand   | in its idle
E | -46>-26  | notice  | finds him beside it, weight goes back
E | -26>0    | brace   | guard comes up, leans away from the fan
E | 0>16     | skid    | the fan takes it across the chest and pushes it back on both feet
E | 16>36    | recover | straightens, back in its place
C | 0 | blade | chest | hit | 0.00 | L2 | - | a brief white flash and a flat white-blue line across the chest | hit_heavy_body, heavy wood on the body, no swing sound
G | -126 | 0.0  | 11.5 | 0.0 | 0.0
G | -92  | 0.0  | 11.5 | 0.0 | 0.0
G | -88  | 9.5  | 11.5 | 0.0 | 0.0
G | -58  | 9.5  | 11.5 | 0.0 | 0.0
G | -40  | 10.2 | 11.5 | 0.0 | 0.0
G | 0    | 10.2 | 11.5 | 0.0 | 0.0
G | 16   | 10.2 | 11.9 | 0.0 | 0.0
G | 18   | 10.2 | 11.9 | 0.0 | 0.0
G | 22   | 0.0  | 11.85 | 0.0 | 0.0
G | 36   | 0.0  | 11.5 | 0.0 | 0.0
F | -126>-92 | cold    | target | chin down a little
F | -88>18   | cold    | target | level
F | 18>36    | neutral | target | level
V | -92>-68  | vanish_mark steel S on hero | CORE  | his place in the row        | 1 m, thin
V | -89>-65  | appear_mark steel S on hero | CORE  | beside the enemy            | 1 m, thin
V | -6>18    | blade_trail steel L         | CORE  | along the edge of the fan   | 2 m, broad
V | 0>16     | slash_arc steel M across_rl | CORE  | target's chest              | 1.6 m, one flat line
V | 0>14     | hit_blunt light M           | CORE  | target's chest              | 1.2 m, brief white flash
V | 2>26     | dust_puff light S           | SMOKE | under the target's feet     | 0.8 m
M | -126>-92 | face    | cut    | still  | waist to hat
M | -88>18   | target  | cut    | still  | both fighters from the side, head to knees
M | 18>36    | neutral | return | smooth | battle view
N | -88 | madara_vo_basic | a bored word once he stands beside the enemy
N | -4 | swing_heavy | the fan cuts the air
D | -40>-4   | hair and coat | settle
D | 2>24     | hair and coat | one soft swing
```
