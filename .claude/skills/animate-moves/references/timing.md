# Timing: how long each beat lasts

Opened by `describe-move` to fill the frames of the `A` and `E` rows. animate-moves copies the form and
does not need this page. Frames are 60 a second.

## Reading time: how long the viewer needs (do this first)

The player sees a move once, at normal speed, from far away. Our first moves were pretty in slow motion and
too quick to follow in the game: six new things in one second. So every new thing gets its own time.
`form` checks this table and prints `What the viewer sees`, each thing with its seconds.

| New thing | At least, frames | Seconds |
|---|---|---|
| getting ready for a blow (`gather`, `wait`, `step`...) | 30 | 0.50 |
| the same, straight out of a run or after another blow | 20 | 0.33 |
| the still pose just before the blow (`wait`), part of the 30 | 15 | 0.25 |
| the blow itself | 3 to 8, always fast | 0.05 to 0.13 |
| a gesture, a cast, drawing or putting back a weapon | 30 | 0.50 |
| a prop that appears | 30 | 0.50 |
| a prop that grows or opens into something else | 30 | 0.50 |
| a prop in flight | 24 | 0.40 |
| the run in | 30 | 0.50 |
| the hero is gone and stands somewhere else | 30 | 0.50 |
| a new face | 30 | 0.50 |
| the hit and the enemy's first reaction (the freeze counts) | 30 | 0.50 |
| the enemy looks up or braces before the hit | 20 | 0.33 |
| from the last hit to the end (the freeze counts) | basic 24, light 24 (`form` allows 36 at most, without the freeze), buff 60, follow-up 72, heavy 84 | 0.4 to 1.4 |

1. **One new thing at a time.** The next one starts when the time of the last one is up.
2. **Things that belong together count as one:** same body, starting at most 12 frames apart, across different lanes
   (hero and prop, prop and sound): the finger snap and the orb. Two `A` rows are always two things.
3. **An enemy's answer starts 12 frames or more after** the thing it answers, never together with it. A new face comes first, the enemy's `brace` 12 frames
   or more later and 20 or more before the hit.
4. **The camera is still or slow while something new must be read.** Fast is: `whip`, `cut`, "quick" or "snap" in
   the row, or a moving row under 30 frames. It may be fast during a blow, and during a flight when it follows the
   thing that flies, or when it is over before the flight ends (12 frames before, if the flight ends in the hit).
5. **Slow build-up, fast blow.** That contrast gives the weight. Never slow the blow down.
6. **Extra time goes to the moments that show who she is:** the smirk before the flick, the orb turning over her
   palm. Such a hold stays alive: say what still moves (breath, hair, a tapping finger, a spinning prop).
7. **More ideas than time?** Join or drop: describe-move, "The idea is too big". Tell the owner which.

