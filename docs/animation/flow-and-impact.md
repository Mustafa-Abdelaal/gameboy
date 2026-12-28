# Flow and impact: how a move stops looking like a slideshow

> **Read this first.** Every helper who builds or changes a move reads this page before the shot table, and adds what they learned at the
> bottom before finishing. It exists because of the owner's review of 28 December 2026: Welt's ultimate "still looks like a slide show",
> Archer's heavy "has absolutely no sense of weight or impact". `fluidity.md` is the page for smooth body movement; this one is about the
> whole scene.

## Why the last round failed

The helpers measured how long a body stood still and brought that number down (Madara's ultimate: 5.68 s to 0.72 s). The numbers were right
and the scene still felt dead. A body that sways a few degrees is not an action. So:

- **The probe (`tools/anim/fluid_probe.py`) finds faults. It never proves that a move is good.**
- "It is Star Rail's own clip" is no excuse. Star Rail covers a held pose with the camera, wind, light and cuts. Ours did not.
- Two stills side by side hide this fault. Only a film at normal speed next to the reference film shows it.

## The six rules

1. **One event, one chain.** Before the shot table, write one line: *he does A, which causes B, which causes C ... which hits the enemy, who
   does D, and he ends in E.* Every shot must be a link in it. A shot that only shows a dramatic picture goes.
2. **Cut at the peak.** A cut happens at the brightest or fastest picture, never after the energy has died. For each cut, write what carries
   over it: a direction, a light, a shape or a limb still moving. Plain black or plain white lasts at most 4 pictures of 60 a second,
   unless the reference holds it longer.
3. **In every shot at least two of three do real work:** the body acts, the camera travels, the effect changes its shape. "Real" means you see
   it at normal speed without looking for it. A slow drift alone does not count. A held picture needs a reason, written in the table.
4. **The weight chain, complete.** Coil (the body loads, the other way) → release (fast) → **recoil in the hero** → travel you can follow →
   contact (a short freeze, the camera kicks) → **the enemy reacts at once** and in the right direction → light and dust on the
   surroundings → an aftermath that fades. For each link write the time. A missing link is the first thing to fix.
5. **The light belongs to the scene.** The effect's colour falls on the hero, the ground and the enemy, and the arena gets darker while a big
   effect burns. An effect with no light on anything looks pasted on.
6. **The end is the loudest moment.** The last hit is bigger than everything before it, in picture and in sound. Then it settles; it never
   pops back to the normal arena.

Sound is half the weight: a rise before the hit, a tiny silence, then a deep hit with a sharp front edge, then a tail. Real game sounds only.
Nobody here can hear, but Gemini can: `tools/watch_film.sh listen --about "<purpose>" --out <answer.md> <sounds>` describes and ranks them.

## How to work

1. Read the owner's words for this move, then watch the reference: `tools/watch_film.sh ask` with both films, or read the answer that is
   already in `reports/video_review/`.
2. Write the chain line and the shot table. New columns: **what carries over the cut**, **which two of three do the work**, **light on him**.
3. **Timing and camera first, polish last.** Film the whole move early with the effects as they are. If the scene does not flow in that film,
   no particle will save it.
4. Film at normal speed. Then ask Gemini (a Google model that can watch video; free, about 20 questions a day per model for everybody):

   ```
   tools/watch_film.sh ask --ours <film.avi> --reference <film.mp4> --about "<the chain line>" --out /mnt/f/Projects/gameboy/reports/video_review/<date>/<hero>_<move>_<n>.md
   ```

   Two questions a run: one after the early film, one at the end. Look at the pictures at the times it names before you believe it: it can
   be wrong, and it can't see a picture that lasts less than a twelfth of a second (`--fps 24` helps).
5. Fix the strongest one or two things, not all five a little.
6. In your report: the scores of the first and the last answer, and which of its points you did not follow and why.

A move is ready for the owner when no link of the weight chain is missing, no cut lies on a dead picture, and the last answer's scores for
flow, movement and weight are clearly higher than the first's. A score is a hint and not a pass mark. The owner's eyes decide.

## What each move taught us (add yours on top, at most 6 lines a move)

Write only what the next hero can use: what was tried, what it did to the picture, the setting or file that did it.

*(nothing yet)*
