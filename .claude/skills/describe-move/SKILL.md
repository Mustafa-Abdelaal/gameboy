---
name: describe-move
description: Turn the owner's words about a move ("she flicks a spark and it pops", "like Acheron's skill"), or a filled move brief (`pipeline/<id>/briefs/<Move name>.md`), into a filled-in move form that animate-moves can build. For a strong model (Opus or Sonnet), not Haiku. Use when the owner describes a basic, light, heavy, follow-up or ally buff, names a scene or game to copy, or asks for ideas for a character's moves.
---

# describe-move

**First read `docs/animation/flow-and-impact.md`**: a form starts from its chain line (he does A, which causes B ...), and no link of the weight
chain may be missing from the form.

The owner says a sentence. You make every decision and write them down as a **move form**, a small table of
what each body part, effect and camera does at each moment. A small model then builds it with
`animate-moves` and decides nothing. Whatever you leave vague, it will get wrong.

Shared files, read when you need them. Never copy their lists into this skill or a form:

- [form-lists](../animate-moves/references/form-lists.md): the rows and every allowed word. Always read this.
- [dictionary](../animate-moves/references/dictionary.md): what the owner's words mean in form words.
- [styles](../animate-moves/references/styles.md): how each game or show moves.
- [timing](../animate-moves/references/timing.md): how long the viewer needs for each new thing, lengths per kind of move. Always read this.
- [two-bodies](../animate-moves/references/two-bodies.md): dodge, launch, fly, land, go home.
- [effects](../animate-moves/references/effects.md), section 3: effect names. Section 4: camera names.

Filled forms to start from: `pipeline/*/forms/`. (`docs/animation/examples/` is older and too quick: copy no frames from it.)

## 1. Normal move or ultimate?

It is an **ultimate** if it needs 5 seconds or more, camera cuts, a changed arena, or the screen to itself.
That is another skill: say so and stop. A normal move has small camera moves and no cuts, except to a `face` or `wide` reaction shot and `target follow`; a heavy may have one
stronger camera moment. It may also help an ally instead of hitting.

**The idea is too big** when its new things don't fit in the length, each with its own time (section 4, "One new
thing at a time"). Then, in this order:

1. **Join** things that happen in one place: the snap makes the orb, the smile comes with the hand.
2. **Move** a thing to a quieter moment: the grin after the blast, not during the flight.
3. **Drop:** go home with a blink (`X_BLINK`), end while the enemy is still down, a missed swing, the extra gesture
   after the hit. Never what the owner named as the point of the move.

Tell the owner what you joined, moved or dropped. His words win over the clock: he wants all of it? Then the move
is longer, and you say so.

### Hits and endings (owner's rule for every hero, 2026-12-24)

- **Basic:** one hit. **Light:** 2 to 5 quick hits, the last one biggest. **Heavy:** one big hit, unless the owner or the original wants more.
  The light must not feel like a small heavy. The hero need not act more: a sigil can stamp three times. How: form-lists, "Several hits".
- **Basics and lights are used all the time.** They are over within half a second (36 frames) after the last hit, back in idle, without a
  look at the face. Put her charm at the start: a head tilt in a `face` shot. The way home: `vanish` 2 to 4 frames, `G` back to 0.0 on its last
  frame, then `ready` 6 or more; `neutral` `return` 12 frames after the last hit.
- Face shots after the hit belong to heavies and ultimates.
- `form` checks this on every new or changed form, of finished heroes too; only `Gintoki_Light_VanishCut` is excused.
  The owner wants it otherwise? `X | hits | his reason` or `X | end | his reason`.
- The game spaces a move's hits evenly and adds no freeze wait to the later ones: use one gap. `wire` warns if
  the freezes make it uneven.
- The number of hits also stands in `content/moves/<id>_light.tres` (`hits`). The multiplier is the total and stays. Tell the owner that
  each hit takes one shield layer.
- **A flurry** (very fast punches, a stop, one big one) is for a heavy or ultimate, only when the owner or the original
  wants it: add the head line `FLURRY: -48>-12` (first and last quick hit). Rules: form-lists, "Flurry".

## 2. Ask little

First make the hero ready: `tools/anim/ready_check.sh <id> --moves`. It names what is missing and the command for it; body or clip list
missing: `tools/anim/move.sh <id> reindex`. Then read `pipeline/<id>/hero.json`, the choices already made. "Default, please check"
behind one means nobody looked yet: look, correct it, and take its name out of `_defaults`.

| Key | Use it as |
|---|---|
| `temper` | the hero's arm limits ("Temper without waving"); empty: from `FEEL` |
| `acting_hand` | the hand that acts, unless the owner says otherwise |
| `face_can_show` | `false`: no face shot. `null`: look at the head, then write `true` or `false` there |
| `run_clips` | `male`: `Shared_hsr_male_Run`, `_FastRun`. `female`: `Shared_hsr_maid_Run`, `_FastRun` |
| `sword_side` | the hip a sword hangs at; not there: no sword was found (he has one? write it) |

