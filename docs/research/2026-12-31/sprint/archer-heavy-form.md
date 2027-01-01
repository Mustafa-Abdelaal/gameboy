# Archer's heavy as one big hit: what the new move form says and why

> **Read this first**
> What this is: notes for the move form `pipeline/archer/forms/Heavy_one_big_hit.form.md` (a "move form" is the filled-in sheet a builder follows: body clips, camera, effects, sounds, timing).
> Verdict: his body is already the calm Star Rail shot. Going to one hit is a small change (two numbers and a text); the form adds effects for "energy loads, fires, lands, settles".
> Next step: give the form to a Sonnet builder in a helper work folder. It needs Godot for the films and tests.

Written 31 December 2026, 23:46 to 23:55, from reading files only. Nothing was run: no form checker, no Godot, no film.

## What I chose, ranked by how much it gains

1. **Keep his body exactly as it is.** The present heavy already plays Star Rail's own two clips, only re-timed, with nothing on top but a one-degree breath (`pipeline/archer/heavy/build.py:27`: "body: Star Rail's own clips, only re-timed ... Nothing is laid on top but a breath"). The straining version the owner disliked is gone (`pipeline/archer/heavy/shot-table.md`, "Tried and turned down": "don't bring it back"). So the form's body rows describe today's build. Size: none.
2. **One hit = the arrow going into the enemy** (second 2.78, frame 0 of the form). The blast 18 frames later is the aftermath of that same hit, not a second hit. Why: the freeze (hit-stop: the picture holds still for a few frames so the blow feels solid) is already there (`build.py:246`: `(C, "hitstop", 3, "amount = 0.35\nframes = 8")`), and the enemy is thrown by the blast right after. Size: small. Needs Godot to check.
3. **The change itself is two numbers and a text.**
   - `content/moves/archer_heavy.tres:11` `hits = 3` becomes 1; line 21 `description = "Three hits on the picked enemy."` gets new words. The damage total (`multiplier = 1.56`) stays.
   - `pipeline/archer/heavy/build.py:237` `HITS = 3` becomes 1, then `python3 pipeline/archer/heavy/build.py` writes the game files.
   - Today the three hits land one frame apart and show one number already (`build.py:249`: "the three hits read as one blow: one number, their sum"), so the player will mostly notice that one shield layer is taken instead of three. Say that to the owner: **each hit takes one shield layer, so one hit breaks shields slower than three did.**
4. **Effects for load, fire, land, settle**, all from presets that exist in `content/presentation/fx_presets/`: load = `charge_gather` (red, then blue) + `mote_gather` + `bolt_small` on the arrowhead; fire = `glint_snap` at the bow + `dust_puff` at his feet + `air_streaks` behind the arrow; land = `hit_burst` + `spark_shower_snap` on the enemy's chest; settle = `ground_crack`, `aftermath_smoke`, `ember_drift`. The move also has its own hand-made charge, beam, burst, dome and dust scenes (`build.py:165-172`), so the builder adds a preset only where the film shows that moment empty. Size: medium. Needs Godot.

## Which of his Star Rail clips exist, and which I picked

The list is `pipeline/archer/clips_all.md` (31 battle clips, about 50 story clips). For a bow shot:

| Clip | What it is | Picked? |
|---|---|---|
| `Ani_Skill02_C01` | Star Rail's close-up clip: hands overhead, the one smooth pull | yes, frames -167 to -107 (as today) |
| `Ani_Skill02` | the aim, the release with one hand, standing relaxed after | yes, from -107 (as today) |
| `Ani_Skill02_C01toC02` | short way into the aim without a close-up | no; could serve a shorter repeat version later |
| `Ani_Skill02_AttackLoop_Ready`, `_StartReady`, `Ani_Skill02_Ready_Loop`, `Ani_Skill02toStandby` | his repeated-shot loop and the way home | no; not imported except the last. Not looked at |
| `Ani_MazeSkill01` | the technique's clip | no: turned down before (bent arm over the head, other legs) |
| `Ani_Skill01`, `Ani_PassiveSkill`, `Ani_Skill03` | sword moves, the light attack, the ultimate | no: not a bow shot |

## What the builder must look at

- **The cue scopes in `build.py:228-250`.** Each cue belongs to "the first hit" (scope 3) or "the last hit" (scope 2). With one hit these are the same hit. Check in the written timeline that the blast's sound, shake and throw still come 18 frames after the hit, and that there is one freeze. This is the one place the change can go wrong.
- **`tests/unit/battle/test_archer_heavy.gd`** (line 3 says "its three hits read as one blow"; line 40 tests one number). Update, don't delete.
- **Before pictures first.** The form lists six `_before` / `_after` pairs. The body row of the strip must be identical in both.
- **Hit sparks must come off the enemy's chest**, not from the air in front of it.

## What the form cannot hold

- The move is 4.55 s with seven camera shots; a normal heavy form allows 2 to 4 s and four camera rows. By the describe-move skill's own test this is an "ultimate-sized" move. The owner approved it as his heavy, so I kept it and wrote the camera as four summary rows; the real camera stays in `build.py`. The form checker will warn or fail on this.

## Not done here

- Archer's swapped button pictures (queue row G8): `content/moves/archer_heavy.tres:6` loads `assets/icons/hsr/skills/archer/light.png` for the HEAVY. That looks like the swap. Not fixed: outside this job.
- The beam's square back edge and the face size (queue row GW6).

## Not checked

- `tools/anim/move.sh archer form` and `find` were not run on the form; rows may use a word the checker rejects (the `T`, `W` rows and `stagger`, `launch` verbs were written from memory of other forms, not from the full word list).
- `hero.json` for Archer: no such file was seen in `pipeline/archer/`; `acting_hand` and `face_can_show` were not confirmed.
- `docs/animation/flow-and-impact.md`, `timing.md`, `two-bodies.md` and most of `docs/plans/hit-weight-effects.md` were not read (time).
- Whether each preset takes the palette and size words I gave it, and how each looks. No picture was opened.
- `pipeline/archer/light/build.py` (the light attack's energy effects being built tonight) was not read; its way of adding the loading effects should be copied if it differs.
- Where the three hits' damage lands in the rules code, and any text or test elsewhere that says "three hits" (only `tests/unit/battle/test_archer_heavy.gd` was found).
- The reference film was not watched; all Star Rail timings come from `pipeline/archer/heavy/shot-table.md`.
