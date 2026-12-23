# A04: Showing speed without a broken teleport

Researched and tested on 2026-12-23 against commit `92c1846` and Godot 4.8-stable. All web pages were opened on that date. **Every frame number is at 60 frames per second unless the line says 30.** Seconds = frames ÷ 60.

Marks: **verified** = I read the original source, read the code, or ran the test myself. **reported** = someone else says so. **guess** = my choice; the reason is given.

## 1. Read this first

1. **The answer:** let an arm jump a long way in one frame only inside the strike, between two clear poses, and join the two with a sword trail that follows the curve of the swing. A dash that moves the whole body needs its own cover: afterimages, a body smear, or 3 to 6 hidden frames. Everything else (arm stretch, smear, blur, impact frame) is an extra for special hits.
2. **How sure:** sure that the methods marked "Tested" in section 2.3 work in Godot 4.8, because I built each one in a scratch project. Sure about the pattern "clear pose, 1 to 3 very fast frames, clear pose" (animators' articles, and clips from 9 Star Rail models). Not sure about the exact limits where a jump starts to look broken: those are guesses, and nobody has watched them in a running battle.
3. **Try first:** give the project's sword trail the small **arc fill** patch in section 2.5. Today the trail draws a nearly straight strip whenever the blade turns far in one frame. That already happens in an ordinary 4-frame strike, not only in a one-frame jump.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Jump** | A body part is far from where it was one frame ago, with nothing drawn between |
| **Bridge** | Anything drawn to join the two places: a trail, a smear, copies, dust |
| **Smear** | A pose drawn wrong on purpose for a frame, stretched over the path of the movement |
| **Multiples** (extra limbs) | Several copies of the same arm or leg shown in one frame |
| **Afterimage** (ghost) | Fading copies of the whole body left behind on the path |
| **Trail** (ribbon) | A glowing strip drawn along the path of the blade |
| **Arc fill** | Extra trail slices placed on the curve the blade must have taken during a jump |
| **Motion blur** | Every moving pixel is smeared along its movement |
| **Radial blur** | The whole picture is streaked outward from one point |
| **Vanish dash** | The body is hidden, moved, then shown again |
| **Impact frame** | A very short flash of flat ink-and-paper colours when a big hit lands |
| **Contact** | The frame where the hit lands |
| **Shader** | A small program on the graphics card that can move or colour the model |
| **Bone skin scale** | New in Godot 4.8: stretches the mesh around one bone without moving the bones after it |

### 2.2 When a jump is right

**The pattern.** Hold a strong pose, cross the gap in very few frames, hold the next strong pose.

- A study of *Hotel Transylvania* describes characters held in a strong shape and then "stretched into the next expressive pose over a very short number of frames" (**verified**, S1).
- John Kricfalusi, quoted there, calls smears a "cool trick" that is wasted "if you don't have great poses to get to" (**reported**, S1). So fix the two poses first (A05).
- Jonathan Cooper writes that holding strong poses after the hit makes the action read better than the fast part itself (**verified**, S2).

**What Star Rail does.** I measured every clip with "Skill" in its name on 9 exported models (**verified**, test T7; degrees are exact, metres are approximate).

| Measured | Value |
|---|---|
| Hand jumps above 0.25 m in one frame | 73, in 26 clips |
| Middle value of the biggest frame | 0.38 m and a 41° arm swing |
| Largest arm swing in one frame | 113° (Mydei, `Skill03_Full`, frame 373) |
| Jumps above 75° | 11 of 73 |
| Fast part lasts 1 frame | 28 of 73 |
| Fast part lasts 3 frames or fewer | 56 of 73 |
| At least 3 truly still frames right after | only 16 of 73 |

So very large jumps exist but are the exception, and most swings slow down into the pose instead of freezing. The original clips may also hide some jumps behind effects I cannot see in the bones.

**Whole-body jumps** exist too: Mydei's hips move 11.06 m and 9.46 m in one frame, Gilgamesh's 2.29 m and Flame Reaver's 2.47 m (**verified**, T7). Those are teleports. I could not see from the clip what covers them.

**The rule for this project.** Keep ordinary strikes at 4 frames (basic) or 5 frames (heavy), as [A03](A03-timing-and-spacing.md) says. Use a 1 or 2-frame swing only when the move is meant to be "too fast to see".

### 2.3 Every method on one page

"Built" = already in this project. "Tested" = built by me in a scratch Godot 4.8 project with a free mannequin or an exported Star Rail model.

| Method | Use it for | Frames | Overused, it looks like | Cost here | State |
|---|---|---|---|---|---|
| **Weapon trail with arc fill** | Every weapon strike | Slices live 9 to 18 frames (Star Rail effect files); ours 9.6 | Neon ribbons on every small move | One small patch | Trail built, fill tested |
| **Overshoot pose** | Any hit | 1 frame a little past the contact pose, then back | Rubber limbs | None: a recipe key | Possible today |
| **Arm or leg stretch** | Punches, kicks, thrusts across the screen | 1 frame, at most 2 | Broken arm, giant hand | Small: a bone setting | Tested |
| **Limb smear** | Side-on swings without a weapon trail, over 75° in a frame | 1 frame, the one before contact | A character that "is a funny shape" (S3) | Medium: change 3 shaders | Tested |
| **Extra limbs** | Flurries, a joke, a rush of punches | 1 to 2 frames per copy | Noise, a spider | Medium | Tested |
| **Afterimages** | Dashes, dodges | 3 copies, one every 2 to 3 frames, each gone in 12 | A crowd, unclear pose | Small | Tested |
| **Whole-body smear** | A dash seen from the side | 1 frame at the start, 1 on arrival | Melting body | Medium | Tested |
| **Vanish dash** | Teleport strikes | Hidden 3 to 6 frames | The player loses the character | Small, but reset the cloth | Tested in part |
| **Radial blur** | Camera rush, ultimates | Peak on 1 frame, faded in about 10 | Headache, hidden art | Small | Tested |
| **True motion blur** | Nothing in ordinary battle | - | Muddy outlines | High | Not built |
| **Impact frame** | Critical, kill, ultimate | 2 to 4 frames | Flashing, a safety risk | None | Built |

Where the frame numbers come from:

- *Trail:* the lifetimes stored in Star Rail effect files are 0.15 s (9 frames), 0.3 s (18) and 0.38 to 0.4 s (23 to 24) (**verified**, T8). Our `blade_ember.tres` uses 0.16 s (**verified**, P1).
- *Overshoot:* 80 Level's write-up of Mariel Cartwright's GDC talk names "one frame overshooting your frame and then pulling back" (**verified** as a write-up, S4).
- *Smear:* Dave Bleja asks for "one (and only one) frame" for the exaggerated pose at impact (**verified**, S5). An animator's blog shows one-frame smears and says to "snap back to an accurate drawing" (**verified**, S3). These are 2D or 24-frame sources. One frame at 60 is shorter than one at 24, so 2 may be needed (**guess**).
- *Afterimages, vanish, extra limbs, radial blur fade:* **guess**. No maker's source I could open gives a number.
- *Impact frame:* the project's setting is 2 frames **at 30** a second, which is 4 at 60 (**verified**, P2).

### 2.4 What the makers say

- **Arc System Works** (*Guilty Gear Xrd*) used bone scaling "a LOT": for exaggeration and to hide or show parts. The slides call it "totally worth it" (**verified**, S6). The team said the fist is made slightly bigger in punches and the leg longer in kicks, and that the picture is only right from the game's camera (**verified**, S7, Japanese). Art director Sakamura repeated it in 2015: the arm lengthens in a punch and the leg whips in a roundhouse kick (**verified** as a press report, S8, Japanese).
- **CyberConnect2** (*Naruto Storm 2*) built an "anime blur": extra triangles on the ends of the body, moved by physics and then corrected by hand (**verified**, S9, Japanese).
- **miHoYo, Zenless Zone Zero:** the character skinning was rebuilt so that limbs can be scaled freely. The article says nothing about smears or afterimages (**verified**, S10, Japanese).
- **Star Rail:** in the decoded ultimate timelines of Archer, Mydei, Saber and Welt there are radial blur and speed line tracks, but **no track for afterimages, smears or hiding the body** (**verified**, P3). They could still be hidden inside effects or clips. Radial blur clips run from 29 to 428 frames; their strength could not be read.
- **Genndy Tartakovsky** said that computed motion blur "was basically my enemy because it blurs all these great drawings away" (**reported**, S1). The same study says blur does reduce strobing, the flicker of far-apart pictures.

**Rules for a good smear.** A 2025 research paper on smears for 3D animation gives clear rules (**verified**, S11). It was made for single objects, not for characters with arms, and its frames are film frames.

1. Stretch along the path, not in a straight line.
2. Do not smear past a sharp turn. It hides the end pose.
3. Do not smear an object's own spinning, only its travel.
4. On the contact frame, show the clean shape (or a squashed one). Stretch the frames just before and after so they reach the contact point.
5. Smears work when they change the outline as the camera sees it.

Bleja adds the most useful drawing rule: a smear "should feel like a composite of the start and end frames, not an average" (**verified**, S5).

### 2.5 Weapon trail: the arc fill (do this first)

**What is wrong today.** The trail stores one slice per frame and smooths between them. When the blade turns far in one frame, there is no slice on the curve, so the strip cuts the corner.

| Blade turn in one frame | Gap between today's trail and the true curve (blade tip 1.6 m from the shoulder) | The same turn spread over 2 frames |
|---|---|---|
| 30° | 0.05 m | 0.01 m |
| 60° | 0.20 m | 0.03 m |
| 90° | 0.43 m | 0.07 m |
| 120° | 0.73 m | 0.13 m |

(**verified**, T6.) Even A03's 4-frame basic strike turns the blade tip 64° and then 79° in its last two frames (**verified**, T12), so it needs the fill as well.

**The fix.** I added this to a copy of `game/battle/weapon_trail.gd` and played two recipes with it, standing and with the body dashing 0.3 m per frame. The strip followed the curve each time. It used up to 21 slices; the limit in `max_samples` is 24 (**verified**, T13). Raise `max_samples` to 40 to be safe (**guess**).

```gdscript
# 1. New variables, next to _mesh
var pivot_of: Callable              # returns the shoulder in world space; empty = trail works as before
var _pivot_was := Vector3.INF

# 2. In clear(), before _mesh.clear_surfaces():
	_pivot_was = Vector3.INF

# 3. In _on_pre_draw(), after _tips[last] = ... and before _rebuild():
	_fill_arc(last)

# 4. New functions
const FILL_DEG := 30.0              # fill only when the blade turned more than this
const SLICE_DEG := 12.0             # one extra slice per this many degrees

func _fill_arc(last: int) -> void:
	if not pivot_of.is_valid():
		return
	var pivot: Vector3 = pivot_of.call()
	var was := _pivot_was
	_pivot_was = pivot
	if last < 1 or not was.is_finite():
		return
	var b0 := _bases[last - 1] - was
	var t0 := _tips[last - 1] - was
	var b1 := _bases[last] - pivot
	var t1 := _tips[last] - pivot
	var deg := rad_to_deg(t0.angle_to(t1))
	if deg < FILL_DEG or deg > 170.0:   # near 180 degrees the curve's direction is unknown
		return
	var age0 := _ages[last - 1]
	var n := int(ceilf(deg / SLICE_DEG))
	for k in range(1, n):
		var w := float(k) / n
		var p := was.lerp(pivot, w)
		_bases.insert(last - 1 + k, p + _swing(b0, b1, w))
		_tips.insert(last - 1 + k, p + _swing(t0, t1, w))
		_ages.insert(last - 1 + k, age0 * (1.0 - w))

static func _swing(a: Vector3, b: Vector3, w: float) -> Vector3:
	return a.normalized().slerp(b.normalized(), w) * lerpf(a.length(), b.length(), w)
```

After `_trail.setup(...)` in `combatant_view.gd`, set the shoulder. Use the real name of the upper arm bone on that model:

```gdscript
var arm := _skeleton.find_bone("UpperArm bone name")
_trail.pivot_of = func() -> Vector3: return (_skeleton.global_transform * _skeleton.get_bone_global_pose(arm)).origin
```

The two lines for `combatant_view.gd` have **not** been run in the game. The patch itself has been run in the scratch project.

**Check the switch-off too.** The basic attack sheet (`basic_melee.tres`) turns the trail off exactly at contact (**verified**, P1). If that happens before the contact slice is stored, the last and biggest part of the swing gets no trail. Move `trail_off` from 0 to 1, a sheet frame being 1/30 s (**guess**; look at it in the game).

Godot 4.8's own new `Trail3D` node is not a replacement: across a jump it draws a flat straight strip (**verified**, T6).

### 2.6 Stretching an arm or leg

Godot 4.8 added `set_bone_skin_scale`, which "does not affect bone children" (**verified**, G1). On its own it leaves the hand behind. Add one `BoneSpaceAdjuster3D` node under the skeleton, and the hand moves out by the right amount, keeps its normal size, and carries the sword with it (**verified**, T1).

```gdscript
# once per model. ONE only: several of them stretch the arm several times (I made this mistake)
skeleton.add_child(BoneSpaceAdjuster3D.new())
# on the fast frame
skeleton.set_bone_skin_scale(upper_arm, Vector3(1, 1.2, 1))
skeleton.set_bone_skin_scale(forearm, Vector3(1, 1.2, 1))
# on the next frame: MUST go back
skeleton.set_bone_skin_scale(upper_arm, Vector3.ONE)
skeleton.set_bone_skin_scale(forearm, Vector3.ONE)
```

- **Which axis:** the one along the bone. It is **Y** on the mannequin and **X** on Star Rail models (**verified**, T1, T2). To find it, take the biggest number in the child bone's rest position.
- **Trap:** `reset_bone_poses()` does not undo it. `reset_bone_poses(true)` does (**verified**, T2).
- **In a clip:** a value track on `Skeleton3D:bones/N/skin_scale` with *nearest* interpolation switches on and off on the exact frame (**verified**, T2). `N` is the bone number.
- **Recipes and the clip importer cannot carry it today.** Recipes have no scale channel and the importer copies only rotations and the hips position (**verified**, P4). This agrees with [A02](A02-twelve-principles.md).
- **Camera:** stretch hardly shows when the arm points at the camera (**verified**, T1). For a punch toward the camera, make the fist 1.1 to 1.3 times bigger instead (**guess**; the idea is S7's).

### 2.7 Smearing an arm

The model has no smear shape, so a shader makes one: the skin on the back side of the arm is turned back along the swing, and the front side stays where it is. It worked on a plain mannequin with an outline (**verified**, T3). I wrote it from the idea; no code was copied from the SMEAR project.

**Look at the picture before you keep it.** In a side-on swing it reads as a drawn smear (picture `t9.png`). From behind the character, with the hand near the head, it looks like feathers and adds nothing to the arc-filled trail (picture `t12.png`). So: trail first, smear only when the arm swings across the open side of the body.

```glsl
// add to toon_body, toon_face and toon_outline, or the outline stays behind
instance uniform vec3 smear_pivot = vec3(0.0);        // shoulder, world space
instance uniform vec3 smear_axis = vec3(0.0, 1.0, 0.0); // axis the arm turned around, world space
instance uniform float smear_angle = 0.0;             // radians to cover; 0 = off
instance uniform vec3 smear_tip = vec3(0.0);          // a little past the hand, world space
instance uniform float smear_radius = 0.12;           // metres around the arm that may move
vec3 smear_rot(vec3 p, vec3 k, float a) { return p * cos(a) + cross(k, p) * sin(a) + k * dot(k, p) * (1.0 - cos(a)); }
vec3 smear(vec3 w) {
	if (smear_angle == 0.0) return w;
	vec3 limb = smear_tip - smear_pivot; float len = length(limb); vec3 l = limb / len;
	vec3 r = w - smear_pivot; float t = dot(r, l) / len;
	vec3 off = r - l * dot(r, l);
	if (t < 0.05 || length(off) > smear_radius) return w;
	vec3 fwd = normalize(cross(smear_axis, l));
	float side = dot(off, fwd) / smear_radius;
	float ragged = 0.65 + 0.35 * sin(t * 46.0);
	float k = smoothstep(0.15, -0.35, side) * smoothstep(0.05, 0.35, t) * ragged;
	return smear_pivot + smear_rot(r, smear_axis, -smear_angle * k);
}
// first line of vertex(), before anything reads VERTEX:
// VERTEX = (inverse(MODEL_MATRIX) * vec4(smear((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz), 1.0)).xyz;
```

```gdscript
# d_prev and d_now = direction from shoulder to hand on the last drawn frame and on this one
mesh.set_instance_shader_parameter("smear_pivot", shoulder)
mesh.set_instance_shader_parameter("smear_axis", d_prev.cross(d_now).normalized())
mesh.set_instance_shader_parameter("smear_tip", hand + d_now * 0.12)
mesh.set_instance_shader_parameter("smear_angle", d_prev.angle_to(d_now) * 0.7)   # 0.0 on every other frame
mesh.extra_cull_margin = 2.0   # or the arm may disappear at the screen edge
```

**Alternatives.** The free SMEAR add-on for Blender makes smears from a keyed 3D animation (**verified** from its page and code, S12; not run). That bakes a special mesh per move, which is more work per character. A ready smear mesh swapped in for a frame also works, but someone has to model it. The shader needs no modelling per character, only the names of the shoulder and hand bones.

### 2.8 Afterimages and extra limbs

**Build:** make 3 or 4 extra `Skeleton3D` nodes once. Each holds a `MeshInstance3D` that shares the character's `mesh` and `skin`. To leave a copy, copy the bone poses across and show it.

```gdscript
func snap(src: Skeleton3D, ghost: Skeleton3D) -> void:   # ghost.top_level = true, same bones and rests as src
	ghost.global_transform = src.global_transform
	for b in src.get_bone_count():
		ghost.set_bone_pose(b, src.get_bone_pose(b))
		ghost.set_bone_skin_scale(b, src.get_bone_skin_scale(b))
	ghost.visible = true
```

- **Cost:** 0.012 ms per copy with 65 bones and 0.059 ms with 294 bones on the processor. Baking the mesh with `bake_mesh_from_current_skeleton_pose` took 6 ms, about 100 times more. Do not bake (**verified**, T4). Drawing cost on a real graphics card was not measured. Each copy draws the whole character again.
- **Fade:** use a *dither* (drop pixels in a fixed 4 × 4 pattern) instead of transparency. It needs no sorting, and arms do not show through the body (**verified**, T4).
```glsl
shader_type spatial;
render_mode unshaded;
instance uniform vec4 c = vec4(0.2, 0.6, 1.0, 0.5);   // colour, and how much is left: 1 = full, 0 = gone
void fragment() {
	int i = (int(FRAGCOORD.x) & 3) + 4 * (int(FRAGCOORD.y) & 3);
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	if ((m[i] + 0.5) / 16.0 > c.a) discard;
	ALBEDO = c.rgb;
}
```

- **Look:** one flat colour, no outline, no shadow (**guess**: the copies must not compete with the real pose).
- **Extra limbs:** the same copies with everything cut away except a tube around the arm, at 35, 60 and 100% cover (**verified**, T11). The film study found multiples in only two scenes, both of repeated running (**verified**, S1). Keep them for repeated moves.

### 2.9 Dashes, vanishing and teleports

The project's `move_to()` slides the body, so a dash is a series of jumps, not one. A dash of 3 m in 6 frames is about 0.5 m per frame.

**Order for a vanish dash:**

| Step | Frame | What |
|---|---|---|
| 1 | 0 | Hold a clear take-off pose first, at least 6 frames (**guess**) |
| 2 | 0 | Puff or streak at the old place, hide the body, stop and clear the trail |
| 3 | 1 | Move the body with `place()`, or set the position |
| 4 | 1 | `reset()` the cloth and hair |
| 5 | 2 to 5 | Stay hidden. The camera shows where the character will come out |
| 6 | 4 to 6 | Streak or flash at the new place, show the body **in the strike or landing pose** |

**Reset cloth and hair while hidden, at least one frame before showing.** With a 0.48 m chain of spring bones and a 6 m teleport, no reset left the tip up to 0.70 m off for 23 frames. Hiding for 5 frames without a reset still left 18 bad frames. Reset while hidden left none. If the springs run on the physics clock, a reset on the very frame you show leaves 1 bad frame, because Godot does it a moment later (**verified**, T5). `place()` already resets the cloth; a dash that sets `position` directly does not (**verified**, P5).

**Warning:** `place()` also makes the new spot the character's home position (**verified**, P5). For a dash that must return, save the old home first or write a small new function.

**The clip-change trap.** `pose_inertializer.gd` softens the first frames after a clip change. A jump **inside** a clip survives. A jump on the **first frame of a new clip** is melted into a slide (**verified** by reading, P6). Put the wind-up pose and the strike in the same clip.

### 2.10 Blur and impact frames

- **Godot 4.8 has no built-in motion blur** (**verified**, G2). It could be written with movement data from the renderer. I did not build it and do not advise it: it softens the outlines that anime models depend on, and that is Tartakovsky's complaint above.
- **Radial blur** is a full-screen shader. My test used 12 samples, strength 0.12 and a clear circle of 0.18 screen heights, and the character stayed sharp (**verified**, T11). A Japanese effects artist studied Archer's ultimate and saw the blur peak on the **first frame after a cut** (**verified** as their observation, S13). Details belong to [F04](../F04-screen-effects.md).
- **Impact frames** already exist (`impact_frame.gd`) and are limited to one per 0.34 s. Keep that. The web safety rule is at most **three flashes in any one second**, and strong red is more dangerous (**verified**, S14).

### 2.11 What is already solved here, and what is missing

| Part | State (**verified** in the repo) |
|---|---|
| Weapon trail | Built. Needs the arc fill |
| Hit-stop | Built: 3, 6, 8, 10 and 8 frames **at 30** for light, heavy, critical, kill, ultimate. That is 6, 12, 16, 20 and 16 at 60 |
| Impact frame, speed lines | Built |
| True one-frame jump in a recipe | Built: ease word `hold`. The A04 brief says recipes have no easing per key. That is out of date |
| Afterimages, vanish, stretch, smear, radial blur | Missing. `timeline_cue.gd` has no cue for any of them |
| Lint and library check for jumps | Built, but they cannot be told that a jump is on purpose |

**Trade-off.** A bigger set of effects gives more variety but needs new cues, new checks and testing on every model. The arc fill gives most of the gain for one small change. Next would be the vanish order plus afterimages, because dashes happen in many moves. Arm stretch is third. The smear shader is last.

## 3. Rules table

| Rule | Numbers (60 frames per second) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 1. Draw the strong wind-up and contact poses before adding any speed effect | 2 poses, both readable as a black shape | All attacks | Eye | S1, A05 | verified idea |
| 2. Use a normal strike unless the move is meant to be "too fast to see" | 4 frames basic, 5 heavy | Basic, heavy | Lint, `measure_clips.gd` | A03 | guess from A03's data |
| 3. Put a one-frame jump only inside the strike or a dash | Never in idle, wind-up, hold, return, hit reactions, victory | All | Script: jump frame lies between strike start and contact + 1 | T7, A01 | guess |
| 4. Give every hand jump a trail or another bridge | Hand moves over 0.25 m in a frame | Attacks | Script: `check_jumps.gd` | T7 | guess, from data |
| 5. Fill the trail along the curve | Blade turns over 30° in a frame; 1 slice per 12° | Weapon strikes | Eye: the strip is curved | T6, T12, T13 | verified fix, guess limits |
| 6. For a jump, key the pose with the ease word `hold` | Key the in-between at contact − 1 and the hit at contact | 2-frame strikes | Lint shows "strike too fast"; expected here | T12 | verified |
| 7. Move all arm channels of the in-between pose by the same share | 62% of the way in the example | 2-frame strikes | Eye: no kink in the trail | T12 | verified on one move |
| 8. Do not let the arm turn more than the project's checks allow in one frame | Under 100° (`qa_library.gd` fails 6,000° per second). Lint warns at 80° and fails at 108° | Attacks | `lint_recipe.py`, `qa_library.gd` | P7 | verified as the project's limits |
| 9. Let hips lead by 2 frames and chest by 1, also in a jump | 2 and 1 | Attacks | `measure_clips.gd`, "Order" | A03 | verified in A03's test |
| 10. Keep the contact frame clean: no smear, no stretch | 0 smear frames at contact | Attacks | Script: smear angle is 0 on the contact frame | S11 | verified for objects, guess for characters |
| 11. Hold after contact | 14 to 20 basic, 24 to 36 heavy | Attacks | Lint, hold length | A01 | guess in A01 |
| 12. Stretch an arm for one frame, then reset it | 1.2 on upper arm and forearm, 1 frame | Punch, kick, thrust | Script: skin scale is 1 on every other frame | T1, T9 | tested; 1.2 is a guess |
| 13. Add only one `BoneSpaceAdjuster3D` per skeleton | 1 | Moves with stretch | Script: count nodes | T12 | verified |
| 14. Smear only a side-on swing, on the frame before contact | Arm turns over 75° or hand moves over 0.70 m; cover 70%; 1 frame | Unarmed or special attacks | Eye, from the battle camera | T3, T7, T12 | guess limits |
| 15. Never smear or fill across a change of direction | Skip above 170°, and when the swing reverses | Combos | Script: compare swing direction with the frame before | S11 | verified idea |
| 16. Measure jumps between drawn frames, not from clip time | - | All, above all enemies | Code review | A03's test M4 (its recipes would run 1.41 to 2.20 times faster on an enemy) | verified |
| 17. Use few afterimages | 3 copies, 2 to 3 frames apart, gone in 12 | Dash, dodge | Eye | T4 | guess |
| 18. Copy bone poses for afterimages. Do not bake meshes | 0.06 ms against 6 ms | Dash, dodge | Code review | T4 | verified |
| 19. Hide a vanish dash for a short time | 3 to 6 frames | Teleport strikes | Script: hidden frame count | first pass | guess |
| 20. Reset cloth and hair while hidden | At least 1 frame before showing | Every teleport | Eye, or bone distance from rest | T5 | verified |
| 21. Cover a body jump outside a normal dash tween | Hips move over 0.30 m in a frame | Teleports | `check_jumps.gd`, hips | T7 | guess |
| 22. Keep the wind-up and the jump in one clip | - | All jumps | Code: no clip change on the jump frame | P6 | verified |
| 23. Export and bake at 60 keys per second | 60 | All clips with jumps | Script: key spacing 0.0167 s | T10 | verified |
| 24. One special speed effect per move, on its biggest hit. The trail does not count | 1 | Skills, ultimates | Eye | S3 for the idea | guess number |
| 25. Keep impact frames rare and spaced | Critical, kill, ultimate only; 0.34 s apart; never over 3 flashes a second | Big hits | `flash_limiter.gd` | S14, P2 | verified |
| 26. No motion blur on characters | 0 | All | Eye | S1, G2 | guess, backed by one director |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The strike skips, as if frames were lost | A jump with no bridge, or weak poses on both sides | Trail with arc fill. Then strengthen both poses |
| The sword trail is a straight strip or cuts through the head | One slice per frame on a big turn | Arc fill (2.5) |
| The trail has a notch or a spike | Wrist or forearm runs ahead in the in-between pose, or the arm is stretched on that frame | Same share for all arm channels. Do not stretch while a trail is on |
| The arm looks broken for a moment | Stretch or smear shown too long, or on the contact frame | 1 frame, before contact, clean contact |
| The hand is left behind, or its skin tears | Skin scale without `BoneSpaceAdjuster3D` | Add one adjuster |
| The hand or sword is far too big | Pose scale was used, which passes on to children | Use skin scale |
| The arm stays long after the move | Scale was never reset | Set to `Vector3.ONE`, or `reset_bone_poses(true)` |
| The arm gets longer with each move | More than one adjuster | Keep one |
| The outline stays in the old place | Smear added to the body shader only | Add it to body, face and outline |
| The smear looks like feathers | Seen from behind, or the hand is near the head | Turn the smear off for that move |
| The smeared arm disappears at the screen edge | Godot thinks the mesh is off screen | `extra_cull_margin = 2.0` |
| Hair or skirt whips after a teleport | Springs still remember the old place | `reset()` while hidden |
| A sharp jump turns into a soft slide | It sits on the first frame of a new clip, or the clip has 30 keys a second | Move it inside the clip. Bake at 60 |
| The arm swings the wrong way just before a jump | `cubic` curve | `"interp": "eased"` with `hold` |
| Arms show through the body in afterimages | Plain transparency | Dither fade |
| The game stutters on a dash | Meshes are baked for ghosts | Copy bone poses |
| The player loses the character | Hidden too long, or the camera moved at the same time | At most 6 frames. Move the camera before or after |
| It works on heroes and looks wild on enemies | Enemy clips are played faster | Measure between drawn frames (rule 16) |
| Nothing feels special any more | Every hit has every effect | Rule 24 |

## 5. Worked example: a basic slash that crosses in two frames

This is A03's "Light" basic strike with one change: the right arm crosses in **2 frames instead of 4**. Hips and chest still lead. Use it for a "too fast to see" hit, not as the normal attack.

| Pose | Frame | Seconds | Body | Right arm | Bridge |
|---|---|---|---|---|---|
| Start | 0 | 0 | Standing | Relaxed | - |
| Wind-up reached | 14 hips, 15 chest, 16 arm | 0.23 to 0.27 | Hips turned 22° away, sunk 6 cm | Raised, elbow bent 65° | - |
| Wait ends | 20 hips, 21 chest, **24 arm** | 0.33 to 0.40 | Starts to turn in | Still holds the wind-up | Trail is already on (the game's sheet starts it 12 frames before contact) |
| **In-between** | **25** | 0.4167 | Hips have arrived (24), chest arrives | **62% of the way** | Arc fill (blade tip turned 97°) |
| **Contact** | **26** | 0.4333 | Weight moves to the front foot | Clean contact pose, elbow nearly straight | Arc fill (55°). Hit effect. The game freezes for 6 frames |
| Follow-through | 33 | 0.55 | Hips 20° past centre | Down across the body | Trail fades |
| Hold ends | 48 | 0.80 | Drifts 0.6° | Still | - |
| Home | 74, arm and hand 76 to 78 | 1.23 to 1.30 | Standing | Relaxed | - |
| End | 80 | 1.33 | | | - |

**Test results** (**verified**, T12). The recipe was built by the project's own `build_library.gd` on a free mannequin.

| Check | A03 Light, 4 frames | This recipe, 2 frames |
|---|---|---|
| Lint | 0 FAIL, 0 WARN | 0 FAIL, 2 WARN: "102 degrees in one frame" and "strike too fast". Both are on purpose |
| `qa_library.gd` | 0 FAIL, 1 WARN (3,514° per second) | 0 FAIL, 1 WARN (3,874° per second) |
| Biggest hand step | 0.58 m | 0.79 m |
| Biggest arm turn in a frame | 67° | 84° |
| Biggest blade-tip turn in a frame | 79° | 97° |

In still pictures, the arc fill made both versions read as one swing. The smear added little from this camera.

**The complete recipe.** Save it as `tools/anim/recipes/A04Snap.json`.

```json
{
 "name":"A04Snap",
 "length":1.3333,
 "loop":false,
 "hold_end":false,
 "interp":"eased",
 "side":"right",
 "base":"stance_relaxed",
 "keys":{
  "Hips_pos":[[0.2333,-0.02,-0.06,-0.08,"out"],[0.3333,-0.02,-0.07,-0.09,"inout"],[0.4,0,-0.11,0.12,"in"],[0.55,0.02,-0.14,0.15,"out"],[0.8,0.02,-0.14,0.15,"inout"],[1.2333,0,-0.012,0,"inout"]],
  "Hips":[[0.2333,0,-22,0,"out"],[0.3333,0,-22,0,"inout"],[0.4,4,6,0,"in"],[0.55,5,20,0,"out"],[0.8,5,20,0,"inout"],[1.2333,0,0,0,"inout"]],
  "Spine":[[0.25,-2.1,-9.1,0.0,"out"],[0.35,-2.4,-10.5,0.0,"inout"],[0.4167,3.5,4.2,0.0,"in"],[0.55,4.9,10.5,0.0,"out"],[0.8,5.5,10.5,0.0,"inout"],[1.2333,2,0,0,"inout"]],
  "Chest":[[0.25,-2.1,-9.1,0.0,"out"],[0.35,-2.4,-10.5,0.0,"inout"],[0.4167,3.5,4.2,0.0,"in"],[0.55,4.9,10.5,0.0,"out"],[0.8,5.5,10.5,0.0,"inout"],[1.2333,1,0,0,"inout"]],
  "UpperChest":[[0.25,-1.8,-7.8,0.0,"out"],[0.35,-2.1,-9.0,0.0,"inout"],[0.4167,3.0,3.6,0.0,"in"],[0.55,4.2,9.0,0.0,"out"],[0.8,4.2,9.0,0.0,"inout"],[1.2333,0,0,0,"inout"]],
  "Neck":[[0.2667,0.0,22.0,0.0,"out"],[0.3667,0.0,25.0,0.0,"inout"],[0.4333,-2.0,-8.0,0.0,"in"],[0.55,0.0,-22.0,0.0,"out"],[0.8,0.0,-22.0,0.0,"inout"],[1.3,-2,0,0,"inout"]],
  "Head":[[0.2667,0.0,22.0,0.0,"out"],[0.3667,0.0,25.0,0.0,"inout"],[0.4333,-2.0,-8.0,0.0,"in"],[0.55,0.0,-22.0,0.0,"out"],[0.8,0.6,-22.0,0.0,"inout"],[1.3,-1,0,0,"inout"]],
  "L_UpperArm":[[0.2667,-42,0,-48,"out"],[0.3667,-42,0,-48,"inout"],[0.4333,5,0,-44,"in"],[0.55,18,0,-40,"out"],[0.8,18,0,-40,"inout"],[1.2667,-4,0,-54,"inout"]],
  "L_LowerArm":[[0.2667,-38,0,0,"out"],[0.3667,-38,0,0,"inout"],[0.4333,-32,0,0,"in"],[0.55,-32,0,0,"out"],[0.8,-32,0,0,"inout"],[1.2833,-16,0,0,"inout"]],
  "L_curl":[[0.2667,0.3,"out"],[0.3667,0.3,"inout"],[0.4333,0.3,"in"],[0.55,0.3,"out"],[0.8,0.3,"inout"],[1.2333,0.25,"inout"]],
  "L_FootPos":[[0.2333,0.06,0,0.08,"out"],[0.3333,0.06,0,0.08,"inout"],[0.4,0.1,0,0.2,"in"],[0.55,0.1,0,0.2,"out"],[0.8,0.1,0,0.2,"inout"],[1.2333,0,0,0,"inout"]],
  "L_Foot":[[0.2333,0,-5,0,"out"],[0.3333,0,-5,0,"inout"],[0.4,0,0,0,"in"],[0.55,0,0,0,"out"],[0.8,0,0,0,"inout"],[1.2333,0,0,0,"inout"]],
  "R_Shoulder":[[0.2667,0,0,-10,"out"],[0.4,0,0,-10,"inout"],[0.4167,0.0,8.7,-3.8,"hold"],[0.4333,0,14,0,"hold"],[0.55,0,14,0,"out"],[0.8,0,14,0,"inout"],[1.2333,0,0,5,"inout"]],
  "R_UpperArm":[[0.2667,-22,0,-70,"out"],[0.4,-25,0,-74,"inout"],[0.4167,-23.1,45.9,-28.1,"hold"],[0.4333,-22,74,0,"hold"],[0.55,34,108,0,"out"],[0.8,34,108,0,"inout"],[1.2667,-4,0,54,"inout"]],
  "R_LowerArm":[[0.2667,-65,0,0,"out"],[0.4,-65,0,0,"inout"],[0.4167,-28.4,0.0,0.0,"hold"],[0.4333,-6,0,0,"hold"],[0.55,-14,0,0,"out"],[0.8,-14,0,0,"inout"],[1.2833,-16,0,0,"inout"]],
  "R_Hand":[[0.2667,-20,0,0,"out"],[0.4,-20,0,0,"inout"],[0.4167,-7.6,0.0,27.9,"hold"],[0.4333,0,0,45,"hold"],[0.55,0,0,60,"out"],[0.8,0,0,60,"inout"],[1.3,0,0,0,"inout"]],
  "R_curl":[[0.2667,1.0,"out"],[0.3667,1.0,"inout"],[0.4333,1.0,"in"],[0.55,1.0,"out"],[0.8,1.0,"inout"],[1.2333,0.25,"inout"]],
  "R_FootPos":[[0.2333,-0.04,0,-0.16,"out"],[0.3333,-0.04,0,-0.16,"inout"],[0.4,-0.04,0,-0.14,"in"],[0.55,-0.04,0,-0.14,"out"],[0.8,-0.04,0,-0.14,"inout"],[1.2333,0,0,0,"inout"]],
  "R_Foot":[[0.2333,0,-30,0,"out"],[0.3333,0,-30,0,"inout"],[0.4,0,-25,0,"in"],[0.55,0,-25,0,"out"],[0.8,0,-25,0,"inout"],[1.2333,0,0,0,"inout"]]
 }
}
```

**To change another recipe the same way**

1. Start from a recipe that already has good wind-up and contact poses. Call the contact frame `C`.
2. On the strike arm's channels only (`R_Shoulder`, `R_UpperArm`, `R_LowerArm`, `R_Hand`), move the end-of-wait key to `C − 2`. Keep the ease `inout`.
3. Add a key at `C − 1`. Each number = wind-up + 0.62 × (contact − wind-up). Ease `hold`.
4. Change the contact key's ease to `hold`. Its numbers stay.
5. Leave hips, spine, chest, head and feet as they were.
6. Run lint. "Strike too fast" is expected. Any FAIL is not.
7. Build it, look at the strip, and check the trail in the game.

### A second pattern: a vanish strike (plan, not tested in the game)

| Frame | Body | Cover |
|---|---|---|
| 0 to 18 | Take-off pose, low, weight back | Small glow |
| 19 | Hidden | Streak at the old place, trail cleared |
| 20 | Moved behind the enemy, cloth reset | - |
| 21 to 23 | Still hidden | Line of light along the path |
| 24 | Shown **in the follow-through pose**, blade already past the enemy | Arc-shaped slash effect on the enemy |
| 24 to 44 | Holds the pose | Hit lands at about frame 34, late on purpose |
| 45 on | Returns home, or a second vanish | - |

All numbers here are a **guess**. The order in frames 19 to 24 is tested (T5).

## 6. What is unknown or disputed

- **No person has judged any of this in motion.** I looked at still frames only, so "looks good" and "looks like feathers" above are my view of pictures. The first real test is to play the arc fill in a battle.
- **The limits are guesses.** 0.25 m, 30°, 0.70 m and 75° come from what Star Rail clips do and from the trail test. No source gives a limit for a 60-frame game with a fixed camera.
- **One frame or two at 60?** The advice "one frame" comes from 2D games and film, where a frame lasts longer. Try one, then two.
- **How to end the jump.** Many sources praise a full stop after the fast part (S1, S2). In the Star Rail clips only 16 of 73 jumps are followed by three still frames; the rest slow down. The game's own hit-stop, which I cannot see in clips, may supply the stop.
- **Overshoot at contact.** The 80 Level write-up supports one frame past the pose (S4). The smear paper wants the contact clean (S11). They fit together if the overshoot pose is a correct, unstretched pose.
- **Does Star Rail stretch limbs in battle?** Unknown. Our importer drops bone scale, so our clips cannot show it.
- **Does Star Rail use afterimages?** None appear in the four ultimates we decoded. I found no maker's statement either way.
- **Motion blur is disputed.** It does reduce flicker between far-apart frames (S1). For outlined characters I advise against it, on one director's word and my own judgement.
- **Not tested:** real graphics card cost, the game itself, face shape changes on afterimages, per-object motion blur, the SMEAR add-on, and the vanish pattern as a whole.
- **Could not be opened:** the SMEAR 2024 paper (I read its project page, README and code instead); "Velocity Skinning" (2021), the closest real-time method for characters, stopped by a check for humans; Mariel Cartwright's GDC talk video; a 2018 thesis named "Smearframes in Video Games" (server down). General web search is switched off for this account, so I may have missed Chinese and Japanese talks in particular. I found **no** Chinese-language source on this topic.

**Corrections to the first pass**

- `anime-games.md` says *Storm 2* used blur on punches and cites Siliconera. That page says nothing about it (**verified**). Use S9 instead.
- `timing-and-speed.md` gives impact frames as 1 to 2 frames. The project's setting equals 4 frames at 60.
- The first pass suggests swapping in a smear mesh. The shader in 2.7 avoids that work.

**Related topics:** [A01](A01-stiff-and-janky.md) (unwanted pops), [A02](A02-twelve-principles.md) (squash and stretch through the pose), [A03](A03-timing-and-spacing.md) (frame counts), [A05](../A05-posing.md) (poses), [A07](../A07-frame-rate-style.md) (held frames), [A08](../A08-impact-and-weight.md) (impact), [D05](../D05-trails-and-effects-with-motion.md) (trails), [F04](../F04-screen-effects.md) (screen effects).

## 7. Sources

All opened or run on 2026-12-23.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | Chris Carter, "Exaggerated Cartoon Style Motion in Hotel Transylvania", IJCGA 9(4), October 2019: https://aircconline.com/ijcga/V9N4/9419ijcga03.pdf (pages 1, 8 to 11 read). Its quotes of Tartakovsky and Kricfalusi are second-hand | 2.2, 2.4, 2.8, 2.10 | verified; quotes reported |
| S2 | Jonathan Cooper, "The 12 Principles of Animation in Video Games", 13 May 2019: https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games | 2.2 | verified |
| S3 | canmom, "Smears", 19 July 2020: https://canmom.art/animation/smears | 2.3 | verified (one animator's own site) |
| S4 | 80 Level on Mariel Cartwright's GDC 2014 talk, 28 March 2020: https://80.lv/articles/tips-on-making-fluid-and-powerful-animations | 2.3 | verified as a write-up |
| S5 | Dave Bleja (*Spryke*), "5 tips to make your game animations better", 18 October 2016: https://www.gamedeveloper.com/design/5-tips-to-make-your-game-animations-better | 2.3, 2.4 | verified |
| S6 | Junya Motomura (Arc System Works), GDC 2015 slides: https://media.gdcvault.com/gdc2015/presentations/Motomura_Junya_GuiltyGearXrd.pdf | 2.4 | verified |
| S7 | 4Gamer, *Guilty Gear Xrd* technique article, part 2, 26 July 2014 (Japanese): https://www.4gamer.net/games/216/G021678/20140714079/ | 2.4, 2.6 | verified |
| S8 | Famitsu on Sakamura's CEDEC 2015 talk, 27 August 2015 (Japanese): https://www.famitsu.com/news/201508/27087024.html | 2.4 | verified as a report |
| S9 | 4Gamer on CyberConnect2's limited animation, 15 February 2010 (Japanese): https://www.4gamer.net/games/074/G007477/20100215011/ | 2.4 | verified |
| S10 | GameSpark, *Zenless Zone Zero* team, 11 December 2024 (Japanese): https://www.gamespark.jp/article/2024/12/11/147674.html | 2.4 | verified |
| S11 | Tremolieres, Basset, Bénard, Barla, "Trajectory-aware Smears for Stylized 3D Animations", MIG 2025: https://inria.hal.science/hal-05312089 | 2.4, rules 10, 15 | verified (pages 1 to 6) |
| S12 | SMEAR: project page https://mostyle.github.io/blog/sig2024 , add-on https://extensions.blender.org/add-ons/smear/ , code https://github.com/MoStyle/SMEAR at `0dba837` (CeCILL 2.1 licence: learn from it, do not paste it) | 2.7 | verified; the paper itself not read |
| S13 | Kurie, study of Archer's ultimate, 15 August 2025 (Japanese): https://zenn.dev/kurie/articles/92d28d010313b5 | 2.10 | verified as one artist's observation |
| S14 | W3C, "Three Flashes or Below Threshold", updated 17 September 2025: https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html | 2.10 | verified |

**Godot** (source at `6b1d992`, documentation at `c82889b`)

| Id | What | Mark |
|---|---|---|
| G1 | `Skeleton3D.set_bone_skin_scale`, `reset_bone_poses`, `BoneSpaceAdjuster3D`, `SpringBoneSimulator3D.reset`, `Trail3D`: class reference and code, https://github.com/godotengine/godot | verified |
| G2 | "Godot does not have built-in support for motion blur": `tutorials/animation/creating_movies.rst` in https://github.com/godotengine/godot-docs | verified |

**This project** (commit `92c1846`, all **verified** by reading)

| Id | What |
|---|---|
| P1 | `game/battle/weapon_trail.gd`, `content/presentation/` trail looks, `content/presentation/timelines/basic_melee.tres` |
| P2 | `content/presentation/feedback.tres`; `game/content_types/feedback_library.gd` (`FPS := 30`); `impact_frame.gd`; `flash_limiter.gd` |
| P3 | `docs/research/results/hsr-ult-timing/*_timeline_decoded.json` |
| P4 | `tools/anim/pose_lib.gd`, `tools/anim/import_clip.gd` |
| P5 | `game/battle/combatant_view.gd`, `place()` and `move_to()` |
| P6 | `game/battle/pose_inertializer.gd` |
| P7 | `tools/anim/lint_recipe.py`, `tools/anim/qa_library.gd` |

**My tests.** Scripts, pictures and raw results are in the shared project files under `research/A04 showing speed/`. Nothing in the game was changed. Pictures were drawn by a software renderer.

| Id | Test | Limits |
|---|---|---|
| T1 | Five ways to stretch a forearm (`t1_stretch.gd`) | One mannequin |
| T2 | Stretch as an animation track, and resetting it (`t2_track.gd`); arm axis read from a Star Rail model | - |
| T3 | Limb smear shader (`t3_smear.gd`) | Simple toon shader, not the game's |
| T4 | Afterimage cost and four ways to fade (`t4_ghost.gd`, `ghost_pool.gd`) | Processor time only |
| T5 | Teleport with spring bones, seven orders (`t5_vanish.gd`) | One simple chain |
| T6 | Trail shape across a jump, and `Trail3D` (`t6_trail.gd`) | - |
| T7 | Jumps in 9 Star Rail models (`check_jumps.gd`, `hsr-one-frame-jumps.txt`) | Metres approximate; bone scale missing |
| T8 | Effect lifetimes in decoded Star Rail files (`hsr_trail_lifetimes.py`) | Archer, Saber and Welt files, partly ultimates |
| T9 | A 135° swing frame by frame, plain and bridged (`t9_example.gd`) | Pose made by script |
| T10 | A one-frame jump baked at 30 and 60 keys (`t8_bake.gd`). 60 keeps it. 30 adds a 45° picture in the middle of a 90° jump | - |
| T11 | Extra arms and radial blur (`t11_multi_radial.gd`); body smear (`t10_dash.gd`) | Stills only |
| T12 | The recipe above, built, linted and drawn (`t12_recipe.gd`, `speed_bridge.gd`) | One camera, one move |
| T13 | The trail patch (`t13_patch.gd`, `weapon_trail_arc.gd`) | Scratch copy, not the game |