Decide the routine things yourself. Ask only what changes the move, at most three questions, in one message,
each with your pick. Usually these are the ones worth asking:

- Which kind of move is it, if he didn't say?
- What must a viewer understand? ("I'd go for: she makes no effort at all.")
- Which of two readings, when the sentence allows both?

He offers a choice himself ("a vial, or a spellbook")? Pick one, and tell him which.

**Say before he agrees** what the game cannot do yet. It can hide a fighter, move one along a path, slow time and
play enemy reactions. It still lacks: props and effects with no file yet, extra camera moves, cloth on cue (section 6,
"Build what is missing"). Offer a version without it. A face is only 15 to 70 pixels tall in battle, so a move must
read from the body.

### He hands you a filled brief

`pipeline/<id>/briefs/<Move name>.md`, made in a chat from `docs/animation/move-brief.md`. Read it instead of asking. Its words
are the owner's: change none of the idea.

- **Frames:** (second minus the second of `THE HIT`) x 60. Hit at 2.2: second 1.1 is frame -66.
- **Table C, row by row:** hero > `A` (and `H`), face > `F`, objects > `P` and `V`, enemy or ally > `E`, camera > `M`. Split a row
  that holds two beats; add the `wait` it forgot.
- **The rest:** A > `FEEL`, `COLOUR`, `WEAPON`; B > the lines at the top; D > `C`, `G`, `W` (strength 1 to 4 is L1, 5 to 7 L2, 8
  up L3); E > sizes in metres, measured against the hero, and notes; F > the sounds in `C`. H says what to drop first.
- Too quick for the reading time, or too many arm actions? Move or join as in section 1. **End by saying what you could
  not keep**, in his words, and why.
- **An ultimate** (section G is filled): no form. It becomes a shot card, by
  [card](../animate-ultimate/references/card.md).

## 3. Study what he named

**First list the hero's own animation files**, so a real one is not passed over: `pipeline/<id>/clips_all.md` (a Star Rail hero;
how: `hsr-character-import`), the model and animation packs in `inbox/`, the index of all clips once it exists
(`tools/anim/find_clip.sh`), and the mod-site scout's list once it exists (`reports/morning/<date>/mod_scout/index.html`).

A reference picture shows **the hero's own body from a matching angle**, and every sheet that puts ours beside the reference has a
**body row** (head, elbows, feet) at matching moments: Jotaro's sheet showed his stand (the ghost that fights for him) and Madara's
had no row for his head.

- **A Star Rail character:** real motion we can measure. Look for the clip with `find` (section 5), or bring it
  in with the `hsr-export` skill.
- **Another 3D game:** good video for timing and poses. How:
  `docs/research/animation/results/F06-studying-reference-video.md`.
- **A drawn show:** take the order of beats, key poses and rough timing by eye. Its frames are not real
  motion. Start with the style card.
- Write in `REFERENCE` what you took from where. Not watched it? Write "from memory".

## 4. Fill the form

Save it as `pipeline/<id>/forms/<Name>.form.md`, with the name `<Hero>_<Kind>_<ShortName>`.

1. **`MUST_READ_AS` first**, at most three points, then `MUST_NOT`. Feelings go there and in `FEEL`; every
   other row is something you can see.
2. **Frames.** Frame 0 is the hit, 60 frames a second. Start from the nearest pattern below. List the new things in
   order first, then give each its time.
3. **Hero.** One leading limb per beat; say what the other hand does. Always a `wait` between `gather` and
   `strike`. Left and right are the character's own. The `acting_hand` acts. Look at the hero's idle first (Alice rests her right hand on
   her hip): the `ready` row describes it.
4. **Other body.** As carefully as the hero. Default: heavy hits launch high, light hits launch low, or not at
   all for a small tap.
5. **Contacts, places,** then the prop, effects, camera and loose parts. The enemy stands 11.5 m away in battle: `G`
   rows start and end with hero x 0.0, enemy x 11.5 (older forms say 6.3: copy their timing only). `wire` writes
   `for 11.5` in the timeline itself; never type it. Getting there: "Covering ground" below. Effects are names from the shelf, never numbers of your
   own. No file in `content/presentation/fx_presets/`: mark it `(missing)`. **Hit effects come off the enemy where it was hit**, never
   in open air: an effect drawn anywhere else looks random.
6. **Source clip**, the last field of each `A` row: empty for `ready`, `settle`, `home` and `vanish`. Else a
   clip name, "recipe" (poses typed by hand), or empty when `find` should choose. **"recipe" only where no clip has the action, and only
   for Welt, Madara, Archer and Alice**: other heroes use real animation files, because hand-made moves cost the most.
