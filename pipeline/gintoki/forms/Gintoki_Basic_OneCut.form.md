# Move form: Gintoki_Basic_OneCut

Frames are 60 a second and frame 0 is the main hit. Words from the owner: "a calm swordsman steps in and cuts once, right to left", and the hit is made with the wooden sword.
Brought to today's rules on 2026-12-24: the real distance in battle (11.5 m), he is back in idle 0.6 s after the hit, sounds have names that exist.
No face shot: a basic is used all the time, and his face says the same thing all through. The light, the heavy and the ultimate have the face shots.

```form
MOVE: Gintoki_Basic_OneCut
HERO: gintoki (wooden sword in the right hand; the steel sword stays at his left hip)
KIND: basic
TARGET: one enemy
SENTENCE: He jogs over with the wooden sword low at his side as if he were late for a sale, steps in, cuts once from his right to his left, and is back in his place before the enemy has straightened up.
FEEL: calm, lazy, then one crisp cut
REFERENCE: Star Rail sword basics for the step, snap and stop, from memory; the owner's words
MUST_READ_AS: he comes in without any fuss, sword low; the sword is cocked out to his right and waits; one flat cut from his right to his left
MUST_NOT: a second swing; an overhead chop; a leap or a spin
WEAPON: bokuto: in the right hand from the run (-119) > hip (18); katana stays at the hip
COLOUR: white-blue, one colour, only on the cut
A | -125>-119 | ready  | none   | none    | upright | none   | planted | ease  | stands loose, left hand hangs loose, eyes on the enemy | Mix_Idle 0.00-0.10
A | -119>-41  | run    | body   | forward | upright | slight | run     | even  | an even run, sword low at his side in the right hand, eyes on the enemy; left arm swings loose | Shared_hsr_male_FastRun
A | -41>-29   | step   | R_foot | forward | bent    | slight | step_R  | ease  | the last stride of the run stops him before the enemy, the sword swings out to his right; left hand hangs loose | Mix_HorizontalSlash 0.28-0.45
A | -29>-19   | gather | blade  | right   | bent    | slight | planted | build | the sword goes out to his right at chest height, blade level, hips turned a little to the right; left hand hangs loose | Mix_HorizontalSlash 0.45-0.65
A | -19>-4    | wait   | blade  | none    | bent    | slight | planted | drift | holds the cocked sword still, eyes on the enemy; left hand hangs loose | Mix_HorizontalSlash 0.65-0.74
A | -4>2      | strike | blade  | left    | bent    | lean   | planted | burst | one flat cut at chest height from his right to his left, hips first; left hand hangs loose | Mix_HorizontalSlash 0.74-0.98
A | 2>18      | hold   | blade  | none    | bent    | lean   | planted | drift | the cut has stopped dead past his left side, he stays in it for a moment; left hand hangs loose | Mix_HorizontalSlash 0.98-1.05
A | 18>22     | vanish | body   | back    | upright | none   | hidden  | even  | not seen |
A | 22>36     | ready  | none   | none    | upright | none   | planted | ease  | stands in his place, both hands hang loose, wooden sword back at the hip | Mix_Idle 0.10-0.33
E | -125>-58 | stand   | in its idle
E | -58>-28  | notice  | looks at him, weight goes back
E | -28>0    | brace   | guard comes up, leans away
E | 0>16     | jolt    | chest twists toward its right side as the blade crosses it
E | 16>36    | recover | straightens, back in its place
C | 0 | blade | chest | hit | 0.00 | L1 | - | one white-blue line, flat, from his right to his left | dry wooden crack
G | -125 | 0.0  | 11.5  | 0.0 | 0.0
G | -119 | 0.0  | 11.5  | 0.0 | 0.0
G | -41  | 9.6  | 11.5  | 0.0 | 0.0
G | -29  | 10.2 | 11.5  | 0.0 | 0.0
G | 0    | 10.2 | 11.5  | 0.0 | 0.0
G | 16   | 10.2 | 11.65 | 0.0 | 0.0
G | 18   | 10.2 | 11.65 | 0.0 | 0.0
G | 22   | 0.0  | 11.6  | 0.0 | 0.0
G | 36   | 0.0  | 11.5  | 0.0 | 0.0
F | -125>-41 | neutral | target | level
F | -41>18   | focused | target | chin down a little
F | 18>36    | neutral | target | level
V | -119>-95 | dust_puff light S on hero   | SMOKE | under his first running steps | 0.4 m
V | -6>18    | blade_trail steel M         | CORE  | along the blade               | 1.6 m, thin
V | 0>16     | slash_arc steel M across_rl | CORE  | target's chest                | 1.4 m, one clean flat line
V | 0>14     | hit_blunt steel S           | CORE  | target's chest                | small, the knock of the wood
M | -119>-40 | target  | follow | goes in with him, stops with him | both fighters once he has arrived
M | 18>36    | neutral | return | smooth                           | battle view
N | -8 | swing         | the wooden sword cuts the air
N | 0  | mydei_light_hit | dry, dull knock of wood on the body
N | 10 | gintoki_vo_basic | Itchou agari (And that's that). After the knock
D | -119>-29 | coat and sleeves | trails the run and the step
D | 2>22     | coat and hair    | one soft swing
```
