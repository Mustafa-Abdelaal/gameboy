# The shot card

A stronger model fills it with the owner; the commands read it. It is the move form every other move uses,
in `pipeline/<id>/forms/<Name>.form.md`, inside a block that starts with three backticks and `form`, plus four
kinds of row only an ultimate has. A filled one: [worked example](worked-example-alice.md).

## The clock

60 frames a second, **as the viewer sees them**. Frame 0 = the main hit, before it is negative. `-48>-36` = from -48 to -36.
A slow part counts as long as it is on the screen; `ult.sh` works out how little the bodies move in it.
The owner writes 30 frames a second from the start: **card frame = (his frame - his hit frame) x 2**, then stretch the parts before
the hit until every new thing has its [time to be seen](speed.md). Keep his order and proportions.

## Head lines

`MOVE` (same as the file name), `HERO`, `KIND: ultimate`, `TARGET`, `SENTENCE`, `FEEL`, `REFERENCE`, `MUST_READ_AS`
(three things at most), `MUST_NOT`, `WEAPON`, `COLOUR`.

## Rows every form has (fields separated by `|`)

| Row | Fields | What `wire` makes of it |
|---|---|---|
| A, hero's body | frames, verb, leading part, way, stance, lean, feet, speed, pose sentence, source clip | `body` makes the clip from it |
| E, enemy's body | frames, verb, sentence | brace, look up, knocked down, get up |
| C, contact | frame, what touches, where, hit, gap, level, freeze, effect, sound | hit, shake, freeze, flash, impact drawing (only if the effect field says `IMPACT_DRAWING`). Level `L1` (tap) to `L4` (the one biggest hit, at frame 0) |
| G, places in metres | frame, hero forward, enemy forward, enemy height, hero height | both paths |
| F, face | frames, expression, eyes on, head | her face |
| H, hands | frames, right, left | nothing: the clip does it |
| P, props | frames, name, state, place, size, note | the thing's path |
| V, effects | frames, shelf name and picks, colour role, place, size | effect schedule |
| W, surroundings | frames, what changes, note | dark stage, sets |
| T, speed | frames, speed, note | slow motion |
| D, cloth and hair | frames, part, what it does | gust of wind; part `blades`, `left blade`, `right blade` with "traced" or "shatters": the hero's traced weapons |

An ultimate has no `M` rows. The allowed words stand at the top of `tools/anim/check_form.py`.

**P**: states `appear grow rattle spin held fly open hover lock burst fade`. Places `R_hand L_hand between_hands
behind_hero above_target around_target on_target above_enemies between_enemies floor`. Size in metres; `0.3 > 2 m` grows.
No `content/presentation/props/<id>_*.tscn` for your hero: no `P` rows, write the wish at the top of the card; never use another hero's prop.
In the hands 0.6 m at most (0.3 when seen from below), or it hides her. Give one row for every change, without holes, and end with `burst` or `fade`.
**E**: `crushed` = pressed under the thing that lands on them, gone until the next row, which must throw them. `fly | ... 9 m left, tumbling 2 turns` = they
turn over in the air and go to that side of the picture (seen from behind the hero). `notice` = they look up at the hero, `notice | look=<prop or part of the set>` = at that thing, like `look=Seal`. Rows for the same thing
that follow each other are one long look. `fly`, `skid`, `recover` after the hit.
`tumble` = they come down, hit the floor and bounce. `lie` = they lie still on the floor. `recover` = they get up; it is the last row.