7. **Gestures.** A recipe beat needs a gesture word from [gestures](../animate-moves/references/gestures.md) in its
   pose sentence ("lobs", "claps once", "tips her hat"). Name the side when both hands act: "taps it off the left
   fingertips into the open right palm".

He gives frames at 30 a second? form-lists says how to convert them.

### One new thing at a time

The player sees the move once, small and at normal speed. A new thing (a prop, a gesture, a pose before the blow, a
change, a new face, the hit) needs **30 frames** alone; a flight 24; an enemy's look or brace 20. The blow stays 3 to 8.
No fast camera meanwhile. Give spare time to what shows the character, and say what still moves in every hold.
All numbers: [timing](../animate-moves/references/timing.md), first section. `form` checks them.

### Temper without waving

Arms that keep moving look nervous, whatever `FEEL` says. A relaxed or cool hero: **one hand acts, the other rests** on the
hip, a book or the weapon, and every pose sentence says where ("right hand on her hip"). One gesture before the blow, at
most one after. No snap, clap, toss from hand to hand or small waves to fill time. The mood comes from the
head (a tilt, a bored glance), the eyes, a slow shift of weight, hips, cloth, and the smile. Wild heroes may use both arms.
Limits per temper: [timing](../animate-moves/references/timing.md), "Calm body". `form` prints the `Arms:` line and says what to drop.

### Comic timing

A joke is four beats, and the pause sells it. Alice's heavy (`Alice_Heavy_TooMuchPowder.form.md`) is the example; copy its rows.

| Beat | Frames | What to write |
|---|---|---|
| set-up | 90 to 120 | one thing goes too far in two or three uneven jumps (12 to 22 still frames between); the hero stays calm |
| pause | 30 to 60 | nothing moves, no sound; the face alone, `face` `cut` "close-up": first pleased, then `surprised` for 24 to 36 before the hit |
| pay-off | 30 to 46 | the hit in a `wide` `cut`: `mega_blast`, `jolt` strong |
| reaction | 70 to 120 | back to the face: `soot`, `hat` crooked, `blink`, `blink`, then a smile held 45 or more, gaze `camera` |

A heavy whose idea is a face gets a **reaction shot**: `face` `cut`, about 30 frames after the hit, held 24 or more, then
`return`. The face is in an `F` row that covers the shot. Words: form-lists, "Reaction shots".
No `face` shot when `face_can_show` is `false`: a helmet, mask, goggles or hair hides the face.
No face shapes? Still write `F` rows (gaze, head), and never make `surprised` or `wide_smile` the point: use stillness, pause, sound, the other body.
A joke may pass the usual length; write the owner's words for it above the form.

### Patterns, in frames per beat (untested in our game)

| Pattern | Beats |
|---|---|
| step and hit | step 16, gather 16, wait 15, strike 4, follow 8, hold 24, settle 30 |
| leap and hit | gather 12, pounce 18, land 4, gather 20, wait 16, strike 5, follow 10, hold 34, home 44 |
| flick or small cast | gather 30, wait 30 (the prop appears), strike 4, follow 10, hold 29, settle 41; flight 24 |
| grow and send | cast 76 (appears, then grows), gather 16, wait 15, strike 4, follow 10, hold 43, gesture 32, settle 26; flight 24 |
| miss, miss, hit | strike 6, gather 12, wait 8, strike 6, follow 8, gather 8, wait 6, strike 6 (misses 28 or more apart) |
| launch and chase | strike 6, follow 6, gather 8, rise 8, strike 8, air 10, fall 12, land 6, hold 10 (hits 30 or more apart) |
| vanish cut | draw 30, gather 12, wait 18, strike 8, vanish 6, land 8, hold until the hits, 30 to 44 after the vanish; no `sheathe`, `ready`, `run` or second `vanish` before frame 0 (a light has no sheathing) |
| help an ally | gather 24, wait 16, strike 6 (contact `release`), follow 14, hold 54, settle 30; flight 34; the ally: receive 12, power_up 54 (contact `give`) |

"Miss, miss, hit" and "launch and chase" are middles: add the approach before and the way home after. For a basic or light, cut what
comes after the last hit to 36 frames.

### Covering ground

He hits from about 0.9 m, so a fist or sword must cover about 10.6 m. Frames for the row, natural speed in brackets:

| Way | 1 m | 3 m | 5 m | 6 m |
|---|---|---|---|---|
| `step` | 10-24 | no | no | no |
| `run`, "runs" | no | 29-49 (35) | 47-83 (59) | 57-90 (71) |
| `run`, "sprints, dashes" | no | 20-28 (24) | 32-46 (40) | 39-56 (48) |
| `pounce` (a leap, `off_floor`) | 6-20 | 10-20 | 17-20 | 20 |
| `vanish` | 2-10 | 2-10 | 2-10 | 2-10 |

