# Move form: Shirou_Basic_ReinforcedPipe

Frames are 60 a second and frame 0 is the (first) hit. Built from the owner's design
(docs/handoffs/2026-12-26-owner-review/shirou-output-2.md, with -1 where 2 is silent). Plan and open points:
docs/plans/shirou-moves.md. Retires the old four forms in this folder (listed there).

Basic after Trace On: the same body clip as Shirou_Basic_PipeStrike; only light, sound and the closing idle change.
Voice: no line.

```form
MOVE: Shirou_Basic_ReinforcedPipe
HERO: shirou
KIND: basic
TARGET: one enemy
SENTENCE: After Trace On: Shirou closes the distance, draws the pipe back with his torso, commits off the rear foot, strikes once with the pipe and arm glowing warm and is back in his place with the pipe at the ready.
FEEL: determined, direct, a little desperate; improvised, not a trained fighter
REFERENCE: Fate/stay night: Unlimited Blade Works, Shirou fighting with an ordinary object he has reinforced
MUST_READ_AS: a plain pipe; one blunt swing; a warm glow that makes the hit stronger
MUST_NOT: a sword cut; a second hit; a spin or flourish; a projected sword; a longer camera when reinforced
WEAPON: pipe (a plain metal pipe, about 0.9 m, fixed in the right hand; not modelled yet)
COLOUR: warm red-orange circuits and glow
A | -126>-62 | run | body | forward | bent | lean | run | even | runs in from his place, pipe held close to his body in the right hand | Shared_hsr_male_FastRun
A | -62>-24 | gather | R_hand | back | bent | slight | step_L | build | lead foot forward, torso turns and draws the pipe back in the right hand, elbow close, eyes on the target; left hand loose by his side | find
A | -24>-6 | wait | R_hand | none | bent | slight | planted | drift | rear foot braced, pipe drawn back in the right hand; left hand loose by his side | find
A | -6>2 | strike | R_hand | down_forward | bent | deep | step_R | burst | pushes off the rear foot, shoulders turn, the pipe in the right hand comes through in one short blunt arc; left arm pulls back | find
A | 2>18 | hold | R_hand | none | bent | lean | planted | drift | follows through and his upper body settles, pipe low in the right hand; left hand loose | find
A | 18>22 | vanish | body | back | upright | none | hidden | even | not seen |
A | 22>36 | ready | none | none | upright | none | planted | ease | stands in his place in traced idle (wider, lower, focused), pipe at the ready in the right hand |
E | -126>-50 | stand | in its idle
E | -50>-24 | notice | sees him arrive, weight goes back
E | -24>0 | brace | guard half up
E | 0>12 | jolt | a brief flinch
E | 12>36 | recover | straightens
C | 0 | R_hand | chest | hit | 0.00 | L1 | - | small metal spark and a sharp warm pulse | hit_heavy_body, metal on the body, no swing sound
G | -126 | 0.0 | 11.5 | 0.0 | 0.0
G | -62 | 10.0 | 11.5 | 0.0 | 0.0
G | -6 | 10.0 | 11.5 | 0.0 | 0.0
G | 0 | 10.6 | 11.5 | 0.0 | 0.0
G | 18 | 10.6 | 11.7 | 0.0 | 0.0
G | 22 | 0.0 | 11.5 | 0.0 | 0.0
G | 36 | 0.0 | 11.5 | 0.0 | 0.0
F | -126>2 | focused | target | level
F | 2>36 | focused | target | level
H | -126>36 | grip | relaxed
V | -34>0 | aura fire S on hero | BODY | his right arm and the pipe | 0.6 m, restrained
V | -6>10 | blade_trail fire S | CORE | along the pipe | thin
V | 0>12 | hit_blunt fire S | BODY | target's chest | small warm pulse, 0.7 m
M | -126>18 | wide | follow | smooth | one continuous shot, hero left and enemy right, slight push in, small jolt on the hit
M | 18>36 | neutral | return | smooth | battle view
N | -5 | swing | the pipe cuts the air
N | 0 | buff_up | low magical layer under the metal
D | -126>-62 | hair and coat | blown back by the run
D | 2>24 | hair and coat | one soft swing
```
