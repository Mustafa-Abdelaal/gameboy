# Move form: Alice_Buff_StandTall

Frames are 60 a second and frame 0 is the blessing reaching the ally. Words from the owner's test list: "a caster blesses an ally, who glows and stands taller". No enemy: the `E` rows are the ally.

Brought to today's rules on 2026-12-24: a short face shot at the start (the spark stays beside her shoulder, never in front of her face), sound rows, the new effects, and light with a colour the game knows. The camera then stays on the battle view: a move for an ally gets no camera move of its own.
Two things the game cannot do yet: there is no buff slot in battle, and an ally has no "stands taller" animation. Until then the glow, the updraft and the sound have to carry the second half.

```form
MOVE: Alice_Buff_StandTall
HERO: alice (no weapon)
KIND: buff
TARGET: one ally
SENTENCE: She lights a spark on her raised fingertip, smiles at it, flicks it over to her ally, and the ally glows gold and draws up tall.
FEEL: playful, warm
REFERENCE: Star Rail support skills (Bronya, Tingyun), from memory
MUST_READ_AS: she sends something bright to her ally; the ally glows; the ally stands taller
MUST_NOT: anything that looks like an attack; a blast on the ally; the ally flinching
WEAPON: none
COLOUR: warm gold
A | -90>-78 | ready  | none   | none       | upright | none | planted | ease  | stands easy, right hand on her hip |
A | -78>-54 | gather | R_hand | up         | upright | back | planted | build | raises her right hand high out beside her shoulder, a spark on the fingertip; left hand loose by her side | recipe
A | -54>-38 | wait   | R_hand | none       | upright | back | planted | drift | holds the raised right hand still and smiles at the spark; left hand loose | recipe
A | -38>-32 | strike | R_hand | forward    | upright | none | planted | burst | flicks the right fingers toward the ally, the spark leaves; left hand loose | recipe
A | -32>-18 | follow | R_hand | forward    | upright | none | planted | brake | open right palm stays out toward the ally; left hand loose | recipe
A | -18>36  | hold   | none   | none       | upright | back | planted | drift | puts her right hand on her hip and watches, chin up, pleased; left hand loose | recipe
A | 36>66   | settle | body   | none       | upright | none | planted | ease  | settles back into her idle |
E | -90>-20 | stand    | the ally in its idle
E | -20>0   | notice   | the ally looks up at the coming spark
E | 0>12    | receive  | the spark sinks into its chest
E | 12>66   | power_up | chest lifts, chin up, stands tall and glowing
C | -34 | R_hand | spark | release | 0.00 | none | 0 | the spark leaves the fingertip | small bright chime
C | 0   | spark  | chest | give    | 0.00 | none | 0 | soft gold glint, then an aura round the ally | warm swelling chord
G | -90 | 0.0 | 2.0 | 0.0 | 0.0
G | 66  | 0.0 | 2.0 | 0.0 | 0.0
F | -90>-32 | half_smile | hand | tilts 8 degrees to her right
F | -32>0   | half_smile | prop | follows the spark
F | 0>30    | half_smile | ally | chin up
F | 30>66   | wide_smile | ally | chin up
H | -90>-78 | relaxed | relaxed
H | -78>-38 | pinch | relaxed
H | -38>-32 | flick | relaxed
H | -32>-18 | open | relaxed
H | -18>66  | relaxed | relaxed
P | -70>-52 | spark | appear | R_hand  | 0.03 > 0.12 m | small gold spark
P | -52>-34 | spark | held   | R_hand  | 0.12 m        | flickers on the fingertip
P | -34>0   | spark | fly    | low_arc | 0.15 m        | drifts to the ally
P | 0>8     | spark | burst  | on_target | 0.15 > 0 m  | sinks in
V | -70>-56 | glint light S       | CORE | on right hand | 0.2 m
V | 0>16    | glint light M       | CORE | ally's chest | 0.5 m, soft, no rays
V | 0>56    | mote_gather light M | BODY | ally's chest | motes sink into the ally
V | 6>60    | aura light M        | BODY | round the ally | 1.2 m
V | 8>66    | glitter light S     | BODY | round the ally | gold dust that rises slowly
M | -78>-40 | face    | cut    | still  | from the front, waist to hat: her smile and the spark beside her shoulder
M | -40>66  | neutral | return | smooth | she and the ally
N | -70 | layer_lattice_ring_a | the spark lights
N | -34 | layer_lattice_chime  | the spark leaves
N | 0   | buff_up              | the blessing lands
W | 0>40 | light glow, strong | on the ally, fades out
D | 12>40 | the ally's hair and coat | lifts in an updraft
```
