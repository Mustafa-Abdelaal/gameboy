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
8. The body still moved forward after the last foot of the run was down. Fix: `wire` lets the way end half way through the `step`
   row (`foot_lands` in tools/anim/wire_move.py).
9. The form named a clip whose "kick" only reaches the knee. `find` said just "the form names it"; only `try` noticed. Fix in the
   form: stock/Stock_Martelo_2 (left foot, high). Look at a named clip with tools/anim/sheet.sh before believing the form.
10. A clip name without its folder (Stock_Martelo_2) gave "NOTHING FITS". `find` and `plan` now say the full name to write.
11. `find` offers a kick only for the foot the form asks for. If nothing good comes, ask for the other foot in the form.
12. `try` counted the kicking foot as a planted foot. Fixed in tools/anim/move_look.py (`off_floor`).
13. After the kick another clip made the standing foot jump half a metre. Fix in the form: stay in the kick's own clip while the
    leg comes down (0.54-0.78).
14. An enemy kicked into the air took the camera up with him and the hero fell out of the picture. New camera move
    `run_side_launch`, chosen by itself when the G rows lift the enemy 1 m or more.
15. At the second blow the enemy flew off one frame before the freeze, so he hung 0.6 m from the fist for the whole freeze.
    Fix: `wire` lets him leave one frame later (`held_at_hits`).
16. `watch` named one row with sliding feet per film. It now names all of them, and skips frames that only show his face.
17. Still open: dodges (sway, duck) and misses have no cue in the game, so the enemy stands still during the two swipes.
