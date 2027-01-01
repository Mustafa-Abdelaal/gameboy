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

## How a move is reviewed

For every important move the builder makes four things (`docs/plans/motion-layers.md`):

1. A **clean film** at normal speed, no debug text.
2. A **contact sheet**: one picture with the key moments side by side (wind-up, peak, each hit, follow-through, last pose).
3. A **plain film**: same move, a still camera, no effects, so the body can be judged alone.
4. A **short written check**: does the chest lead, do the shoulders join in, does the head move naturally on the spine, do hair and cloth
   lag and settle (swing after the body and come to rest), is anything passing through the body or snapping.

One command makes the first three (1 to 2 minutes a move on the graphics card):

`HEAVY_WAIT=3000 tools/heavy.sh tools/move_video_review.sh /abs/out/dir madara light`

Before you change a move, run it and keep the files. After the change, run it into another folder, then join the two (no Godot):

`tools/move_sheet.sh compare before/madara_light_plain.mp4 after/madara_light_plain.mp4 before_after.mp4`

Details: "Reviewing a move" in `docs/testing.md`.

## What each move taught us (add yours on top, at most 6 lines a move)

### Every hit: the body that is hit moves like a thing that was struck (1 January)
- All numbers are in `content/presentation/feedback.tres`. A push reads as a blow when half the way is covered in the first 2 to 3 frames and the rest is a slide (`push_drag`), and the way back is a spring that swings past its place (`push_overshoot`), not an even walk.
- An ultimate must push further than a heavy attack. It was 0.3 m against 0.5 m before, so the biggest move felt the softest.
- Only the last blow of a move pushes in full (`early_blow_share` for the ones before it); a flurry of full pushes looks like shaking.
- A target that a move's own timeline already throws takes a small share on top (`on_path_share`), or it lands beside its mark.

### Archer, light: a hit flash that keeps the enemy visible, and a loading light that shows (1 January)
- A flash in FRONT of the target hides it. Put the big soft glow and the wide ribbons BEHIND: `view_push` (metres toward the lens, minus is behind) -0.8 on the 3 to 3.2 m star burst and -1.2 on the 15 to 18 m wash, ribbons and spikes at z -0.6 and -0.7.
- Size and time that still read: the flash layers live 0.17 to 0.2 s, their paint-over value (`cover`, 0 only adds light, 1 hides what is under it) is 0.45 instead of 0.7 to 0.8, and the white tint on the target itself is 0.3 instead of 0.45.
- A coloured stage lamp is capped on a face close-up (toon shaders), so raising it alone does little there. Add soft glow cards on the head: `fx_presets/load_glow.tres`, three of them 0.45 to 1.1 m, starting 0.14 s apart, at 0.3 of the palette's middle brightness. In stills 0.1 s apart the face turns bluer at each one.
- A throw burst seen from far off needs `release_burst` at size L with its layers lasting 0.1 to 0.4 s. Dots 0.095 m wide after the hit still cannot be told from glass chips at that distance.

### Archer, light: a recorded camera very close to the face (31 December)
- The importer's `--no-root-motion` takes out the hips' slide. With the lens 1 m away, 0.3 m of it puts the face out of the picture. Put it back as `body_offsets` on the camera track (`travel()` in `pipeline/archer/light/build.py`).
- Thrown things seen by a far recorded camera hang on the camera, not on a path to the enemy: that distance changes with the place he stands in.
- Copies of a spinning blade 17 degrees apart read as petals; 7 degrees apart they read as one smear.
- At a cut, bring the enemy back two frames early and start the flying sword's path before it, or the first picture is empty and unlit.

### In-between movement by code, tried on a plain punch on the test mannequin (31 December)
- Easing into every key makes closely typed keys stop and go. Slow down only at a rest or a turning point; pass straight through the rest.
- Same key poses, old way against `"motion": true` (`tools/anim/motion_demo.gd`): the wrist's way from wind-back to hit grew from 1.23 to 1.48 times the straight line, because it now goes round the shoulder. Still strips on Welt, made with the chest on time: the two look almost the same, only the arm between wind-up and hit takes another path; no film was looked at.
- A word on a key shapes the change INTO it. `heavy` on the blow, `drift` on the wind-back before it, nothing on the keys in between.
- A hand-set lateness per body part and this tool's `order_frames` do the same job: use one, never both.

### Archer, heavy: the close-up from Star Rail's own clip (31 December)

- **Star Rail keeps a close-up as a clip of its own** (names ending in `_C01`, `_C02`: one clip a camera shot). Look for those before borrowing
  another move's clip. Ours had 6 of 17 joint measures clearly off with the borrowed clip, none with the right one.
- **Place a face camera by numbers, not by guess.** His face points 30 to 42 degrees to his right while he draws, so a camera straight in front
  films the back of the bow. `pipeline/archer/heavy/joints.gd` writes the joints; work out where they land in the picture first.
