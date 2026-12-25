# Madara: where the work stands (2026-12-25, evening)

Owner's design: `pipeline/madara/briefs/Madara_design.md` (owner's file, don't edit). Move plans ("forms"): `pipeline/madara/forms/`.

## Done
- War fan as its own weapon in his right hand (`assets/weapons/madara_gunbai/`), fingers closed. Picture: `trash/madara_weapon/madara_holds_fan.png`.
- Fire can come out of a fighter's mouth: `fire_wall`, `twin_fire_breath`, bench `game/dev/fire_bench.tscn`, tests pass.
- The four forms. Meteor models, meteor picture (`trash/madara_meteor/meteor_model.png`) and the ultimate's sky set.
- 15 voice files and their mouth timings. **Not wired into the game.** Godot has not read them in yet: the first import creates their `.import` files; commit those.
- Basic attack (crouch, fan swung back, flat sweep at chest height): built and connected to his move. **Not content-checked, not filmed in a battle.**

## Left, in this order
1. **Basic attack**: run `tools/heavy.sh tools/anim/move.sh madara build pipeline/madara/forms/Madara_Basic_GunbaiStrike.form.md --pick 5=3` with Linux Godot until it stops exiting 3 (more to do) or 75 (busy); beat 5 must read `Shared_ual2_Sword_Heavy_Combo`. Known from the preview: foot and robe sink up to 18 cm, left arm flings out, left foot slides 21 cm, two swing sounds may stack. Done when: content check clean and the film looks right.
2. **Voice**: `tools/voice/voice.sh madara wire` (dry run: changes `audio.tres`, `subtitles.tres`, his skin), then add the printed `N` rows to each form and wire that move again. Done when: `validate_content` is clean and a filmed move plays its line.
3. **Light** (`Madara_Light_GreatFireAnnihilation`, skill `animate-moves`): first change `content/moves/madara_light.tres` from 2 hits to 3, aimed at all enemies, without raising total damage; rename "Double Cut". Done when: form build passes, film shows three fire bursts from his mouth.
4. **Heavy** (`Madara_Heavy_AshenWarden`): the warrior's five game props **do not exist yet**. Run `tools/godot.sh headless --script res://assets/props/madara_warden/make_warden_props.gd`, then build/wire/watch. Done when: the warrior rises and four blades hit one by one in a film.
5. **Ultimate** (`Madara_Ultimate_TengaiShinsei`, skill `animate-ultimate`, `tools/ult/ult.sh madara ...`): body clip and wiring missing. Fix its two `B | voice` rows first: the files are `madara_fall.wav` and `madara_second_one.wav`. I have not seen the set run in a battle. Done when: the film test passes.

## The Ashen Warden (the thing that attacks for him)
Our own ember-red four-armed spirit warrior, made instead of copying Naruto's giant spirit armour. He only raises his left hand; it rises behind him and strikes with four blades. It is five props at one spot (body, four arms), 5.00 m size, each arm with `appear`, `hover`, `lock` (strike), `held`, `fade`. Model and scripts: `assets/props/madara_warden/`. Picture: `trash/madara_warden/warden_front.png`. `make_warden.py` also writes the joint list `pipeline/madara/work/warden_rig.json` (saved in git on purpose, though `work/` is ignored).

## Voice
- Lines: `pipeline/madara/voice/lines.md`. Files: `assets/audio/madara/voice/`. Mouth timings: `content/audio/mouth/madara.tres`.
- Takes (outside the repo): `~/.cache/gameboy-study-scratch/voice/takes/madara/`; real clips in `.../voice/madara_en/`.
- Picked (qwen take number): pathetic 6, is_that_all 7, burn 22, katon 8, place 8, behold 8, withstand 6, fall 6, second_one 1, disappointing 9, oh 17, not_bad 9, interesting 10, die 10. `hmph` is cut from real clip 301. Nobody has listened.
- `madara_vo_idle` has no idle form to go into.

## His face
The model has no preset face shapes (the sliders that open a mouth or move brows), so mouth and expressions don't move and the forms' `F` rows do nothing. Other heroes got shapes with `tools/anim/face_import.sh`; not tried for him.

## What the ultimate can't do yet
Camera shake before the hit through a form row (the set shakes its own camera instead), music dropping out and coming back, a muffled first impact, a reflection in his eyes. Rows 28-30 of `docs/animation/cinematic-build-list.md`.

## Traps
- After any re-import or new build of his clips, run `pipeline/madara/grip_fingers.gd` again or the fan hand opens.
- `docs/assets.md` once listed voice files that were never made. Check the folder, not the row.
- Heavy programs go through `tools/heavy.sh`; exit 75 means busy, waits can pass 30 minutes. Don't set `HEAVY_MB` for films.
- When `move.sh build`'s 600 s timeout hits, its Godot keeps running. Stop your own leftover one.
- Borrowing a clip renumbers `find`'s list, so a `--pick` number can change meaning.
- Linux tests on a copy: `tools/capture_mirror.sh` leaves out `tests/` and `addons/gdUnit4`; copy them in.

## Questions for the owner
1. A smirk close-up at the end of the basic attack? Left out, basic attacks end fast.
2. Three fire bursts (planned) or one wall of fire as the design says?
3. Is the Ashen Warden good as the heavy's warrior? Show them the picture above.
4. Do the voice lines sound like him? Start with `madara_katon.wav` and `madara_behold.wav`.

Still missing from the design: the fire attack uses a one-hand sign, no camera pan, no burning-ground last shot.
