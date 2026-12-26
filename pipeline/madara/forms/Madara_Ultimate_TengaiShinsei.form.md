# Madara, ultimate: Tengai Shinsei

From the owner's design (`pipeline/madara/briefs/Madara_design.md`, "Ultimate", sounds, faces and director's notes).
8 seconds, one big hit. Frames are 60 a second, 0 = the second meteor lands.

He is never trying: one hand goes up, and he does not move again until it is over. The first meteor lands and everybody
is still standing; only the second one is the hit.

Choices the design left open, decided by the card's writer:

- **The war fan stays in his right hand** at his side; the left hand is the one he raises.
- **Two hits.** A small number with the first meteor (frame -144, a quarter of the damage), the big one with the second.
- **The two meteors are one set** (`content/presentation/stage_sets/madara_tengai.tscn`), not props: a prop can be 5 m at most.
  The set also holds the sky, the clouds, both explosions and the cameras `SET:sky`, `SET:first`, `SET:second`, `SET:blast`.
  The camera shake of the first impact is in the set (`first_to` shakes), because a `jolt` row before the hit does nothing.
- **A flash at the second impact, no black and white drawing.**
- **The last close-up then pulls back**, from the design's last suggestion.

Voice lines, in Japanese: the name of the technique ("Tengai Shinsei") at frame -270 as the first meteor shows, and
"what will you do about the second one?" at -96, before it lands (`pipeline/madara/voice/lines.md`).

The body is made by hand (`pipeline/madara/recipes/Madara_Ultimate_TengaiShinsei_hand.json` and the join file): no
clip in the library holds one hand to the sky, so `ult.sh madara body` stops with NOTHING FITS. Do not run it; rebuild the
clip from the join file the way `body` does after planning (`move.do_try`, then `move.do_keep`).

