# Layered motion: making heroes move naturally

> **Read this first.** The owner's plan of 30 December for the "not quite natural" look of our moves. Instead of asking for each move to be
> "more natural", we build three reusable layers once and use them on every hero. Madara is the test hero. The queue rows are MO1 to MO7
> in `docs/queue.md`. The audit is done and changed the plan: the hair and cloth layer already exists and needs tuning, not building.

## The idea in one picture

A hero's movement is made of three layers that are built apart and played together:

| Layer | What it is | Who makes it |
|---|---|---|
| 1. The performance | The move's own animation clip: poses, weight, hands, face. We have these already | The move's builder, as today. This plan never changes these clips |
| 2. Small acting on top | Breathing, tiny shifts of posture. Played as an "additive" clip: one that adds a small movement on top of whatever clip is playing | Small hand-made clips, one set that every hero can use |
| 3. Things that lag behind | Hair, coats, straps, tassels. A "spring bone" is a bone the engine moves by physics: it lags behind the body, overshoots a little and settles | Godot 4.8's built-in `SpringBoneSimulator3D`, set up per hero |

Camera, effects and sound stay their own work (`docs/animation/flow-and-impact.md`).

## Rules for whoever builds it

1. **Build on what exists.** Hair and cloth already move through `game/battle/combatant_view.gd` and the per-hero files
   `content/presentation/<hero>_cloth.tres`. Never a second system beside it, and no AnimationTree.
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

## What the audit found (30 December), and how it changes the plan

The full page is `docs/research/results/32-motion-layers-audit.md`. In short:

- **Layer 3 is already in the game.** Nine heroes have spring bones today, built by `game/battle/combatant_view.gd` as one
  `SpringBoneSimulator3D` from a settings file per hero (`content/presentation/<hero>_cloth.tres`, type `skirt_physics_data.gd`). Madara
  has 22 chains (capes and hair). They freeze during a hit freeze and reset when a hero jumps to a new place. So the job is to **tune and
  complete** it, not to build it.
- **What it lacks.** (As of the audit; MO2 and MO3 changed much of this, see below.) Swings carry over from one move into the next (no reset or
  settle between moves). Wind is 0 for everyone, so nothing
  ever gets a push. Many chains are left rigid: Madara's armour plates, seven of Welt's coat chains and his hair, much of Archer's,
  Saber's and Gilgamesh's hair. An earlier study's advice was never built: a limit on how fast a chain may turn (so short hair can't flip
  over), and stiffness set by bone length. Nobody has compared the springs at 30 pictures a second, at 60, and in the live game.
- **Rigid heroes** (no hair or cloth bones at all): Shirou, Kenshiro, and Jotaro's hair. They need bones added in Blender first (row M11).
  Gintoki, Sonic, Star Platinum and the Raiden Shogun skin have chains that nothing moves yet.
- **Layer 2 must not use an AnimationTree.** The game plays clips through one `AnimationPlayer` everywhere, and a tree would mean
  reworking it. The small route: one new "modifier" (code that adjusts bones after the clip) that adds the breathing clip, placed before the
  cloth step, and moved only by the fighter's own clock. Madara's idle already has breathing baked in, so the layer must not double it.

## How to tune a hero's hair and cloth (learned on Madara, 30 December)

Words used here: a *chain* is a row of bones the springs move (a lock of hair, one panel of a cape). A *joint* is one bone in it.

1. **Measure before filming.** `tools/heavy.sh tools/cloth_film.sh --table=<out.csv> --rate=60 --hero=<hero>` runs the test room (stand, head
   turn, sudden stop, body turn) without a picture in a few seconds. `python3 tools/cloth_table.py <csv> [<csv> ...]` prints per chain how
   far it swings, how far it swings past its rest ("past"), and how far off its pose it hangs when still ("rest"). Put many settings in one
   batch script and queue that once: the wait in the line costs far more than the runs. `--cloth=<file>` tries settings without touching
   `content/`. Without `--table` the same command makes the film, and `--clips=<clip>,<clip>` plays a hero's own moves in the room.
2. **Turn on `reference_rate = 60`.** Godot brakes a spring once per picture, so the same numbers swing far at 30 pictures a second and barely
   at 144. With this setting `game/battle/cloth_pace.gd` works out the right numbers for each picture. At 60 nothing changes.
   Heroes without the setting move exactly as before.