- **When the body changes clip at a camera cut, put the cut between two pictures.** With the cut on a picture, the film showed the
  new pose through the old camera once: one key a picture lets him slide into the new clip before the cut, and rounding puts body and
  camera on different sides of it. Fix: old pose held up to the cut, new pose at it (`overlay_clip.gd`), cut half a picture early
  (`WIDE` and `CAMERA_FPS` in his `build.py`).

### Acheron, ultimate from the game's own clips (31 December)
- With `hits_in_turn`, the first blow lands when the **last opening cue** is over, not at `contact_frame` (that number is waited for only with a prop, set or companion). Put an opening cue (a sound, a shake) at frame 0, or the damage comes early: hers came 0.75 s before the cut.
- The clip's hit marks are not read in this mode: `contact_frame` and `fallback_hit_gap_frames` carry the times of the cuts (`tools/anim/detect_hits.sh`).
- A hit-stop (a very short freeze on a hit) pushes the rest of her clip later. `amount = 1.0` on the earlier hits holds only the enemies, so the next cut stays on time; the full stop is for the last hit.
- Some Star Rail ultimates jump 6 m up between two parts, for a scene of their own. Print the hip height over the joined clip, and cut before the jump (`pipeline/acheron/joins.json`).

### Alice, hand in the hip ornament and braids like wings (31 December)
- The idle was clean; the fault was the "same" arm pose typed by hand into the move recipes. `pipeline/alice/arm_off_hip.gd` moves only the frames that are too deep (at most 6 cm, eased over 0.15 s), wrist bend unchanged. Run it again after rebuilding one of her moves.
- Turning the forearm while keeping the hand's angle bends the wrist (61 degrees on her light). Let the hand go with the forearm.
- Long hair that sticks out standing: the springs' stiffness holds the model's own shape. Lower it and raise gravity (braids: 2.2 / 0.12 to 1.0 / 1.3; they went from 30 to 10 degrees off straight down, and swing less).

### Welt and Archer, run-in entrance (30 December)
- The stock jog is really a fast run (about 5 m/s, feet on the floor for 0.1 s, hips bobbing 23 cm). For a calm hero take only the upper body, a third of the bob and the leg shapes; plan the footsteps from your own speed (`pipeline/welt/run_in.json`).
- Feet do not slide when each planted foot is pinned to one floor spot and the leg is solved to reach it (`pipeline/welt/run_in.gd`, 0.4 cm at most).
- A clip that starts away from the hero's spot must be cut to, not faded in, or the hero visibly slides back (`CombatantView.cut_to_clip`). Start it on the camera's cut to the party.

