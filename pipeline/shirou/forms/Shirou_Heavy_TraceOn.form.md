# Move form: Shirou_Heavy_TraceOn

Frames are 60 a second and frame 0 is the (first) hit. Built from the owner's design
(docs/handoffs/2026-12-26-owner-review/shirou-output-2.md, with -1 where 2 is silent). Plan and open points:
docs/plans/shirou-moves.md. Retires the old four forms in this folder (listed there).

Heavy before Trace On: he changes himself, no damage. Voice line, not recorded, no N row: 「トレース・オン。」 at frame -90,
"Trace On.", calm and determined. Music: crossfade from the battle track to EMIYA over 0.8 to 1.2 s, starting about
frame -90 (the form has no row for starting a track; see the plan). The design's table runs 5 s although its text says 4; built at 4 s.
Kind `buff`: the "other body" (E rows) is Shirou himself receiving it.

```form
MOVE: Shirou_Heavy_TraceOn
HERO: shirou
KIND: buff
TARGET: himself
SENTENCE: He settles, raises one open hand, says Trace On while circuits light under the skin of his arm, then lowers the hand into a readier stance.
FEEL: calm, resolute, personal; not a power-up explosion
REFERENCE: Fate/stay night: Unlimited Blade Works, Shirou's projection activation and circuit imagery
MUST_READ_AS: one raised open hand; circuits light up his arm; he drops into a combat stance
MUST_NOT: an aura; a magic circle; a ground blast; screaming; any change to the stage
WEAPON: none
COLOUR: warm red-orange circuits, restrained
A | -180>-150 | ready | none | none | upright | none | planted | ease | stops moving, stable stance, gaze lowers then returns to the enemy, both arms at his sides |
A | -150>-112 | cast | R_hand | up | upright | none | planted | ease | raises the right hand, open palm, clearly in view; left arm loose at his side | recipe
A | -112>-72 | hold | R_hand | none | upright | none | planted | drift | holds the raised right hand, face calm and set; left arm loose at his side | recipe
A | -72>-34 | hold | R_hand | none | upright | none | planted | drift | holds still while the light runs up the right arm; left arm loose at his side | recipe
A | -34>0 | settle | R_hand | down | bent | slight | step_R | ease | lowers the right hand and widens his stance into a lower combat stance; left hand ready at his side |
A | 0>60 | settle | none | none | bent | slight | planted | ease | reaches the traced idle, wider and lower, arms engaged, eyes on the enemy |
E | -180>0 | stand | Shirou himself
E | 0>40 | power_up | Shirou himself: the circuits settle to a low steady glow
E | 40>60 | stand | Shirou himself
C | 0 | circuit_light | body | give | 0.00 | none | - | a low steady glow stays on the arm | buff_up
G | -180 | 0.0 | 11.5 | 0.0 | 0.0
G | 60 | 0.0 | 11.5 | 0.0 | 0.0
F | -180>-90 | focused | down | chin a little down
F | -90>60 | determined | target | level
H | -150>-34 | open | relaxed
P | -34>0 | circuit_light | fly | R_hand | 0.2 m | the light runs from the arm over his body and settles
V | -112>-72 | aura fire S | BODY | his right forearm (the ally is Shirou) | faint, 0.4 m
V | -72>-34 | charge_gather fire S | CORE | his right hand | restrained pulse, 0.5 m
V | 0>50 | aura fire S | BODY | Shirou's arm (he is the ally) | low glow
M | -150>0 | hand | push | slow | frontal three-quarter, raised hand and face, one continuous move
M | 0>60 | neutral | return | smooth | battle view
N | -112 | layer_lattice_hum | circuits start to light
N | -72 | layer_lattice_chime | the light runs up the arm
D | -150>0 | hair and coat | soft sway as the arm rises and falls
```
