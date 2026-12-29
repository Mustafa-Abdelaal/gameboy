# Madara's basic ("Gunbai Strike"): shot table

Written before building (29 December). Seconds count from the start of the move, `h` = the hit (1.53 s), whole move 2.8 s.

**Is it hard for him? No.** He is bored. Nothing shakes, nothing hurries, his face stays cold until the enemy is already flying. The only
heavy thing is the war fan: his hips have to go first and the fan comes last. He does not look at the enemy again after the hit.

**Chain:** his eyes move to the enemy, his head tips a little, he is gone, he already stands beside the enemy and the fan is still
swinging on behind him from that step, that swing becomes the wind-up, the enemy sees it and lifts his guard, back foot and hips come
through, the broad FACE of the fan slaps flat into the enemy, everything stands still with the enemy already bent, the enemy flies off, the
fan swings on past him, he glances sideways, one corner of the mouth goes up and is gone, he is home.

| Time | Body | Camera | Effect and light | Two of three | Enemy | Sound |
|---|---|---|---|---|---|---|
| 0.00-0.55 the look | only the eyes move, then the head tips 8 degrees; he breathes | close on his face, slow push | none | face + camera | not seen | cloth, nothing else |
| 0.55-0.63 gone | not there for two pictures | cut to the side of both | small dust where he stood and where he lands | effect + camera | does not know yet | short air |
| 0.63-1.40 **wound up** | one lazy step in, hips sink, chest turns away, the fan drifts back behind him and never stops | slow push, 0.6 m | none | body + camera, "now it comes" | turns to him, guard up | his line |
| 1.40-1.53 the blow | right foot steps through, hips, chest, arm, fan, in that order | goes with the fan | pale air behind the fan's edge | body + camera | starts to bend | heavy air |
| 1.53 `h` | deep long step, arm out, the fan's whole face against the enemy's side | kick of 0.5 m and 4 degrees | short white flash, one ring that bends the air, small dust | all three | gives 0.15 m and bends, then all stop 0.23 s | wood and metal, low thud |
| h+0.25 to +0.5 | the fan goes on to his other side and sinks | starts round to his front | dust fades | enemy + body | skids off 0.6 m, bent | rattle fades |
| +0.5 to +0.95 **the smirk** | head turned a little aside, one corner up for a third of a second, then cold again | medium close on his face, still drifting | none | face + camera | not seen | none |
| +0.95 to +1.25 | home, stands in his idle | battle view | none | camera | upright, walks back | none |

A boss is too heavy to skid: he only rocks.

## What was wrong with the old one (film of 29 December)

- In the close-up his left arm flew out flat: the clip began in another hero's idle, not in his own.
- The fan was swung edge first, so at the hit and after it the biggest thing on the screen was a thin stick, and a blue needle lay over it.
- 1.45 s from standing beside the enemy to the hit, with a stiff walk. No wait in the hit, the enemy moved only later.
- No smirk at all. The feet took their tilt from a borrowed sword swing: they slid and sank into the floor.

## What changed while building

- The voice line starts at 0.07 s, in the opening close-up: beside the enemy it ran into the smirk and the mouth kept talking.
- The smirk is a hard cut to his face at 2.1 s, not a drift: from the side the fan and his hair hid it.
- The enemy goes home at the camera's cut (2.6 s); his walk back crossed the close-up.
- The anime footage we have shows no smirk of his, so its size is a choice: one corner up, joined to the line of the mouth.

## Round two

- The smirk could not be seen: his shut mouth had no line of its own. It has one now (`mouth_line` in `pipeline/madara/make_face.py`).
- The pale patch on his nose was 68 triangles painted with the armour's metal colour; they are skin now (`plain_skin`, same file).
- The close-up follows his head, a little to his left, twice as close as before. His subtitle leaves at 1.9 s, before the cut.