**Alice's stun from Saber's clips (30 December).** Film: `reports/morning/2026-12-31/alice_stun/`; redo: `pipeline/alice/stun/build.sh`.
- A woman's Star Rail clips fit her well, but the **recovery ends in the source hero's battle stance** (Saber holds her sword arm straight out). Ease its end into our hero's own idle pose, arms first (`pipeline/alice/stun/finish.gd`).
- Saber's model already has our bone names: import its exported clips with `--source-profile saber` and **no** `--bonemap`.
- No enemy can stun a hero yet. `pipeline/alice/stun/film.gd` films it in a real battle by calling `begin_stagger()` and `end_stagger()`; judge jumps from the pictures, not from bone positions (those miss the game's smoothing).

### Breath in a held pose (all heroes)
- A pose that stands dead still for half a second or more can get a breath without touching the clip: one row in `content/presentation/breath.tres`. Find the pose with `pipeline/breath/measure.gd`.
- Don't add it to a clip that already breathes, or to one that never stops moving: two breaths at different speeds look like trembling.

### Alice, ultimate (last line)
- A spoken line needs the air: a sound that starts on the same frame covers it, even with the music turned down. Film with sound and compare the line's level with what plays under it; aim for 6 dB or more on the syllables.

Write only what the next hero can use: what was tried, what it did to the picture, the setting or file that did it.

**Sonic's waiting clips (30 December).** `pipeline/sonic/make_idles.gd` writes both from the rest pose.
- **A big head and huge gloves break human arm poses:** wrists at chest height put the gloves over his face. Aim the wrists low and by the other arm's elbow, hands turned back, fingers curled hard.
- **Poses written as body directions and shares of hip height** move to any skin on the same skeleton unchanged.

**Shirou's light, round two (30 December): from "it works" to one flowing move.** Same scripts.
- **A camera that looks up at a tall boss sinks under the ground.** The rig pulls it 1.5 times as far from the point it looks at, downward too: grass floats and the floor is gone. Work out the key's height as `look - (look - metres) / 1.5` (`low()` in the build script).
- **Two crossing blades only draw an X from behind (or in front of) the hero.** From the side they are one line. Freeze ON the crossed pose, hands above the shoulders, and open the arms only after the freeze.
- **A dash needs steps, not a glide:** foot tables in metres from the body for the flights and in metres of ground for the landings, with 0.1 m of `up` in each flight. Let the last landing foot be the one the first cut turns over.
- **No stall between two cuts:** the first cut's turn swings the other foot forward; when it lands the chest unwinds over it. Something always travels.
- **A weapon the skin always carries is hidden with the `blade` cue `bare`** at frame 0; `leave` when he is home.
- **Keep the move's camera until a few frames after the cut home** (last key at home + 4, `idle` shot the same frame): its keys hang on the body, so the picture cuts home with him. Ending earlier leaves an empty picture.
- **A camera's `shake` amount is squared:** under 1.5 on tier `light` nothing is seen. 2.0 for a small cut, 2.4 on `heavy` plus a `jolt` for the last one.

**Shirou's light, Kanshou and Bakuya (30 December): three cuts with two blades.** Scripts: `pipeline/shirou/light/build.py` (data) and `two_blades.gd` (clip).
- **A big enemy's own weapon can hang in front of the hero.** The flame_reaver's sword swings to the hero's right side, more so with a `brace` cue. Do not flip the camera: swing it past the hero during the leap and film the cuts from 0.5 to 0.9 m BEHIND him, still at his side. The weapon then hangs beyond him.
- **Ready-made hit sparks sit at 72% of the enemy's height,** on a 4 m boss that is above the picture. For blades use a small scene of your own with `attach = 1` and an offset at the height of the cut (`cut_spark`).
- **A white weapon looks black from its shaded side** with the traced-weapon shader: give its look a light `shade_color`. And no coloured lamp in the hand: `glint_snap` painted his whole suit green (`trace_flash` is the same star without the lamp).
- **Keying two blades straight on the idle works without `move.sh try`:** give the hand's way and the blade's way per frame, let the blade trail the arm by about 45 degrees and stop the wrist at 54 degrees; asking for more bent it to 110.
- **A camera move must also be listed in `content/presentation/camera/camera_rig.tres`,** or the cue is skipped with only a warning. A crit's black and white drawing hides a drawn X: `no_impact_drawing = true` in the timeline.

**Jotaro's ultimate, The World (30 December): stopped time, a stand that fights, one script.** `pipeline/jotaro/ultimate/build.py` writes all of it but the clips.
- **A companion's lines keep time only in a timeline of 30 a second** (`fps = 30`). At 60 his punches drift away from the sounds and the content check complains.
- **Stopped time freezes an effect 0.12 s after its start.** A burst that lives 0.15 s hangs there almost gone, so the watcher sees one hit where eight landed; give it about 3 times the life. And it is made for the far battle camera, so 3 m away it covers the fists. A ready-made (preset) entry ignores the entry's `scale` and `start`: make a small copy of the preset (`near_burst()` in the script) and write the moment as `at = contact+20`, or all of them fire on the first hit.
- **What hangs must be let go in one frame:** the `world_stop` end, the camera cut, the white flash, the throw and one number with the sum (`number` cue named `one`; nine separate numbers lay on top of each other).
- **A fist aimed from the chest turns with the chest,** so a punch with a twisted chest goes past the enemy. Turn the target back by the same angle (`out_at()` in `pipeline/star_platinum/recipes/make_the_world.py`). The same for a hand at the head in a turned stance.
- **A ring, a negative and a white flash over the whole picture** are one plate on a CanvasLayer at layer -1 (`assets/effects/jotaro/world.gdshader`): over the 3D, under the bars and words.
- **When the stock shot after the hit is empty, look at where everybody is.** Hero and thrown enemy stand 13 m apart: one side view can't hold both. Look past the hero to the enemy, then cut to the hero.
- **A barrage needs the camera to be hit too (round two).** Every fist throws it for one frame (0.25 to 0.4 m nearer, 1 to 2 degrees of tilt, 3 to 6 cm up or down, sides in turn, a little more each time) and it is half way back before the next. Work out `look_ahead` from the distance and the lens (`side_view()` in the script) and the enemy stays on one place of the picture through all of it. Spread the bursts sideways as well as up, or eight hits read as one column.
- **A number of the last hit can stand on the hero for one frame after a cut:** it looks where the camera was one frame ago. Whip the camera from the enemy to the hero in the last 8 frames and land in the next shot's framing, so the number is already behind the camera and the cut is not seen.
- **A white hero under a white cap** burns out with any lamp near his head (energy 1 to 2 is a lot at 0.6 m), and his eyes only show from below the brim: put the camera half a metre lower than his head.

**Mash's heavy, Guardian's Protection (29 December): a calm move for the whole party.** One script writes it: `pipeline/mash/heavy/build.py`.
- **Something that reaches each hero in turn:** an fx_schedule entry with `attach = 9` (each ally); its sound sits in the same scene. If it ends in a lasting shield mark, use `game/battle/mark_arrival.gd`: it hides the mark until the big line has shrunk onto it, so nobody ever wears two shapes.
- **Tall and calm comes from the idle, not from a block stance.** Every stock block stance is a crouch, also when it is lifted. Take the idle, let a weight list raise the hips 4 cm, and lay the feet of one step on it with `pipeline/mash/heavy/step.gd` (the timeline's `path` cue carries the body).
- **A big weapon:** never steer it through a hold with another `roll` (it tumbles). Stand it 0.65 m ahead of her and turn it (`yaw` 86) so the camera sees its face and still sees her beside it; turn her head 20 to 30 degrees to the camera.
- **The words of a status start after the last cue BEFORE the `number` cue,** not at the number cue. Put a real cue (a `face`) where the first word must come, and let the camera be far out by then: a word born in a close picture is pushed down and later hangs in front of the face.

**Mash's ultimate, Lord Camelot (29 December): a hero alone in scenery of its own.** Shot table: `pipeline/mash/ultimate/shot-table.md`; one script writes everything: `pipeline/mash/ultimate/build.py`.
- **Film it with four heroes before you polish.** Alone it looked right; with four, the others stood in her pictures and the camera looked at the gate from the side. `pipeline/mash/film_party.gd` films the real battle; a `hide` cue with `allies = true` empties the picture, `along_body = true` on the camera move keeps it on the hero's own line.
- **Look at the stance from both sides before choosing the camera side.** A fighting stance turns the chest away from one side: from there you see a back, and no head turn saves it. Film from the open side, even if the reference is the other way round.
- **Big scenery goes up in the hero's own place and the camera flies out through it backward:** no floor to match, nobody in the way, gone behind the white. An `fx_schedule` with `hide_arena = true` frees it by itself.
- **White stone turns orange in the desert light and burns out under bloom:** give the ultimate its own light (`content/lighting/mash_ultimate.tres`) and keep the stone's colour a middle grey.
- **A heavy landing is five things in order:** hang, a fall of about 5 frames, a dead stop with the picture frozen for 0.14 s and one kick, dust and chips, and only then her body dropping. Let the dust jump out for 2 frames before the freeze; frozen dust that has not left yet shows nothing. Its deep sound must be short (gone in 0.4 s): a long rumble made the next beat louder than the hit.
- **White in the freeze hides the hit.** A flash of 2 frames, then almost none: the dark shield and dark chips on the white pool are what reads.
- **The body and the weapon run up to two film frames behind the camera at a cut.** Change pose and `steer` 0.034 s before the camera key, or the old pose flashes up in the new picture.
- **Statuses and their words wait for the last cue of the move.** Put one harmless cue (a small `gust`) at the moment the battle can be seen, or the green word shows over the white.
- **Noise in a shader without `sin()`:** the usual `fract(sin(dot))` cut straight lines into the dust; the version in `assets/effects/mash/camelot/dust.gdshader` does not.

**Madara's basic (29 December): one blow with a flat fan as big as he is.** One script writes it: `pipeline/madara/basic/build.py`.
- **Feet slide although the clip's own feet stand still? Look at `motion_scale`.** The game shrinks every hip movement by that skeleton setting (0.87 on Madara), the legs then pull the feet along: up to 8 cm. In a self-made clip divide the hips' way from the idle by it (`_build_strike` in `pipeline/madara/make_basic.gd`); the slide fell under 1 cm.
- **A flat weapon swung edge first is a stick on screen.** Lead with its broad side and it reads in every picture: `steer` it through holds in `content/presentation/weapon_holds/madara.tres` (`sweep_far`, `sweep_side`, `sweep_hit`).
- **A smile needs a silent mouth.** While a voice line plays, the mouth talks over the smirk. Say the line in the opening close-up and smile after it; a breath at the end of a file still moves the lips, so set it to 0 in the list in `content/audio/mouth/` (the list must keep the length of the sound, or the content check fails). The subtitle stays up as long as the sound file; `metadata/shown_seconds` on that line in `content/audio/subtitles/<hero>.tres` takes it down after the words.
- **Two camera keys on the same frame are a hard cut** inside one camera move. Face and camera cues after the hit need the scope "first enemy", counted from the hit, or they never play. Send the enemy home (`home cut`) on that same frame: walking back, he passed right in front of the close-up.
- **A shut mouth can vanish in a close-up.** A model without a drawn mouth line keeps only specks of its outline, so no smirk shows, however strong the shape. Lay a thin dark strip along the upper lip that moves with every face shape (`mouth_line` in `pipeline/madara/make_face.py`).
- **A face close-up follows the head, not the body.** `from_head = true` in the camera key keeps the face still while he moves; `screen_place` moves it out from under the labels, fov 15 to 13 makes the mouth big enough to read in half a second.

**Mash's basic and light, round two (29 December): the same blows, heavier.** Same script, `pipeline/mash/basic_light/build.py`.
- **A dark weapon in its plain material turns flat blue outdoors: it only mirrors the sky.** Give the weapon scene its own toon preset (`toon_weapon.gd` with `content/presentation/toon/mash_shield_toon.tres`; pictures made by `pipeline/mash/shield_look.py`). No shared shader or light changes.
- **Tip the enemy, then freeze.** `spin 0.055` in the first row of his `path`, then a freeze of 7 frames: the freeze shows him bent, not standing. Small numbers do it; 0.1 would be 36 degrees.
- **When a freeze gets longer, the gap to the next hit must too.** Numbers, flashes and freezes count film frames, her body does not: a freeze of 5 frames put the second hit 5 frames before the shield arrived. Gap = her own frames + the freeze; move `hide`, `show` and the cut home along with it.
- **A following camera hides a leap.** Drop the camera to 0.8 m at the top of the arc and lift it again at the landing; then the ground and her shadow fall away.
- **No standing around at home:** let her arrive in a crouch and rise into the idle (a last row of the `_weight` recipe and `free in_out` on the weapon). For a film without the guard-break shot, use `--enemyhp=900`.

**Shirou's pipe (29 December, two rounds): a blunt hit with both hands.** Shot table: `pipeline/shirou/basic/shot-table.md`; the poses: `pipeline/shirou/basic/two_hands.gd`.
- **A blunt weapon must stop ON the body.** With the full swing at full speed the pipe was through the enemy and on his other side in one picture: a sword cut. Freeze 7 frames on the touch, then let the weapon spring back off him instead of passing through.
- **For two hands on one weapon, key the weapon first** (its place and direction seen from the chest), then put both hands on it. Search the roll of each hand and the swing of each elbow that bend the wrist least, smooth over 9 pictures, or a hand flips.
- **Whole-body order:** sink, front knee up, front foot lands 4 frames before the hit, then hips, shoulders and arms, each 1 to 2 frames after the last. After the hit: thrown back, one step of the rear foot to catch it. Lay the weapon back AWAY from the enemy in the wait; held upright it looks like standing still.
- **Camera after the hit: stay with the hero.** A target that follows the thrown enemy's body pulls the hero out of the picture (`run_side_kick.tres` aims at the place between them).
- **No `hide` and `show` for the way home.** Put "home cut" and the camera's `idle` on the same picture (the freeze holds the path, not the camera, so write the camera cue that many frames later). Between `hide` and `show` the battle view showed his place empty.
- **A strong hit colour paints the hero too:** use an effect without a lamp (`hit_blunt_unlit`). Effects aim at 72% of the enemy's height, so on a boss use `on` "floor" with an `offset` of 1.1 m up.
- **Numbers in a `path` line count from the path's own start, not from the hit,** and the freeze holds the path up too. Put "home cut" about 4 frames before the `show` cue, or he is seen standing at the enemy in the battle view.
- **`glint` and `glint_snap` sit in the hero's hand, before the hit.** For the enemy's body use `hit_blunt`; `hit_burst` is a big magic burst and its lamp colours the hero too.
- **A slowed stock wind-up reads as standing still.** Keep turning through the whole wait: hips to 30 degrees and chest to 20 more, body 17 cm down and 20 cm back, head turned against it. The weight layer does it without touching the times.
- **The same trail in another colour is another weapon.** The `steel` colours are bright blue and look like a sword; grey `iron` looks like plain metal.

**Mash's basic and light (29 December): a shield bigger than its hero.** One script writes both: `pipeline/mash/basic_light/build.py`.
- **A big weapon hides its hero from the side.** Wind up with it BEHIND her (long end to the rear), and she is in full view until the blow; the hit then turns its broad face to the enemy. Where it must point at the enemy, hold it lower and raise the camera to 1.55 m.
- **Planted feet and a slow sink before the blow** (hips 0.13 m down over 0.5 s, shoulders turned 40 degrees away, then all of it through in 0.18 s) gave more weight than any effect. The turns are laid over the clip as a `_weight` recipe.
- **Effects and `hide`/`show` do not wait for a hit's freeze; body, path and `steer` do.** After a freeze of n frames write the first group n later, or rings and trails run ahead of the weapon.
- **A light trail needs its own small shape.** The ready-made blade trail became a huge blue wave on a shield; a thin crescent 0.3 s long (`assets/effects/mash/sweep_arc.tscn`) shows the swing and leaves nothing behind.
- **Pick the film's enemy by weakness.** A two-hit move on an enemy weak to it breaks its guard, and the shared "Weakness Break" shot covers the second hit.

**Flame Reaver's drop, round two (29 December): how a landing gets heavy.** Same script; the shaders are `assets/effects/flame_reaver/drop_*.gdshader`.
- **Nobody sees a small fast shake under a white glow.** Let the camera jump once on the picture of the blow (0.5 m of look height, 7 degrees of roll), stop the whole world there for 0.2 s (`speed` cue 0.15, 1 frame), then three slow swings, each smaller. All of it as camera rows, not as a `shake`.
- **Put the burst BEHIND the fighters.** A sheet turned to the camera and pushed 2 m away from it (`behind` in `drop_burst.gdshader`) can fill the picture and hides nobody. Streaks of noise along the ray look like Star Rail; even spikes look like a comic.
- **Big arcs are bands drawn for one camera.** Give the middle line in metres right, up and near as that camera sees it (`picture()` and `ribbon()`), with 8 rows across, or the lines inside come out as saw teeth.
- **An area move: `marked_only` on a cue** throws only the hero the move was aimed at; the others get a short push with a stop in it.
- **Noise that tears along straight lines on a big sheet** is the shared `gfx_noise`; `drop_noise.gdshaderinc` counts in whole numbers and does not.
- **Stones: small, many, fast.** Big ones (0.7 m) with little speed lie in a heap of flat pyramids round his feet and hide the bent knees. At most 0.34 m, thrown at 17 m/s.

**Madara's heavy, run 2 (29 December): the weight.** Same plan file, "Shot table of run 2".
- **Throw the enemy TOWARD the camera.** Thrown 4 m he stayed tiny among the stones; 6 m with a 2.4 m arc makes him clearly bigger in the picture (last `path` cue in `madara_heavy.tres`). Heavy bosses get a smaller push by themselves.
- **When the shake is already at its limit, kick by hand:** camera keys 2 to 4 frames apart, 5 to 7 degrees of roll one way, then less the other way, with the look point thrown down and up (`susanoo_fall.tres`).
- **Big stones hide the hit.** Give the stones the camera's place: they stay small near the lens and between it and the enemy (`lens`, `lane` and `short` in `make_blow_scenes.py`). Light dust BEHIND the enemy makes him stand out.
- **Cut in while the blade already falls, from 8 m instead of 15.** Then blade, enemy and hit fit in one picture and the hero's short pictures do not stop the swing.
- **Measure bass before you believe a remark about it.** Gemini heard none while the film had more below 120 Hz than the anime.

**Flame Reaver's sink and drop (29 December): gone, then on top of you.** One script writes it all: `pipeline/flame_reaver/skill05/build.py`.
- **A dive that lasts two frames in the clip can be made to last 0.7 s:** repeat the `clip` cue with a small `amount` for just that stretch. A calm boss keeps his calm in slow motion.
- **The coloured glow behind a boss is a sheet 2 m behind him** (`back_glow_depth` in his skin). A clip that leans him back goes through it and he looks see-through. Film such a moment from his side.
- **A hidden body still blends.** Start the new clip about 0.4 s before the `show` cue, or he is seen sliding from the old pose to the new one.
- **A clip that lands "in front of him" lands beside most heroes.** Give the attacker a `path` with a `for <metres>` line while he is hidden: he turns to the marked hero and the way is stretched to fit.
- **Dark man, dark sky: put the light behind him,** as seen from the camera: it draws his outline instead of hiding him. For the same reason no fully white picture on the landing.

**Madara's heavy, run 1 (29 December): a master and his giant.** Plan: `docs/plans/madara-moves.md`, "Shot table of the rework".
- **A small gesture needs its own near picture.** Cut to him while the hand is up, let it fall, cut to the blade already falling. Lift the hand to the SIDE of the shoulder: an arm that points at the camera does not seem to rise (`_blows` and `_command` in `pipeline/madara/make_idles.gd`).
- **A `prop` clip does not wait for a slowed hit-stop.** The giant ran ahead of the film; draw the hold into its own clip (`FREEZES` in `assets/props/madara_susanoo/make_four_blades.py`).
- **Dust looks like marble when the noise pulls the billows too far, and like cardboard with one hard edge.** Pull at most half a billow (`bend`), 2 m of soft edge, dark foot, each heap with its own start, height and lean (`susanoo_dust.gdshader`).
- **Straight blocks in a fading trail come from noise that lies square to the mesh.** Bend its coordinates first, and widen the soft edge as it goes out (`susanoo_trail.gdshader`).
- **Stones thrown toward the hero end up in front of the next camera.** Shrink them away before that cut; put big ones only on the side away from the lens.

**Madara's light, round 2 (29 December): his body and the hit.** Same table and script as round 1.
- **A body thrown back is only seen from the side.** Filmed from the front, a 30 cm jolt of the hips was invisible; with the camera about 50 degrees round to his side the same jolt reads. The enemy's bend on the hit had the same fault (camera straight behind him).
- **Brace = wide feet, hands on the knees, back first thrown up, then pressed down.** The feet step into the stance while the picture shows only his face (`STANCE_AT` in `pipeline/madara/make_light.gd`), so nobody sees them slide.
- **Bend the enemy 4 frames BEFORE the hit** (`path` cue with `spin`, and `react`). The freeze then holds a bent body, not a standing one.
- **A pale box behind a boss is his own `BackGlow` card.** Fade it out while a big effect stands behind him (`madara_fire_tsunami.gd`).
- **A row of flat rocks must stand clear of the floor.** Where the floor cuts them, all get the same flat bottom and look like boxes.
- **Madara's heavy can reuse:** his own dark sky that eases in and out (`madara_fire_sky.gdshader`), the row of thrown rocks (`_run_rock`), the rumble `madara_light_rumble`, and the bench view that shows hero, clip and camera in a minute (`game/dev/fire_bench.gd`, `--views=move`).

**Jotaro's basic, run 2 (29 December): the same punch, with weight.** Timeline: `content/presentation/timelines/jotaro_basic.tres`.
- **Let the enemy give first, then freeze.** A `react` cue and the first 0.18 m of his path on the hit, the `hitstop` cue one frame later: the freeze holds a man who has been hit. Freezing on the hit itself holds him in his old pose, and he seems to drift off afterwards.
- **A clip's arm misses a crouched enemy: aim the arm, not the back.** An `arms` recipe for the strike and hold parts only (`Arms_StraightRight`) also cures an elbow that bends the wrong way. It hangs on the chest, so set it after the chest's turn is final.
- **More turn = Y on Hips, Spine and Chest in the `over` recipe,** a little back in the wait and further through on the hit, with the opposite Y on Head so he keeps looking at the enemy.
- **A sprint becomes a calm run** with -8, -10 and -8 degrees on Hips, Spine and Chest, +18 on Head, and the arms hanging low (`Arms_HangLoose`). The legs stay as they were.

**Madara's light, round 1 (29 December): the fire's missing middle.** Table: `docs/plans/madara-moves.md`; one script writes fire, camera, sounds and hits: `pipeline/madara/light/build.py`.
- **The hits landed 0.87 s before the fire did:** `content/clip_marks/<hero>.tres` overrides the timeline's `contact_frame`. Move the marks whenever you move the blow.
- **Seen from the enemies' side, the wave must stay behind them** (it stops 6 m short until the hit) and they fly toward the camera. Any closer and the fire covers the very people it hits.
- **Racing beside a fire: put the camera ahead of its front and make the fire narrow** (6.5 m). Beside or behind it the picture is only orange. Keep the front clear of a big boss until the hit, or the hit seems to come early.
- **A fire drawn on a flat sheet shows the sheet's straight edges when it sinks.** Leave room above and beside the flames and fray the edge in the shader (`madara_fire_wall.gdshader`).
- **To see a move's real length, film it against `flame_reaver` alone:** he neither breaks nor blocks. Each weakness break adds about 0.5 s of slow motion.

**Jotaro's basic, run 1 (29 December): one plain punch.** Join file: `pipeline/jotaro/recipes/Jotaro_Basic_Punch.move.json`.
- **Take the wind-up of one clip and the blow of another,** and put the change on the held pose, where nobody sees it. `blend` counts AFTER its own part.
- **Stock punches bring a boxer's guard:** both fists at the face, also on landing. An `arms` recipe with the left arm alone, or both hanging, takes it away (`Arms_LeftAtChest`, `Arms_HangLoose`).
- **An `over` recipe gives a stock blow its weight:** hips 10 cm down and spine 8 degrees forward on the hit. Twice that much brought the fist down to hip height.
- **The heavy hit's white enemy swallows a white burst.** `amount` 0.3 on the `flash` cue leaves him grey and the star readable; the dark outline is the same star, bigger, behind it (`ink_burst`).
- **Film the burst's height against a crouched enemy.** On the chest point it sat half a metre under the fist, on the fist (`on = &"hand"`) it hit the air above him; the chest point with `offset` 0.22 m up touches both.

**Madara's ultimate, rebuilt (29 December).** Film: `reports/morning/2026-12-29/madara_ultimate.mp4`; table and scripts: `pipeline/madara/ultimate/`.
- **Keep one list of shots (name, start, end) and derive everything from it:** scenery, cameras, cues, sounds (`SHOTS` in `make_set.py`). Making one shot 0.6 s longer was then one edit. The second a number was typed twice, a shot showed bare rock or an empty arena for a few pictures.
- **Huge = it never fits the picture, and something small stands under it.** A ball seen whole looks like a ball, however many metres it is. Let the camera tilt up slower than the eye wants, and keep columns or people at the bottom edge as long as possible.
- **Heavy = slow, then stopped.** The rock sinks at an even pace, hardly slows down when it touches, sinks on for half a second and hangs while dust pours off. A fast fall made it look like a football.
- **Look from both sides of a blow:** close on the seam where the two things touch (dust squeezed out, cracks), then cut far away for the break. In the far shot dark blocks need pale dust standing *between* the two rocks, or they are grey on grey (`CrownSeam` in `make_set.py`).
- **Anime dust is a flat drawing:** two greys, torn tongues, dark crumbs, hard edges (`drawn_crown.gdshader`). Several plates about as high as they are wide look drawn; one very wide plate, or a heap of round puffs, looks like camouflage cloth.
- **Try scenery and cameras in a bench scene** (`game/dev/tengai_bench.tscn`: 12 moments in one sheet, 1 minute), and only then film. A shader value animated with whole numbers (`0` instead of `0.0`) is ignored without any error: dust that never grows, cracks that never come.

**Archer's ultimate, run 2 (29 December): three waves that weigh something.** Numbers: `KICKS` and `HOLDS` in `pipeline/archer/ultimate/`.
- **A wave is a knock and a hold, not a shake:** the camera jumps on the picture of the hit (2, 4, 6.5 % of the picture, tilted to another side each time),
  everything stands still for 2, 4, 6 pictures, then it slides back. Still between waves. One long shake made them float.
- **Pale beams were see-through beams:** over an orange sky a half-solid cyan turns grey-white. Raise how solid it is, not how bright, then compare
  the middle blue pixel with the reference's by number.
- **Rocks in front of a fire hide it.** Throw most of them to the sides, most of them small. In a MultiMesh, `NODE_POSITION_WORLD` is the single
  stone, not the scene, so give each stone its own direction.
- **A light cue needs 2 pictures to come in,** and on hit 1 it can't start before the hit; the content check says so, so run it before filming.

**Archer's ultimate, run 1 (29 December).** Film: `reports/morning/2026-12-29/archer_ultimate.mp4`; table: `pipeline/archer/ultimate/shot-table.md`.
- **An effect in the enemies' middle keeps the stage's directions, not the camera's.** Ours stood 59 degrees turned away, so half the fireball was missing and the rain leaned to one side. Turn the whole scene towards the heroes once (`turned()` in `tools/fx/make_archer_ult.py`).
- **Growing waves need gaps.** Five single blades, a dense wave, one from every side, then a quarter of a second of nothing with only the huge blade's tip in the picture. The nothing makes the last blade big.
- **A fireball is one picture, not many puffs:** one upright plane whose shader heaps up 48 round clouds with their own birth times (`archer_ult_fireball.gdshader`). Loose puffs looked like popcorn.
- **Clear the coloured haze and speed lines on the picture of the hit,** or they tint the black and white drawing.
- **Put the close-up beside the reference too.** Next to Star Rail's, his face was bleached white and his eyes were open from the start; the single sheets never showed it. Lamps for a coloured edge stand behind him, and the main light goes down.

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

- **Star Rail map clips (`Adv_Ani_*`), 30 December.** `Run` and `RunStop_L/R` hold no body motion in our exports (hair, coat and face only; checked on Welt and Archer). `Idle_Show` does hold the body, but importing it today keys the extra bones' positions in the wrong axes (bent thin limbs, a beam out of the head): drop every position and scale track except the hips' (`pipeline/welt/victory_clip.gd`).

**Sonic's moves from a fan game, 31 December.** Table: `pipeline/sonic/moves_h40.md`.
- **Clips from a creature with the same body beat human clips.** Human clips on Sonic's short body gave knees and elbows bending backwards. A Sonic-style rig's own animations did not.
- **Old Blitz3D `.b3d` model files can hold animations.** The `SEQS` chunks are named ranges on one long timeline (`pipeline/sonic/h40/b3d_sequences.md`). Clips of 0.3 s are too short for a move: chain several in the converter (`h40/moves.json`).
- **Choose clips from a stick-figure sheet first.** A plain Python script that draws the bones of each range costs seconds and no Godot.
- **Run the joint check straight after the import, before wiring.** A clip chained before the import counts as "the game's own", so it only warns: read the warnings, don't count FAILs alone. A clip joined after the import (`joins.json`) counts as ours, so twists that came from the source fail.
- **`import_clip.sh --bonemap` needs a plain path, not `res://`.**
- **A film started from your own wrapper script is refused:** call `tools/heavy.sh tools/move_strip.sh` once per film.
- **Take an ultimate's damage times from the poses, and keep hero and enemies in one picture (Kafka, 31 December).** A still strip of the bare clip (`tools/anim/sheet.sh`) finds the poses; only the battle strip (`tools/move_strip.sh`) shows camera and damage. Shot table: `pipeline/kafka/ultimate/shot-table.md`.

## DIO and The World (2027-01-01): what to carry to the next Stand hero

- All-Star Battle clips fit a stand-in body in the big mod pack. Move them onto the real body (`restand.py`) for the fighter
  too, not only for the Stand: without it DIO's legs folded up behind him.
- `tools/move_strip.sh`'s last number is how many game frames to cover, not how many pictures. 12 shows only the first 0.4 s.
- An ultimate with `world_stop` needs `hits_in_turn = true` and no `gust` or `react` cue before the blow
  (`pipeline/dio/timelines.py` builds one from Jotaro's heavy).
- A long pose after an ultimate was the hero's own clip (6.8 s). Cut it with `import_clip.sh ... --trim 0,2.6`.
- A Stand's `hit N` is best set from a battle strip taken one frame at a time: the clip peak `restand.py` prints can be
  later than the moment the Stand is seen reaching the enemy.
- The Stand's fade is noise holes sized by `edge_cell` in its companion file. 0.07 (7 cm) looks torn; 0.008 reads as a sparkle.

## A move that never hits (a heal)

- Its timeline plays nothing by itself: cues start at a hit. Set `hits_in_turn = true` so its opening cues play (Giorno's heavy).
- A Stand cue is skipped when the hero casts on himself (`cue_player._aimed_at` gives no target), so a self-heal shows no Stand.
