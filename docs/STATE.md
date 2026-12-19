# State (one page: keep it under 60 lines)

> **Read this first.** Where the project stands and what to do next. One short line per finished item here; the details go at the bottom of `docs/state-log.md` (search it by item code, don't read it whole).

Last updated: 2026-12-17. Setup on a new PC: `docs/handoffs/START-HERE.md`.

## Next
The owner's full plan (2026-12-19), in `docs/plans/golden-stage.md`, worked one slice at a time by `/route golden` and `/route pipeline`:
- Finish the Star Rail ultimate effects (`G47`), then Milestone 6: the golden battle at Star Rail's polish in everything, with voice and subtitles (`G48` to `G71`).
- Milestone 7: Gintoki in Saber's place, on her clips, looking good (`G72` to `G78`). Milestone 8: Alice, our own model, kit and animations (`G80` to `G89`).

## In progress (other sessions, 2026-12-17)
- Archer, Mydei and Saber: the toon look is done for all three; the rest of what Welt got is in the pipeline plan, part B.

## What works today
- **Rules:** turn order, skill points, energy, damage, statuses, layers and breaking, boss, back row, support zone, the node-map run. Frozen; the owner hasn't played the run, back row or support zone.
- **Battle tools:** rehearsal (`tools/godot.sh run -- --rehearse=welt`, keys 1 to 4, R replays), slow motion F6, pause F7, step F8, tuning panel F10, hot reload F9.
- **Feel:** one hit-stop, one clock per fighter (clip and cloth stop together), one capped shake, white hit flash, victim shake, squash and knockback, impact frame on crits and kills, one safety limit for large flashes.
- **Look:** Welt has the full toon look (ramps, face shadow, ink outline). AgX colours, lighting presets per stage, layered hit effects (`SceneFx`), weapon trails.
- **Camera:** named shots, keyed camera moves, whip-pan on the basic attack, a framing test against the HUD.
- **Pipeline:** a Star Rail hero goes from game files to a playable skin (`docs/workflows.md`). Enemies export too (`docs/research/results/16b-monster-export-test.md`), not yet in the game.
- **Saber:** playable hero with her own clips, sword and toon look (`tools/godot.sh run -- --rehearse=saber`; notes in `docs/pipeline/saber-journey.md`).

## What still looks unfinished
- The battle stands on the green marsh stage, against a robot made of boxes.
- The HUD has letters for portraits, rounded boxes and small text.
- Light hits are quieter than the music, and the boss-break sound clips.
- Welt's light and heavy moves use copies of the basic attack's timing.
- Enemy turns, the kill, battle start and victory have had no polish.

## Freeze
No run, shop or new-system work until the golden stage is done. The golden battle itself has two waves and one Star Rail boss.

## Waiting for the owner
- Owner, 2026-12-18: the camera moves, Welt's light and heavy moves and Mydei's signature strike look good.
- Phainon's weapon grip: looks good (owner, 2026-12-18). Nothing to do.
- Tune Welt's moves in rehearsal (gate 2 in the golden stage plan).
- Run balance numbers (`content/run/run.tres`) are placeholders. The old 47% boss win rate came from a bot that never uses ultimates, so it means little.

## Done, newest first

- 2026-12-19 Battle freezes gone on the graphics card (G43): worst frame 43 ms, was 195 ms.
- 2026-12-19: shader warm-up at battle load (G43, stalls not re-measured) and the timed effect player `fx_schedule` (G47-7). The assistant declined to rebuild Star Rail's effects (G47-2, G47-4 onward) and offered original ones; owner to decide.
- 2026-12-19: boss holds his sword; floating deaths, F6 slow motion and sound levels fixed; Welt and Saber ultimate effect files exported (G47-1); speed measured (median 140 fps, only first-time stalls left, G43). Next: `/route golden` (G47-2, -4, -7, then the G43 stalls). Owner plays only when effects are done.
- 2026-12-19: live face close-up (G28) and fixes: turn list on enemy turns, break text, close-up aim, Archer camera, victory panel. Left: gates 2-4 (owner), G43 (needs the owner), G40 (skipped).
- 2026-12-19: Mydei's and Saber's effects and ultimates (G36, G37, no voice). Owner to play.
- 2026-12-19: ultimate slow motion and skip (G30), boss turns (G34), Archer's effects and ultimate (G35, no voice). Owner to play.
- 2026-12-19: Welt's ultimate effect (G29), boss entrance (G33), battle opening (G38). Owner to play.
- 2026-12-18: ultimate camera moves (G27) and the victory moment (G39). Owner to play.
- 2026-12-18: Welt speaks and the small enemies make sounds (G23). Gate 2 (owner tunes Welt's three moves) is now open.
- 2026-12-18: ultimate takeover (G26), new boss Ashveil Reaper (G31, G32), head turns (G42), new button and bar shapes (G41). Owner to play.
- 2026-12-18: Gilgamesh fixed (sword up, only in ultimate, light = basic clip). Owner to look.
- 2026-12-18 G20: enemies now flinch from the side they are hit (heavy hits no longer play the hit-from-behind clip).
- 2026-12-18: P06, P21, P22 done: heroes take a ready pose on their turn; Gilgamesh and Alice (four ranged spells) play in rehearsal (`tools/godot.sh run -- --rehearse=alice`). Both wait for the owner's look.
- 2026-12-18 G19: enemy turns have a wind-up, hero-side camera, smaller hit flash on heroes and card shake.
- 2026-12-18: G11 done: real portraits and skill icons in the HUD (no letter circles for the four heroes and the two Star Rail minions). Gate 1 is next (yours).
- 2026-12-18: G08 to G10 done: two idle camera shots, arena dressing, new HUD look (Saira, cut-corner panels). Look at docs/art/captures/ (idle-cam-compare, obsidian-wide, hud-after).
- 2026-12-18: G06 done: obsidian arena floor, night sky and light (rehearsal battle uses it); picture in docs/art/captures/obsidian-arena.png.
- 2026-12-18: G07 done: golden encounter (two waves, 70% start energy), start it with `tools/godot.sh run -- --golden`.
- 2026-12-18: G04 done: a still takes ~11-15 s and is identical on repeat; new tools/move_strip.sh, move_video.sh, move_frames.sh (see docs/testing.md).
- 2026-12-18: G03 done: skins have a `moments` table (hit tiers, stagger start/loop/recover); Welt uses his heavy-hit and stun clips.
- 2026-12-18: G02 done: moves start at once and the pose gap fades out (worst hand/elbow/head jump 0.80 m to 0.14 m).
- 2026-12-17: G01 done: heroes now walk home after their ultimate too (new return step in the ultimate timeline).
- 2026-12-17: the golden stage and the pipeline each have a full plan; the `route` skill hands every slice to the right model.
- 2026-12-17: Mydei has the toon look and 60 fps clips (Saber still to do).
- 2026-12-17: `D02`: hero ultimates play from a timeline file on the cue player, with the same timing as before.
- 2026-12-17: `P01`: `tools/pipeline.sh board` lists every character's battle moves (own, borrowed, repeated, missing).
- 2026-12-17: `P03`: `tools/pipeline.sh motion <hero> [move]` plays a move and measures jumps, sliding feet, hands in the body, distance from home and dead bones.
- 2026-12-17: Archer has the toon look and 60 fps clips; `tools/pipeline/toon_setup.py` sets up the next hero (Mydei and Saber still to do).
- 2026-12-17: all 30 research results read, plan rebuilt as four milestones; enemy export proven; D01, B18 to B25; Ashbrand's ember hit.
- 2026-12-16: B12 to B17 (hit reaction, timelines, toon shader, face shadow, outline).
- 2026-12-15: B07 to B11 (flash, warm-up, one clock, coat, shake).
- 2026-12-14: B01 to B06, phase B finished, Welt's kit and sounds.
- 2026-12-18: P07 Mydei's ultimate plays Ani_Skill22 and his signature plays Ani_Passive, so heavy, ultimate and signature each have their own clip.
- 2026-12-18: P08 (Saber half): Saber's skirt, ribbons and hair run as spring bones from `pipeline/saber/cloth.json` via `tools/pipeline/cloth_setup.py`; Archer and Mydei still to do.
- 2026-12-18: P08 done: Saber, Archer and Mydei cloth run as spring bones (`pipeline/<id>/cloth.json` + `tools/pipeline/cloth_setup.py`); colliders for Archer and Mydei are Saber's scaled, untuned.
- 2026-12-18: P13 Flame Reaver exported (tall hooded figure, silver spikes, staff; 38 clips, 20 skill); look at `docs/research/results/29-flame-reaver/model.png` and its README.
- 2026-12-18: P10 Welt's left hand no longer sits inside his body and Saber's idle blade is clear of her face; `tools/anim/fix_clips.gd` applies `pipeline/<id>/fixes.json` (re-run after any clip re-import).
- 2026-12-18: P11 the floating silver enemy (AML_Minion03_00, placeholder name 'Silver Legion Fighter') is in the game and replaces the box robot in rehearsal; steps are in `docs/pipeline/aml-minion03-journey.md`.
- 2026-12-18: P12 the twin-blade enemy (AML_Minion02_00, placeholder name 'Horned Legion Fighter') is in the game; the colour map came from exporting the whole texture block with no container filter (see `docs/pipeline/aml-minion03-journey.md`).
- 2026-12-18: P16 ranked faults of playing one hero's moves on another body are in `docs/pipeline/shared-moves-faults.md` (worst: arms and hands inside the body, broken two-handed grips, foot slide).
- 2026-12-18: P05 all four heroes have stun start, loop, recover, ready, entrance, victory and heavy-hit moments in their skins; entrance and victory are borrowed (no Star Rail clips exported).
- 2026-12-18: P17 every character has a body profile and one of four body types (small, broad, standard, slim) in `content/body_profiles/`; `import_clip --use-profile` scales arms and hips travel to the target body (off by default). See `docs/pipeline/body-profiles.md`.
- 2026-12-18: P09 Welt's face has a self-running blink and expressions per battle moment (`game/battle/face_player.gd`, `docs/pipeline/face-expressions.md`); not yet hooked into `combatant_view.gd` (5 lines, listed in the doc).
- 2026-12-18 P18: `import_clip --fit-body` fixes foot slide and keeps two-handed grips together when a clip lands on another body; numbers in `content/clip_marks/fit_limits.tres`; how to use it is in `docs/pipeline/fit-body.md`.
- 2026-12-18: P15 session 1: `tools/pipeline.sh hsr <name> [--id] [--from] [--only] [--answer]` runs export, model, bone map, textures and scale; rebuilt Archer's model identically in a scratch id. Steps 6 to 15 are later sessions.
- 2026-12-18: P04 session 1: `tools/workshop.sh` opens the workshop (characters with counts, the model, 17 battle moments with marks, click to play); swapping clips and notes come in session 2.
- 2026-12-18: fixed a Mydei cloth chain that joined two sibling bones (`skirtL_b_01` and `_02`); the validator now rejects any cloth chain whose end bone is outside its root bone's subtree. Those two bones get no cloth physics.
- 2026-12-18: P04 done: in the workshop you can pick a clip for a moment and press Use this clip (one line in the skin), mark a moment Good or Something's wrong with a note (`pipeline/<id>/review.json`), and `tools/pipeline.sh notes` lists open notes. Press F9 or restart to see a swap in a battle.
- 2026-12-18: P15 session 2: `tools/pipeline.sh hsr` also does cloth, clips and moments; replaying Archer's choices gives an identical clip library, and a fresh run guesses 15 of 16 clips identically (report in `docs/pipeline/hsr-guess-report.md`).
- 2026-12-18: P19 shared move library: `content/shared_moves/` lists 83 moves and 5 sets; `tools/anim/apply_move_set.sh <id> <set>` (dry run unless --write) gives a character a whole set, and the workshop has a filter and an Apply whole set button. See `docs/pipeline/shared-moves.md`.
- 2026-12-18: P15 session 3: the hsr command now also does weapon, cloak, hit marks and ready check; rebuilding Archer gives "same result" against the real Archer, report in `docs/pipeline/hsr-rebuild-report.md`.
- 2026-12-18: P15 done: Phainon imported with `tools/pipeline.sh hsr phainon`, no code edits, one question asked. He is not in runs yet (`pending_roster` flag). Weapon grip, three hit marks, faces and 7 clips still need a human look.
- 2026-12-18: P20 done: `tools/pipeline.sh character <file>` takes any humanoid model through 12 steps (about 10 min, 3 questions); proven on a scratch copy of Gintoki. Gaps in `docs/pipeline/character-command.md`.
- 2026-12-18: G05 and G12 done; `--golden` now uses the obsidian arena, Welt/Saber/Archer/Mydei and the two Legion Fighters (owner picked idle camera A). Camera plan: `docs/art/camera-plan.md`.
- 2026-12-18: G13 camera glides (hero drawn alone only on their own turn), G17 sound mix (needs a listen) and G24 damage numbers done; enemy-turn tilt comparison in `docs/art/captures/enemy-tilt-compare.png`, -2 until the owner picks.
- 2026-12-18: P14 Flame Reaver is in the game (icon_check encounter); every body has a floor_offset so soles touch the floor; Welt's face is hooked into the battle.
- 2026-12-18: G14, G15, G16, G18 done: attack and event cameras, Welt light (blue) and heavy (pink), three attacks per small enemy; enemy-turn tilt is -5. Compare strips `docs/art/captures/g14*`, `g15*`, `g16*` wait for the owner.
- 2026-12-18: G21 done: breaking an enemy gives short slow motion and a shatter sound, and it stays down until it recovers.
- 2026-12-18: G25 done: the F10 tuning panel replays the move when you let go of a slider, with a loop toggle and Undo.
- 2026-12-18: G22 done: dead enemies play their death clip and dissolve, and the last kill of a wave is in slow motion.
- 2026-12-19: G44 and G45 done: ultimate reactions wait until it ends; the four ultimates play Star Rail's clips and cameras. Owner: use Star Rail assets and names everywhere; G46 and G47 next.
