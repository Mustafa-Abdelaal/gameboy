# Shirou, ultimate: Unlimited Blade Works

7.8 seconds, one big hit. Frames are 60 a second, 0 = both blades land. This is OUR plan, made from the established
story; it is replaced if the owner supplies his own kit.

Story: the Unlimited Blade Works route, 15 February, the temple, the fight against Gilgamesh. Shirou speaks his own
version of the words, fire runs outward over the ground, and the two of them stand in his world: a plain full of swords
at dawn. Every sword is already there, so he is faster than somebody who has to pick one, and he runs in and wins at arm's length.
Sources: https://typemoon.fandom.com/wiki/Unlimited_Blade_Works , https://typemoon.fandom.com/wiki/Shirou_Emiya , and the
quotes at https://typemoon.wiki.cre.jp/wiki/衛宮士郎 .

Different from Archer, on every point the viewer can see:

- Archer stands still, calm, one arm out, and the swords do the work from far away. **Shirou runs through the field himself and hits by hand.**
- Archer's world is a red dusk. Shirou's is a dawn (his own version of the set is picked by itself).
- Archer's face never changes. Shirou's eyes open in the first shot, he shouts on the blow, and he is out of breath at the end.
- No sword flies in this ultimate.

Voice lines, no `N` rows until they are recorded:
「この体は、無限の剣で出来ていた」 at frame -330, "This body was made of endless swords."
「武器の貯蔵は充分か」 at frame -198, "Do you have enough weapons in stock?"

Decided by the card's writer:

- **A flash at the hit, no black and white drawing** (his world is bright, a drawing would hide the dawn).
- **The slow motion is the last step in front of the enemy**, not a leap: Gintoki has the leap.
- **His world closes after the hit**, under his last close-up.

