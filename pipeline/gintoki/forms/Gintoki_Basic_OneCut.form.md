# Move form: Gintoki_Basic_OneCut

Frames are 60 a second and frame 0 is the main hit. Words from the owner: "a calm swordsman steps in and cuts once, right to left".

```form
MOVE: Gintoki_Basic_OneCut
HERO: gintoki (wooden sword in the right hand; the steel sword stays at his left hip)
KIND: basic
TARGET: one enemy
SENTENCE: With the wooden sword in his hand he runs up easily, steps in, cuts once from his right to his left, holds, and hops back.
FEEL: calm, easy, then crisp
REFERENCE: Star Rail sword basics for the step, snap and stop, from memory; the owner's words
MUST_READ_AS: unhurried step in; one flat cut from his right to his left; a calm still pose after it
MUST_NOT: a second swing; an overhead chop; a leap or a spin
WEAPON: bokuto: in the right hand from the run (-93) > hip on the hop home (36); katana stays at the hip
COLOUR: white-blue, one colour, only on the cut
A | -99>-93 | ready   | none   | none    | upright | none   | planted | ease  | stands loose, eyes on the enemy |
A | -93>-47 | run     | body   | forward | upright | slight | run     | even  | an easy unhurried run, sword low at his side, eyes on the enemy |
A | -47>-27 | step    | R_foot | forward | bent    | slight | step_R  | ease  | one long easy step up to the enemy, sword low at his side | Mix_HorizontalSlash 0.00-0.30
A | -27>-19 | gather  | blade  | right   | bent    | slight | planted | build | the sword goes out to his right at chest height, blade level, hips turned a little to the right | Mix_HorizontalSlash 0.45-0.65
A | -19>-4  | wait    | blade  | none    | bent    | slight | planted | drift | holds the cocked sword, eyes on the enemy |
A | -4>2    | strike  | blade  | left    | bent    | lean   | planted | burst | one flat cut at chest height from his right to his left, hips first | Mix_HorizontalSlash 0.74-0.98
A | 2>12    | follow  | blade  | left    | bent    | lean   | planted | brake | the blade carries past his left side and stops | Mix_HorizontalSlash 1.02-1.25
A | 12>36   | hold    | none   | none    | bent    | slight | planted | drift | stands still, sword low out to the left, face calm |
A | 36>72   | home    | body   | back    | upright | none   | off_floor | ease | one low hop back to his place |
E | -99>-57 | stand   | in its idle
E | -57>-30 | notice  | looks at him, weight goes back
E | -30>0   | brace   | guard comes up, leans away
E | 0>16    | jolt    | chest twists toward its right side as the blade crosses it
E | 16>72   | recover | straightens, back in its place
C | 0 | blade | chest | hit | 0.00 | L1 | - | slash_arc (missing), flat, from his right to his left | dry wooden crack
G | -99 | 0.0 | 6.3 | 0.0 | 0.0
G | -93 | 0.0 | 6.3 | 0.0 | 0.0
G | -47 | 4.0 | 6.3 | 0.0 | 0.0
G | -27 | 5.0 | 6.3 | 0.0 | 0.0
G | 0   | 5.0 | 6.3 | 0.0 | 0.0
G | 16  | 5.0 | 6.45 | 0.0 | 0.0
G | 36  | 5.0 | 6.3 | 0.0 | 0.0
G | 72  | 0.0 | 6.3 | 0.0 | 0.0
F | -99>-47 | neutral | target | level
F | -47>30  | focused | target | chin down a little
F | 30>72   | neutral | down   | relaxed, a slight tilt
V | -5>6  | blade_trail light M across_rl (missing) | CORE | along the blade | 1.6 m, thin
V | 0>16  | hit_burst light S across_rl | CORE | target's chest | 0.8 m, small and clean
V | -45>-29 | dust_puff light S | SMOKE | under his feet | 0.4 m
M | -47>0 | low_wide | push   | slow and small | hero and enemy
M | 30>64 | neutral  | return | smooth         | battle view
D | -93>-19 | coat and sleeves | trails the run and the step
D | 2>30    | coat and hair    | one soft swing
```
