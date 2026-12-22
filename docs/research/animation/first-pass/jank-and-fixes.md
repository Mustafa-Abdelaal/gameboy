# Why 3D animation looks stiff or janky, and how to fix each cause

> **Read this first**
> 1. Most "jank" is one of four things: every step the same size, everything moving at the same moment, no wind-up or settle, or a sudden jump (pop) between two frames.
> 2. Fast is fine when it is on purpose: hold a wind-up, cross the distance in 1 to 3 frames, then settle. A jump anywhere else is a bug.
> 3. Numbers are marked **V** (verified: read on a primary source page), **R** (reported: second-hand or a search snippet) or **G** (my guess: test it before trusting it).

## Words used here

- **Frame**: one picture. At 60 frames per second (fps) one frame is about 17 ms. All frame counts below are at 60 fps unless said otherwise.
- **Bone / joint**: the pieces of the hidden skeleton that move the model, and the points where they bend.
- **Key (keyframe)**: a pose the animator sets. The computer fills the frames between keys.
- **Interpolation**: how those in-between frames are filled. *Linear* means equal steps. *Cubic* means a smooth curve.
- **Spacing**: how far something moves from one frame to the next. **Easing**: spacing that speeds up or slows down.
- **Clip**: one saved animation. **Blend**: mixing the end of one clip into the start of the next.
- **Anticipation**: the wind-up before a move. **Overshoot**: going a bit past the target and coming back. **Settle**: the small motion that comes to rest after that.
- **Hit stop**: freezing both fighters for a few frames when a hit lands.
- **Smear**: a stretched or multiplied shape shown for a frame or so to suggest speed.
- **IK (inverse kinematics)**: you place the hand or foot, and the computer works out the elbow or knee.
- **Root / hips**: the bone that carries the whole body.
- **Pop**: a visible one-frame jump.
- **Jerk**: how suddenly the acceleration (change of speed) changes. High spikes look like twitches.

Character scale assumed for distances: about 1.7 m tall.

## One decision before anything else: smooth or stepped

Anime games use two opposite styles.

| Style | What it is | Looks like |
|---|---|---|
| Smooth | In-between frames are filled by curves | Fluid 3D, "buttery" |
| Stepped | No in-betweens; each pose is held a few frames | Hand-drawn anime |

Arc System Works turned interpolation off in Guilty Gear Xrd, because in-betweens made it "look more 3D" (V, source 1). It only worked with a lot of extra work: about 500 bones per character (V), heavy use of bone scaling, and hand-adjusting every bone on every key (V, source 1).

**My pick (G):** go smooth. Stepped motion made by a script would most likely just look like a low frame rate. I found no source describing how Honkai: Star Rail or Genshin animate.

## 1. Timing and spacing

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Robot arm: starts and stops dead | Linear interpolation, equal steps | Ease in and out, or cubic curves. Not every move needs both: a falling thing eases in and lands hard (V) | Speed of a hand or foot stays within 5% for 10+ frames (G) | 2, 3 |
| Floaty, no weight | The same soft ease on everything | Vary it: fast starts for strikes, long soft tails for recovery (R) | All moving keys use the same curve shape (G) | 3, 4 |
| Sluggish, no snap | No contrast between slow and fast | Slow wind-up, hold, very fast strike, slow return. Strike in 2 to 5 frames (G), wind-up 3 to 8 times longer than the strike (G) | Fastest frame speed divided by average speed is under 3 (G) | 5, 6 |
| Twitchy, nervous | Keys too close with changing direction | Remove extra keys; one clear path per move (G) | Speed direction reverses more than twice in 10 frames (G) | - |
| Overshoots that wobble like jelly | Too many bounces, or a cubic curve shooting past | One overshoot only (R). In Godot use the "Makima" curve, which overshoots less and stays flat across 3 or more equal keys (V) | Count direction changes after the target; more than 2 is a flag (G) | 7, 8 |

