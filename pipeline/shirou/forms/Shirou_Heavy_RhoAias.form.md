# Move form: Shirou_Heavy_RhoAias

Frames are 60 a second and frame 0 is the (first) hit. Built from the owner's design
(docs/handoffs/2026-12-26-owner-review/shirou-output-2.md, with -1 where 2 is silent). Plan and open points:
docs/plans/shirou-moves.md. Retires the old four forms in this folder (listed there).

Heavy after Trace On: shields the whole party, no damage. Possible voice line (design: "possible"), not recorded, no N row:
「守る……！」, "I'll protect them!". Music: EMIYA carries on (the design says "normal", meaning no change). Needs a new
seven-petal effect (missing). Kind `buff`: the E rows are the allies receiving the shield.

```form
MOVE: Shirou_Heavy_RhoAias
HERO: shirou
KIND: buff
TARGET: the whole party
SENTENCE: He plants his feet, raises one arm toward the enemy, a small core forms in front of him, seven petals open together into a great flower shield, every party member gets a shield, and he lowers his arm.
FEEL: stable, serious, protective
REFERENCE: Fate/stay night: Unlimited Blade Works, Rho Aias: seven petals
MUST_READ_AS: one arm out; seven petals open together; the whole party is shielded
MUST_NOT: petals one by one; close-ups of petals; a small personal shield; a giant prop left standing
WEAPON: seven-petal shield effect (not made)
COLOUR: translucent pale pink-violet petals with bright edges, warm circuits
A | -180>-150 | ready | none | none | upright | none | step_L | ease | plants his feet and turns slightly to the enemy, defensive, both arms at his sides |
A | -150>-118 | cast | R_hand | forward | upright | none | planted | ease | raises the right arm toward the enemy, open hand; left arm close to his body | recipe
A | -118>-60 | hold | R_hand | forward | bent | slight | planted | drift | holds the arm out while the core forms and the petals open; left arm close to his body | recipe
A | -60>0 | hold | R_hand | forward | bent | slight | planted | drift | braced behind the full shield, arm out; left arm close to his body | recipe
A | 0>30 | hold | R_hand | forward | bent | slight | planted | drift | holds while the shield shows; left arm close to his body | recipe
A | 30>60 | settle | none | none | bent | slight | planted | ease | lowers the arm into the traced idle |
E | -180>0 | stand | the party in place
E | 0>36 | power_up | the party stands firmer as the shield takes
E | 36>60 | stand | the party
C | 0 | rho_core | body | give | 0.00 | none | - | shield marks appear on every party member | buff_up
G | -180 | 0.0 | 11.5 | 0.0 | 0.0
G | 60 | 0.0 | 11.5 | 0.0 | 0.0
F | -180>60 | focused | ahead | level
H | -150>30 | open | relaxed
P | -30>0 | rho_core | fly | on_target | 0.5 m | the finished flower settles its cover over each ally
V | -118>-84 | charge_gather light S | CORE | in front of his palm | small core, 0.6 m
V | -84>36 | rho_aias light XL (missing) | BODY | in front of the party | seven petals open together, about 4 m
V | 0>36 | aura light M | BODY | on chest | shield mark on each ally
M | -150>-84 | hand | push | slow | closer on his arm
M | -84>0 | wide | pull | smooth | widens so the whole flower and four heroes read
M | 0>60 | neutral | return | smooth | battle view
N | -118 | layer_lattice_hum | the core appears
N | -84 | layer_lattice_ring_a | the petals open
N | 0 | layer_lattice_chime | low pulse, shield complete
D | -84>0 | hair and coat | pushed back by the opening petals
```