`walk` is 1.1 m a second: 2 m at most. After a run write a `step` or `gather` to stop on. `form` names the way that fits when yours does not.
The 10.6 m way in, either:

- `run` 70 frames 9.0 m (source `Shared_hsr_male_FastRun`, or `Shared_hsr_maid_FastRun` by `run_clips`; sentence "dashes"), then `step` 1.2 m;
- `run` 32 frames 5.0 m or 50 frames 5.2 m, then `pounce` 18 frames (5 m at most), then `land` or `gather`;
- **calm, "walks up without hurry"**: walking it all takes 9 seconds, so he is gone and strolls only the last steps: `ready` 6,
  `vanish` 4 (`G` 0.0 to 9.1), `walk` 80 (`G` to 10.6; source `ual1/Walk_Formal_Loop`), then his `gesture` or `gather`. No still
  row after the vanish: a slow walk lets the viewer find him, a run does not. Camera: `M`, from the vanish's last frame until he goes
  home, `target`, `cut`, `still`, "both fighters from the side, head to knees".

No `FastRun` for this hero (`find` says)? His family's `Run`, 6.4 m a second at most.

**Cameras for a run.** You write words, never camera names. A hero who hits by himself, runs 3 m or more and stays
in front of the enemy gets `run_side` if the first moving `M` row is `wide` `push` or `follow`, or `target`
`follow`; `run_side_low` if it is `low_wide` `push` or `follow`. A `cut` there, or "from behind", "over the
shoulder" or "from above", loses it. Standing 0.5 m or more behind the enemy: `target` `cut` "facing us" gets
`past_foe`. A `vanish` that takes him more than 3 m further must not lie inside a moving row: the camera would race after him. Start the row, a
`cut`, on the vanish's last frame.

### A buff on an ally

`KIND: buff`. The ally takes the enemy's place: lane `E`, x 2.0 in every `G` row, turned to the hero. A `give` at
frame 0, `power_up` on that frame (chest out, stands taller), a `V` row `aura` that names the ally. No hit, no
camera row. The game has no slot for it yet: say so to the owner.

### Weapons

`WEAPON`: `none`, or where each one is (names: `pipeline/<id>/weapons.json`), with the frame of every change in brackets: "bokuto at the hip > in
the right hand (-60) > at the hip (70)". `none` keeps weapons put away, and `find` then offers bare-hand clips.
Drawing and putting back are own beats: `draw`, `sheathe`.

### What a form cannot say

- How a prop looks: it needs a picture or model. One per prop.
- One prop that splits: name each part as its own prop.
- A beam from a sigil: use the prop state `lock`.
- Several enemies hit a moment apart: write it in `TARGET`.
- A changed arena: a separate scene job. Tell the owner.

## 5. Check the form

```
tools/anim/move.sh <id> form pipeline/<id>/forms/<Name>.form.md
tools/anim/move.sh <id> find pipeline/<id>/forms/<Name>.form.md
```

- To search before the rest is filled: put only `A` rows in the ```` ```form ```` block (no `E` or `C` rows)
  and run `find`. They still touch end to start and use allowed words. `form` and `plan` need the whole form.
- Not sure a clip fits? `tools/anim/move.sh <id> show <clip>` makes a picture of it on this hero and leaves nothing behind.
- Read the `GESTURE` lines: is that what you meant for each hand? `FAIL gesture missing` names the two nearest: use
  their words, or, where a recipe is allowed (section 4, point 6), ask the main session for a new pose. Never pass such a form on.
- Read `What the viewer sees` aloud at its seconds. Lost anywhere? So is the player.
- Fix until there is no `FAIL`. Each `WARN`: fix it, or know why you keep it.
- `find` says `NOTHING FITS` for a beat: first try a neighbour verb, way or height that still reads the
  same, at most two such changes per beat. Then a recipe, if it is a hand gesture and the hero may have one (section 4, point 6). Else
  tell the owner that motion is missing. Known gap: open-hand swipes while running (stop first, then swipe).
- Read the pose sentences alone, as a stranger. Can you act it out without guessing? If not, rewrite.

## 6. Build what is missing

After the form passes, run `tools/anim/move.sh <id> wire <form> --dry-run`. It lists the props, effects and camera
words the game does not have. Nothing missing: go on. Else give that list and the form to a strong model (an Opus
agent) to build them: game code and art. Only then may a small model build the move.

## 7. Show the owner

Plain words, no frame lists: the move in three or four sentences, its length, the new things in order with their
seconds, what you joined or dropped, what you chose for him, what is missing or needs game code. After his yes: "Use the animate-moves skill on `<form path>`."

After the build, compare the pictures with `MUST_READ_AS`. Something missing: change the form, not the build.
You check that it reads; only the owner judges how it feels.