## 2. Poses

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Stiff like a doll | All body parts start and stop on the same frame | Move in a chain: ankle, knee, hips (V), then chest, shoulder, elbow, hand (R). Offset each step by 2 to 4 frames (G) | Find each bone's start and peak-speed frame; flag if most fall on the same frame | 5, 9 |
| Torso looks like a box | Hips, chest and head move as one block | Hips lead, chest follows, head last (R). Twist chest against hips 10 to 30 degrees on attacks (G) | Angle between hip and chest turn barely changes (under 3 degrees) (G) | 9 |
| Mannequin look ("twinning") | Left and right mirror each other | Break symmetry: one arm higher, one foot forward, offset timing 3 to 6 frames (G) | Mirror left onto right; flag if joint angles differ under 5 degrees for 15+ frames (G) | 10 |
| Weak, shy poses | Limbs kept close to the body | Open the body for power, close it for wind-up, and alternate the two (V) | Spread of hands and feet from hips barely changes across the clip (G) | 5 |
| Pose is unreadable | Arm hides in front of the body from the camera | Push limbs outside the body outline at key poses (R) | Project bones to the game camera; flag a striking hand that stays inside the torso outline (G) | 2 |
| Frozen body parts | Only the arm was animated | Every bone group gets at least a small change: hips, spine, head, other arm, fingers (G) | A bone's rotation never changes more than 1 degree in the clip (G) | 9 |
| Looks "too 3D", rigid | Perfect perspective, no exaggeration | Optional: scale a hand or foot larger as it nears the camera (V for the technique). 1.1 to 1.3 times (G) | Not automatic | 1 |

