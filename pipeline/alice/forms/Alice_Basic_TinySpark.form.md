# Move form: Alice_Basic_TinySpark

Frames are 60 a second and frame 0 is the main hit. The words allowed in each row are in `tools/anim/check_form.py`; the rows are explained in
`docs/research/animation/results/G08-description-to-animation.md`, section 6.

```form
MOVE: Alice_Basic_TinySpark
HERO: alice (no weapon)
KIND: basic
TARGET: one enemy
SENTENCE: She tilts her head, smiles and flicks a small folded-paper spark at the enemy, where it pops like a mini firework.
FEEL: playful, lazy, crisp
REFERENCE: Herta and Sparkle basics (Star Rail), Klee's normal attack; clips for the body: Shared_welt_idle, Stock_Magic_Spell_Casting
MUST_READ_AS: she makes no effort; one finger flick sends it; one clean pop on the chest
MUST_NOT: a step forward; a big arm swing; a spell-chanting pose; smoke that hides the enemy
WEAPON: none
COLOUR: crimson and gold; white-gold only in the pop
A | -93>-87 | ready   | none     | none    | upright | none   | planted | ease  | turned a little off the enemy, weight on the back hip, right hand near the waist |
A | -87>-57 | gather  | R_hand   | up      | upright | back   | planted | build | hand floats up beside her shoulder, elbow bent and easy | recipe over idle
A | -57>-27 | wait    | R_finger | none    | upright | back   | planted | drift | middle finger pressed on the thumb while the spark folds itself there, hand still beside her shoulder; she smirks, then looks over at the enemy | recipe, held
A | -27>-23 | strike  | R_finger | forward | upright | none   | planted | burst | fingers flick open beside her shoulder, wrist tips forward 25 degrees, arm hardly moves | recipe
A | -23>-13 | follow  | R_hand   | up      | upright | none   | planted | brake | hand drifts a little up and out, fingers spread | recipe
A | -13>8   | hold    | R_hand   | none    | upright | none   | planted | drift | hand stays up, she watches the spark fly and pop | recipe, held
A | 8>32    | settle  | R_hand   | down    | upright | none   | planted | ease  | hand sinks to her side, hips shift back, she is in her idle again |
E | -93>0   | stand   | in its idle
E | 0>12    | jolt    | chest snaps back 15 to 20 degrees, short squash
E | 12>32   | recover | swings back to idle, no step
C | -24 | R_finger | spark | release | 0.00 | none | 0 | small gold flash at the fingertip, 4 frames | finger snap, light whoosh
C | 0 | spark | chest | hit | 0.00 | L1 | 4 | white-gold star 0.9 m, thin ring to 1.0 m, 14 glitter bits | crisp pop, small sparkle tail
G | -93 | 0.0 | 6.3  | 0.0 | 0.0
G | 0   | 0.0 | 6.3  | 0.0 | 0.0
G | 12  | 0.0 | 6.45 | 0.0 | 0.0
G | 32  | 0.0 | 6.3  | 0.0 | 0.0
N | -50 | alice_vo_basic | "Pop!" or "Boop.", said as the snap comes

F | -93>-87 | neutral    | target | level
F | -87>-42 | smug       | hand   | tilts 12 degrees to her right
F | -42>8   | smug       | target | still tilts 12 degrees to her right
F | 8>32    | smug       | target | back to level
H | -93>-75 | relaxed | relaxed
H | -75>-27 | flick   | relaxed
H | -27>32  | open    | relaxed
P | -57>-39 | spark | appear | R_hand       | 0.03 > 0.12 m | folds itself like paper, spins slowly
P | -39>-24 | spark | held   | R_hand       | 0.12 m        | keeps turning, glows a little brighter
P | -24>0   | spark | fly    | low_arc      | 0.15 m        | rises 0.25 m, spins twice
P | 0>4     | spark | burst  | on_target    | 0.15 > 0 m    | swallowed by the star
V | -24>10  | bolt_small crimson M           | BODY | behind the spark | 1.2 m long, ember ribbon, each point lives 10
V | 0>10    | hit_burst light M              | CORE | target's chest   | 0.9 m, star and ring 1.0 m
V | 0>60    | spark_shower light S           | CORE | target's chest   | a handful of sparks that hop on the floor
V | 1>28    | embers fire S                  | BODY | target's chest   | 14 bits, 0.03 m, they fall
M | -93>-12 | face    | cut    | still                             | from the front, waist to hat, her face and the spark beside it
M | -12>12  | target  | cut    | still                             | a standing shot: the spark flies in and pops on the whole enemy
M | 12>32   | neutral | return | smooth                            | battle view
D | -23>8   | right sleeve                | trails the wrist by 6 frames
D | 8>32    | cape, hair, left sleeve     | one soft swing, then still
```
