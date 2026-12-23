# A07: Smooth 60 frames a second or held anime frames

Researched and tested on 2026-12-23 against commit `daf6986`. Every outside source was opened on that date. **Every frame number here is at 60 frames per second unless the line says otherwise.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** keep this game's bodies **smooth: a new pose on every frame**. Held frames look better only when every held pose is made to be held and the whole look aims at hand-drawn anime. Arc System Works poses every frame by hand. Thinning a smooth Star Rail or recipe clip down to twos or threes looks like a game dropping frames, and in our test it hid the hit pose in 31 of 68 hits. Get the anime feel from **held poses inside smooth motion** (A03), not from stepped playback.
2. **How sure:** sure that thinning our clips evenly makes them worse (the developers say so, and we measured it). Fairly sure that Star Rail is smooth itself: 137 of its battle clips hold no frames. Not sure whether a hand-planned stepped accent would please the owner, because nobody has watched one in Godot yet.
3. **Try first:** if you want to see the stepped look, put the pose-hold helper from section 5 on **one heavy attack**. Use twos in the slow parts and ones for the strike, and always show a new pose on the hit frame. Keep the hips' travel, the camera and the cloth springs smooth. Capture it next to the smooth version and let the owner judge.

## 2. Findings

### Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **On ones / twos / threes** | A new pose every 1, 2 or 3 frames. On twos at 60 frames a second is 30 poses a second |
| **Held frame** (hold) | The same pose stays on screen for 2 or more frames in a row |
| **Stepped playback** | Showing a clip so that poses jump from one to the next with nothing in between |
| **Held pose** | Different from stepped playback: the body stops (or nearly stops) in one pose while the clip keeps playing smoothly. A03 uses this |
| **Interpolation** | The computer filling in the frames between two key poses |
| **Limited animation** | The Japanese TV anime habit of using few drawings and holding them. Arc System Works uses the Japanese word **コマ打ち** (koma-uchi, "frame timing") |
| **Hit-stop** | The game freezes attacker and target for a few frames when a blow lands. This game adds it itself; the clip does not hold it |
| **Spring bones** (cloth springs) | Godot's `SpringBoneSimulator3D`: the code that swings the skirt, coat and hair bones after the body moves |
| **Bone helper** | This game's name for a Godot skeleton modifier: code that changes bone poses after the clip has set them (clip-switch fade, head look, squash, cloth springs) |
| **Particles** | Many small pictures or shapes fired from a point (sparks, smoke) |
| **Weapon trail** | The ribbon drawn behind a blade (`game/battle/weapon_trail.gd`) |
| **Strobing** | Motion breaking into separate, flickering positions instead of reading as one movement |

### F1. Arc System Works: stepped bodies, smooth everything else, every pose made by hand

Guilty Gear Xrd (2014), the game that made stepped 3D bodies famous:

- Every pose is shown for a number of frames set **one by one in a script, per move**. One example move holds its poses for **2, 3, 3, 1, 1, 2, 2, 3 and 4 frames**. It is not a flat "on twos". **verified** (4Gamer interview with Nishikawa Zenji [S1])
- A storyboard for one special move uses **20 drawings over 54 frames**, about 22 poses a second. **verified** [S1]
- Cutscenes use **15 poses a second** as the base, a little more than the 8 to 12 of TV anime. **verified** [S1]
- They first tried smooth 60-frame motion and then thinned it. It looked like "3D graphics that dropped frames" (コマ落ちした3Dグラフィックス), so they stopped. **verified** [S1] Motomura's GDC talk says the same: full animation "didn't convey the sense that it was 2D", so they "stopped using interpolations between key frames". **verified** [S2]
- **Jump arcs, projectiles and input stay at 60 a second.** Only the poses are stepped. **verified** [S1]
- No physics simulation at all; about 400 to 600 bones per character, so each pose can be reshaped by hand, scaled and bent for the camera. **verified** [S2][S3]
- Smoke and explosions were modelled by hand, one frame at a time; hit effects are animated flat pictures. **verified** for smoke [S1], **reported** for hit effects [S5]
- In 2025 the studio still says: "We don't use automatic keyframe interpolation; we hand-key every frame." **verified** (CGWORLD interview with Hidehiko Sakamura [S4])