Wishes the game cannot do today, so they are not on the card:
the music dropping out and coming back with a crescendo, the muffled sound of the first impact as a real filter, and the
explosion reflected in his Rinnegan. 
```form
MOVE: Madara_Ultimate_TengaiShinsei
HERO: madara (a war fan in the right hand)
KIND: ultimate
TARGET: all enemies; the others copy the E rows 2 to 6 frames later
SENTENCE: He raises one hand and a meteor comes down; while its dust still hangs a second, bigger one falls, and he never moves.
FEEL: cool, amused, completely unbothered; a natural disaster shown as something obvious
REFERENCE: the owner's design; Madara's Tengai Shinsei from the Naruto anime, from memory; pattern "giant summon"
MUST_READ_AS: he is not even trying; a meteor far bigger than the fighters falls; then a second one, bigger still
MUST_NOT: strain; hand signs; shouting or a victory pose; tired breathing afterwards
WEAPON: gunbai: in the right hand
COLOUR: orange and white fire against a darkened sky; deep red smoke
S | -360>-270 | cut | HALF@150 | push | 0 | middle | not seen | he stands with arms relaxed, lifts his chin, his eyes go up, a small smile, one hand rises
S | -270>-210 | cut | SET:sky | travel, stand=24 | 0 | left, bottom | middle, bottom | from behind his raised hand up into the sky: a burning meteor comes down through the clouds, the enemies tiny under it
S | -210>-162 | cut | FACE@160 | still, size=3.8 | 0 | middle | not seen | orange light on his face, he looks at the meteor, then back at them, and smiles with one corner of the mouth
S | -162>-102 | cut | SET:first | still | 0 | left, bottom | middle, bottom | very wide: the first meteor hits, fire and dust fill the field, and the picture stays on it
S | -102>-66 | cut | SET:second | travel | 0 | not seen | middle, bottom | the camera tilts up through the smoke: a second, bigger meteor is already there
S | -66>-30 | cut | LOW_FULL@150 | still | 0 | middle | not seen | he stands exactly as before, hand still raised, face unchanged
S | -30>42 | cut | SET:blast | travel, hold=36 | 0 | left, bottom | middle, bottom | the second meteor lands, everything turns orange and white, then the camera pulls far back over the ruin
S | 42>108 | cut | FACE@165 | pull, size=3.4, end=1.1, end_height=-0.35 | 0 | middle | not seen | close on his calm face in the orange glow, the faintest smirk; then back as he lowers his hand
S | 108>120 | runs on | game idle | - | 0 | left | right | the normal view
A | -360>-336 | ready | none | none | upright | none | planted | ease | stands at ease, the war fan hangs low at his right side, left arm hangs loose by his side |
A | -336>-312 | hold | head | up | upright | none | planted | drift | slowly raises his head, chin a little up; arms relaxed by his sides |
A | -312>-264 | cast | L_hand | up | upright | none | planted | ease | raises the left hand a little toward the sky, without hurry; right hand rests with the fan |
A | -264>-174 | hold | L_hand | none | upright | none | planted | drift | keeps the left hand raised to the sky, quite still; right hand rests with the fan |
A | -174>-84 | hold | L_hand | none | upright | none | planted | drift | keeps the left hand raised to the sky, quite still; right hand rests with the fan |
A | -84>6 | hold | L_hand | none | upright | none | planted | drift | has not moved, left hand raised to the sky; right hand rests with the fan |
A | 6>54 | hold | L_hand | none | upright | none | planted | drift | still the same, left hand raised; right hand rests with the fan |
A | 54>84 | gesture | L_hand | down | upright | none | planted | ease | lowers the left hand and turns a little away from the fire; right hand rests with the fan |
A | 84>120 | settle | none | none | upright | none | planted | ease | back in his normal stance, the war fan low at his right side, left hand loose by his side |
E | -360>-300 | stand | in their idle
E | -300>-274 | notice | look=MeteorOne, heads go up
E | -274>-248 | notice | look=MeteorOne
E | -248>-222 | notice | look=MeteorOne
E | -222>-192 | notice | look=MeteorOne
E | -192>-162 | notice | look=MeteorOne
E | -162>-144 | notice | look=MeteorOne
E | -144>-126 | brace | arms up, the blast of the first one shoves them back
E | -126>-102 | stand | in the dust, straightening
E | -102>-72 | notice | look=MeteorTwo, heads go up again
E | -72>-42 | notice | look=MeteorTwo
E | -42>-30 | notice | look=MeteorTwo
E | -30>0 | brace | arms up under the falling shadow
E | 0>36 | fly | thrown high and away by the burst, tumbling 1 turns
E | 36>54 | tumble | come down
E | 54>72 | skid | scrape over the floor
E | 72>120 | recover | get up and walk back to their places
C | -144 | meteor | body | hit | 0.00 | L3 | 0 | the first meteor lands, the smaller number | its low layer is an N row
C | 0 | meteor | body | hit | 0.00 | L4 | 0 | flash, the second meteor lands | ultimate_blast, the full sound
G | -360 | 0.0 | 11.5 | 0.0 | 0.0
G | -144 | 0.0 | 11.5 | 0.0 | 0.0
G | -114 | 0.0 | 12.3 | 0.0 | 0.0
G | -96 | 0.0 | 12.3 | 0.0 | 0.0
G | -60 | 0.0 | 11.5 | 0.0 | 0.0
G | 0 | 0.0 | 11.5 | 0.0 | 0.0
G | 18 | 0.0 | 13.8 | 2.6 | 0.0
G | 36 | 0.0 | 15.0 | 1.2 | 0.0
G | 54 | 0.0 | 15.5 | 0.0 | 0.0
G | 72 | 0.0 | 15.5 | 0.0 | 0.0
G | 120 | 0.0 | 11.5 | 0.0 | 0.0
F | -360>-336 | neutral | target | level
F | -336>-312 | neutral | up | chin lifts, only the eyes first
F | -312>-240 | half_smile | up | a subtle smile
F | -240>-210 | half_smile | up | looks up at the meteor, brows relaxed
F | -210>-162 | smug | target | eyes back to them, narrowed, one corner of the mouth
F | -162>-30 | calm_menace | target | level, unmoved
F | -30>42 | calm_menace | target | unchanged
F | 42>66 | half_smile | ahead | the faintest smirk
F | 66>120 | neutral | target | the same face as at the start
H | -360>-312 | grip | relaxed
H | -312>54 | grip | open
H | 54>120 | grip | relaxed
V | -144>-66 | blast, fire, XXL | CORE | enemies' centre | the first burst
V | -144>-102 | shock_floor, fire, XL | BODY | floor under the enemies | the ring of the first impact
V | -142>-66 | debris_rocks, fire, XXL | ROCK | enemies' centre | stones of the first impact fly and fall
V | -138>-66 | aftermath_smoke, fire, XL | SMOKE | enemies' centre | dust spreads out
V | 0>42 | mega_blast, fire, XXL | CORE | enemies' centre | the second burst
V | 0>54 | shock_floor, fire, XL | CORE | floor under the enemies | the first ring
V | 2>108 | ground_crack, fire, XL | ROCK | enemies' centre | the ground heaves up and stays
V | 2>42 | debris_rocks, fire, XXL | ROCK | enemies' centre | earth and stones fly
V | 4>42 | lump_burst, fire, XXL | CORE | enemies' centre | burning lumps of the meteor, smoke behind them
V | 8>42 | lens_lumps, fire, M | CORE | the camera | burning stones pass the camera
V | 14>60 | shock_floor, light, XL | CORE | enemies' centre | the second, bigger ring
V | 24>108 | ember_drift, fire, XL | BODY | enemies' centre | cinders ride the hot air
V | 42>108 | lens_cinders, fire, S | BODY | edges of the picture | a few cinders close by, never over his face
W | -360>-300 | effects madara_ult_splash | the splash card flashes as the ultimate starts
W | -330>108 | stage dark, brightness=2.5 rim=orange | the sky darkens as the hand goes up
W | -304>108 | set tengai | appear -304>-240, descend -240>-162, first -162>-102, second -102>-30, fall -30>0, blast 0>108
W | -238>-166 | fire light on the hero | soft glow of the meteor on his face
W | 0>24 | jolt | strong: the whole battlefield jumps
W | 24>72 | jolt | strong, the second swell
N | -360 | welt_lattice_rise | the light goes out
N | -316 | mydei_layer_heat_rise | a low rumble from far off
N | -270 | madara_vo_ult_fall | he names the technique, calm, as the first meteor shows
N | -144 | layer_ultimate_blast | the first impact, only its low layer: dull
N | -96 | layer_lattice_suck | the air is pulled in before the second
N | -96 | madara_vo_ult_second | his taunt before the second one lands
N | -34 | ultimate_charge | it climbs while the second one falls
N | 0 | ultimate_blast | the second impact, full
N | 8 | mydei_ult_quake | the ground quakes under it
N | 30 | mydei_layer_quake_blast | the last swell, then silence
D | -336>-300 | hair and coat | soft lift
D | -142>-116 | hair and coat | blown back by the first blast
D | 6>40 | hair and coat | blown back hard, two swings
D | 84>112 | hair and coat | one soft swing as they settle
B | set with the meteors, sky and explosions | surroundings | content/presentation/stage_sets/madara_tengai.tscn
B | body clip | clip | pipeline/madara/recipes/Madara_Ultimate_TengaiShinsei.move.json
```
