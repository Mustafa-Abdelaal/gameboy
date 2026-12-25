# Move form: Alice_Heavy_TooMuchPowder

Rewritten on 2026-12-24 after the owner's words (`pipeline/alice/moves-owner.md`, under the heavy): the camera shows her
face, the pause is the joke, the blast is far too big, and she ends with soot on her face, a crooked hat and a big smile.
Longer than the 4 seconds of a normal heavy, on purpose: the joke needs its beats.

Frames are 60 a second and frame 0 is the main hit. Rows and words: `.claude/skills/animate-moves/references/form-lists.md`.

```form
MOVE: Alice_Heavy_TooMuchPowder
HERO: alice (no weapon)
KIND: heavy
TARGET: enemy line (main target in the middle; the others copy the E rows 2 to 6 frames later)
SENTENCE: She lets a little red dot swell into a bomb bigger than herself, boops it away with one finger, and only when it lands does she see how much powder that was.
FEEL: relaxed, pleased with herself, then "oh"
REFERENCE: Klee's Jumpy Dumpty, Guinaifen and Hook blasts (Star Rail), Naruto Storm impact frames; the soot gag of any cartoon bomb
MUST_READ_AS: the bomb is far too big and one finger sends it; one silent "oh" before the blast; soot, crooked hat and an innocent smile
MUST_NOT: effort or waving arms; her face hidden from the camera; a white fog instead of a blast; smoke over the last smile
WEAPON: none
COLOUR: crimson and gold; white and black only in the impact drawing; dark slate smoke
A | -208>-178 | gather | L_hand   | up      | upright | back  | planted | ease  | left palm turns up beside her waist, a red dot floats over it; right hand hangs loose by her side | recipe
A | -178>-102 | hold   | none     | none    | upright | back  | planted | drift | the left palm stays open while she looks up at the thing it has become; right hand loose by her side | recipe
A | -102>-72  | wait   | L_finger | none    | upright | none  | planted | drift | one left finger comes up in front of the bomb; right hand loose by her side | recipe
A | -72>-68   | strike | L_finger | forward | upright | none  | planted | burst | the left finger pokes the bomb, the arm hardly moves; right hand loose by her side | recipe
A | -68>-56   | follow | L_hand   | down    | upright | none  | planted | brake | the finger stays out where the bomb was; right hand loose by her side | recipe
A | -56>-12   | settle | body     | none    | upright | none  | planted | ease  | her hand goes back to her hip, she looks after the bomb |
A | -12>14    | ready  | none     | none    | upright | none  | planted | drift | hand on her hip, waits for it to land, stands and stares |
A | 14>80     | hold   | none     | none    | upright | back  | planted | drift | leans back in the blast wind; right hand hangs loose by her side; left hand hangs loose by her side | recipe
A | 80>132    | settle | body     | none    | upright | none  | planted | ease  | hand on her hip again, as if nothing had happened |
A | 132>192   | ready  | none     | none    | upright | none  | planted | drift | stands there and smiles |
E | -208>-44 | stand   | in its idle
E | -44>-18  | notice  | looks up at the bomb that comes closer
E | -18>0    | stand   | stares at it, does not move
E | 0>20     | launch  | torn off the floor and flung out of the fire, high over her
E | 20>50    | fly     | over her head and out of the picture, turning over
E | 50>164   | lie     | flat on its back, smoking, still down when the view comes back
E | 164>192  | recover | gets up, shaken
C | -68 | L_finger | bomb | release | 0.00 | none | 0  | nothing: the tiniest touch | tiny boop, almost no sound; no swing sound
C | 0   | bomb     | body | hit     | 0.00 | L3   | 10 | IMPACT_DRAWING for the whole freeze; the blast starts on the first frame after it | silent in the freeze, then crack, deep boom, long tail
G | -206 | 0.0 | 6.3  | 0.0 | 0.0
G | 0    | 0.0 | 6.3  | 0.0 | 0.0
G | 20   | 0.0 | 0.5  | 4.4 | 0.0
G | 50   | 0.0 | -9.5 | 6.5 | 0.0
G | 100  | 0.0 | -9.5 | 6.5 | 0.0
G | 150  | 0.0 | 3.0  | 4.0 | 0.0
G | 164  | 0.0 | 6.8  | 0.0 | 0.0
G | 192  | 0.0 | 6.3  | 0.0 | 0.0
N | -200 | alice_vo_heavy_pinch | "Just a pinch more...", while the bomb swells
N | -68 | alice_boop | the small "boop" as her finger touches the bomb
N | -30 | alice_vo_heavy_oh | "...Oh.", small and dry; nothing else sounds here
N | 114 | alice_vo_heavy_oops | "Hehe... oops!", soot on her face, with the innocent smile

F | -208>-160 | half_smile | prop   | looks down at the dot
F | -160>-106 | half_smile | away   | chin follows the bomb
F | -106>-30  | wide_smile | away   | proud of the giant bomb beside her, then her eyes follow it
F | -30>60    | oh         | target | level
F | 60>110    | comic_pause | camera | level
F | 78>92     | blink      | closed | level
F | 94>108    | blink      | closed | level
F | 110>192   | innocent   | camera | tilts 8 degrees to her left
H | -208>-178 | relaxed | cup
H | -178>-102 | relaxed | open
H | -102>-56  | relaxed | point
H | -56>192   | relaxed | relaxed
P | -206>-188 | bomb | appear | L_hand      | 0.05 > 0.14 m | a red dot, light curls into it
P | -176>-168 | bomb | grow   | L_hand      | 0.14 > 0.24 m | first jump
P | -168>-146 | bomb | rattle | L_hand      | 0.24 m        | a moment of calm
P | -146>-138 | bomb | grow   | beside_hero | 0.24 > 1.20 m | second jump, out of her hand
P | -138>-126 | bomb | rattle | beside_hero | 1.20 m        | belts strain
P | -126>-118 | bomb | grow   | beside_hero | 1.20 > 2.30 m | third jump, taller than she is
P | -118>-68  | bomb | rattle | beside_hero | 2.30 m        | shakes, steams, far too big
P | -68>0     | bomb | fly    | drift_off   | 2.30 m        | hardly moves at first, then faster and faster
P | 0>2       | bomb | burst  | on_target   | 2.30 > 0 m    | gone behind the first flash
V | 0>160     | mega_blast_powder fire XXL    | BODY  | under the target | swallows the arena, mushroom, rings, wave of dust, burning rain
V | 1>192     | ground_crack fire XL    | ROCK  | under the target | a scorched crater: plates of earth stand up in a ring and stay to the end
V | 2>150     | debris_rocks fire XL    | ROCK  | under the target | earth thrown up, clods and stones that fall, bounce and roll out
V | 3>160     | lump_burst fire XL      | CORE  | target's chest   | burning pieces with smoke behind them, they bounce and go cold
V | 26>164    | ember_drift fire XL     | BODY  | under the target | embers on the hot air, the last thing to die
V | 60>104    | soot_cloud fire M      | SMOKE | the hero         | the smoke of the blast still hangs round her head and drifts off her face before the smile
M | -208>-160 | face     | cut  | she and the dot            | from the front, slightly low, waist to hat
M | -160>-128 | low_wide | pull | steps back in front of her | her and the bomb beside her, all of it
M | -106>-46  | face     | cut  | still                      | from the front, her proud smile, the bomb beside her fills the rest
M | -46>0     | face     | cut  | still                      | close-up from the front, her face
M | 0>60      | wide     | cut  | shakes with the blast      | the blast fills the picture, she stands small in front of it, seen from behind; the dust rolls over her
M | 60>164    | face     | cut  | close-up, creeps closer    | her face alone, soot and hat
M | 164>192   | neutral  | return | smooth                   | battle view
W | 0>60  | bomb light | strong crimson light on floor and bodies, fades out
W | 0>110 | jolt       | strong: floor and lamps jump, and once more
D | 14>68 | hair, hat brim, coat, sleeves | blown flat by the blast wave
D | 56>192 | soot | on cheeks, nose and forehead
D | 58>192 | hat | sits crooked
```