**What it means for us:** their stepped look depends on hand-made poses, deformed bodies and per-move hold lists. Our clips are smooth captures from another game, or recipes with a few key poses that the computer fills in. A recipe cannot scale bones yet. So we cannot make what they make cheaply. **guess**, from the points above.

### F2. Who mixes both, and how

| Work | What is stepped | What stays smooth | Mark |
|---|---|---|---|
| Guilty Gear Xrd, Strive (Arc System Works) | Character poses, per-move hold lists | Jumps, projectiles, input; camera frame rate not stated | verified [S1][S4] |
| Marvel's Spider-Man: Miles Morales (Insomniac, 2020) | One suit mod, "Vibe the Verse", makes Miles "animate on the 2s". It can be put on any suit or taken off | The rest of the game | reported (Insomniac's tweet, quoted by GamingBolt [S9]; Engadget [S10]) |
| Wuthering Waves (Kuro Games) | One wooden-puppet enemy: "every action's held frames were custom-made" | Everyone else | reported (interview write-up, speaker not named [S11]) |
| Spider-Man: Into the Spider-Verse (a film, 2018) | Characters "mostly on 2s, but also on 1s and 3s", chosen per moment by each animator | Camera and backgrounds on ones; cloth simulated on hidden in-between frames (F4) | verified [S6][S7]; camera **reported** [S8] |
| Honkai: Star Rail | Nothing found | Whole body. See F3 | verified (our measurement [M1]) |
| Hi-Fi Rush | Nothing found: characters are timed to the music, not stepped | | checked [S17] |

Old Disney practice, as animators report it: twos for normal action, **ones for very fast action and during camera pans** (pans = the background sliding). **reported** [S12][S16]. Arc System Works does the same with its shortest holds: the 1-frame holds sit in the fast part. **verified** for the pattern [S1]

CyberConnect2 (Naruto Storm) says limited animation's strength in 3D is **timing and pauses**, "move what should move, ease off elsewhere", finished by hand. It does not talk about frame rate. **verified** [S13]

Game engines treat a lower update rate for a character as a **quality cut** for far-away characters, and fill it in again with interpolation. **verified** (Unreal's Animation Budget Allocator documentation [S14])

### F3. Star Rail itself is smooth: 137 battle clips, no held frames

We read the clips stored in our project for 7 Star Rail characters (archer, mydei, phainon, gilgamesh, flame_reaver and two small enemies). We counted frames where no main body bone turns more than 0.05° while the body moves more than 1° within 3 frames on both sides. That is the mark that stepped motion leaves. **verified** (own measurement [M1])

| What | Result |
|---|---|
| Clips | 137, including the full ultimates of Archer and Mydei |
| Stored poses | 60 a second |
| Moving frames | 10,055 |
| Held frames inside motion | **0** |
| The same clips thinned to twos (check that the test works) | 5,743 found |
| Thinned to threes | 8,409 found |

So Star Rail's anime snap comes from very fast strikes, cuts and effects, not from held frames. Mydei's ultimate turns a bone up to 109° in one frame: that is a cut to a new position, not a hold. Our copies hold only bone turns and the hips' position (see `first-pass/our-clips-measured.md`), so a hold made by scaling bones would be missed.

### F4. Thinning a smooth clip hides the hit and makes bigger jumps

We showed the same 68 hit marks (`content/clip_marks/`) on twos and threes, counting steps from the clip's first frame, which is what a simple stepping switch would do. **verified** (own measurement [M2])

| | Ones (today) | Twos | Threes |
|---|---|---|---|
| Hits where the contact pose is ever shown | 68 of 68 | **37 of 68** | **25 of 68** |
| Typical gap between the shown pose and the true contact pose, when it is missed | 0 | 9.4° | 14.6° |
| Worst gap | 0 | 53.6° | 78.7° |
| Biggest one-frame jump of any body bone, 10 frames either side of the hit (typical) | 30.7° | 45.9° | 62.1° |
| The same, 9 hits in 10 stay under | 87.7° | 100.0° | 113.7° |

The game freezes the body on the hit frame. When that frame falls inside a hold, the freeze holds a pose from **before** the blow lands, for 6 to 20 frames. The fix is simple: always show a new pose on the hit frame (rule R6).

### F5. Cloth, hair and ribbons: let the springs run smooth, hold what you show

Spider-Verse's effects lead: "simulations don't like the idea that in one frame you're moving and then the next frame you've stopped". They ran the cloth on a hidden in-between frame "that the audience never sees" and removed it afterwards. **verified** (Danny Dimian, Cartoon Brew [S6]). Arc System Works used no simulation at all. **verified** [S3]

Godot's spring bones step like this (from the engine's own code): each call adds the last movement times `(1 - drag)` and a push of `stiffness × time`. **Drag is applied once per call, whatever the time.** So running them less often with a longer time changes how the cloth swings. **verified** (`spring_bone_simulator_3d.cpp`, Godot 4.8 [S15]). Godot runs all bone helpers on the skeleton's update and then **puts the clip's pose back** after the frame is drawn, so a last helper can change what is shown without touching what the springs read next frame. **verified** (`skeleton_3d.cpp` [S15])

