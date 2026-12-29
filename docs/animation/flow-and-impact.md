# Flow and impact: how a move stops looking like a slideshow

> **Read this first.** Every helper who builds or changes a move reads this page before the shot table, and adds what they learned at the
> bottom before finishing. It exists because of the owner's review of 28 December 2026: Welt's ultimate "still looks like a slide show",
> Archer's heavy "has absolutely no sense of weight or impact". `fluidity.md` is the page for smooth body movement; this one is about the
> whole scene.

## Why the last round failed

The helpers measured how long a body stood still and brought that number down (Madara's ultimate: 5.68 s to 0.72 s). The numbers were right
and the scene still felt dead. A body that sways a few degrees is not an action. So:

- **The probe (`tools/anim/fluid_probe.py`) finds faults. It never proves that a move is good.**
- "It is Star Rail's own clip" is no excuse. Star Rail covers a held pose with the camera, wind, light and cuts. Ours did not. Fix those, and
  leave the clip alone.
- Two stills side by side hide this fault. Only a film at normal speed next to the reference film shows it.

## The six rules

1. **One event, one chain.** Before the shot table, write one line: *he does A, which causes B, which causes C ... which hits the enemy, who
   does D, and he ends in E.* Every shot must be a link in it. A shot that only shows a dramatic picture goes.
2. **Cut at the peak.** A cut happens at the brightest or fastest picture, never after the energy has died. For each cut, write what carries
   over it: a direction, a light, a shape or a limb still moving. Plain black or plain white lasts at most 4 pictures of 60 a second,
   unless the reference holds it longer.
3. **In every shot at least two of three do real work:** the body acts, the camera travels, the effect changes its shape. "Real" means you see
   it at normal speed without looking for it. A slow drift alone does not count. A held picture needs a reason, written in the table.
4. **The weight chain, complete.** Load (the body, or only the energy, gathers) → release (fast) → **something answers the release at once** →
   travel you can follow → contact (a short freeze, the camera kicks) → **the enemy reacts at once** and in the right direction → light and
   dust on the surroundings → an aftermath that fades. For each link write the time. A missing link is the first thing to fix.
   **What answers the release depends on who he is.** Write one line about it before the shot table: is this move hard for him? A brawler or
   a beginner may be thrown back by his own blow. A calm master (Archer, Welt, Madara) is not: no shaking arms, no body thrown back, no
   sliding foot, no brace. His power shows in the camera, the light, the coat, the ground and the enemy. When Star Rail or the source
   anime shows the move, its body wins over this page and over any advice to "add recoil".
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

**Madara's ultimate, rebuilt (29 December).** Film: `reports/morning/2026-12-29/madara_ultimate.mp4`; table and scripts: `pipeline/madara/ultimate/`.
- **Keep one list of shots (name, start, end) and derive everything from it:** scenery, cameras, cues, sounds (`SHOTS` in `make_set.py`). Making one shot 0.6 s longer was then one edit. The second a number was typed twice, a shot showed bare rock or an empty arena for a few pictures.
- **Huge = it never fits the picture, and something small stands under it.** A ball seen whole looks like a ball, however many metres it is. Let the camera tilt up slower than the eye wants, and keep columns or people at the bottom edge as long as possible.
- **Heavy = slow, then stopped.** The rock sinks at an even pace, hardly slows down when it touches, sinks on for half a second and hangs while dust pours off. A fast fall made it look like a football.
- **Look from both sides of a blow:** close on the seam where the two things touch (dust squeezed out, cracks), then cut far away for the break. In the far shot dark blocks need pale dust standing *between* the two rocks, or they are grey on grey (`CrownSeam` in `make_set.py`).
- **Anime dust is a flat drawing:** two greys, torn tongues, dark crumbs, hard edges (`drawn_crown.gdshader`). Several plates about as high as they are wide look drawn; one very wide plate, or a heap of round puffs, looks like camouflage cloth.
- **Try scenery and cameras in a bench scene** (`game/dev/tengai_bench.tscn`: 12 moments in one sheet, 1 minute), and only then film. A shader value animated with whole numbers (`0` instead of `0.0`) is ignored without any error: dust that never grows, cracks that never come.

**Welt's ultimate, run 2 (29 December).** Film and sheet: `reports/morning/2026-12-29/welt_ultimate_final*`.
- **Give the blow its own effect schedule with scope LAST_HIT, and draw its strongest picture at age 0.** Number, white enemy, freeze and blast then fall on the same picture, and the freeze holds the drawing instead of an empty arena. Such a schedule can't start before the hit: the dark moment before the blow stays in the opening's schedule.
- **A blast is several drawings, not one shape that grows:** black with a white burst (2 pictures), torn shards on flat magenta, lightning, then only black ribbons and crystals. Switch between them hard; a soft mix gave see-through grey spikes (`welt_blast_plate.gdshader`).
- **End close, then a blink of black (about 0.4 s) hides the way home:** hero, enemy and camera jump back under it (`out_at` and `back_at` in the same file). Before that the shot fell apart into him turning round and a wide view.
- **Try full-screen drawings outside the game first:** a tiny Godot project with a still from the film behind the shader gives a sheet in a minute instead of a film in 4 or more. Shader colours are linear, so a dark background is about a fifth of the number you expect.
- **Search the film's log for `SHADER ERROR` and `Cannot open file` too.** In run 1 the blast's shader had a typo and never drew at all, and nobody noticed. After joining main run `tools/godot.sh import` once, or new sounds are silent.
- **Never leave a last tuning unseen.** The one made before the PC went down had turned him flat red. Dim the shot's lights and keep them nearly neutral; let the coloured edge light and the effect bring the colour. A weapon that must glow needs a thin additive tube around it (`shell` in `welt_ult_cane_red_look.tres`): a row of glow pictures alone is cut into pieces by the weapon itself.

**Archer's heavy, run 2 (29 December).** Film: `reports/morning/2026-12-29/archer_heavy_calm.mp4`; table: `pipeline/archer/heavy/shot-table.md`.
- **Weight must fit the character.** We gave him shaking arms, a thrown-back trunk and a sliding foot. The owner: "looks like he's exerting
  himself way too much! this should feel like a routine for a guardian such as himself". The calm body makes the blast look bigger: he
  doesn't even blink at it.
- **Write down what the body does in the reference, picture by picture, before you touch a clip.** He stands completely still for 1.15 s in Star
  Rail too. A still body is no fault when the light, the lens and the coat work; the fault was our dead camera.
- **Look through all clips of the hero for the missing piece before posing it.** The hands overhead were in his technique's clip
  (`Ani_MazeSkill01`), not in the skill's. Join two clips on a camera cut (`pipeline/archer/heavy/overlay_clip.gd`, `PARTS` in `build.py`).
- **A new clip needs its camera checked again.** He turns 37 degrees to the side in the technique's clip, so the old camera in front of him
  filmed the back of the bow. Measure where the head points, then stand where the reference's camera stands.
- After the release let the real clip run at its own speed. Slowing it down to "hold" a pose is what makes a body look strained or frozen.

**Welt's ultimate, run 1 (29 December).** Film and sheets: `reports/morning/2026-12-29/welt_ultimate_run1_*`; what is still wrong: `pipeline/welt/ultimate/shot-table.md`.
- **Measure when the body moves, per clip, before the shot table.** His one long clip stood still from 1.4 to 3.8 s and did its thrust just after the cut, so nobody ever saw it. One short clip per shot, started on the beat, fixed that. A second `clip` cue for the same clip with another `amount` changes only its pace: slow on the best pose, fast on the release.
- **Keep all times in one small script** (`pipeline/welt/ultimate/build.py` writes the timeline, effect schedules and cameras). Moving a cut is then one number. Tie an effect of the hit to the hit (scope LAST_HIT), not to the start of the move: in our film the number came 0.15 s before the blast.
- **Leave the template's extras out of a hand-made ultimate:** `overlay`, `burst` and `vfx` cues drew blue lines and a round icon over it, and the shared hit spark draws a gold diamond on the enemy until the move's style (`content/presentation/styles/`) says `element_spark = false`. A `clip_cameras` line in the skin silently takes the camera away from your camera moves.
- **Light for any hero:** `welt_silhouette_plate.gdshader` reads the depth picture (how far each point is). It makes the hero a dark figure with a coloured edge, darkens the arena 3 pictures before the blow, then throws the blast's colour on ground, enemy and hero. Copy it for Madara or Archer.
- **Slow processor route:** `CAPTURE_GPU=0 CAPTURE_RES=640x360 tools/move_video.sh ...` films a whole 12 s move in about 4 minutes, plus the waiting line. The film file still plays at true speed, so judge timing, cuts and light from it as usual. Don't judge smoothness finer than 30 pictures a second, or sharpness. Read one sheet at 0.15 s steps, then every single picture around each hit and cut: only that shows a blow that comes too early.
- **Put ours beside the reference at matching moments, not equal seconds** (`pipeline/welt/ultimate/sheet.py pair`). It showed at once what the single sheets hid: colours too pale, arena too bright, camera too far away at the end.
