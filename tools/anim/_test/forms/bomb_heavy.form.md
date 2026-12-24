# Test form: a bomb grown with both hands

A fixed copy for the tests, so that a rewrite of Alice's heavy breaks none of them. Not a move of the game.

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
A | -142>-134 | ready   | none       | none    | upright | none   | planted | ease  | faces the enemy, hands loose |
A | -134>-58  | cast    | both_hands | up      | upright | back   | planted | ease  | hands meet at the chest, elbows up, then are pushed apart as the bomb grows | Stock_Magic_Spell_Casting, arms from a recipe
A | -58>-42   | gather  | R_finger   | back    | upright | slight | planted | build | left hand steadies the bomb, right hand draws back, one finger out | recipe
A | -42>-27   | wait    | R_finger   | none    | upright | slight | planted | drift | finger hangs in the air, bomb wobbles | recipe, held
A | -27>-23   | strike  | R_finger   | forward | upright | lean   | planted | burst | leans in and boops it, only the wrist and elbow move | recipe
A | -23>-13   | follow  | R_hand     | up      | upright | slight | planted | brake | finger stays out, then points up | recipe
A | -13>30    | hold    | none       | none    | upright | none   | planted | drift | still and pleased; the blast wind hits her at 6; left hand loose by her side | recipe, held
A | 30>62     | gesture | R_hand     | up      | upright | back   | planted | ease  | back of the right hand shades her eyes, chin up | recipe
A | 62>88     | settle  | R_hand     | down    | upright | none   | planted | ease  | hand comes down, weight back on one hip |
E | -142>-84 | stand   | in its idle
E | -84>-56 | notice  | looks up at the bomb as it swells
E | -56>-46 | stand   | half a step of weight goes back
E | -46>0   | brace   | arms up, leans away from the bomb
E | 0>30    | skid    | folds deeply at the waist, thrown back, feet scrape the floor
E | 30>62   | stagger | drops into a low recoil pose, one hand near the floor
E | 62>88   | recover | stands up and returns to its place
C | -24 | R_finger | bomb | release | 0.00 | none | 0 | small gold ring at the fingertip, 8 frames | tiny boop, then a hiss and deep whoosh
C | 0 | bomb | body | hit | 0.00 | L3 | 10 | IMPACT_DRAWING for the whole freeze, speed lines inward; blast starts on the first frame after it | silence in the freeze, then crack + deep boom + long tail
G | -142 | 0.0 | 6.3 | 0.0 | 0.0
G | 0   | 0.0 | 6.3 | 0.0 | 0.0
G | 30  | 0.0 | 8.8 | 0.0 | 0.0
G | 62  | 0.0 | 8.9 | 0.0 | 0.0
G | 88  | 0.0 | 6.3 | 0.0 | 0.0
F | -142>-98 | half_smile | prop   | looks down at the spark
F | -98>-24  | wide_smile | prop   | chin follows the bomb as it grows
F | -24>30   | wide_smile | target | level
F | 30>88    | grin       | target | tilts 8 degrees to her left
H | -142>-134 | relaxed | relaxed
H | -134>-58  | cup     | cup
H | -58>0     | point   | open
H | 0>88      | flat    | relaxed
P | -130>-98 | bomb | appear | between_hands | 0.05 > 0.10 m | crimson dot, light curls into it
P | -98>-58  | bomb | grow   | between_hands | 0.10 > 0.90 m | in 3 jumps, not evenly; gold belts, rings turn
P | -58>-24  | bomb | rattle | between_hands | 0.90 m        | shakes 0.01 > 0.04 m, floats free of her hands
P | -24>0    | bomb | fly    | low_arc       | 0.90 m        | rises 0.4 m, rolls once, squashed along the path
P | 0>2      | bomb | burst  | on_target     | 0.90 > 0 m    | gone behind the first flash
V | -130>-24 | charge_gather crimson L | BODY  | the bomb           | plus white steam jets every 8 frames, orange sparks
V | -24>20   | bolt_small crimson L            | DEEP  | behind the bomb    | 2.0 m long, scorched wind, ash and cinders on the floor
V | 0>48     | blast crimson XL     | BODY  | under the target   | 3.6 m wide, ball shape, mushroom in 3 layers, rises to 4.5 m
V | 2>30     | shock_floor light XL  | CORE  | floor at the target | 3 hex rings, start 6 frames apart, up to 6 m
V | 6>80     | embers fire XL                 | SMOKE | blast centre       | smoke too, thins from 40, clear of her face
M | -142>-44 | low_wide | push   | slow, camera rolls to 3 degrees | she is in front, enemies behind
M | -24>-12  | wide     | whip   | 12 frames, roll back to 0       | whole impact zone in frame
M | 0>24     | wide     | shake  | kill strength, dies out in 24   | starts after the freeze
M | 36>76    | neutral  | return | smooth pull back                | battle view, she is clear of smoke
W | 0>30 | bomb light | crimson light on floor and bodies, fades out
D | 6>40  | hat brim, hair, coat | pushed back by the blast, then two swings
D | 62>86 | sleeves, coat | one soft swing
```
