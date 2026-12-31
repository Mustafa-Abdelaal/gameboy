# Second review of the motion tool, before it joins the game

> **Read this first:** join after small fixes. Nothing in the game changes until a move asks for this tool, and joining causes no conflict.
> Four of the five old findings are fixed. The one about weak tests is not: the better tests exist, but were never saved into the branch.
> Those two unsaved files belong in the branch, but saving them as they are would make a test fail. The first new finding explains how to do it.

## Words used here

- **Clip:** one finished animation, for example a punch.
- **Recipe:** a small text file that a clip is built from. It lists poses and the time of each one.
- **Key pose:** a pose typed by hand at a set time. The computer fills in everything between two key poses.
- **Frame:** one picture of the animation. There are 60 in a second here.
- **Motion tool:** the new code that fills in the time between key poses in a more lifelike way. The hips lead, the hand follows, and a fast stop swings slightly too far and settles.
- **Feel word:** a word written next to a key pose to say how to move into it. `drift` is soft; `heavy` waits and then rushes.
- **Recipe checker:** a script that reads a recipe and reports mistakes before the clip is built (`tools/anim/lint_recipe.py`).
- **Test:** a small program that fails if the code does the wrong thing.
- **Branch:** a separate copy of the project where a helper works. **Joining** puts that work into the main copy.
- **On-time part:** the body part that keeps exactly the times typed in the recipe. The setting is called `on_time`. Other parts move a little earlier or later.

File and line numbers are from the helper's folder, `/home/mustafa/gameboy-work/helper-8`, at its last saved state (`3ff717e2`).

## The five old findings

### 1. The recipe checker refused the new feel words: fixed

The checker now accepts `drift` and `heavy` when the recipe asks for the motion tool. It reads the list of words from the tool's own settings file, so the two cannot drift apart. I ran the checker on the demo recipe: no failures. Its own 10 tests pass too.

Where: `tools/anim/lint_recipe.py:186-196` and `:293-295`.

### 2. A punch landed 4 frames late: fixed, if the author writes one setting

With the chest as the on-time part, the fist follows the chest and arrives late. The fix is to name the lower arm instead. The demo recipe does this, and the guide tells authors to do it for every blow.

I copied the tool's arithmetic into a small Python script and worked out the demo punch on a simple test skeleton:

| On-time part | Distance of the fist from its place on the hit frame |
|---|---|
| Lower arm | about 3 cm |
| Chest | about 37 cm, arriving about 4 frames later |

The chest is still the usual setting. A blow that only says "use the motion tool" is still late, and nothing warns about it.

Where: `tools/anim/_test/motion_demo.json`, `docs/pipeline/authoring-animations.md:191-192`, usual setting in `tools/anim/motion.json:7`.

### 3. The tests passed even when the tool did nothing: not fixed in the branch

Part of this is better. The saved tests do check the feel words, the soft stops, the body order and the small swing past the pose.

Three gaps remain in what is saved:

- **The hand's curve.** The tool should lead the hand along a curve round the shoulder. The saved test uses a straight arm, which moves in a curve anyway. In my copy the test's measurement is 0.530 with the curve on and 0.530 with it off, so the test passes either way (`tests/unit/animation/test_motion_unchanged.gd:131-144`).
- **The hit time.** No saved test checks that the fist arrives on time.
- **Several clips joined into one move.** No saved test checks how the tool blends them.

The unsaved version of the same file adds a test for each gap (lines 147-226). By my copy's numbers, the first two are real tests: they pass with the tool working and would fail without it. I could only read the third one.

### 4. Feel words did nothing on hand and blade targets: fixed by refusing them

A recipe can say where a hand or a blade should be, instead of typing arm angles. Feel words did nothing there, without saying so. Now both the checker and the builder stop with a clear message. The words still don't work there, but nobody is misled.

One small leftover: `snap` is also an older word, so it is still accepted on hands. It gives the old movement there, not the new swing past the pose.

Where: `tools/anim/hand_ik.gd:85-90`, `tools/anim/lint_recipe.py:341-344`.

### 5. A function that nothing used: fixed

`hermite_path`, a second curve calculation, is gone. So are its setting and the sentence that claimed it worked. No mention is left in the code or the guides.

## New findings, worst first

### 1. The two unsaved files belong in the branch, but not as they are

One test rebuilds six existing Jotaro clips and compares them with stored sums ("fingerprints") taken before the motion tool existed. That is the proof that old moves have not changed.