Where the numbers come from. **Measured:** a second new thing 0.2 to 0.5 s after the first is often missed
(studies of attention); the eyes need 0.2 s to jump to a new place; a hold under 0.25 s does not read, and 0.5 s is just
enough for a face (animator's notes, research C05 and D02); an enemy's signal reads from 0.34 s (research A03). Star
Rail: basics last 2.6 s with 0.7 s before the main blow and 1.9 s after; skills 3.8 s, 1.35 s and 2.2 s (the middle
of 20 clips); its first hit comes after 33 frames. **Our choice:** each number in the table, rounded from those. Time after the
hit is shorter than in Star Rail, because the owner's moves are shorter. They live in
`tools/anim/move_limits.json`, "reading".

## Calm body: how much the arms may do

Arms that never rest look nervous. `form` counts them and prints `Arms: 1 action (relaxed hero, at most 3), right
hand rests on the hip 100%`. One action is getting ready, the blow and its follow-through together.

| Temper | Arm actions, at most | One arm rests, at least | One hand travels, at most (hip heights) | Also |
|---|---|---|---|---|
| relaxed | 3 | 90% | 2.5 | one hand acts, the other only rests; one gesture before the blow, one after; no small waves |
| cool | 3 | 50% | 3.5 | no small waves |
| playful | 4 | 40% | 4.5 | |
| fierce | 6 | 0% | 5 | |
| frantic | 9 | 0% | 7 | |

- The most, not the goal: one action is best for a relaxed hero. A heavy gets 1 action, 1 use of both hands and 1 hip
  height more, and 50% less rest.
- The temper: the hero's own (`heroes` in the numbers file, Alice is relaxed), else the first that fits `FEEL`.
- An arm rests on the hip, a book, a weapon, or hangs loose. Say it in the pose sentence.
- **Measured** on 28 Star Rail clips: calm casters move one hand 1.2 to 2.1 hip heights in 1 to 3 strokes and keep the other still
  80% of the time; a playful one up to 6.2, fierce ones up to 5.0. **Our choice:** the table, rounded from those;
  frantic is a guess. Numbers: `tools/anim/move_limits.json`, "calm".

## Attacks (usual frames; our choice, to fit the table above)

| Move | getting ready | wait | strike | follow | hold | way home | whole move |
|---|---|---|---|---|---|---|---|
| basic | 16 to 30 | 15 to 30 | 4 | 8 to 10 | 24 to 30 | 30 to 40 | 120 to 155 |
| light | 16 to 30 | 15 to 20 | 4 | 8 to 12 | 24 to 70 | 20 to 40 | 180 to 240 |
| heavy | 16 to 36 | 15 to 24 | 5 | 9 to 12 | 30 to 45 | 26 to 45 | 200 to 240 |

- Stronger move = longer wait, longer hold, longer way home. **Never a slower strike.**
- The owner's lengths win: basic 1.5 to 3 s, light, heavy and follow-up 2 to 4 s. A character may break
  them on purpose. Use the room: near 2.5 s for a basic, 3.8 to 4 s for light and heavy with a prop.
- Vary the beats: the longest is at least 4 times the shortest.

## A string of blows (heavy, up to about four beats)

- Gaps of 12 to 24 frames between blows that land, never under 8. Misses: 28 or more apart, passing 0.08 to
  0.25 m away, so the dodge can finish.
- The last gap is 1.5 to 2 times the others, and the last blow is the biggest: 30 frames or more after the hit
  before it, so that hit can be seen.
- Getting ready for the next blow of a string takes 20 frames from blow to blow, not 30: the eyes are there already.
- One main hit: put it at frame 0. The others are smaller.

## Casting, throwing, shooting

| Move | Beats |
|---|---|
| small spell or throw | gather 16 to 30, wait 15 to 30, release 4 to 12, flight 24 to 36, hold 25 to 44, home 30 to 40 |
| big spell | the same with a wait or a growing prop of 30 to 80 |
| gun | raise and aim 30 or more, shot, kick for 2; a bullet is part of the blow, write no flight |
| buff on an ally | gather 24, wait 16, release, flight 34, hold 54, end at 156 (untested) |

## Hit reactions

| Reaction | Frames | Size |
|---|---|---|
| light | jolt done at 4, whole reaction 94 | hips back 0.07 m |
| heavy | jolt done at 5, still 22 to 32, whole reaction 130 | hips back 0.27 m |
| stagger | sag 35 to 60, then a loop of 150, then 100 to recover | chest rocks 5 to 7 degrees |
| defeat | 117 to 120, still from 96 | heroes end kneeling |

In a form, the reaction may end sooner: `jolt` 4 to 30, then `recover`.

## Freeze on impact (the game adds it)

L1 6 frames, L2 12, L3 20, L4 16.

## Ease words, for recipes

The ease word shapes the movement **arriving** at that key.

| Beat | Ease |
|---|---|
| wind-up | `out` |
| wait, hold, way home | `inout` |
| strike | `in` |
| follow-through | `out`; `over` for a cheerful bounce past |

`linear` looks like a machine. `hold` stays, then jumps. Use neither.

## The closing pose

Follow done, then 12 frames into the pose with the hips 0.10 to 0.15 m back, hold 24 with a drift of 0.5 to
1 degree, then home in 36 to 46. The head turns home 6 frames before the body.
