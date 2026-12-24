# Move form: Alice_Light_PrototypeB

Frames are 60 a second and frame 0 is the main hit. The body is the owner's idea "One lazy hand" (2026-12-24); what the orb, the sigil and the burst look
like comes from his older text. Both are in `pipeline/alice/moves-owner.md`. Since the owner's words of 2026-12-24 it is quick and
has three hits: the look at her face is only at the start, the sigil stamps three times, and she is back in idle half a second after the last one.

```form
MOVE: Alice_Light_PrototypeB
HERO: alice (no weapon)
KIND: light
TARGET: one enemy
SENTENCE: She tips a little gold orb off her open palm without any effort, and above the enemy it opens into a sigil that stamps it three times, the last time hardest.
FEEL: relaxed, lazy, pleased with herself
REFERENCE: Topaz skill (the careless gesture) and Silver Wolf skill (the geometric seal that locks on and detonates), both Star Rail, from memory; body from the owner's idea "One lazy hand"
MUST_READ_AS: it costs her nothing, one hand stays on her hip; the orb she tips off becomes the sigil; the sigil stamps three times, the last one is the big one
MUST_NOT: a throw, a snap or a clap; both arms moving; a look at her face after the hits; a burst so cluttered the enemy is lost
WEAPON: none
COLOUR: gold and crimson; ice-white and gold in the impact flash
A | -118>-96 | gather | L_hand | up      | upright | back | planted | ease  | left palm turns up beside her waist with the orb floating over it; right hand on her hip | recipe
A | -96>-76  | wait   | L_hand | none    | upright | back | planted | drift | tilts her head and gives the orb a bored sideways look, the open left palm is still; right hand on her hip | recipe
A | -76>-62  | toss   | L_hand | forward | upright | none | planted | ease  | the left wrist tips and the orb rolls off the palm, the arm hardly moves; right hand on her hip | recipe
A | -62>-46  | follow | L_hand | down    | upright | none | planted | brake | left hand stays open where the orb left it; right hand on her hip | recipe
A | -46>28   | hold   | none   | none    | upright | none | planted | drift | left hand sinks slowly and hangs loose by her side, she watches the sigil do the work; right hand on her hip | recipe
A | 28>60    | settle | body   | none    | upright | none | planted | ease  | her weight sinks into the other hip, right hand still on her hip, small pleased smile |
E | -118>-20 | stand   | in its idle
E | -20>0    | notice  | tips its head back and looks up at the sigil turning above it
E | 0>14     | jolt    | shoulders pressed down, a short squash
E | 14>28    | jolt    | pressed down again, knees give a little
E | 28>44    | skid    | reels back from the middle, chest bent, stumbles one step with the feet scraping dust
E | 44>60    | recover | straightens and returns to its place
C | -64 | L_hand | orb   | release | 0.00 | none | 0 | the orb rolls off the open palm | light whoosh
C | 0   | sigil  | waist | hit     | 0.00 | L1   | 4 | small gold flash | light tap
C | 14  | sigil  | waist | hit     | 0.00 | L1   | 4 | small gold flash | chime, higher than the first
C | 28  | sigil  | waist | hit     | 0.00 | L2   | 8 | ice-white and gold flash, burst, rune shards and ember streaks | heavy burst with a chime tail
G | -118 | 0.0 | 6.3 | 0.0 | 0.0
G | 28   | 0.0 | 6.3 | 0.0 | 0.0
G | 44   | 0.0 | 6.5 | 0.0 | 0.0
G | 60   | 0.0 | 6.3 | 0.0 | 0.0
N | -112 | alice_vo_light | "Prototype B. Off you go.", over just before the first hit
N | -14 | alice_lockon | the chime as the three frames lock on over the enemy

F | -118>-108 | neutral    | prop   | level, eyelids a little low
F | -108>-64  | half_smile | prop   | tilts 10 degrees to her left, toward the orb
F | -64>-36   | half_smile | prop   | chin up a little, follows the orb
F | -36>60    | half_smile | target | level
H | -118>-76 | relaxed | cup
H | -76>-46  | relaxed | open
H | -46>60   | relaxed | relaxed
P | -118>-104 | orb   | appear | L_hand        | 0.02 > 0.18 m | clockwork ball inside thin gold rings, glowing
P | -104>-64  | orb   | held   | L_hand        | 0.18 m        | floats just over the palm, rings turning slowly
P | -64>-36   | orb   | fly    | high_arc      | 0.18 > 0.28 m | drifts in a lazy high curve to the point above the enemy
P | -36>-16   | orb   | open   | above_target  | 0.28 > 0.60 m | splits into three gold six-sided frames
P | -16>-6    | sigil | hover  | above_target  | 0.90 m        | the three frames lock together and turn
P | -6>0      | sigil | lock   | around_target | 0.90 > 0.60 m | stamps down on the enemy
P | 0>8       | sigil | hover  | above_target  | 0.60 > 0.90 m | springs back up
P | 8>14      | sigil | lock   | around_target | 0.90 > 0.60 m | stamps again
P | 14>22     | sigil | hover  | above_target  | 0.60 > 1.20 m | springs up and grows for the last one
P | 22>28     | sigil | lock   | around_target | 1.20 > 0.80 m | the big stamp, with a beam down
P | 28>34     | sigil | burst  | on_target     | 0.80 > 1.40 m | breaks into rune shards
P | 38>60     | sigil | fade   | on_target     | 0.60 > 0 m    | fragments turn to gold ash and twinkles
V | -118>-106 | glint light S          | CORE  | left palm                           | 0.2 m
V | -24>0     | magic_circle light M   | BODY  | with the sigil, at the target       | 1.2 m
V | 0>10      | hit_burst light S up   | CORE  | target's waist                      | 0.6 m
V | 14>24     | hit_burst light M up   | CORE  | target's waist                      | 0.9 m
V | 24>34     | pillar light M         | BODY  | from the sigil down onto the target | 1.2 m
V | 28>44     | hit_burst light L up   | CORE  | target's waist                      | 1.8 m, clean round burst
V | 28>88     | spark_shower light L   | CORE  | target's waist                      | thrown out by the last hit, they hop on the floor
V | 28>100    | glitter light L        | CORE  | target's chest                      | fine gold dust, thin: the enemy stays visible
V | 30>58     | embers fire M          | BODY  | around the target                   | small, they drift down
V | 30>50     | dust_puff fire S       | SMOKE | under the target's feet             | 0.5 m
M | -118>-60 | face    | cut    | still                             | from the front, waist to hat, her bored glance and the orb over her palm
M | -60>-36  | target  | follow | cuts behind the orb, goes with it | orb, then sigil and whole enemy
M | 40>60    | neutral | return | smooth                            | battle view
D | -62>-30 | left sleeve         | trails the wrist by 6 frames
D | 28>60   | hair and coat tails | one soft swing with the hips, then still
```
