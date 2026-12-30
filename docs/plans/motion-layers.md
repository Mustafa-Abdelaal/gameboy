# Layered motion: making heroes move naturally

> **Read this first.** The owner's plan of 30 December for the "not quite natural" look of our moves. Instead of asking for each move to be
> "more natural", we build three reusable layers once and use them on every hero. Madara is the test hero. The queue rows are MO1 to MO7
> in `docs/queue.md`. Nothing is built yet.

## The idea in one picture

A hero's movement is made of three layers that are built apart and played together:

| Layer | What it is | Who makes it |
|---|---|---|
| 1. The performance | The move's own animation clip: poses, weight, hands, face. We have these already | The move's builder, as today. This plan never changes these clips |
| 2. Small acting on top | Breathing, tiny shifts of posture. Played as an "additive" clip: one that adds a small movement on top of whatever clip is playing | Small hand-made clips, one set that every hero can use |
| 3. Things that lag behind | Hair, coats, straps, tassels. A "spring bone" is a bone the engine moves by physics: it lags behind the body, overshoots a little and settles | Godot 4.8's built-in `SpringBoneSimulator3D`, set up per hero |

Camera, effects and sound stay their own work (`docs/animation/flow-and-impact.md`).

## Rules for whoever builds it

1. **Look first.** The game already moves the coats and skirts of some heroes (`game/battle/combatant_view.gd`,
   `game/content_types/skirt_physics_data.gd`). Build on that. Never a second system beside it.
2. **Spring bones do not fix a stiff body.** Stiff shoulders, robot arms and bad weight are layer 1 problems and go to the move's builder.
3. **No sine waves on the spine.** Breathing is a small hand-made clip in which chest, shoulders and upper back move together. A move
   that has its own breath (Madara inhaling before the fire) switches the breathing layer off for that time.
4. **Every setting is data.** How stiff a chain is, how fast it settles, gravity, the shapes that stop hair passing through the body: all in
   a `.tres` file per hero under `content/`, with checks in `tools/validate_content.gd`. No numbers in scripts.
5. **The same every time.** The springs follow the fighter's own clock, so they freeze during a hit freeze and slow down in slow motion.
   They are reset when a move starts, when a hero vanishes and reappears, and when a battle restarts. Playing a move twice gives the same film.
6. **A hero without hair or cloth bones gets none by magic.** Rigid hair needs bones added in Blender first (queue row M11). The audit says
   which heroes these are.
7. **Sometimes the fix is less movement.** Don't answer every complaint by adding motion.
8. **One thing at a time.** Change one layer, film, compare. Before and after films at the same size and the same pictures per second.

## How a move is reviewed from now on

For every important move the builder makes four things (the tool work is queue row MO5):

1. A clean film at normal speed, no debug text.
2. A contact sheet: one picture with the key moments side by side (wind-up, peak, hit, follow-through, last pose).
3. A plain version: same move, fixed camera, no effects, so the body can be judged alone.
4. A short written check: does the chest lead, do the shoulders join in, does the head move naturally on the spine, do hair and cloth
   lag and settle, is anything passing through the body or snapping.

## The steps

| Step | What | Done when |
|---|---|---|
| MO1 | Audit: every hero's skeleton, which hair and cloth chains exist, what the game already does, how clips are played and reset | The page `docs/research/results/32-motion-layers-audit.md` lists every hero with exact bone names, and the risks |
| MO2 | Madara test: spring bones on his real chains, in a plain test scene (idle, head turn, sudden stop, body turn; fixed camera, no effects) | A film shows hair and cloth lagging and settling, nothing passes through his body, nothing wobbles on, and two playbacks match |
| MO3 | Make it reusable: a per-hero settings file, resets, the fighter clock, tests. Prove it on a second hero | The second hero works by adding one data file, with no new code |
| MO4 | The breathing and posture layer, with an off switch per move | Idle shows a breath that chest and shoulders share; a move can switch it off; a test covers both |
| MO5 | Review tools: plain film, contact sheet, matching before and after films | One command makes all of them for any move |
| MO6 | Madara's light (the great fire) in four films: clip alone, plus springs, plus breathing, the full move | The four films sit side by side on the morning page |
| MO7 | Every other hero, one row each, golden battle heroes first | Each hero's film shows the layers working, and nothing broke in their moves |

## What this will not do

It makes good clips look alive. It does not turn an average clip into studio animation. Moves whose body is wrong still need their own run.

## Who decides what

The helper tunes by film (and asks Gemini, the model that can watch video). The owner watches the films on the morning page and says what
feels off. No step waits for the owner.
