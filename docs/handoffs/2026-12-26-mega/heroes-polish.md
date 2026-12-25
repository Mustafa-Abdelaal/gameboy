# Handoff: hero polish (Phainon, Alice, Mydei, Welt, splash screens)

Read this first: all of this session's game work is committed and pushed. The one full check failed,
mostly on another session's half-written face file. Two test failures are still unexplained.

## Done
- Phainon holds the sword right and has a new heavy. Heroes stop in front of big enemies.
- Alice: the heavy joke plays once per battle; her ultimate's sound timing is fixed.
- Mydei: new ultimate, splash screen and one-punch basic (earlier), then light and heavy (`7e3035e9`).
- Welt's black hole layers now draw at full size (`8ce6c8ee`).
- Splash screens (the full-screen picture when an ultimate starts) for Alice, Gintoki, Phainon and
  Gilgamesh (`a59b7897`). Welt, Saber, Archer and Mydei already had one.
- `docs/STATE.md` has one line about it (`fb56e57d`, `2d342e4b`).

## The full check on 2026-12-25, about 20:00 (1,012 tests)
- Mydei's ultimate tests, the walk-home tests, the timed effect player and the battle scene passed.
- 62 face and file-loading tests failed: `face_expressions.tres` (another session, not committed)
  pointed at `gilgamesh_face.res` before that file existed. The file is there now; not re-run.
- 41 content problems, all on the unfinished skin `mash_ringmaster`.
- 1 of 131 test files did not run. Not looked into.

## Left, in order
1. Explain two failures. `tools/heavy.sh tools/test.sh res://tests/unit/test_prop_path.gd
   res://tests/unit/animation/test_animation_resolver.gd`. Done when both pass.
   - `test_prop_path.gd:130` expected 1 problem and got 0. My splash commit edited the Phainon and
     Gilgamesh skins, so check whether it is the cause.
   - `test_animation_resolver.gd:134` says Saber's and Welt's weapons have no owner character. The
     log also called Saber and Flame Reaver files missing although they are on disk.
2. Mydei on the boss: the white hit flash hides him for a moment and the crystals look small. The
   boss films are older than the last shard shrink. Done when a new boss film shows both clearly.
3. Welt's three gaps against Star Rail, only if the owner wants them: the dive into the hole is
   nearly black, the flash after it is flat grey (likely the flash safety limit, not confirmed), and
   no enemy is dragged across the screen. Done when a film shows each.
4. Splash screens for Madara and Mash. Done when each flashes as their ultimate starts.

## Files that matter
- Mydei: `content/presentation/timelines/mydei_{light,heavy}.tres`, `fx_schedules/mydei_*.tres`,
  `effects/mydei_heavy_crystals.tscn`, `mydei_heavy_crystals_look.tres`.
- Welt: `content/presentation/welt_ult_{hole,void}_look.tres`.
- Splash: `tools/anim/render_splash.sh`, `tools/splash/` (`paint.py`, one `.json` per hero),
  `assets/effects/<hero>/<hero>_ult_splash.tscn`, `assets/ui/<hero>_ult_splash.png`.
- Pictures (not in git): `reports/polish_1225/`.

## Traps and fixes
- The PC crashed twice from low memory. Send every film, render, import and test through
  `tools/heavy.sh`. For films set no `HEAVY_MB`; for splash renders use `HEAVY_POOL=wsl HEAVY_MB=4200`.
- Exit code 75 means busy. `export HEAVY_SINCE=$(date +%s)` once to keep your place.
- A full check takes about half an hour once it gets its turn.
- "Unknown class" errors after a merge go away with an import.
- A hole drawn at the wrong size was missing `billboard_scales` in its look file.
- `docs/STATE.md` holds another session's uncommitted edit that joins two lines. Not committed here.
- The splash art is a 3D render, so it looks flatter than Saber's hand-drawn card.
- Alice's basic shout was checked from the sound files only, not on film.

## Open questions for the owner
1. Alice's ultimate: does the sound build up as the stage is built, and can you hear "The end"?
2. Do you want Welt's three gaps fixed (dark dive, grey flash, no dragged enemy)?