We rebuilt that spring step for one 0.25 m skirt bone with this game's settings (stiffness 0.6, drag 0.4, gravity 0.3) and drove it with the hips of 7 real clips. **verified** (own simulation [M3]; one bone, not the whole skirt)

| Way of stepping | Cloth moves while the body is frozen | Cloth swing compared with today's, on the frames shown |
|---|---|---|
| Body held, springs still every frame | 23 to 63 % of all cloth movement | off by up to **0.16 m** (Archer basic attack) |
| Body and springs both held, springs given the saved-up time | 0 % | off by up to 0.10 m |
| **Everything runs smooth; a last helper shows the pose of the last new-pose frame** | 0 % | **exactly the same** |

The last way is the in-between trick of Spider-Verse, done for free by Godot's restore step. It is the one to use (rules R9, R10).

### F6. The body's travel must stay smooth

Some clips move the whole body through the hips (a dash, a knock-back). Stepped, the whole character jumps across the floor. **verified** (own measurement [M4])

| Clip | Biggest hips move in one frame: ones | twos | threes |
|---|---|---|---|
| Mydei heavy hit reaction | 0.144 m | 0.261 m | 0.349 m |
| Flame Reaver skill 5 attack | 0.376 m | 0.751 m | 1.114 m |
| Archer death | 0.155 m | 0.203 m | 0.325 m |

20 of 104 clips move the hips more than 0.05 m in one frame even on ones. Arc System Works keeps jump arcs at 60 a second for the same reason (F1). So hold the bones' **turns**, and let the hips' **position** and the fighter's own movement (lunges and returns, moved by tweens: code that slides a value smoothly over time) stay smooth (rule R8). **guess** that this is enough; not watched.

### F7. Particles, trails and the camera

- **Particles.** Godot's `GPUParticles3D` already runs at a fixed rate, **30 a second by default**, with `interpolate` on to smooth the frames between. Set `interpolate = false` and `fixed_fps = 30` (or 20) to make particles step like the body. `CPUParticles3D` has `fixed_fps` too (default 0 = every frame). **verified** (Godot 4.8 class reference [S15])
- A burst fired once at the hit (sparks, a ring) does not care: it starts from one point, during the freeze. **guess**
- Particles fired every frame from a moving held hand land in clumps, one clump per held pose, with gaps between. Either step them with the body or fire them from the smooth pose. **guess**
- **Weapon trail.** The trail adds one slice per frame from the weapon's position (`weapon_trail.gd`). The weapon hangs on a `BoneAttachment3D` (a node that makes an object follow one bone), which follows the shown pose (`combatant_view.gd`), so a held blade adds the same slice two or three times, then jumps. The ribbon becomes a few straight pieces. With a 1 m blade, the gap between a straight piece and the true curve is about 3.6 cm for a 30.7° step (ones), 7.9 cm for 45.9° (twos) and 14.3 cm for 62.1° (threes). **verified** (arithmetic [M6]); using the body-bone jumps of F4 as the blade's turn is a **guess**
- **Camera.** Keep it smooth. Spider-Verse kept the camera and backgrounds on ones (**reported** [S8]); Disney animated on ones during pans (**reported** [S12]). This game has keyed camera moves and a whip-pan on the basic attack (`docs/STATE.md`). Whether stepped limbs strobe during those moves was not tested. **guess**: keep holds at 1 or 2 frames while the camera moves.

### F8. Godot details that decide the cheap test

