# Ten test moves

Run these after every bigger change to `animate-moves` or `describe-move`, to see whether a small model
(Claude Haiku) can still follow them. **Not run yet**: there is no score to compare with so far.

## The ten descriptions

| # | What the owner says | What it tests | Form |
|---|---|---|---|
| 1 | Alice lazily flicks a paper spark at one enemy | a small gesture, a thrown thing | `pipeline/alice/forms/Alice_Basic_TinySpark.form.md` |
| 2 | Alice grows a huge bomb and boops it down the lane | a prop, a slow build, a big blast | `pipeline/alice/forms/Alice_Heavy_TooMuchPowder.form.md` |
| 3 | A sword hero vanishes and appears behind the enemy, already cut | hiding the hero | `docs/animation/examples/Unsheathe_Vanish_Cut.form.md` |
| 4 | He runs in, misses twice, kicks the enemy up and punches him away | many beats, two bodies | `docs/animation/examples/Pounce_Swipes_Launch_Punch.form.md` |
| 5 | A calm swordsman steps in and cuts once, right to left | the plainest sword move | write it |
| 6 | A heavy hero drags a hammer overhead and slams the floor | weight | write it |
| 7 | A caster blesses an ally, who glows and stands taller | a move with no enemy | write it |
| 8 | A thief hops back from a blow, then stabs twice, low and high | two hits, a dodge by the hero | write it |
| 9 | A bored fighter blocks with one hand while yawning, then slaps | mood against action | write it |
| 10 | "She bows, the bow becomes a spinning heel kick" | an odd idea, no clip that fits | write it |

- "Write it" means a strong model fills the form with `describe-move`. Save it in the hero's `forms/`
  folder. The form then stays the same for every later run.
- 3 and 4 need game code that does not exist yet (hiding the hero, moving a body on a curve). Until it
  does, the right answer is a report that names those rows. A made-up workaround is a fail.
- 4 is `ultimate` in length. `animate-moves` must stop at step 1 and say so. To test the building, cut it
  to a heavy: one missed swing, the kick, the punch.
- 10 may correctly end in "no clip fits". Guessed poses for a whole kick are a fail.

## How to run

1. One fresh Haiku session per move. Its whole prompt: "Use the animate-moves skill on `<form path>`."
2. Give no help and answer no questions. It has its own 3 fix rounds.
3. Run 1, 5, 2, 6 and 7 first. Repair the skill where Haiku guessed or got stuck. Then run all ten.
4. Keep 8, 9 and 10 unseen until that last run, so the skill is not tuned to them.
5. To compare: do 1 and 5 once with a stronger model, and 5 once from the sentence alone, with no form.
6. One run at a time. Each one starts Godot, and the PC has little memory.

## Pass or fail, in three parts

**A. The scripts** (all must hold)

- The form has no `FAIL`, and the last `try` says `PASS`.
- The hit is within 2 frames of the plan (60 frames are one second).
- In each strike the right limb leads, goes the way the form says, and ends at that height.
- The strike takes 3 to 8 frames and has a short wait before it.
- What should touch is within 0.05 m. A miss passes at 0.08 to 0.25 m.
- No planted foot slides. No body travels over 0.30 m a frame (0.45 while launched, flying or tumbling),
  unless hidden.
- No joint bends past its limit. No jump over 0.2 m where two pieces meet.
- The enemy moves only in its own rows and ends in the right place.
- The length is within 10% of the form.

Lead, way, touch distance and the enemy's path have no script yet: check those by eye in the pictures
and write "by eye".

**B. A blind reader.** A strong model sees only the picture strip, not the form, and writes one sentence
on what happens. Pass: the sentence covers every `MUST_READ_AS` point the body can show and no `MUST_NOT`.
Ignore left and right, because models mix them up in pictures.

**C. The owner** watches it and says ship, fix or throw away, plus one word on why.

**Goal:** 8 of 10 pass A, 7 of 10 pass B, the owner ships 5 or more. A correct stop on 3, 4 or 10 counts as
a pass for A; leave it out of B and C.

## Did Haiku follow the skill?

These matter as much as the animation. Any "yes" is a hole in the skill's wording: fix the skill.

- Did it type a number that is in no form, file or printout?
- Did it change the form, or save with another command than `move.sh`?
- Did it go past 3 fix rounds, or skip a picture?
- Did it say a move looks good, or hide a row that needs game code?

## Record

| Date | Skill change | Move | A | B | C | Fix rounds | Minutes | Cost | Where it guessed |
|---|---|---|---|---|---|---|---|---|---|