3. **Which number does what.** `stiffness` sets how far the chain trails and how quickly it comes back. `drag` is the brake: lower swings past
   its rest more. A short bone needs a higher stiffness than a long one for the same look. Raise both together: twice the stiffness needs
   about 1.4 times the drag to keep the same swing past. Aim for 10 to 20 percent past, once.
4. **A tip of one bone needs a direction.** For a chain of one bone, look in the model which way its hair points (`+z` or `-z` for Madara; his
   right side is mirrored) and set `direction` and `length`. Without it the spring pulls towards a wrong point.
5. **Look at "rest" first.** More than about 5 degrees means a body shape pushes the chain all the time. Make that chain's `radius` smaller,
   or the shape slimmer. `pipeline/madara/cloth/measure.gd` prints how thick the body really is around each bone. Plates that lie right on
   the body get `"collide": false`: the arm shape bent Madara's shoulder plates out of place until they had it.
6. **Armour is stiff, not rigid.** Stiffness about twenty times that of a cape, drag 0.55, no gravity: 12 to 15 degrees in the sudden stop.
7. **`max_turn_speed`** (degrees a second) is the safety net against flips. Keep it high enough that normal swings hardly touch it.
8. **What the springs can't fix.** A clip that has its own hair movement baked in wins over them: Madara's ultimate does, and two of his face
   locks (`hair_R12`, `hair_R15`) flip over inside that clip, 0.45 and 0.95 seconds in.

## The settings that came with Welt (step MO3, 30 December)

Both sit in the hero's `_cloth.tres`, both are 0 (off) for every hero whose file doesn't name them, and both need `reference_rate` above 0
and `center = &"character"`. The content check says so when they don't.

- **`top_speed`** (metres a second): the fastest movement of the body that the cloth feels. Anything faster takes the cloth along unmoved.
  Start at 3 (both heroes use it). At 5 the front of Madara's skirt still flared to his hip after the leap; at 2 a sudden stop looks tame.
  Why it exists: Madara's capes flew up "when he switched to the idle". The switch was innocent. The last quarter second of his basic
  holds the leap home, at 19 metres a second, and the cape was still up when the idle began. So nothing settles or resets between moves:
  the cloth just never takes in a leap that no real coat would follow. The cape moves 10 cm there now; it was 40 cm.
- **`travel_share`** (0 to 1): how much of the hero's own walk or dash across the stage the cloth feels. 0 is as before: the coat hangs still
  while he runs. 0.25 is right for both heroes so far. In the test dash the cape trails 11 cm at 0.25 and 20 cm at 0.5. A teleport is far
  above `top_speed`, so it never flings anything.
- **A push on the cloth** was there already: the cue `gust` in a move's timeline. `name` is `away`, `toward` or `up` (`up` for a landing),
  `amount` the strength, `frames` how long, `who` whose cloth. It waits in a hit freeze and runs slower in slow motion (now tested). The
  strength of 1.0 and the limits are in `content/presentation/stage_cues.tres`. 36 timelines use it, so nothing new was added.
- **Stiffness by bone length was left out, on purpose.** How far a chain trails depends on stiffness and drag, not on length; only how
  quickly it swings depends on both. One rule would need another factor for every material (hair, coat, plate), and then it saves nothing
  over writing the number. Start from this table instead:

| What | stiffness | drag | gravity |
|---|---|---|---|
| Wide cape (Madara) | 0.8 to 1.0 | 0.2 to 0.24 | 0.3 |
| Coat panel (Welt) | 6.0 | 0.52 | 0.1 |
| Coat's back piece (Welt) | 5.0 | 0.5 | 0.25 |
| Hair, two bones or more (Welt) | 2.8 | 0.48 | 0.02 |
| Hair, one bone (Welt) | 3.2 | 0.5 | 0.02 |
| Hair (Madara) | 1.4 (the mane), 3.0 to 4.5 (locks) | 0.3 (the mane), 0.42 to 0.48 | 0 to 0.05 |
| Armour plate (Madara) | 22 to 26 | 0.55 | 0 |