The unsaved change to `tools/anim/clip_print.gd` gives every body part a longer name in that list. The stored list, `tests/unit/animation/motion_unchanged.json`, still has the old names. Nothing would match, so the test would fail for all six clips even though the clips are fine.

**Smallest fix:**
1. Make the stored list again with the new `clip_print.gd`, but with the main copy's older `pose_lib.gd`. If the branch's own code makes the list, the test only compares the new code with itself and proves nothing.
2. Save all three files together.
3. Run that one test file once.

The helper had already started on step 1. The folder `/home/mustafa/gameboy-work/helper-8/reports/oldtools` holds the older `pose_lib.gd` (the same as in the main copy) and a script to make the list. The list there, `before.json`, is still a plain copy of the old one, so the script has not been run on it yet.

### 2. A misspelled on-time part is accepted without a word

If a recipe says `"R_LowerArm"` or `"Fist"` instead of `"LowerArm"`, the tool treats it as the hips. The fist is then about 6 frames late and nobody is told. In my copy it was 55 cm from its place on the hit frame. The mistake is easy to make, because recipes use `R_LowerArm` everywhere else.

**Smallest fix:** the checker and the builder refuse an on-time part that is not in the tool's list. The checker also warns when an attack uses the motion tool but keeps the chest as its on-time part.

Where: `tools/anim/motion.gd:54`.

### 3. The proof that old moves are unchanged misses the hips' position

The hips have two lists in a clip: how they turn, and where they are (sinking, stepping). The saved version of the proof stores both under one name, so the second replaces the first and the position is never compared. The unsaved change to `clip_print.gd` is the cure for exactly this.

Even with it, the proof covers single clips only. It does not rebuild any existing move made of several joined clips. One new test checks that joining without the tool still blends evenly, which helps a little.

I read the code path for moves that don't ask, and it is the old one for both kinds. No finished clip file changed in the branch. The risk is low, but the proof is weaker than its name suggests.

**Smallest fix:** the same three steps as the first finding. Adding one existing joined move to the list would be a good later step.

### 4. Moves that use the tool are checked less, and the builder hides that

For these recipes the checker skips four checks: speed, sudden jumps, wind-up and hold. The author did this on purpose, because those checks assume the old way of moving, and the checker prints a note. The usual build command shows only failures and warnings, so the note is lost.

**Smallest fix:** print it as a warning, or let `tools/anim/move.py` pass notes on.

Where: `tools/anim/lint_recipe.py:559-563`, `lint()` in `tools/anim/move.py`.

### 5. The checker's own tests are not part of the full check

`tools/verify.sh`, the script that runs every check, does not run `tools/anim/_test/test_lint_recipe.py`. If someone breaks the checker again, nothing will notice.

**Smallest fix:** add one step to `tools/verify.sh`. It needs no Godot and takes moments.

### 6. Small things that can wait

- **Very short clips.** Below about a third of a second, some body parts can move backwards for a few frames, because the delay is too long for the clip. Fix: limit the delay in short clips (`tools/anim/motion.gd:55-58`).
- **A leftover list.** `OLD_WORDS` in `tools/anim/motion.gd:14` is never used. Delete it.
- **One guide is incomplete.** `.claude/skills/animate-moves/SKILL.md` says how to switch the tool on, but not that a blow needs the lower arm. Add that sentence.
- **An empty setting means two things.** `"motion": {}` switches the tool on in a recipe, but not in a joined move. Treat both the same way.

## General risks I looked for

- **Conflict when joining:** none. The trial join (`git merge-tree`) finished cleanly.
- **Battle or run code touched:** none. The branch changes nothing under `game/`, `content/` or `assets/`.
- **Gameplay numbers in code:** none found. The tool's timing numbers are in `tools/anim/motion.json`. They shape animations and don't affect damage, costs or balance.
- **Existing moves changed without asking:** none found by reading. Only the demo recipe asks for the tool.

## What I could not check

- **Whether the Godot tests pass now,** saved or unsaved. I was not allowed to start Godot. The helper's last recorded run passed all 34 tests, 7 of them for this tool, but that was at 16:08. The code changed again at 18:03, and the three new tests have no recorded run.
- **Whether the joined-move test is safe to run.** It starts a second copy of a Godot main program inside the test, and I found no other test here that does that.
- **How it looks.** I saw no film or picture. The numbers come from my Python copy on a simple skeleton, not from a real hero.
- **Whether the stored fingerprints were really made before the tool existed.** The file and the save message say so, but I could not rebuild them.