```form
MOVE: Shirou_Ultimate_UnlimitedBladeWorks
HERO: shirou (twin blades: white Bakuya in the right hand, black Kanshou in the left hand; he starts empty-handed)
KIND: ultimate
TARGET: all enemies; the others copy the E rows 2 to 6 frames later
SENTENCE: He opens his eyes, a ring of fire runs outward and his own world stands there, a plain full of swords at dawn; the twin blades come into his hands, he runs through the swords straight at the enemies and brings both blades down in one blow.
FEEL: fierce, stubborn, young; he means every word
REFERENCE: Fate/stay night, Unlimited Blade Works, Shirou against Gilgamesh; template DOMAIN
MUST_READ_AS: the world of swords opens out of him; he runs in himself; one blow with both blades ends it
MUST_NOT: standing still with one arm out like Archer; flying swords; many cuts; a cool pose at the end
WEAPON: traced_pair: white blade in the right hand, black blade in the left hand
COLOUR: gold and violet dawn, orange ring of fire, cold blue-white blades
S | -336>-276 | cut | FACE@160 | still | 0 | middle | not seen | his eyes are shut, he speaks; then they open and look straight at the enemies
S | -276>-198 | cut | SET:wide | travel, stand=24 | 0 | left | right | from behind him: a ring of fire runs outward over the ground, a white glare, and the plain full of swords stands there under turning gears
S | -198>-150 | cut | SET:hero | travel | 0 | middle | not seen | from low in front: he stands among the swords, both arms go out, and blue lines draw the twin blades in his hands
S | -150>-90 | cut | LOW_BEHIND@30 | still, follow | 0 | left | right | low behind him: he runs between the swords straight at the enemies
S | -90>-48 | cut | T_HALF@30 | still | 0 | not seen | middle | the enemy raises its guard, too late
S | -48>54 | cut | T_WIDE@60 | still | 0 | left | middle | slow: his last step, both blades over his head; the blow; light flies out behind the enemies
S | 54>108 | cut | FACE@150 | still | 0 | middle | not seen | he breathes hard, jaw set; behind him the dawn burns away
S | 108>132 | runs on | game idle | - | 0 | left | right | the normal view
A | -336>-276 | ready | none | none | upright | none | planted | ease | stands with feet apart, both arms hang at his sides, hands empty |
A | -276>-198 | hold | none | none | upright | none | planted | drift | stands like a post while the fire runs outward, both arms at his sides, fists closing | Shared_mydei_idle 0.00-1.20
A | -198>-164 | cast | both_hands | up | upright | none | planted | ease | spreads his arms wide, fists closing, and the twin blades draw themselves in them | recipe
A | -164>-150 | gather | body | down_forward | bent | lean | step_L | build | leans into the run, left foot in front, both blades low beside his hips | recipe
A | -150>-76 | run | body | forward | bent | deep | run | even | runs as hard as he can, both blades trailing behind his hips | Shared_hsr_male_FastRun
A | -76>-36 | gather | both_hands | up | bent | slight | step_L | build | plants the front foot, both hands above his head with the two blades side by side | recipe
A | -36>-6 | wait | both_hands | none | bent | slight | planted | drift | both hands above his head, blades high, his whole body stretched like a bow | recipe
A | -6>2 | strike | both_hands | down_forward | deep | deep | step_R | burst | slams both blades down together through the enemy | recipe
A | 2>50 | hold | both_hands | none | deep | deep | planted | drift | stays down where the blow ended, both blades low in front of him | recipe
A | 50>54 | vanish | body | back | upright | none | hidden | even | not seen |
A | 54>108 | settle | none | none | bent | slight | planted | ease | stands in his place, both arms sink, shoulders heave, breathing hard |
A | 108>132 | ready | none | none | upright | none | planted | ease | stands as at the start, both hands empty at his sides |
E | -336>-270 | stand | in their idle
E | -270>-240 | notice | look down at the fire that runs past their feet
E | -240>-90 | stand | in his world, turning their heads
E | -90>-60 | notice | see him coming between the swords
E | -60>0 | brace | arms up, much too late
E | 0>36 | fly | thrown back, tumbling 1 turns
E | 36>54 | tumble | come down
E | 54>96 | lie | lie still
E | 96>132 | recover | get up and go back to their places
C | 0 | both_hands | chest | hit | 0.00 | L4 | 0 | flash, one cold white line down through the enemies | ultimate_blast, one deep blade blow under it
G | -336 | 0.0 | 11.5 | 0.0 | 0.0
G | -150 | 0.0 | 11.5 | 0.0 | 0.0
G | -76 | 9.0 | 11.5 | 0.0 | 0.0
G | -36 |9.8 | 11.5 | 0.0 | 0.0
G | -6 | 9.8 | 11.5 | 0.0 | 0.0
G | 0 | 10.5 | 11.5 | 0.0 | 0.0
G | 18 | 10.5 | 13.6 | 1.6 | 0.0
G | 36 | 10.5 | 14.8 | 0.0 | 0.0
G | 50 | 10.5 | 15.2 | 0.0 | 0.0
G | 54 | 0.0 | 15.2 | 0.0 | 0.0
G | 96 | 0.0 | 15.2 | 0.0 | 0.0
G | 132 | 0.0 | 11.5 | 0.0 | 0.0
F | -336>-318 | neutral | closed | chin a little down
F | -318>-150 | focused | target | level
F | -150>50 | angry | target | level, mouth open on the blow
F | 54>108 | pain | target | mouth open, breathing hard
F | 108>132 | neutral | target | level
V | -150>-126 | dust_puff, light, M | SMOKE | where he starts to run | he kicks off
V | -48>-4 | air_streaks, steel, L | BODY | round the two blades | the air is pulled up to them
V | -6>16 | blade_trail, steel, XL | CORE | along both blades | one broad white trail
V | -2>16 | slash_arc, steel, XL, down | CORE | enemies' centre | one straight line of light
V | 0>40 | hit_burst, steel, XXL | CORE | enemies' centre | the light of the blow
V | 0>50 | shock_floor, light, XL | CORE | floor under the enemies | a gold ring runs out between the swords
V | 1>54 | debris_rocks, light, XL | ROCK | enemies' centre | earth and stones fly
V | 2>54 | ground_crack, light, XL | ROCK | enemies' centre | the ground splits behind them
V | 2>54 | spark_shower, light, XL | BODY | enemies' centre | sparks like the ones of a forge
V | 8>54 | ember_drift, fire, XL | BODY | enemies' centre | embers hang in the air
W | -336>108 | stage dark, brightness=3 rim=orange | the light sinks as he speaks
W | -276>108 | set unlimited_blade_works | open -276>-216, idle -216>58, close 58>108
W | 0>24 | jolt | strong
N | -336 | welt_lattice_rise | the light sinks
N | -276 | mydei_layer_heat_rise | the fire runs outward
N | -196 | layer_lattice_hum | the lines run along the blades
N | -168 | layer_lattice_chime | the blades are finished
N | -54 | layer_lattice_suck | the breath before the blow
N | -12 | swing_heavy | both blades come down
N | 0 | ultimate_blast | the blow
N | 2 | saber_heavy_hit | the steel in it
N | 14 | mydei_ult_quake | the ground quakes
N | 62 | archer_layer_mark_glass | his world breaks up into light
T | -40>-4 | 0.25 | his last step hangs
D | -276>-230 | hair and coat | blown back by the ring of fire
D | -196>-166 | blades | traced
D | -150>-76 | hair and coat | blown back by the run
D | 0>30 | hair and coat | blown back by the blast, one swing
D | 62>86 | blades | shatters
B | body clip | clip | pipeline/shirou/recipes/Shirou_Ultimate_UnlimitedBladeWorks.move.json
```
