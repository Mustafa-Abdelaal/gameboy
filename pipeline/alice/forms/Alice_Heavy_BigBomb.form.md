# Move form: Alice_Heavy_BigBomb

The short version of `Alice_Heavy_TooMuchPowder`. The owner, 2026-12-24: "she can probably use the full joke first time per
battle, and afterwards she just hits normally her big bomb without the joke". So: the same bomb, the same poke, the same
blast, and none of the joke (no "oh", no soot, no crooked hat, no face shots).

It is the heavy of every use after the first in a battle. Damage and hits are those of `content/moves/alice_heavy.tres`: change nothing there.

Frames are 60 a second and frame 0 is the main hit.

```form
MOVE: Alice_Heavy_BigBomb
HERO: alice (no weapon)
KIND: heavy
REPEAT: yes
TARGET: enemy line (main target in the middle; the others copy the E rows 2 to 6 frames later)
SENTENCE: A red dot over her palm jumps to a bomb bigger than herself, she pokes it away with one finger, and it blows the enemies off their feet.
FEEL: relaxed, pleased with herself
REFERENCE: the owner's words; her own long heavy
MUST_READ_AS: a bomb taller than she is; one lazy finger sends it; a huge blast
MUST_NOT: effort or waving arms; a pause for a joke; soot or a crooked hat; a face shot
WEAPON: none
COLOUR: crimson and gold; white and black only in the impact drawing; dark slate smoke
A | -140>-108 | gather | L_hand   | up      | upright | back  | planted | ease  | left palm turns up beside her waist, a red dot floats over it; right hand hangs loose by her side | recipe
A | -108>-78  | hold   | none     | none    | upright | back  | planted | drift | the left palm stays open while she looks up at the bomb it has become; right hand loose by her side | recipe
A | -78>-48   | wait   | L_finger | none    | upright | none  | planted | drift | one left finger comes up in front of the bomb; right hand loose by her side | recipe
A | -48>-44   | strike | L_finger | forward | upright | none  | planted | burst | the left finger pokes the bomb, the arm hardly moves; right hand loose by her side | recipe
A | -44>-32   | follow | L_hand   | down    | upright | none  | planted | brake | the finger stays out where the bomb was; right hand loose by her side | recipe
A | -32>14    | settle | body     | none    | upright | none  | planted | ease  | her hand goes back to her hip, she looks after the bomb |
A | 14>54     | hold   | none     | none    | upright | back  | planted | drift | leans back in the blast wind; right hand hangs loose by her side; left hand hangs loose by her side | recipe
A | 54>90     | settle | body     | none    | upright | none  | planted | ease  | hand on her hip again, as if nothing had happened |
E | -140>-30 | stand  | in its idle
E | -30>-8   | notice | looks up at the bomb that comes closer
E | -8>0     | stand  | stares at it, does not move
E | 0>16     | launch | torn off the floor and flung back out of the fire
E | 16>48    | fly    | flung back, turning over
E | 48>90    | lie    | flat on its back, smoking; gets up after the move
C | -44 | L_finger | bomb | release | 0.00 | none | 0  | nothing: the tiniest touch | tiny boop, almost no sound; no swing sound
C | 0   | bomb     | body | hit     | 0.00 | L3   | 10 | IMPACT_DRAWING for the whole freeze; the blast starts on the first frame after it | silent in the freeze, then crack, deep boom, long tail
G | -140 | 0.0 | 11.5 | 0.0 | 0.0
G | 0    | 0.0 | 11.5 | 0.0 | 0.0
G | 16   | 0.0 | 12.4 | 2.4 | 0.0
G | 34   | 0.0 | 13.2 | 1.8 | 0.0
G | 48   | 0.0 | 13.6 | 0.0 | 0.0
G | 90   | 0.0 | 13.6 | 0.0 | 0.0
N | -44 | alice_boop | the small "boop" as her finger touches the bomb
F | -140>-78 | half_smile | prop   | looks down at the dot, then chin follows the bomb
F | -78>90   | wide_smile | prop   | proud of the giant bomb, then her eyes follow it
H | -140>-108 | relaxed | cup
H | -108>-78  | relaxed | open
H | -78>-32   | relaxed | point
H | -32>90    | relaxed | relaxed
P | -140>-110 | bomb | appear | L_hand      | 0.05 > 0.24 m | a red dot, light curls into it
P | -108>-96  | bomb | grow   | beside_hero | 0.24 > 2.30 m | one jump, taller than she is
P | -96>-44   | bomb | rattle | beside_hero | 2.30 m        | shakes, steams, far too big
P | -44>0     | bomb | fly    | drift_off   | 2.30 m        | hardly moves at first, then faster and faster
P | 0>2       | bomb | burst  | on_target   | 2.30 > 0 m    | gone behind the first flash
V | 0>90   | mega_blast_powder fire XXL | BODY | under the target | swallows the arena, mushroom, rings, wave of dust, burning rain
V | 1>90   | ground_crack fire XL    | ROCK  | under the target | a scorched crater: plates of earth stand up in a ring
V | 2>90   | debris_rocks fire XL    | ROCK  | under the target | earth thrown up, clods and stones that fall, bounce and roll out
V | 3>90   | lump_burst fire XL      | CORE  | target's chest   | burning pieces with smoke behind them, they bounce and go cold
V | 26>90  | ember_drift fire XL     | BODY  | under the target | embers on the hot air, the last thing to die
M | -140>-32 | low_wide | cut  | from the front, a little to her side | her and the bomb beside her, all of it
M | -32>54   | wide     | cut  | shakes with the blast      | the blast fills the picture, she stands small in front of it, seen from behind; the dust rolls over her
M | 54>90    | neutral  | return | smooth                   | battle view
W | 0>54 | bomb light | strong crimson light on floor and bodies, fades out
W | 0>80 | jolt       | strong: floor and lamps jump, and once more
D | 14>68 | hair, hat brim, coat, sleeves | blown flat by the blast wave
```