**W**: two kinds. `W | -246>68 | stage dark, obsidian and slate | rim light` darkens the arena and hides the bars (from the first frame of the card, also when the dark starts later); at its end the
real arena snaps back. Two words may follow: `brightness=3.2` (how much of the arena stays visible, 1 = Alice's; the sky stays dark whatever it says; with `cold blue` about 3 still reads as dark and passes `clear enough to read`). `cold blue` turns what is left blue. All of it only counts when the hero's `content/lighting/<id>_ultimate.tres` is first made and `rim=orange`, `white`, `blue` or `red` (the light on the hero's edge).
They count when `wire` makes the light file the first time; after that change the numbers in that file. `W | -142>68 | set storybook | unfold -142>-100, idle -100>-26, shatter 2>68` plays a set: name, then its
states with frames. `card` lists the sets and states that exist. The set can also bring the thing that hits (a seal as wide as the
stage): its state `fall` must end on frame 0. `W | 0>24 | jolt | the stamp` makes the whole arena jump; a note that begins with `strong` (`strong: the whole floor jumps`) is the big one. A jolt works at any frame, before the main hit too.
`W | -300>0 | music out, fade=0.6, back=0.15` takes the battle music away from the first frame and brings it back at the last one
(on the hit here); `fade` and `back` are seconds and may be left out (the usual ones are in `content/audio/audio.tres`). The music
also comes back when the move is skipped or broken off. An N row with the word `muffled` in its last field
(`N | -6 | hit_heavy | muffled, the first impact`) plays that sound alone as if heard through a wall; on frame 0 it muffles the hit sound.

**A**: a shot longer than the longest verb is split: `gesture` (60 at most), then `hold` with the next seconds of the same clip.
The last field is the clip and its seconds, `ual2/Sword_Regular_Combo 1.48-1.60`: that clip plays, no other. Look at its pictures before you name it; a name or number tells you nothing:
`tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_imported.res <Clip> <out.png> 8 side,three --from=1.4 --to=2.0`

**T**: a fall belongs in the slow part; a slow part ending at -2 leaves the hero at most 0.5 m up. `body --dry-run` must pass too.

**V**: a row that ends on a cut ends there for good: its smoke is gone behind the cut and the move does not wait for it.

## Rows only an ultimate has

| Row | Fields |
|---|---|
| S, one shot | frames, `cut` or `runs on`, shot name `@` yaw, camera move and words, tilt, hero on screen, enemies on screen, what the viewer sees |
| N, one sound | frame, sound name, what it is |
| B, something needed | name, needed by (`clip` = the body clip, `body` makes it; or `grey`, `impact`, `effects`, `surroundings`, `sound`), path of the file |
| X, an exception | rule, the owner's words |

- S rows cover the whole move without a hole. The last one is `game idle`: the game's own camera takes over.
- Shot names, moves and words after the move: [shots](shots.md).
- **On screen**: `left middle right`, `top bottom`, `silhouette`, or `not seen` (then `wire` hides that body for the shot).
  The camera is aimed so that its subject lands there.
- An `X` row is the only way past a limit, only with the owner's words. Rules: shot length, yaw, tilt, cut size, number of shots,
  total length, camera still, moving shots, name card, silence, force in steps, time to see, hero size, unbroken picture, after the hit, main hit, slow motion, flash or drawing, prop size.

## Fast hits and the stand

- A hero with a companion writes `K` rows and `C` rows that touch with `companion`, as in form-lists ("The companion"),
  in card frames. `card` checks it is at the enemy on each of those frames; `wire` writes its path.
- Very fast blows: head line `FLURRY: -56>-32`, rules in form-lists ("Flurry").
- Companion blows before the main hit are only heard: the game cannot yet hold their numbers back. `wire` says so.

## How the stronger model fills it

1. Take the owner's text word for word and put his frames on the clock. His text wins over every list here.
2. No shots in his text: pick from [templates](templates.md). Show him the shot list in plain words **before**
   building. An earlier ultimate cost almost 8 hours of rebuilding because this was skipped.
3. S rows first, then A, E and C, then P, V, W and N, then T, F, H, D and G. Run `ult.sh <id> card` after each group.
4. Displays of power: [surroundings](surroundings.md). The hit: [impact](impact.md). Slow parts: [speed](speed.md). Sounds: [sound](sound.md).
5. One new thing at a time, and time to see it: the table in [speed](speed.md). While the camera travels, the body holds or drifts.
6. She floats down while the camera looks elsewhere: let the last 20 frames of the fall be seen, or she just appears on the floor.
7. A prop, set or effect the card needs and the game lacks: a B row, and an entry in `docs/animation/cinematic-build-list.md`.
8. `hits` in `content/moves/<id>_ultimate.tres` is a combat number: only with the owner's yes.