**What it costs.** Measured on Madara (27 chains, 60 bones), without a picture, in the editor's build of the engine: his skeleton alone
takes 0.04 ms (thousandths of a second) per picture, Godot's springs add 0.01 ms, and our own step before the springs (`cloth_pace.gd`:
the same look at every picture rate, travel, top speed) adds 0.28 ms, of which about 0.03 ms is new in MO3 (two runs, so roughly). So about 0.33 ms in all, out of the
16.7 ms a picture may take at 60 a second. Four such heroes are about 1.3 ms. If that is ever too much, the step can move to compiled code.
Measure again with `pipeline/madara/cloth/cost.gd`.

**Lessons for the next heroes (step MO7).**

1. Copy `welt_cloth.tres` and change bones, body shapes and numbers. No script needs a change. If one does, the shared part has a gap: say so.
2. Heroes with clips from the original game already have coat and hair movement in the clip. The springs add lag on top, so start
   stiffer than looks right in the test room. Welt's coat looked fine there at 1.6, but in his fast spin it rose level with his waist,
   far above the original clip. At 6.0 it stays near the clip. Put the film next to a "before" film of the same clip.
3. Look for leaps inside the clips first. A move that ends or begins with a jump back needs `top_speed`; no stiffness cures it.
4. `top_speed` limits travel, not turning. A very fast spin still throws a coat out; `max_turn_speed` only slows the swing.
5. Compare `--rate=60` with `30` and `jitter` once at the end. Welt trails equally far at all three; only at 30 his short hair stops without swinging past.
6. A script started with `--script` can't use the game's class names (the engine compiles it before the game's shared objects exist):
   `load()` what you need instead. See `pipeline/madara/cloth/cost.gd`.
7. **Alice (a calm hero, many thin chains).** Welt's four extra settings, and every chain stiffer: skirt 2.4 to 5.5, hair 2.2 (pigtails) to 4
   (short locks), sleeves 6, long ribbons 1.1, drag 0.3 to 0.5. In the test stop she now swings 11 to 63 degrees (was 39 to 111), mostly
   once past by 7 to 19 percent. A "rest" that stays the same whatever the stiffness means a body shape pushes the chain: her front and side
   skirt pieces went from 12-13 to 6 degrees with `radius` 0.012 instead of 0.026.
8. **Don't put `imported/...` clips in a film command.** `tools/heavy.sh` reads the word "import" as an import job, so the film runs on the
   processor (very slow, no time limit). `--parts=idle` already shows the idle.

## The breathing layer (step MO4, 30 December)

What it does: when a clip lets a hero stand still, his chest lifts and leans back a little, his shoulders rise and his upper back
follows, once every three to four seconds. Over an idle his body also turns and leans very slowly, about a degree.
Hips and legs are never touched. The arms and the head keep the direction the clip gives them, so a hand or a weapon tip only shifts by
a few millimetres.

**Where it sits.** `game/battle/breath_layer.gd`, a modifier (code that adjusts bones after the clip). It runs right after the fade between
two clips and before the head turn, the grip and the cloth, so the cloth reacts to the breath. It moves only with the fighter's own clock:
a hit freeze holds it, slow motion slows it. A defeated hero doesn't breathe.

**All settings are in one file for all heroes**, `content/presentation/breath.tres` (what each means: `game/content_types/breath_data.gd`):

| Setting | What it does |
|---|---|
| `skins` | The switch per clip: skin, clip name, strength. 0 = off, 1 = as written. A skin takes over the rows of its base skin |
| `other_loops`, `other_moves` | Clips nobody listed: both 0, so a new hero gets nothing until somebody looks at him |
| `pauses` | Seconds of a clip in which the layer stays silent, because the move has a breath of its own there |
| `strength` | Everything at once. 0 = off for everybody |
| `calm`, `posture`, `held` | The hand-made clips: breath over an idle, slow change of posture over an idle, breath over a held pose |
| `still_speed`, `moving_speed` | In a move it only breathes while chest and arms are nearly still: fully below 12 degrees a second, not at all above 45 |
| `fade_in`, `fade_out` | 0.5 and 0.25 seconds, so it never jumps |
| `spread` | Each fighter breathes up to 10 percent faster or slower, so a team is never in step |

**Who has it.** On: Welt's light (the pose after the hits), Gintoki's light (the pose after the cut)
and Kenshiro's idle and victory, which hardly moved. Off everywhere else.
Archer's heavy is off on purpose: the owner wants his body there to follow Star Rail's own calm performance (29 December), and the clip already
carries its own small breath while he aims (`breath` in `pipeline/archer/heavy/body.json`).

**Who breathes already** (measured with `pipeline/breath/measure.gd`: how far the chest leans against the hips, in degrees).
The original Star Rail idles: Archer 1.8, Gilgamesh 1.7, Mydei 1.4, Saber 0.9, Welt 0.6, Phainon 0.6. The same Mydei idle on Mash 1.4 and Shirou 1.0.
Alice 2.1. Our own idles: Madara's three 4.6 to 7.0, Gintoki 9.7, Jotaro and Star Platinum 4.0, Kiana 4.0, Raiden Mei 4.0, La Signora and Raiden Shogun 2.5,
Sonic and his skins 3.5, the first heroes on the practice doll 3.3 to 4.2. All Star Rail stun and ready loops too.
Shirou's `Shirou_Idle_Traced` is nearly still (0.2) and could get it; it was left alone because his moves are being worked on.

**What it costs.** Measured on Madara with `pipeline/breath/cost.gd`: 0.10 ms (thousandths of a second) per picture while it breathes, 0.03 ms while it waits.

**Lessons for the next heroes.**

1. Run `tools/heavy.sh tools/godot.sh headless --script res://pipeline/breath/measure.gd -- --skin=<skin>` first. "held" lists the poses a clip holds
   and how far the chest still leans in them. Under about 1 degree for half a second or more: a row with 1.0 is worth trying. More: it breathes already.
2. `--trace=<clip>` prints the speed every tenth of a second. Most of our own moves never hold still, so most need nothing. The layer isn't a cure for them.
3. The importer gives nearly every body the same bone names, so two names per bone cover all heroes. A new skeleton with other names is
   left alone without an error; add its names to the lists in the file.
4. Leaning the chest back lowers the shoulders. They need about 4 degrees of lift to rise visibly; at 2 the two cancelled out.
5. The arms keep their direction but ride along with the shoulders, so a hand moves up to about 2 cm. Fine for a free hand; not for one that leans on
   something. Madara's entrance is off for that reason: his fan stands on the ground there and slid 2 cm. Such a pose needs the hand held in place first.
6. Before a row goes on, look whether the clip's own recipe in `pipeline/` already adds a breath, and what the owner said about that move.
7. Films with and without: `tools/cloth_film.sh <out.avi> --hero=<hero> --clips=<clip>`, and the same with `--breath=0`.

## The steps

| Step | What | Done when |
|---|---|---|
| MO1 | Audit | Done: `docs/research/results/32-motion-layers-audit.md` |
| MO2 | Madara: a plain test scene (idle, head turn, sudden stop, body turn; fixed camera, no effects), then tune his 22 chains in it, give his armour plates a small stiff swing, add the turn-speed limit, and compare 30, 60 and live | A film shows hair and capes lagging and settling with one small overshoot, nothing passes through his body, nothing flips, and the three speeds look the same |
| MO3 | Done, see "The settings that came with Welt". The shared part: what happens between moves (settle, don't carry a wild swing over), a push that a move can give cloth (a blast, a landing), stiffness by bone length, tests. Then Welt as the second hero: his coat and hair, of which only one chain moves today | Welt works by editing his data file alone, and every existing test still passes |
| MO4 | Done, see "The breathing layer". The breathing and posture layer as one modifier before the cloth step, with an off switch per move and per idle | A held pose in a move shows a breath that chest and shoulders share; Madara's idle doesn't breathe twice; a test covers the switch and the hit freeze |
| MO5 | Review tools: plain film, contact sheet, matching before and after films | One command makes all of them for any move |
| MO6 | Madara's light (the great fire) in four films: clip alone, plus springs, plus breathing, the full move | The four films sit side by side on the morning page |
| MO7 | Every other hero, one row each: chains that are still rigid, then tuning. Golden battle heroes first (Archer, Alice), then Saber, Gilgamesh, Mydei, Phainon, Mash, Jotaro's coat and Star Platinum, Gintoki, Sonic | Each hero's plain film shows the layers working, and nothing broke in their moves |

## What this will not do

It makes good clips look alive. It does not turn an average clip into studio animation. Moves whose body is wrong still need their own run.

## Who decides what

The helper tunes by film (and asks Gemini, the model that can watch video). The owner watches the films on the morning page and says what
feels off. No step waits for the owner.