- `content/animation_map/motion_smoothing.tres` has `track_interpolation = 2` and `fix_stepped_tracks = true`. `MotionSmoothing.smooth_animation()` turns every **Nearest** (no in-between) bone track into a smooth one. So the first pass's idea, "set the attack tracks to Nearest", is undone by the game. **verified** (project code)
- The fighter has one clock: `CombatantView.tick()` advances the clip, then the skeleton's bone helpers, then the trail. A hit-stop skips all three. **verified** (project code)
- Count holds in **time, not screen frames**. On a 144 Hz screen "hold 2 frames" would be 72 poses a second. A hold of 1/30 s gives the same poses on 60 and 144 Hz (60 and 62 distinct poses for the heavy slash). **verified** (own calculation [M5]). The project sets no frame-rate cap, so the screen rate decides. **verified** (`project.godot`)
- `AnimationMixer.callback_mode_discrete` only matters for blending **value** tracks with Nearest keys; Godot's own note says to use "force continuous" when blending. **verified** [S15]. It is not needed for the hold helper.

## 3. Rules table

"Hold helper" is the last bone helper from section 5. "contact_test", "cloth_test", "travel_test" and "stepper_schedule" are our scripts (section 7, M2 to M5).

| Rule (an instruction) | Numbers (frames at 60 fps, degrees, metres) | Which moves | How to check it (script or eye) | Source | Mark |
|---|---|---|---|---|---|
| R1. Play every clip smooth: a new pose on every frame | 60 poses a second; Star Rail clips: 0 held frames in 10,055 moving frames | All moves (default) | Script: no clip on the stepped list | F3 [M1], [S1], [S14] | verified that Star Rail is smooth; guess that it is right for this game |
| R2. Never thin a whole clip to twos or threes from its first frame | Hides contact in 31 of 68 hits (twos) and 43 of 68 (threes); jump near the hit 30.7° → 45.9° → 62.1° | All imported and recipe clips | Script: `contact_test.py` | F1 [S1], F4 [M2] | verified |
| R3. Get the anime feel from held poses inside smooth motion | Wait 6 / 14 / 21 and hold 15 / 28 / 40 frames for basic / heavy / finisher; the game adds 6 / 12 / 16-20 frames of hit-stop | Attacks | Lint and measure as in A03 | A03, [S13] | reported (A03's numbers are its guesses) |
| R4. Step a move only if it is on a list in content, never by a global switch | List of clip names plus hold lengths in `motion_smoothing.tres` (proposed fields) | Chosen moves only | Read the `.tres`; `validate_content.gd` | CLAUDE.md (numbers in content), F2 | guess |
| R5. Hold by time, not by screen frames | Twos = 1/30 s (0.0333), threes = 1/20 s (0.05) | Stepped moves | Script: `stepper_schedule.py` at 60 and 144 Hz | F8 [M5] | verified (calculation) |
| R6. Always show a new pose on the clip's first frame and on every hit frame | Shown pose 0 frames late at contact; hit-stop then freezes the true contact pose | Stepped moves | Script: hit frame is in the list of new-pose frames; eye: frozen pose has the arm across the target | F4 [M2], [M5] | verified (calculation) |
| R7. Vary the holds: ones for the strike, twos for slow parts, threes for long holds | Strike (wind-up end to contact) 1; wind-up, follow-through, return 2; held end pose 3. About 20 to 30 poses a second overall. Arc System Works example: 2, 3, 3, 1, 1, 2, 2, 3, 4; 20 poses in 54 frames | Stepped moves | Script: count new-pose frames per second; eye: strike reads as one movement | [S1], [S12], [S16], [M5] | verified for Arc System Works' numbers; guess for ours |
| R8. Never hold the hips' position or the fighter's movement; hold bone turns only | Hips move per frame stays at the ones value (e.g. 0.144 m, not 0.261 m, on Mydei's heavy hit) | Stepped moves with travel, knock-backs | Script: `travel_test.py` on the shown poses | F6 [M4], [S1] | verified for the jumps; guess for the look |
| R9. Keep cloth and hair springs running every frame on the smooth pose; hold their result together with the body | Swing error 0 m with the hold helper, against up to 0.16 m (springs on a held body) | Characters with spring bones | Script: `cloth_test.py`; eye: no cloth moving while the body is frozen | F5 [M3], [S6], [S15] | verified (simulation) |
| R10. Never run the springs in saved-up chunks (`skeleton.advance` once per hold) | Drag is applied once per call; swing error up to 0.10 m | Characters with spring bones | Read the code: the skeleton advances every tick | F5 [S15], [M3] | verified |
| R11. Keep the camera smooth; during a camera move use holds of 1 or 2 frames only | Camera never stepped | Moves with keyed camera moves or whip-pans | Eye: watch the capture for flicker on the moving limbs | [S8], [S12] | reported for the camera; guess for the 1-2 frames |
| R12. Particles that follow a held hand: step them with the body or fire them from the smooth pose | `GPUParticles3D.fixed_fps` 30 (twos) or 20 (threes) with `interpolate = false` | Effects attached to hands or weapons | Eye: no clumps along the swing | F7 [S15] | verified for the settings; guess for the choice |
| R13. Bursts fired once at contact need no change | | Hit sparks, rings | Eye | F7 | guess |
| R14. Rebuild the weapon trail only on new-pose frames, and curve it through the samples | Straight-piece gap on a 1 m blade: 3.6 / 7.9 / 14.3 cm for ones / twos / threes steps | Weapons with trails | Eye: no corners in the ribbon | F7 [M6] | guess |
| R15. Do not author stepped motion with Nearest keys in recipes | The game turns them smooth (`track_interpolation = 2`, `fix_stepped_tracks = true`) | All recipes | Read `motion_smoothing.tres` | F8 | verified |
| R16. Every pose held 2 frames or more must read on its own from the battle camera | Strong silhouette (outline shape) and line of action (the main curve through the body), see A05 | Stepped moves | Eye: picture strip of the new-pose frames only | [S2], [S3], A05 | guess |
| R17. A stepped style may belong to one whole character or one effect, not to a single random move | e.g. a puppet or doll enemy, an optional skin | Character or skin level | Eye: the whole cast still looks like one game | F2 [S9][S11] | reported for the examples; guess for us |
| R18. Judge side by side in a 60 fps capture from the battle camera, at normal speed and then frame by frame; the owner decides | Same move, same hit-stop, smooth vs stepped | Any stepped test | Eye (owner) | CLAUDE.md working mode | guess |
| R19. Leave ultimates and cut-ins to the cinematic skill | Arc System Works' cutscene base is 15 poses a second | Ultimates, cinematics | | [S1] | verified for the number |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The move looks like the game is lagging | A smooth clip thinned evenly to twos or threes (R2) | Go back to ones; get the feel from held poses (R3) |
| The blow freezes on a pose before it lands | The hit frame fell inside a hold | Force a new pose on the hit frame (R6) |
| The arm jumps 60° or more in one frame | Threes on a fast strike | Ones for the strike (R7) |
| The whole fighter hops across the floor | The hips' position or the lunge is stepped | Hold turns only; keep travel smooth (R8) |
| The skirt or hair keeps moving while the body is frozen | Springs run every frame on a held body | Hold helper last, after the springs (R9) |
| Cloth swings too far or snaps after each held pose | Springs advanced in chunks with saved-up time | Advance every tick (R10) |
| Sparks come out in clumps along the swing | Particles fired every frame from a held hand | Step the particles or fire from the smooth pose (R12) |
| The trail has corners or doubled slices | Trail adds a slice every frame from a held blade | Rebuild on new-pose frames, curve through them (R14) |
| Limbs flicker during a whip-pan | Holds of 3 during a camera move | Ones or twos while the camera moves (R11) |
| Stepping works on one PC and is too smooth on another | Holds counted in screen frames on a 144 Hz screen | Hold by time (R5) |
| A recipe with Nearest keys still plays smooth | `motion_smoothing.tres` upgrades it | Use the hold helper (R15) |
| One stepped move looks out of place next to smooth ones | Style mixed per move | Step a whole character or none (R17) |
| A held pose looks weak or stiff | Pose not made to be held | Stronger silhouette (A05); or stay smooth |

## 5. Worked example: the A03 heavy slash, smooth and with a stepped accent

The poses and frame numbers are A03's heavy slash (`tools/anim/recipes/A03Heavy.json` in A03 section 5). The smooth clip stays the reference. The stepped column is a test plan, calculated by `stepper_schedule.py` [M5] and **not watched** in Godot.

| Key pose | What the body does | Frame (smooth) | Stepped accent: hold length | New poses shown on frames |
|---|---|---|---|---|
| Stand | Relaxed stance | 0 | 2 (twos) | 0, 2, 4 … |
| Wind-up | Arm up and back, hips turned away | 26 | 2 | … 24, 26, 28 … 38 |
| Wait | Same pose, creeping 3-4° further | 40 | **1 (ones) from here** | 40, 41, 42, 43, 44 |
| **Contact** | Arm across the front; the game freezes here for 12 frames | **45** | forced new pose | **45**, held by the hit-stop |
| Follow-through | Arm past the body | 54 | 2 | 47, 49, 51, 53 |
| End of the hold | Same pose with a slight drift | 82 | 3 (threes) | 56, 59, 62 … 80 |
| Home | Standing | 121 | 2 | 82, 84 … 120 |
| End | Still | 127 | 2 | 122, 124, 126 |

Result: 62 new poses in 127 frames, about 29 a second overall, ones for the 5 strike frames, and the true contact pose under the freeze. For comparison, plain twos counted from frame 0 never shows frame 45; the freeze would hold frame 44.

Things to keep while testing: the hips' position and the lunge tween stay smooth (R8), the cloth springs run underneath (R9), the camera stays smooth (R11), and the trail and hand effects follow R12 and R14.

### The hold helper (a sketch for the test, not run)

Godot could not be downloaded in our test machine, so this code was **not run**. It follows the pattern of `game/battle/pose_inertializer.gd`, and the engine behaviour it relies on was read in Godot 4.8's code (F5). Its numbers belong in `motion_smoothing.tres` before it is used for real.

```gdscript
class_name PoseHold
extends SkeletonModifier3D
## Shows the pose of the last "new pose" frame on the frames in between, so the body looks held
## while the clip, the clip-switch fade and the cloth springs keep running smooth underneath.
## Must be the LAST bone helper (after "cloth"). Godot puts the clip pose back after drawing,
## so what the springs read next frame is not changed by this helper.

var enabled := false
var clip_time := 0.0                    # set by CombatantView.tick() after the clip advanced
var parts: Array[Vector2] = []          # x = clip time in seconds where a part starts, y = hold in seconds
var live_position_bones := PackedInt32Array()  # bones whose position is never held (the hips)
var _since := 1000.0
var _force := true
var _rot: Array[Quaternion] = []
var _pos := PackedVector3Array()

## Call when a clip starts and when a hit-stop starts, so those poses are always shown.
func show_now() -> void:
	_force = true

func _hold_seconds() -> float:
	var hold := 1.0 / 60.0
	for p in parts:
		if clip_time + 0.0001 >= p.x:
			hold = p.y
	return hold

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or not enabled:
		_force = true
		return
	var n := sk.get_bone_count()
	_since += delta
	if _force or _rot.size() != n or _since >= _hold_seconds() - 0.0001:
		_force = false
		_since = 0.0
		_rot.resize(n)
		_pos.resize(n)
		for i in n:
			_rot[i] = sk.get_bone_pose_rotation(i)
			_pos[i] = sk.get_bone_pose_position(i)
		return
	for i in n:
		sk.set_bone_pose_rotation(i, _rot[i])
		if not live_position_bones.has(i):
			sk.set_bone_pose_position(i, _pos[i])
```

To wire it for the test: add `&"hold"` at the end of `BONE_HELPER_ORDER` in `combatant_view.gd`, add the helper with `_add_bone_helper(_skeleton, helper, &"hold")`, set `clip_time` from `_anim.current_animation_position` in `tick()`, and call `show_now()` in `_switch_started()` and `freeze_body()`. For the heavy slash above, `parts` would be `[(0, 1/30), (40/60, 1/60), (46/60, 1/30), (54/60, 1/20), (82/60, 1/30)]` and `live_position_bones` the hips. Then check, by script, that the pose frozen by the hit-stop equals the clip's pose at the hit mark, because the order of the hit call and the skeleton update was not tested.

## 6. What is unknown or disputed

- **Nobody has watched a stepped move in this game.** Godot was not available in our test machine, so every Godot point comes from reading the engine's code and our own Python copies of its maths. The first real test is section 5, captured next to the smooth move.
- **Whether a planned stepped accent can look good on clips not posed for it.** Arc System Works and CyberConnect2 both say the poses must be finished by hand [S1][S13]. Our recipes and Star Rail clips are not. We expect smooth to win; the owner may disagree, which is a matter of taste.
- **Star Rail's own intent.** We measured our imported copies. HoYoverse has said nothing we could find about frame rates of body animation. A hold made by scaling bones, or one in a cutscene video, would not show in our test.
- **The camera.** Only film and hand-drawn sources talk about camera moves with stepped characters (ones for camera and pans). No game source said how a stepped body should behave during a camera move. R11's 1 to 2 frames is our guess.
- **Particles and trails.** No source describes how a 3D game with stepped bodies handles particles fired from a moving hand. R12 to R14 are reasoning plus Godot's documented settings.
- **Strive and FighterZ details.** We found that they still hand-key every frame [S4], but no hold lengths or frame rates for these games. Fan claims (for example a fixed 15 or 20 poses a second in battle) were not used.
- **Cloth test limits.** One bone, a straight 0.25 m tail, hips movement only, no collisions. Real skirts are chains of 2 to 6 bones and may swing differently.
- **Hit-stop order.** If the battle calls `freeze_body()` after the skeleton has already been updated in that frame, the frozen pose could still be one frame old. Check it by script before judging.
- **Not opened:** Dustloop and other fan wikis, the GDC Vault video pages (blocked for our tools), Richard Williams' book itself (only quoted by others [S12]).

## 7. Sources

All opened on 2026-12-23. "verified" means the original page or file was read; "reported" means someone else said it.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | 4Gamer, interview with Nishikawa Zenji on Guilty Gear Xrd -SIGN-, part 2, July 2014 (Japanese): https://www.4gamer.net/games/216/G021678/20140714079/ | F1, F2, R2, R7, R8, R19 | verified |
| S2 | Junya Motomura (Arc System Works), "GuiltyGearXrd's Art Style: The X Factor Between 2D and 3D", GDC 2015 slides with notes: https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf | F1, R16 | verified |
| S3 | 4Gamer, report on the Guilty Gear Xrd talk at GDC 2015 (Japanese): https://www.4gamer.net/games/216/G021678/20150317055/ | F1, F5 | verified as a report |
| S4 | CGWORLD, Arc System Works feature, 8 August 2025, Hidehiko Sakamura (Japanese): https://cgworld.jp/special-feature/202508-asw.html | F1, F2 | verified |
| S5 | Daniel Floyd (New Frame Plus), "The Animation of Guilty Gear Xrd & Dragon Ball FighterZ", subtitles: https://amara.org/videos/bDmpkclvfB5I/info/the-animation-of-guilty-gear-xrd-dragon-ball-fighterz | F1 (effects) | reported |
| S6 | Ian Failes, Cartoon Brew, "'If It's Not Broke, Break It': Sony Imageworks' Renegade Approach To Spider-Man: Into the Spider-Verse", 13 December 2018 (Danny Dimian): https://www.cartoonbrew.com/feature-film/if-its-not-broke-break-it-sony-imageworks-renegade-approach-to-spider-man-into-the-spider-verse-167321.html | F2, F5, R9 | verified |
| S7 | Dan Sarto, Animation World Network, "Creating the Stylized Universe of Sony's Spider-Man: Into the Spider-Verse" (Josh Beveridge): https://www.awn.com/animationworld/creating-stylized-universe-sonys-spider-man-spider-verse | F2 | verified |
| S8 | Escape Studios Animation Blog, "Secrets of the Spider-Verse by Peter Ramsey" (VIEW conference talk), 23 October 2019: https://escapestudiosanimation.blogspot.com/2019/10/secrets-of-spider-verse-by-peter-ramsey.html | F2, F7, R11 | reported (the blog's summary of the talk) |
| S9 | GamingBolt, "Marvel's Spider-Man: Miles Morales Will Let You Equip the Spider-Verse Suit's Animation to Other Suits as Well", 1 November 2020, quoting Insomniac's tweet: https://gamingbolt.com/marvels-spider-man-miles-morales-will-let-you-equip-the-spider-verse-suits-animation-to-other-suits-as-well | F2, R17 | reported |
| S10 | Engadget, "'Spider-Man: Miles Morales' new suit moves like 'Into the Spider-Verse'", 30 October 2020: https://www.engadget.com/spider-man-miles-morales-into-the-spider-verse-suit-151055035.html | F2 | reported |
| S11 | TapTap / 游戏葡萄, Wuthering Waves developer interview write-up, 4 June 2026 (Chinese): https://www.taptap.cn/moment/813736610259534358 | F2, R17 | reported (the puppet line is not tied to a named speaker) |
| S12 | Animation Obsessive, "A Subtle Art with Visceral Power", 21 August 2023 (quotes Ben Ettinger on Disney's rule and Richard Williams): https://animationobsessive.substack.com/p/a-subtle-art-with-visceral-power | F2, F7, R7, R11 | reported |
| S13 | 4Gamer, report on Hiroshi Matsuyama (CyberConnect2) at the Japan Media Arts Festival symposium, 15 February 2010 (Japanese): https://www.4gamer.net/games/074/G007477/20100215011/ | F2, R3 | verified as a report |
| S14 | Epic Games, "Animation Budget Allocator in Unreal Engine": https://dev.epicgames.com/documentation/unreal-engine/animation-budget-allocator-in-unreal-engine | F2, R1 | verified |
| S15 | Godot 4.8-stable source and class reference: `scene/3d/spring_bone_simulator_3d.cpp`, `scene/3d/skeleton_3d.cpp`, `doc/classes/GPUParticles3D.xml`, `CPUParticles3D.xml`, `AnimationMixer.xml`, `Animation.xml`, `Skeleton3D.xml`: https://github.com/godotengine/godot/tree/4.8-stable | F5, F7, F8, R9, R10, R12 | verified |
| S16 | The Animation Podcast, "Ones and Twos", 4 June 2005: https://animationpodcast.com/2005/06/04/ones-and-twos/ | F2, R7 | reported (author not named) |
| S17 | Game*Spark, report on the Hi-Fi Rush talk at CEDEC 2023 (Japanese): https://www.gamespark.jp/article/2023/08/30/133508.html | F2 | verified as a report; nothing about stepping |

Also read, with nothing usable on frame rate: Unreal Engine's interview on Guilty Gear Strive (https://www.unrealengine.com/en-US/developer-interviews/how-guilty-gear--strive--hits-an-ultra-combo-with-groundbreaking-visuals-and-gameplay), 80 Level on Hi-Fi Rush animations (https://80.lv/articles/a-look-at-animations-made-for-hi-fi-rush), GameRevolution on the Miles Morales suit (https://www.gamerevolution.com/?p=664503), and two reports on a CEDEC 2024 motion-actor talk (Famitsu and 4Gamer).

**This project's files** (commit `daf6986`, verified): `game/battle/combatant_view.gd` (`tick()`, `freeze_body()`, `_add_bone_helper()`, weapon holders), `game/battle/pose_inertializer.gd`, `game/battle/weapon_trail.gd`, `game/content_types/motion_smoothing.gd`, `content/animation_map/motion_smoothing.tres`, `content/presentation/*_cloth.tres`, `content/clip_marks/*.tres`, `project.godot`, `docs/STATE.md`, `first-pass/`, `results/A03-timing-and-spacing.md`.

**Our own tests** (scripts and outputs are in the shared project files under `research/A07-frame-rate-style/`; nothing in the game was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | Held frames inside motion in 137 Star Rail clips from 7 characters, with a check on the same clips thinned to twos and threes (`godot_res.py`, a small reader for Godot's binary resource files; `hold_scan.py`) | Our imported copies; bone turns and hips position only |
| M2 | Contact pose shown or missed, and the biggest one-frame jump, for 68 hit marks on ones, twos and threes (`contact_test.py`) | Steps counted from the clip's first frame; largest turn of any of 20 body bones |
| M3 | One spring bone, Godot's step copied into Python, driven by the hips of 7 clips in four ways (`cloth_test.py`) | One bone, no collisions, hips only |
| M4 | Hips travel per frame on ones, twos and threes in 104 clips (`travel_test.py`) | Floor-plane movement only |
| M5 | Display plan for the hold helper on the A03 heavy slash at 60 and 144 Hz (`stepper_schedule.py`) | Arithmetic, not run in Godot |
| M6 | Gap between a straight trail piece and the true curve, `radius × (1 − cos(step ÷ 2))` | Arithmetic; assumes the blade turns like the largest body bone |

**Where to look next:** A03 (frame counts and held poses), A04 (speed and smears), A05 (poses that read), A06 (overlap and settle), D01 (hair and cloth), D05 (trails and effects), F01 to F05 (cinematics, where stepped frames are more common).
