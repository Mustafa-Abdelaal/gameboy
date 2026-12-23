# Word dictionary: what a word in a form means in numbers

Opened when a beat needs a recipe and its sentence has a word you must turn into a number, or by
`describe-move`. Frames are 60 a second. Angles are in degrees. Starting values, not tried in our game,
except those marked * (measured or read in earlier studies). "Back lean" is split over `Spine`, `Chest`,
`UpperChest` as 35, 35, 30%. How to write them in a recipe: [posing](posing.md).

## Size and speed

| Word | Value |
|---|---|
| barely / slightly | 2 to 3 degrees or 0.02 m / 8 to 12 or 0.05 m |
| clearly / fully | 20 to 25 or 0.15 m / 85% of the joint's limit* |
| slowly / quickly | 36 frames, ease `inout` / 10 frames |
| suddenly, in a snap | 4 frames, ease `in`, after a wait of 8 or more |
| instantly | hidden for 6 frames, then the end pose |
| lazily | 24 frames, `inout` |
| a beat / a long pause | 12 frames / 30 frames, both with 1 degree of drift* |
| heavy | wind-up 26, wait 14, strike 5, hold 28*; hips 0.12 m down |
| light | wind-up 16, wait 6, strike 4, hold 15* |

## Body

| Word | Value |
|---|---|
| lean back | back lean -15 |
| lean: slight, normal, deep | 10, 20, 35 |
| flat (body nearly level) | back 45, hips tipped 20 |
| ninja run lean | back 35, head lifted 25 |
| tilt the head / nod | side tilt 12 / forward 12 in 8 frames, back in 12 |
| look over the shoulder | neck and head turned 60 together, chest 15 |
| twist, coil / uncoil | hips 25 to 40 away, chest 15 more* / hips lead by 2 frames, chest by 1* |
| bent knees / crouch | hips 0.10 m / 0.20 m down* |
| kneel | hips about 0.45 m down, back knee 0.03 m off the floor |
| wide stance / on tiptoe | feet 0.55 m apart / heels 0.06 m up, hips 0.04 m up |
| weight on one hip | hips 0.05 m sideways, side tilt 5 |
| puff the chest / slump | chest -8, shoulders back 6 / back 20, head 15 |
| shrug | both shoulders 12 up in 8 frames, back in 14 |
| recoil of her own shot | hand 0.06 m back in 3 frames, home in 16 |
| tremble | 1 degree, 2 frames each way, 12 frames at most |

## Hands (`curl`: 0 straight, 1 fist)

The marked rows need fingers that move one by one. The game has one number per hand today: use the
fallback and report it.

| Word | Value |
|---|---|
| open / relaxed / claw | 0.05* / 0.3* / 0.35, wrist back 25 |
| fist / weapon grip | 0.9* / 0.7 to 0.75* |
| point, poke | **one by one**; fallback curl 0.6 |
| flick | **one by one**; fallback 0.7 to 0.05 in 4 frames, wrist forward 25 |
| snap the fingers | **one by one**; fallback 0.7 to 0.3, hand 0.03 m down |
| boop | hand 0.12 m forward in 4 frames, stops dead, body still |
| hands in front of the face | 0.45 m ahead, chin height, 0.25 m apart, palms forward |
| cup, hold a ball | palms facing, gap = ball + 0.03 m, curl 0.4 |
| shade the eyes | back of the hand 0.08 m before the brow, elbow at shoulder height |
| underhand toss | hip to chest in 10 frames, opens 2 before the end |
| swipe | hand crosses 0.8 m in 5 to 6 frames, palm first |
| jab / hook / uppercut | 3 to 4 frames straight / 5, level curve / 5, waist to head |

## Moving

| Word | Value |
|---|---|
| step in | 0.25 m, 12 frames |
| lunge | 0.60 to 0.90 m, 8 frames, front knee over the toes |
| run / prowl | 0.06 m a frame / crouch, lean 35, 24 frames a step |
| pounce, dash, hop back, vanish | [two-bodies](two-bodies.md) |
| slide to a stop | 0.4 m, 10 frames, ease `out`, dust |
| jump small / big | 0.25 m in 27 frames* / 1.0 m in 54* |
| land softly / hard | hips 0.08 m down in 4 frames / 0.25 m in 3, hold 8 |
| hover | 0.4 m up, drift 0.03 m over 120 frames |
| spin | 360 in 24 frames; the head turns last and arrives first |

## Fighting

| Word | Value |
|---|---|
| wind up | 16 basic, 26 heavy, 34 finisher* |
| strike | 4 to 5 frames, ease `in`; never under 3 or over 8* |
| follow through | 7 to 12 frames, 20 to 30 degrees past contact* |
| by a hair | gap 0.08 to 0.12 m |
| flinch | chest 6 in 4 frames, home by 24 |
| snap back (light hit) | chest 15 to 20 in 4 frames*, home by 45 |
| reel, stagger | chest 30, one step 0.35 m, 40 frames |
| dodge, launch, sent flying | [two-bodies](two-bodies.md) |

## Props and effects

| Word | Value |
|---|---|
| palm-sized / waist-high | 0.12 m / 0.90 m |
| zips / lobbed | flight 10 to 14 frames / 40 frames, 2.5 m high |
| swells | grows in 3 jumps of 6 frames, each 8% too big at first |
| rattles | shakes 0.01 to 0.04 m, a new place every 2 frames |
| pop / burst / blast | 0.9 m, level L1 / 1.5 m, L2 / 3.6 m, L3 |
| flutter down | 36 frames, two small waves of 6 degrees |
| overlap, drag | sleeve or hair trails by 4 to 6 frames |
| soft settle | one swing past by 10%, still within 30 frames |

A word that is not here: describe-move picks the nearest and says so in the form. animate-moves reports
"word missing: <word>".
