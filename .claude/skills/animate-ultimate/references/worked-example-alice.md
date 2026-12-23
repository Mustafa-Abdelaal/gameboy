# Worked example: Alice's "Storybook Rewrite"

From the owner's text (`pipeline/alice/moves-owner.md`, Ultimate). His frames: 30 a second, hit at 123, end at 186.
Card frame = (his - 123) x 2. Length 6.2 s. His text wins, so two X rows excuse limits. Never built (untested).
The camera file, what to build and how to make it for free: [worked-example-alice-build](worked-example-alice-build.md).

```form
MOVE: Alice_Ultimate_StorybookRewrite
HERO: alice (no weapon)
KIND: ultimate
TARGET: all enemies; the others copy the E rows 2 to 6 frames later
SENTENCE: She folds the battlefield into a pop-up storybook, stamps it shut with a giant wax seal, and it shatters like stained glass.
FEEL: whimsical, effortless overkill; calm hands, delighted face
REFERENCE: the owner's text; template 9 DOMAIN is the nearest sequence
MUST_READ_AS: the arena becomes her book; one calm press; the book shatters
MUST_NOT: strain; a hard slam with her arms; impact drawing (the flash does that job); lasting crater
WEAPON: none
COLOUR: crimson and gold on obsidian and slate; white-gold only in the flash
S | -246>-174 | cut | FACE@160 | still | 0 | middle | not seen | eyes narrow, delighted unhinged smile; grimoire and halo light her hair from behind
S | -174>-76 | runs on | CRANE@150 | travel EXPO_OUT, from_head, height=8.4 look_height=0 | 0 | middle | right, bottom | she lifts off, snaps, the arena folds up into a book
S | -76>-36 | runs on | PAST_ENEMIES@170 | travel SINE_IN_OUT | 0 | middle, top | bottom, silhouette | camera sinks behind the enemies; seal grows between her palms
S | -36>30 | runs on | PAST_ENEMIES@170 | still | 0 | middle, top | bottom, silhouette | the press, the held breath, the seal falls, the flash
S | 30>68 | cut | FAR_SIDE@90 | still | 0 | left | middle | the book bursts outward, enemies thrown back
S | 68>98 | cut | T_WIDE@60 | still | 0 | not seen | middle | real arena is back; smoke, staggered enemies, gold confetti
S | 98>126 | runs on | game idle | - | 0 | left | right | she touches down on her toes and settles
A | -246>-234 | ready | none | none | upright | none | planted | ease | faces the enemies, hands loose | idle
A | -234>-174 | hold | head | down | upright | none | planted | drift | chin sinks a little, eyes up | idle, slow
A | -174>-148 | rise | body | up | air | back | off_floor | rise | floats up, toes last, arms open | to build
A | -148>-136 | cast | R_hand | up | air | none | off_floor | ease | right hand at the cheek, snaps at -142 | to build
A | -136>-76 | hover | none | none | air | none | off_floor | drift | hangs weightless, skirt and hair float | to build
A | -76>-48 | cast | both_hands | forward | air | none | off_floor | ease | palms face each other, the seal grows between them | to build
A | -48>-36 | gather | both_hands | up | air | back | off_floor | ease | palms lift the seal a hand's width | to build
A | -36>-28 | toss | both_hands | down | air | slight | off_floor | ease | presses calmly down, like stamping a page, done at -30 | to build
A | -28>30 | hold | both_hands | none | air | slight | off_floor | drift | palms stay down, she watches; only 5 frames of movement from -26 to -2 | to build
A | 30>68 | hover | none | none | air | none | off_floor | drift | wind from the blast lifts hair and sleeves | to build
A | 68>96 | fall | body | down | air | none | off_floor | fall | sinks home, not seen by the camera | to build
A | 96>102 | land | L_foot | down | upright | slight | planted | ease | toes first, knees soft | to build
A | 102>126 | settle | none | none | upright | none | planted | ease | composed idle | idle
E | -246>-142 | stand | idle, dark shapes
E | -142>-118 | notice | look round as walls rise
E | -118>-40 | stand | trapped between the walls, looking up
E | -40>0 | brace | arms up under the falling shadow
E | 0>30 | fly | thrown back 3 m, low
E | 30>54 | skid | scrape over the dark floor
E | 54>98 | stagger | bent, one hand near the floor
E | 98>126 | recover | step back to their places
C | 0 | seal | body | hit | 0.00 | L4 | 0 | blast; white-gold flash from 2 to 12, no impact drawing | stamp and glass, long tail
G | -246 | 0.0 | 6.3 | 0.0 | 0.0
G | -174 | 0.0 | 6.3 | 0.0 | 0.0
G | -148 | 0.7 | 6.3 | 0.0 | 2.0
G | -90 | 2.3 | 6.3 | 0.0 | 2.6
G | 0 | 2.3 | 6.3 | 0.0 | 2.6
G | 30 | 2.3 | 9.3 | 0.0 | 2.6
G | 68 | 2.3 | 10.0 | 0.0 | 2.6
G | 96 | 0.0 | 10.0 | 0.0 | 0.0
G | 126 | 0.0 | 6.3 | 0.0 | 0.0
F | -246>-236 | half_smile | camera | level
F | -236>-174 | wide_smile | camera | eyes narrow
F | -174>-76 | grin | target | level
F | -76>0 | half_smile | prop | looks down at the seal
F | 0>68 | grin | target | level
F | 68>126 | half_smile | target | level
H | -246>-148 | relaxed | relaxed
H | -148>-136 | flick | relaxed
H | -136>-76 | open | open
H | -76>30 | flat | flat
H | 30>126 | relaxed | relaxed
P | -240>-234 | grimoire | appear | behind_hero | 1.6 m wide | gold trim, with the halo turning around it
P | -234>30 | grimoire | hover | behind_hero | 1.6 m wide | follows her up
P | -142>-100 | walls | grow | around_target | 6 m high | gold and silver panels unfold up from the floor, 4 frames apart
P | -100>2 | walls | hover | around_target | 6 m high | glowing seals, constellation lines on the sky
P | -76>-48 | seal | grow | between_hands | 0.1 > 1.2 m | crimson wax star
P | -48>-30 | seal | held | between_hands | 1.2 m | -
P | -30>-6 | seal | hover | above_target | 1.2 > 3 m | creeps down in slow motion
P | -6>0 | seal | fly | above_target | 3 m | drops straight down
P | 2>68 | walls | burst | around_target | 3 sizes | glass shards and pages fly outward, all gone by 68
V | -142>-118 | shock_floor, light, L | CORE | floor, stage centre | crisp ring
V | 0>50 | blast, crimson, XL, finisher | BODY | enemies' centre | gold rim, sharp shapes
V | 2>68 | paper pages and petals | CORE | from the walls | own scene
V | 12>126 | embers, light, L | BODY | enemies' centre | confetti and ash
V | 12>98 | aftermath_smoke, L | SMOKE | enemies' centre | clear by 98
W | -246>68 | stage dark, obsidian and slate, warm rim light | fades in over 12
W | -26>2 | hairline gold cracks race over the book's sky | from the seal outward
W | 68>70 | real arena and its light snap back | -
T | -26>-2 | 0.2 | bodies and world; the seal leaves at full speed at -6
D | 30>68 | hair, skirt, sleeves | blown back, two swings
D | 102>122 | sleeves, hair | one soft swing
B | hover clip (rise, snap, press, land) | grey | assets/characters/alice/alice_anims.res holds custom/Alice_Ultimate_StorybookRewrite
B | hero path cue: 2.6 m up, to 4 m before the enemies | grey | build list 1
B | one hit instead of two (owner decides) | grey | content/moves/alice_ultimate.tres says hits = 1
B | speed cue | grey | build list 2
B | flash instead of impact drawing | impact | build list 3
B | enemies thrown 3 m | impact | build list 4
B | shock_floor, blast, aftermath_smoke | effects | content/presentation/fx_presets/<name>.tres
B | crimson colour set | effects | content/presentation/fx_palettes/crimson.tres
B | grimoire and halo | effects | assets/effects/alice/ult_grimoire.tscn
B | wax seal star | effects | assets/effects/alice/ult_seal.tscn
B | storybook arena, cracks, shatter | surroundings | assets/effects/alice/ult_storybook.tscn
B | pages and petals | surroundings | assets/effects/alice/ult_pages.tscn
B | dark ends at a chosen frame | surroundings | build list 5
B | snap, unfold, stamp and glass sounds | sound | names in content/audio/audio.tres
B | her smile | grey | build list 6
X | one moving thing at a time | owner: the camera sweeps back "as she lifts off"; the travel is nearly over at the snap
X | shot length | owner: one flowing sweep, 276 frames, from her face to the low hero shot
```
