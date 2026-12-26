# Gintoki, ultimate: White Demon

The owner left the choices to us (2026-12-24): the wooden sword, no helmet, no goggles. About 8 seconds in the battle (464 frames at 60 a second; 0 = the blow lands), one big hit.

## The idea in plain words

Gintoki stands there, scratches his head and looks somewhere else; the fight does not interest him. Then the light goes out and every sound stops. We see only his face, and this time he is looking straight at us: the joke is over. The wooden sword comes out, he sinks low, and he is a white streak along the floor. The enemy looks for him, then looks up. He hangs in the air above them, wooden sword raised, everything slow and quiet. One blow. The picture freezes as a black-and-white drawing, then the whole floor breaks up and the enemies fly. Cut: exactly the same picture as at the start. He scratches his head, and torn magazine pages rain down round him. That was this week's Jump.

Why it is him: the first and the last picture are the same, and in between he was the most frightening man in the room, with a wooden stick.

## Good to know while building

- His face cannot move. Two shots come close to it all the same: in the first the light goes out, in the other his hand moves. Don't look for a changed expression: `cold` and `neutral` only turn his eyes and head.
- Everything the card names exists. His spoken lines (Japanese) are in `pipeline/gintoki/voice/lines.md`.

```form
MOVE: Gintoki_Ultimate_WhiteDemon
HERO: gintoki (wooden sword; the real sword stays at his hip)
KIND: ultimate
TARGET: all enemies; the others copy the E rows 2 to 6 frames later
SENTENCE: He scratches his head and is not even looking; the light goes out, his eyes come up, and for three seconds he is the White Demon: one dash, one leap, one blow with a wooden sword that breaks the arena; then he stands there scratching his head again.
FEEL: lazy, then cold and precise, then lazy
REFERENCE: Gintama, the change from joke to White Demon and back; ONE_PUNCH and ELEMENT_SLASH of the templates
MUST_READ_AS: he does not care; one look and the joke is over; one blow from above breaks the arena, and he does not care again
MUST_NOT: many cuts; shouting; a hero pose at the end; the real sword drawn
WEAPON: bokuto: at the hip > in the right hand (-180) > at the hip (54)
COLOUR: white-blue on black; plain daylight before and after
S | -308>-238 | cut | HALF@150 | still | 0 | middle | not seen | bored, he scratches his head and looks somewhere else
S | -238>-186 | cut | FACE@160 | still, size=6.5 height=0.02 look_height=0.02 | 0 | middle | not seen | the light goes out, no sound; his eyes are on us and do not move
S | -186>-130 | cut | LOW_FULL@120 | still | 0 | middle | not seen | from low down: the wooden sword comes out, he sinks into a deep stance, white light climbs round him
S | -130>-82 | cut | LOW_BEHIND@40 | still, follow, size=0.55 | 0 | left | right | from behind him: his back, big, a white streak along the floor behind him, the enemies ahead
S | -82>-38 | cut | T_HALF@30 | still, height=1.9 look_height=1.9 | 0 | not seen | middle | the enemy looks for him, then looks up
S | -38>54 | cut | T_WIDE@55 | pull, size=0.36 end=0.19 height=3.2 look_height=2.4 end_height=1.8 hold=44 slow_end | 0 | middle | middle | slow: he hangs close above them, the wooden sword over his head; the blow; the camera flies back and the whole floor goes up
S | 54>142 | cut | HALF@150 | still | 0 | middle | not seen | the very same picture as the first: he scratches his head, torn pages rain down round him
S | 142>156 | runs on | game idle | - | 0 | left | right | the normal view
A | -308>-298 | ready   | none   | none         | upright | none | planted   | ease  | stands lazily, left hand hangs loose | Mix_Idle 0.00-0.17
A | -298>-238 | gesture | R_hand | up           | upright | back | planted   | ease  | runs his right hand through his hair and scratches, chin up, looks away from the enemies, left hand hangs loose | HSR_Idle_HeadScratch 5.40-6.40
A | -238>-186 | hold    | none   | none         | upright | none | planted   | drift | the hand is down, nothing moves any more, both hands hang loose | Mix_Idle 0.20-0.60
A | -186>-160 | draw    | R_hand | up_forward   | bent    | slight | planted | ease  | pulls the wooden sword from his belt in one plain movement, left hand hangs loose | HSR_Draw_Crouch 0.10-0.60
A | -160>-144 | gather  | body   | down         | deep    | lean | planted   | build | sinks low, wooden sword back at his right side, eyes on the enemies, left hand hangs loose | HSR_Saber_LowReady 0.00-0.18
A | -144>-130 | wait    | none   | none         | deep    | lean | planted   | drift | perfectly still down there, wooden sword back at his right side, left hand hangs loose | HSR_Saber_LowReady 0.18-0.28
A | -130>-58  | run     | body   | forward      | bent    | deep | run       | even  | a flat, very fast run, the sword low behind him | Shared_hsr_male_FastRun
A | -58>-38   | pounce  | body   | up_forward   | air     | back | off_floor | even  | leaps up, the wooden sword swings up over his head | aml_minion02/Ani_Skill02 1.36-1.60
A | -38>-6    | air     | blade  | up           | air     | back | off_floor | drift | hangs in the air, one knee drawn up, the wooden sword high behind his head in the right hand | aml_minion02/Ani_Skill02 1.60-1.66
A | -6>2      | strike  | blade  | down_forward | deep    | lean | off_floor | burst | one straight blow down through the enemy into the floor | ual2/Sword_Regular_Combo 1.48-1.60
A | 2>14      | follow  | blade  | down         | deep    | deep | planted   | brake | the blow ends in a deep lunge, the wooden sword low in front of him, left arm thrown back | ual2/Sword_Regular_Combo 1.60-1.72
A | 14>52     | hold    | none   | none         | deep    | lean | planted   | drift | stays in the lunge without moving while the arena flies apart | ual2/Sword_Regular_Combo 1.72-2.04
A | 52>54     | vanish  | body   | back         | upright | none | hidden    | even  | not seen |
A | 54>112    | gesture | R_hand | up           | upright | back | planted   | ease  | is back at his place, sword at the belt, scratching his head as if nothing had happened, left hand hangs loose | HSR_Idle_HeadScratch 5.40-6.40
A | 112>142   | hold    | none   | none         | upright | back | planted   | drift | keeps standing there, bored, the hand still in his hair, left hand hangs loose | HSR_Idle_HeadScratch 6.40-6.70
A | 142>156   | ready   | none   | none         | upright | none | planted   | ease  | his normal lazy stand, both hands hang loose | Mix_Idle 0.00-0.23
E | -308>-82  | stand   | in their idle
E | -82>-52   | notice  | look for him left and right, then up
E | -52>0     | brace   | arms up, much too late
E | 0>36      | fly     | H_BLAST: thrown back, folded in half, tumbling 2 turns
E | 36>60     | tumble  | L_BOUNCE: hit the floor and bounce
E | 60>112    | lie     | lie still
E | 112>156   | recover | get up slowly
C | 0 | blade | chest | hit | 0.00 | L4 | 0 | IMPACT_DRAWING; the floor splits and heaves up | one deep crack, then the blast
G | -308 | 0.0  | 11.5 | 0.0 | 0.0
G | -130 | 0.0  | 11.5 | 0.0 | 0.0
G | -124 | 1.7  | 11.5 | 0.0 | 0.0
G | -82  | 7.8  | 11.5 | 0.0 | 0.0
G | -58  | 8.5  | 11.5 | 0.0 | 0.0
G | -38  | 10.0 | 11.5 | 0.0 | 2.8
G | -4   | 10.2 | 11.5 | 0.0 | 0.5
G | 0    | 10.3 | 11.5 | 0.0 | 0.0
G | 36   | 10.3 | 14.2 | 0.0 | 0.0
G | 52   | 10.3 | 14.4 | 0.0 | 0.0
G | 54   | 0.0  | 14.4 | 0.0 | 0.0
G | 60   | 0.0  | 14.4 | 0.0 | 0.0
G | 100  | 0.0  | 11.5 | 0.0 | 0.0
G | 156  | 0.0  | 11.5 | 0.0 | 0.0
F | -308>-238 | neutral | down   | tilted, bored
F | -238>52   | cold    | target | level, chin a little down
F | 52>156    | neutral | down   | tilted, bored
H | -308>-186 | relaxed | relaxed
H | -186>54   | grip    | relaxed
H | 54>156    | relaxed | relaxed
V | -176>-130 | aura steel L                      | BODY  | round him                      | white pressure climbs up him
V | -158>-130 | dust_puff steel L                 | SMOKE | floor round his feet           | dust pushed outward
V | -130>-82  | dash_lines steel L                | CORE  | along his run                  | the white streak
V | -112>-82  | dash_lines steel L                | CORE  | behind him                     | the streak stays behind him
V | -94>-70   | dash_lines steel L                | CORE  | behind him                     | and stays
V | -128>-88  | dust_puff steel L                 | SMOKE | where he started               | he is gone, the dust stays
V | -36>0     | air_streaks steel XL              | BODY  | round the falling blade        | the air tears past it
V | -4>12     | slash_arc steel L down            | CORE  | the path of the wooden sword   | one straight white line
V | 0>54      | ground_crack steel XL             | ROCK  | enemies' centre                | the floor breaks up in plates
V | 0>40      | shock_floor steel XL              | CORE  | enemies' centre                | the ring runs out to the edge
V | 1>54      | debris_rocks steel XL             | ROCK  | enemies' centre                | stones fly and fall
V | 16>54     | mega_blast steel XL               | CORE  | enemies' centre                | the blast after the frozen picture
V | 18>54     | ember_drift steel XL              | BODY  | enemies' centre                | sparks ride the hot air
W | -238>38 | stage dark, black and cold blue, brightness=3.2 rim=white | white rim light on hair and shoulders
W | 0>40    | jolt | strong: the whole floor jumps
W | 18>142  | set pages_plain | burst 18>82, snow 82>142
N | -300 | gintoki_vo_ult_sigh | Mendokusee na (What a pain).
N | -238 | layer_lattice_suck      | the light goes out, all sound with it
N | -180 | archer_ult_draw         | the sword comes out
N | -178 | gintoki_vo_ult_fine | Shouganee ka (Guess I've got no choice). As the sword comes out
N | -160 | layer_lattice_hum       | the pressure builds
N | -130 | saber_ult_cast          | he is gone
N | -56  | swing_heavy             | the leap, off screen
N | -4   | saber_layer_heavy_metal | the blade falls
N | 0    | mydei_ult_quake         | the blow
N | 16   | ultimate_blast          | the blast
N | 18   | layer_ultimate_blast    | under it
N | 34   | mydei_layer_heavy_stone | stones come down
N | 62 | gintoki_vo_ult_end | Ijou, konshuu no Janpu deshita (And that was this week's Jump). Same picture as the start
T | -36>-2 | 0.2 | he hangs in the air above them
D | -176>-130 | hair and coat | lifted by the pressure
D | -130>-58  | hair and coat | trails behind the run
D | 0>30      | hair and coat | blown back by the blast, then one swing
B | pages set | effects | content/presentation/stage_sets/pages_plain.tscn
B | body clip | clip | pipeline/gintoki/recipes/Gintoki_Ultimate_WhiteDemon.move.json
```