## 3. Attacks: wind-up, strike, hit stop, recovery

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Hit comes out of nowhere | No anticipation | Move opposite to the strike first. Bigger attack, longer wind-up (V). Enemy attacks need reaction time, about 15 frames, plus a buffer (R) | No motion against the strike direction before the fastest frame | 2, 11 |
| Wind-up not noticed | Reached but not held | Get to the wind-up pose quickly, then hold it (V). Hold 6 to 20 frames (G), keeping a tiny drift | No low-speed window before the speed peak | 6 |
| Hold looks like the game froze | Totally still pose | "Moving hold": keep drifting 1 to 3 degrees, loose parts keep moving (R; degrees G) | All bones change under 0.05 degrees per frame outside hit stop (G) | 10, 12 |
| Impact cannot be read | The contact pose flashes past | One strong contact pose, then hold a follow-through pose (V). Spend more frames there than on the return (V) | Under 4 frames near the peak pose (G) | 6 |
| Stops like hitting a wall | No follow-through | Carry 5 to 15 degrees past contact, then settle over 10 to 20 frames (G) | Speed drops from peak to near zero within 3 frames with no hit stop (G) | 6, 13 |
| Hit feels weightless | No hit stop | Freeze attacker and target on the contact frame (V for the behaviour). Smash Ultimate: about 15 frames for a 15% damage hit (R). Light 4 to 6, heavy 10 to 15 (G) | Hit event with no time-scale or pause event | 14 |
| Freeze looks like lag | Dead-still freeze | Shake the victim: side to side on the ground, up and down in the air; shake shrinks over the freeze (V as a translation of the designer's column). Stronger when the camera is far (V) | Hit stop with zero shake | 15 |
| Feet poke through floor on hit | Vertical shake while grounded | Shake grounded characters sideways only (V, same column) | Foot height below floor during hit stop | 15 |
| Feels slow to respond | Long wind-up or unskippable tail | Set a frame where control returns, and let the follow-through keep playing (V). Real-time games: under 100 ms, about 6 frames, for key actions (R). A turn-based game can afford longer wind-ups (G) | Frames from input to first visible motion | 2, 11 |
| Snaps back to idle | Recovery too short or direct | Recover over 15 to 30 frames (G) on a curved path, hips first | Return takes fewer frames than 2 times the strike (G) | 6 |

## 4. Speed, smears and the "no teleporting" rule

The rule: big jumps are allowed only in the declared strike window, with a pose before and after that explain them.

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Limb teleports | Large jump outside a fast move | Add frames or ease it | Hand or foot moves over 0.15 m in one frame, head or hips over 0.05 m, outside the strike window (all G) | - |
| Fast strike looks like a skip | Gap on screen with nothing joining it | Fill it for 1 frame: stretched limb, weapon trail, or overlapping copies (V that these exist) | Jump over 0.3 m in a frame with no smear or trail event (G) | 16 |
| Smear looks like a broken model | Held too long | Keep it very short, often 1 frame, then snap back to the normal shape (V, on a hand-drawn animation blog) | Bone scale other than 1 for more than 3 frames (G) | 16 |
| Smears stop feeling special | Used on everything | Only the fastest frames (V, same source) | More than 1 or 2 smear windows per attack (G) | 16 |

**Set the limits from good examples (G):** run the detector on professional clips you already trust, and use the biggest values found there (ignoring the top 1%) as your limits. This beats every guessed number above.

## 5. Arcs, rotations and joints

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Hands travel in straight lines | Position moved point to point | Rotate shoulder and elbow so the hand draws a curve; add a middle key off the straight line | Hand path deviates under 2 cm from a straight line over 30+ cm of travel (G) | 2 |
| Jagged path | Keys fight each other | Smooth the path. But perfectly clean arcs everywhere can look floaty; break one on purpose, such as a head snap on impact (V) | Sharp angle (over 60 degrees) in the hand's path between frames, outside contact (G) | 2 |
| Limb spins the wrong way round | Two keys over 180 degrees apart: the computer takes the short way | Add a middle key. Keep neighbouring keys under 120 degrees apart (G) | Angle between keys, and the direction actually taken versus intended | 17 |
| One-frame flip | A quaternion (the 4-number way to store rotation) and its negative mean the same pose, so blending can go the long way | If the dot product (a similarity number) of two neighbouring keys is below 0, negate one (R) | Dot product below 0, or over 90 degrees change in one frame (G) | 17 |
| Twisted wrist looks like a sweet wrapper | All twist placed on one joint | Spread twist over helper "twist bones" in the forearm and upper arm (R) | Wrist twist over 90 degrees from rest (G) | 18 |
| Elbow or knee collapses | Very deep bend | Keep bends under about 140 to 150 degrees (G), or add a fix shape | Bend angle over limit | 18 |
| Knee or elbow snaps near straight | IK reaching full length | Keep a small pre-bend, 3 to 8 degrees (G); "soft IK" slows the joint near full reach (R); or lower the hips | Target distance over 98% of limb length (G) | 19 |

## 6. Feet, weight and balance

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Foot sliding (skating) | Planted foot moves while touching floor | Lock the foot with IK; move the body around it | Toe under 0.05 m high on this and next frame and moving over 0.2 m/s (V) | 20 |
| Feet sink or hover | No floor check | Clamp planted feet to floor height | Lowest point below 0 or above 2 cm while planted (G) | 21 |
| Sliding after a blend or move | Extra distance spread evenly over the clip | Add distance only where the clip already moves (V) | Root moves while both feet are planted | 22 |
| Looks about to fall over | Weight not over the feet | Shift hips over the standing foot before lifting the other | Hip position projected on the floor falls outside the area between the feet for 15+ frames while still (G) | 2 |
| No weight on landing or stomp | Hips never dip | Drop hips 5 to 15 cm on landing over 3 to 6 frames, recover over 10 to 20 (G) | No hip dip after a foot or landing contact | - |
| Floaty jump | Same speed up and down, soft landing | Slow at the top, fast fall, hard stop, then squash (hips dip) (G) | Downward speed not higher than upward near the floor (G) | 2 |
| Body parts pass through each other | No collision check | Widen the pose | Distance between limb capsules (rounded tubes around bones) below zero | 21 |

## 7. Idle and loops

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Dead mannequin while waiting | Still pose | Breathing: 1 to 2 cm up and down (R), breath in slower than out (R), 3 to 5 s per cycle (G) | Chest moves under 5 mm over the loop (G) | 23 |
| Looks like bouncing | Breathing too big | Stay within the 1 to 2 cm above (R) | Hips travel over 3 cm in idle (G) | 23 |
| Obvious repeating machine | Everything on one rhythm | Head, arms and weight shift on delayed timing, 6 to 15 frames apart (G); add rare extra fidgets (R) | All bones peak on the same frame | 23 |
| Hitch once per loop | First and last pose differ, or speed differs | Match pose **and** speed at the seam (R) | Compare the last-to-first step with normal steps, for both angle and speed | 23 |
| Stutter at the seam in Godot | Last key sits exactly at the clip end | It is ignored in a looped clip (V). Cubic with loop wrap can overshoot badly if first and last differ (V) | Check key times and end values | 8 |

## 8. Blending between clips

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Pop when a move starts | Hard cut | Blend over about 0.2 s, 12 frames, as a normal value (V); 3 to 6 frames into a strike (G) | Per-frame joint jump at the switch frame | 24 |
| Mushy, feet slide | Long crossfade (both clips mixed) | Shorter blend, or "inertialization": switch at once and fade out the leftover difference (V) | Foot speed during blend windows | 24, 25 |
| Wind-up disappears | Old clip still dominates while the new one winds up | Put key poses after the blend is mostly done, or shorten that blend (V) | Wind-up frames fall inside the blend window | 22 |
| Sudden stop mid-blend | Old clip ran out of frames and holds still | Start the blend while more frames remain than the blend length (V) | Frames left is less than blend length | 22 |
| Limb flips during a blend | The two poses are so far apart the short way changes | Keep end and start poses close; track blend direction (V) | Over 150 degrees between matching bones at a blend (G) | 24 |

## 9. Hair, cloth, skin and playback

| Symptom on screen | Cause | Fix with numbers | How a script detects it | Source |
|---|---|---|---|---|
| Hair and coat look glued on | No follow-through | Loose parts stop after the body does, by 3 to 4 frames or more (R) | Loose bones peak on the same frame as their parent | 12 |
| Cloth explodes or jitters | Character jumped position, or parts scaled | Reset spring bones after a teleport (G). Keep the Godot spring-bone node and skeleton unscaled (R) | Spring bone speed spikes | 26 |
| Whole character stutters, clip looks fine | Game update rate and screen rate do not match | Turn on Godot physics interpolation for physics-moved things (V); do not move one object in two update loops (V) | Log position per drawn frame: repeated then double steps | 27 |
| Smooth in the editor, stiff or shaky in game | Curves lost on export or compression (lossy) | Keep cubic curves; compare before and after compression (V that compression is lossy) | Compare sampled poses of source and imported clip | 8 |

## 10. The 12 classic principles, game version

| Principle | Short game rule | Source |
|---|---|---|
| Squash and stretch | Stretch limbs on fast phases; many engines skip bone scaling, so extend the limb instead | 2 |
| Anticipation | As short as feels fair; longer for big and enemy attacks | 2 |
| Staging | One clear action at a time, readable from the game camera | 2 |
| Pose to pose | Set the key poses first, then fill in | 2 |
| Follow-through and overlap | Parts move at different rates; hold strong poses | 2 |
| Slow in, slow out | Use where it helps, not everywhere | 2 |
| Arcs | Curved paths; break one on purpose for impact | 2 |
| Secondary action | Breathing, face, hair; must not distract | 2 |
| Timing | Fewer frames reads faster and lighter | 2 |
| Exaggeration | Push past real life, the same amount across all characters | 2 |
| Solid drawing | Today: balance and body mechanics | 2 |
| Appeal | Clear silhouettes, readable poses | 2 |

## Measuring it automatically

Sample every bone's world position and rotation once per frame at 60 fps. Then:

| Measure | What it is | Catches | Threshold | Source |
|---|---|---|---|---|
| Speed | Distance per frame | Teleports, dead holds | Section 4 (G) | - |
| Acceleration | Change in speed | Hard starts and stops | Set from good clips (G) | 21 |
| Peak jerk and total jerk | Worst spike, and sum over the clip | Twitches, pops | No standard limit found | 21 |
| LDLJ | One smoothness score: minus the log of (duration^5 / path length^2, times the summed squared jerk). Higher is smoother | Overall shakiness | No pass mark; compare with a good clip | 28 |
| Foot skate ratio | Share of contact frames where the toe moves | Sliding | Toe under 0.05 m and over 0.2 m/s (V) | 20 |
| Foot contact guess | Whether a foot counts as planted | Needed for the above | Under 0.10 m high and 0.15 m/s (V) | 20 |
| Joint angle step | Degrees per frame per joint | Flips, pops | Warn over 20 outside strikes, fail over 90 (G) | - |
| Penetration and floating | Depth of overlaps; gap under lowest point | Clipping, hovering | Above 0; over 2 cm (G) | 21 |
| Start and peak frame per bone | Timing fingerprint | Everything moving at once | Section 2 (G) | - |

Limits of all this:

- Jerk must be read with the strike window masked out, because a good snap is a spike.
- A study of animation quality scores found no single number that matches human judgement well. The best one, average joint position error against a reference, reached only 0.44 on a rank-match scale where 1 is perfect (V, source 28). Use scripts to catch broken things, and eyes for feel.

## Checklist order for a fixing pass (G)

1. Pops, flips, teleports (sections 4, 5).
2. Feet and balance (section 6).
3. Wind-up, hold, strike, follow-through, recovery (section 3).
4. Chain offsets and asymmetry (section 2).
5. Easing and arcs (sections 1, 5).
6. Hair, cloth, hit stop, shake (sections 3, 9).

## Not found

- How Honkai: Star Rail, Genshin, Honkai Impact 3rd or Naruto Storm animate. No primary source turned up.
- Any published frame counts for anime-style 3D attacks.
- Any standard pass/fail limit for jerk or per-frame joint jumps.
- The exact soft IK equation.

## Sources

"Read" means the page was opened. "Snippet" means only a search result summary was seen. Pages other than source 1 were read through a fetch tool that summarises them, so check the exact wording before quoting.

1. Read. Arc System Works, Guilty Gear Xrd art style talk slides, GDC 2015: https://media.gdcvault.com/gdc2015/presentations/Motomura_Junya_GuiltyGearXrd.pdf
2. Read. The 12 principles of animation in video games: https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games
3. Snippet. Slow in and slow out: https://prolificstudio.co/blog/slow-in-and-slow-out-in-animation/
4. Snippet. Easing curves and robotic motion: https://help.jitter.video/en/articles/16072578-fix-robotic-animations-with-the-right-easing-curve
5. Read. Coverage of a CEDEC 2025 motion talk (Japanese): https://www.4gamer.net/games/991/G999104/20250728051/
6. Read. Derek Daniels, attack animations: https://www.derekdaniels.com/attack-animations-part-1
7. Snippet. One overshoot, not many: https://medium.com/@pasql/sculpting-software-animation-7d818ddcd40a
8. Read. Godot Animation class: https://docs.godotengine.org/en/stable/classes/class_animation.html
9. Snippet. Follow-through and overlap: https://rebusfarm.net/blog/follow-through-and-overlapping-action-the-animation-principle-that-prevents-stiff-motion
10. Snippet. Twinning and moving holds: https://animationmentor.com/blog/why-all-animators-need-to-master-the-moving-hold and https://www.animatorisland.com/defining-the-art-twinning/
11. Read. GDKeys, anatomy of an attack (its numbers are at 30 fps): https://gdkeys.com/keys-to-combat-design-1-anatomy-of-an-attack/
12. Read and snippet. Follow-through: https://en.wikipedia.org/wiki/Follow_through_and_overlapping_action and https://origin-www.lynda.com/3D-Animation-tutorials/Follow-through-moving-holds/2811343/2925400-4.html
13. Snippet. Attack follow-through and overshoot (Japanese): https://3dcg.comaroku.com/keypose-select/
14. Read. SmashWiki, hit freeze: https://www.ssbwiki.com/Hitlag
15. Read. Sakurai's hit stop column, fan translation: https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/
16. Read. Smear frames: https://canmom.art/animation/smears
17. Snippet. Rotation blending: https://en.wikipedia.org/wiki/Slerp
18. Snippet. Skinning problems and twist bones: https://users.cs.utah.edu/~ladislav/kavan09automatic/kavan09automatic.pdf and https://polycount.com/discussion/comment/2681297
19. Snippet. Soft IK: https://github.com/Toolchefs/softIkSolver
20. Read. NVIDIA Kimodo motion metrics: https://research.nvidia.com/labs/sil/projects/kimodo/docs/benchmark/metrics.html
21. Read. Motion generation survey, metrics section: https://arxiv.org/html/2507.05419v1
22. Read. Common mistakes in game animation: https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation
23. Snippet. Idle animation and loop seams: https://blog.animschool.edu/2024/06/14/breathing-life-into-idle-animations , https://mocaponline.com/blogs/mocap-news/idle-animation-game-dev-guide , https://www.rokoko.com/insights/loop-animation
24. Read. Daniel Holden, dead blending: https://theorangeduck.com/page/dead-blending
25. Snippet. Inertialization talk (Gears of War), GDC 2018: https://gdcvault.com/play/1025165/Inertialization-High-Performance-Animation-Transitions
26. Snippet. Godot SpringBoneSimulator3D: https://docs.godotengine.org/en/4.4/classes/class_springbonesimulator3d.html
27. Read. Godot, jitter and stutter: https://docs.godotengine.org/en/stable/tutorials/rendering/jitter_stutter.html
28. Read. Quality assessment of 3D human animation: https://arxiv.org/html/2505.23301v1
