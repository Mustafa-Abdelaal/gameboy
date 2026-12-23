# Move form: Alice_Heavy_TooMuchPowder

Frames are 60 a second and frame 0 is the main hit. The words allowed in each row are in `tools/anim/check_form.py`; the rows are explained in
`docs/research/animation/results/G08-description-to-animation.md`, section 6.

```form
MOVE: Alice_Heavy_TooMuchPowder
HERO: alice (no weapon)
KIND: heavy
TARGET: enemy line (main target in the middle; the others copy the E rows 2 to 6 frames later)
SENTENCE: She grows a huge rattling bomb between her hands, boops it with one finger, and it flies down the lane and explodes far bigger than she planned.
FEEL: playful, growing danger, then huge
REFERENCE: Klee's Jumpy Dumpty, Guinaifen and Hook blasts (Star Rail), Naruto Storm impact frames; clips for the body: Stock_Magic_Spell_Casting, Shared_stock_spell_cast
MUST_READ_AS: the bomb is far too big and unstable; one finger sends it; silence, then a huge blast she enjoys
MUST_NOT: effort or strain in her body; a throw; the blast starting during the freeze; the blast hiding her final pose
WEAPON: none
COLOUR: crimson and gold; white and black only in the impact frame; dark slate smoke
A | -66>-58 | ready   | none       | none    | upright | none   | planted | ease  | faces the enemy, hands loose |
A | -58>-32 | cast    | both_hands | up      | upright | back   | planted | ease  | hands meet at the chest, elbows up, then are pushed apart as the bomb grows | Stock_Magic_Spell_Casting, arms from a recipe
A | -32>-23 | gather  | R_finger   | back    | upright | slight | planted | build | left hand steadies the bomb, right hand draws back, one finger out | recipe
A | -23>-17 | wait    | R_finger   | none    | upright | slight | planted | drift | finger hangs in the air, bomb wobbles | recipe, held
A | -17>-13 | strike  | R_finger   | forward | upright | lean   | planted | burst | leans in and boops it, only the wrist and elbow move | recipe
A | -13>-3  | follow  | R_hand     | up      | upright | slight | planted | brake | finger stays out, then points up | recipe
A | -3>34   | hold    | none       | none    | upright | none   | planted | drift | still and pleased; the blast wind hits her at 6 | recipe, held
A | 34>72   | gesture | R_hand     | up      | upright | back   | planted | ease  | back of the right hand shades her eyes, chin up | recipe
A | 72>104  | settle  | R_hand     | down    | upright | none   | planted | ease  | hand comes down, weight back on one hip |
E | -66>-14 | stand   | in its idle
E | -14>0   | brace   | arms up, leans away from the bomb
E | 0>30    | skid    | folds deeply at the waist, thrown back, feet scrape the floor
E | 30>70   | stagger | drops into a low recoil pose, one hand near the floor
E | 70>104  | recover | stands up and returns to its place
C | -14 | R_finger | bomb | release | 0.00 | none | 0 | small gold ring at the fingertip, 8 frames | tiny boop, then a hiss and deep whoosh
C | 0 | bomb | body | hit | 0.00 | L3 | 10 | IMPACT_DRAWING for the whole freeze, speed lines inward; blast starts on the first frame after it | silence in the freeze, then crack + deep boom + long tail
G | -66 | 0.0 | 6.3 | 0.0 | 0.0
G | 0   | 0.0 | 6.3 | 0.0 | 0.0
G | 30  | 0.0 | 8.8 | 0.0 | 0.0
G | 70  | 0.0 | 8.9 | 0.0 | 0.0
G | 104 | 0.0 | 6.3 | 0.0 | 0.0
F | -66>-50 | half_smile | prop   | looks down at the spark
F | -50>-13 | wide_smile | prop   | chin follows the bomb as it grows
F | -13>34  | grin       | target | level
F | 34>104  | grin       | target | tilts 8 degrees to her left
H | -66>-58 | relaxed | relaxed
H | -58>-32 | cup     | cup
H | -32>0   | point   | open
H | 0>104   | flat    | relaxed
P | -58>-50 | bomb | appear | between_hands | 0.05 > 0.10 m | crimson dot
P | -50>-32 | bomb | grow   | between_hands | 0.10 > 0.90 m | in 3 jumps, not evenly; gold belts, rings turn
P | -32>-14 | bomb | rattle | between_hands | 0.90 m        | shakes 0.01 > 0.04 m, floats free of her hands
P | -14>0   | bomb | fly    | low_arc       | 0.90 m        | rises 0.4 m, rolls once, squashed along the path
P | 0>2     | bomb | burst  | on_target     | 0.90 > 0 m    | gone behind the first flash
V | -58>-14 | charge_gather fire L (missing) | BODY  | the bomb           | plus white steam jets every 8 frames, orange sparks
V | -14>20  | bolt_small fire L              | DEEP  | behind the bomb    | 2.0 m long, scorched wind, ash and cinders on the floor
V | 0>48    | blast fire XL (missing)        | BODY  | under the target   | 3.6 m wide, ball shape, mushroom in 3 layers, rises to 4.5 m
V | 2>30    | ground_slam fire XL (missing)  | CORE  | floor at the target | 3 hex rings, start 6 frames apart, up to 6 m
V | 6>90    | embers fire XL                 | SMOKE | blast centre       | smoke too, thins from 50, clear of her face
M | -66>-20 | low_wide | push   | slow, camera rolls to 3 degrees | she is in front, enemies behind
M | -14>-4  | wide     | whip   | 10 frames, roll back to 0       | whole impact zone in frame
M | 0>24    | wide     | shake  | kill strength, dies out in 24   | starts after the freeze
M | 50>90   | neutral  | return | smooth pull back                | battle view, she is clear of smoke
W | 0>30 | bomb light | crimson light on floor and bodies, fades out
D | 6>40  | hat brim, hair, coat | pushed back by the blast, then two swings
D | 72>100 | sleeves, coat | one soft swing
```
