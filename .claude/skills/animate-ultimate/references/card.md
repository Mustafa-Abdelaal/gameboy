# The shot card

The stronger model fills it with the owner. Haiku only reads it. It is the **same move form** every other
move uses, in `pipeline/<id>/forms/<Name>.form.md`, inside a fenced block that starts with three backticks and `form`. `KIND: ultimate`.
A filled one: [worked-example-alice](worked-example-alice.md).

## The clock

60 frames a second. Frame 0 = the main hit. Before it is negative. `-48>-36` = from -48 to -36.
Frozen frames are not counted; the freeze stands in the `C` row and is added on top.
The owner writes 30 frames a second from the start of the move. To convert:
**card frame = (his frame - his hit frame) x 2**. After the hit, also subtract the freeze.

## Rows of the normal form (separator `|`)

| Row | Fields |
|---|---|
| A, hero's body | frames, verb, leading part, way, stance, lean, feet, speed, pose sentence, source clip |
| E, enemy's body | frames, verb, sentence |
| C, contact | frame, what touches, where, hit, gap in metres, level, freeze, effect, sound |
| G, places in metres | frame, hero forward, enemy forward, enemy height, hero height |
| F, face | frames, expression, eyes on, head |
| H, hands | frames, right, left |
| P, props | frames, name, state, place, size, note |
| V, effects | frames, shelf name and picks, colour role, place, size |
| W, surroundings | frames, what changes, note |
| T, speed | frames, speed, note |
| D, cloth and hair | frames, part, what it does |

The allowed words sit at the top of `tools/anim/check_form.py`. An ultimate has **no M rows**; it has S rows.

## Three rows only an ultimate has

The form checker skips them today, so nobody but you catches a mistake here.

| Row | Fields |
|---|---|
| S, one shot | frames, how it starts (`cut` or `runs on`), shot name `@` yaw, camera move, tilt, hero on screen, enemies on screen, what the viewer sees |
| B, something needed | name, needed by (`grey`, `impact`, `effects`, `surroundings`, `sound`), the file that proves it exists |
| X, an exception | rule, what the owner said instead |

- The S rows cover the whole move without a hole: each starts where the one before ends.
- Shot names are in [shots](shots.md). A row may add `field=value` after the move, for a height or ease.
- The last S row is `game idle`: the game's own camera takes over.
- **Hero / enemies on screen**: left, middle, right, or `not seen`; plus top, bottom or `silhouette`.
- An `X` row is the only way past a limit in [checks](checks.md), and only with the owner's words in it.

## How the stronger model fills it

1. Take the owner's text word for word. Put his frames on the clock. His text wins over every list here.
2. No shots in his text: pick from [templates](templates.md). Show him the shot list in plain words
   **before** building. An earlier ultimate cost almost 8 hours of rebuilding because this was skipped.
3. S rows first, then A, E and C, then P, V and W, then T, F, H, D and G.
4. Pick power displays in [surroundings](surroundings.md), the hit in [impact](impact.md), slow parts in
   [speed](speed.md), sounds in [sound](sound.md).
5. One B row for **every** prop, arena, clip, effect, sound and game feature the card needs. Compare with
   `docs/animation/cinematic-build-list.md` to see what the game cannot do.
6. One moving thing at a time: when the camera travels, the body holds or drifts. If the owner wants
   both, end the camera's travel before the body's key moment and write an X row.
7. `MUST_READ_AS`: at most three things a viewer must understand.
8. Set `hits` in `content/moves/<id>_ultimate.tres` with the owner: it is a combat number, and the card
   has one main hit. Haiku never changes it.
