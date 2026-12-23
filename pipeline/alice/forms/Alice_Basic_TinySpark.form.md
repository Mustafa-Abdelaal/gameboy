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
A | -42>-36 | ready   | none     | none    | upright | none   | planted | ease  | turned a little off the enemy, weight on the back hip, right hand near the waist | her idle
A | -36>-23 | gather  | R_hand   | up      | upright | back   | planted | build | hand floats up in front of the collarbone, wrist turned out | recipe over idle
A | -23>-17 | wait    | R_finger | none    | upright | back   | planted | drift | middle finger pressed on the thumb, spark glows there | recipe, held
A | -17>-13 | strike  | R_finger | forward | upright | none   | planted | burst | fingers snap open, wrist tips forward 25 degrees, arm hardly moves | recipe
A | -13>-5  | follow  | R_hand   | up      | upright | none   | planted | brake | hand drifts up and out, fingers spread | recipe
A | -5>8    | hold    | R_hand   | none    | upright | none   | planted | drift | hand stays up, she watches the pop | recipe, held
A | 8>54    | settle  | R_hand   | down    | upright | none   | planted | ease  | hand flutters down in two small waves, hips shift back | recipe into idle
E | -42>0   | stand   | in its idle
E | 0>10    | jolt    | chest snaps back 15 to 20 degrees, short squash
E | 10>54   | recover | swings back to idle, no step
C | -14 | R_finger | spark | release | 0.00 | none | 0 | small gold flash at the fingertip, 4 frames | finger snap, light whoosh
C | 0 | spark | chest | hit | 0.00 | L1 | 4 | white-gold star 0.9 m, thin ring to 1.0 m, 14 glitter bits | crisp pop, small sparkle tail
G | -42 | 0.0 | 6.3  | 0.0 | 0.0
G | 0   | 0.0 | 6.3  | 0.0 | 0.0
G | 10  | 0.0 | 6.45 | 0.0 | 0.0
G | 54  | 0.0 | 6.3  | 0.0 | 0.0
F | -42>-36 | neutral    | target | level
F | -36>8   | half_smile | target | tilts 12 degrees to her right
F | 8>54    | half_smile | target | back to level
H | -42>-30 | relaxed | relaxed
H | -30>-17 | flick   | relaxed
H | -17>54  | open    | relaxed
P | -23>-14 | spark | appear | R_hand       | 0.03 > 0.12 m | folds itself like paper, spins slowly
P | -14>0   | spark | fly    | low_arc      | 0.15 m        | rises 0.25 m, spins twice
P | 0>4     | spark | burst  | on_target    | 0.15 > 0 m    | swallowed by the star
V | -14>10  | PROJECTILE LIGHT, ember ribbon | BODY | behind the spark | 1.2 m long, each point lives 10
V | 0>10    | BLUNT_HIT LIGHT, star and ring | CORE | target's chest   | 0.9 m, ring 1.0 m
V | 1>30    | glitter puff                   | BODY | target's chest   | 14 bits, 0.03 m, they fall
M | -42>-20 | hand    | push   | 10% closer, starts slowly         | three-quarter front, chest height
M | -14>0   | target  | follow | pans with the spark, no cut       | both bodies in frame at contact
M | 8>40    | neutral | return | smooth                            | battle view
D | -13>30  | right sleeve                | trails the wrist by 6 frames
D | 8>48    | cape, hair, left sleeve     | one soft swing, then still
```
