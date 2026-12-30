# Move form: Shirou_Light_KanshouBakuya

Frames are 60 a second and frame 0 is the (first) hit. Built from the owner's design
(docs/handoffs/2026-12-26-owner-review/shirou-output-2.md, with -1 where 2 is silent). Plan and open points:
docs/plans/shirou-moves.md. Retires the old four forms in this folder (listed there).

Light (unlocked by Trace On). The three hits are 0.47 s apart on the screen (the design's
0.45 s on our 30 pictures a second). The frames below are his own: the 6 frozen after the first and after the second hit are not in them, so they
say 0, 22 and 44. Voice: a short effort only, no line. Music: EMIYA carries on.
The design's way back and dismissal (+73 to +135) is cut to our rule (a light ends quickly).
Shortened on 30 December 2026 to 3.3 s: a leap instead of the run, a quicker draw. Where the anime (2:12 to 2:20) shows it, it wins: the
second cut comes from below, the swords break in the crossed cut, teal light. Shot table: pipeline/shirou/light/shot-table.md.

```form
MOVE: Shirou_Light_KanshouBakuya
HERO: shirou
KIND: light
TARGET: one enemy
SENTENCE: After Trace On: he drops low, the black and white short swords form in his hands, he leaps in and cuts down with one, up with the other, then opens both in a crossed cut that breaks them, and is back in his place with empty hands.
FEEL: determined, direct, aggressive, economical
REFERENCE: Fate/stay night: Unlimited Blade Works, Shirou's Kanshou and Bakuya
MUST_READ_AS: two short swords appear in his hands; right cut then left cut; a crossed finishing cut
MUST_NOT: a spin or flip; swords flying to him; Archer's polished routine; a long line; lingering close-up
WEAPON: traced_pair: white blade in the right hand, black blade in the left hand
COLOUR: teal and steel-blue trails, teal circuits, orange sparks
A | -96>-84 | ready | none | none | bent | lean | planted | ease | drops into a wide low stance, arms open, both hands empty, gaze locked on the enemy |
A | -84>-54 | cast | both_hands | none | bent | lean | planted | ease | the two short swords draw themselves in his hands, arms out and low | pipeline/shirou/light/two_blades.gd
A | -54>-46 | gather | body | down | deep | deep | planted | build | sinks further, black blade comes across his front, white one back | pipeline/shirou/light/two_blades.gd
A | -46>-34 | pounce | body | forward | bent | deep | off_floor | even | the back foot throws him low at the enemy | pipeline/shirou/light/two_blades.gd
A | -34>-4 | gather | R_hand | back | bent | lean | off_floor | build | the same long leap: white blade high behind the shoulder, black one across his front; the front foot lands | pipeline/shirou/light/two_blades.gd
A | -4>2 | strike | R_hand | down_forward | bent | deep | step_L | burst | the white blade cuts from high right down to low left | pipeline/shirou/light/two_blades.gd
A | 2>16 | gather | L_hand | back | bent | lean | step_R | build | the turned chest leaves the black blade behind the left hip | pipeline/shirou/light/two_blades.gd
A | 16>24 | strike | L_hand | up_forward | bent | lean | step_R | burst | the black blade cuts from low left up to high right | pipeline/shirou/light/two_blades.gd
A | 24>38 | gather | both_hands | up | bent | slight | step_L | build | the white blade comes up to it, arms crossed high, one step in | pipeline/shirou/light/two_blades.gd
A | 38>46 | strike | both_hands | down_forward | deep | deep | step_L | burst | both blades open out and down in one crossed cut | pipeline/shirou/light/two_blades.gd
A | 46>62 | hold | both_hands | none | deep | deep | planted | drift | arms wide and low, the blades crack and fly apart | pipeline/shirou/light/two_blades.gd
A | 62>66 | vanish | body | back | bent | none | hidden | even | home in the same picture the battle view returns |
A | 66>80 | ready | none | none | bent | slight | planted | ease | rises in his place into the traced idle, hands empty |
E | -96>-42 | stand | in its idle
E | -42>0 | brace | sees him come, guard up
E | 0>22 | jolt | gives way to one side
E | 22>44 | jolt | tips the other way
E | 44>62 | skid | the strongest hit throws it back
E | 62>80 | recover | straightens, back in its place
C | 0 | R_hand | chest | hit | 0.05 | L1 | - | thin trail off the blade, orange sparks on the enemy | blade hit
C | 22 | L_hand | chest | hit | 0.05 | L1 | - | thin trail the other way, sparks | blade hit
C | 44 | both_hands | chest | hit | 0.05 | L3 | - | X of blue and teal rays, orange middle | heavy blade hit
G | -96 | 0.0 | 11.5 | 0.0 | 0.0
G | -46 | 0.0 | 11.5 | 0.0 | 0.0
G | -12 | 9.8 | 11.5 | 0.0 | 0.0
G | 0 | 10.25 | 11.5 | 0.0 | 0.0
G | 22 | 10.35 | 11.6 | 0.0 | 0.0
G | 46 | 10.65 | 11.7 | 0.0 | 0.0
G | 62 | 10.65 | 12.4 | 0.0 | 0.0
G | 66 | 0.0 | 12.3 | 0.0 | 0.0
G | 80 | 0.0 | 11.5 | 0.0 | 0.0
F | -96>80 | focused | target | level
H | -82>58 | grip | grip
V | -82>-50 | mote_gather teal S | CORE | each hand | the two projections
V | -5>5 | blade_trail steel S | CORE | along the white blade | thin
V | 0>12 | spark_shower fire S | CORE | target's chest | where it was cut
V | 17>27 | blade_trail teal S | CORE | along the black blade | thin
V | 22>34 | spark_shower fire S | CORE | target's chest | where it was cut
V | 39>49 | blade_trail both S | CORE | along both blades | thin
V | 44>66 | cross_cut own M | CORE | target's chest | X of rays, orange middle
M | -96>62 | wide | follow | smooth | hero left, enemy right, goes with the leap, small kick each hit, the last bigger
M | 62>80 | neutral | return | smooth | battle view
N | -76 | shirou_trace_chime | first sword formed
N | -72 | shirou_trace_chime | second sword formed
N | -5 | swing | first cut
N | 17 | swing | second cut
N | 39 | swing_heavy | cross cut
N | 50 | archer_layer_mark_glass | the swords break
D | -82>-50 | blades | traced
D | 50>74 | blades | shards
X | hits | owner's design: three hits, evenly spaced; the finish waits for both arms, not for one
```
