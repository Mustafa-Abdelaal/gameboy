# First sword fighter through the whole move route (Gintoki, 2026-12-24)

Each trap, and what fixed it. "film" = the pictures and numbers of `tools/anim/move.sh gintoki watch`.

1. The blade missed at the hit although he stood close enough. The clip's own hit second (from the index) is when the HAND is
   fastest; the blade itself points at the enemy about 0.04 s later. Moving him closer would have been the wrong repair.
   Fix: `watch` now looks whether the blade gets there a few frames earlier or later and prints the exact clip seconds to write.
2. The last step glided: both feet flat on the floor while the body went 1.2 m. The step row named a piece of the slash clip in
   which he already stands. Fix: run nearly all the way, the step is only the last 0.6 m in 12 frames, and `plan` now uses the
   whole row for the change from the running pose into the standing one, so the legs make a stride. `watch` has a new answer for it.
3. "Sword low at his side" was ignored: the run clip waves its arms, so the sword flew up before his face.
   Fix: recipe `Arms_SwordLow`, taken by `plan` when a run or step row says "sword ... low". Only the sword arm is held.
4. After the cut the clip swings the sword on, behind his back. Fix in the form: after the strike a `hold` row (the stop) with
   0.07 s of clip, not a long `follow`. A `follow` that is played slowly is refused by `try` as slow motion, a `hold` is not.
5. Colour: the form says white-blue, the palette `light` is white-GOLD. For steel, fists and speed: `steel`. `form` warns now.
6. The run camera flew 34 m a second at the start (limit 30). It now takes 15 timeline frames instead of 12.
7. Foot-slide limit: a standing foot of the clean Star Rail run clip moves 0.14 to 0.28 m a second, so the limit 0.3 is right.
   Saber and Mydei cannot be filmed with `watch`: they have no timeline of their own (`FAIL ... has no timeline`).
