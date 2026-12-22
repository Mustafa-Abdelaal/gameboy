# Timing and speed: how anime combat animation feels smooth, snappy and fast

> **Read this first.** Snappy means: a readable wind-up, a very short strike, a short freeze on the hit, then a long soft settle, with body parts moving one after another from the hips outward.
> Confidence: the principles are well supported. Most exact per-move frame counts below are **guesses** built around a few real game numbers.
> Next step: animate one basic attack with the table in section 1, compare it with the same move in Honkai: Star Rail, and adjust.

Researched 2026-12-22.

## How to read this

- **Frame:** one picture on screen. The game runs at 60 frames per second (fps), so 1 frame is about 0.017 s. All frame counts here are at 60 fps unless said otherwise.
- **Pose:** the position of the whole body at one moment.
- **Verified:** I opened the page and the number is there, from a developer, a standard or a game's frame table (some tables are kept by fans).
- **Reported:** a blog, a tool seller, a summary or only a search result says it.
- **Guess:** my own starting value. Tune it by eye.
- Numbers in square brackets point to the source list at the end.

### The words used for the phases of an attack

| Word | Meaning |
|---|---|
| Anticipation | The wind-up: the body moves the opposite way first |
| Strike | The fast part, up to the moment of contact |
| Contact | The one frame where the weapon or fist touches |
| Hit stop | A short freeze of attacker and target on contact |
| Follow-through | The limbs keep going past the contact point |
| Overshoot and settle | Go a bit past the final pose, then ease back into it |
| Recovery | Everything after contact until the character is ready again |
| Key pose | A pose that matters on its own; the frames between are filler |

## 1. Ready-to-use timings

Times are in frames at 60 fps (seconds in the last column). "Recovery" includes follow-through and settle. "Total" includes hit stop. **Every row is a guess** unless the note under the table says otherwise. They are made for a turn-based battle, where wind-ups can be a little longer than in a fighting game.

| Move | Anticipation | Strike | Hit stop | Recovery | Total |
|---|---|---|---|---|---|
| Basic (light) attack | 8-12 | 3-4 | 3-4 | 22-28 | 36-48 (0.6-0.8 s) |
| Heavy attack | 18-24 | 4-5 | 6-9 | 32-42 | 60-80 (1.0-1.3 s) |
| Finisher (not the cinematic ultimate) | 30-40 | 4-6 | 9-12 | 45-60 | 90-118 (1.5-2.0 s) |

| Move | Phases in frames | Total |
|---|---|---|
| Idle breath (loop) | breathe in 80, breathe out 64 | 144 (2.4 s); range 120-240 |
| Dash to target | crouch 4-6, travel 8-12, brake 5-6 | 18-24 (0.3-0.4 s) |
| Return to own spot | push off 4, air 12-16, land and settle 8-10 | 24-30 (0.4-0.5 s) |
| Hit reaction, light | snap back 2-3, hit stop 3, settle 14-18 | 20-24 (0.33-0.4 s) |
| Hit reaction, heavy | snap back 3-4, hit stop 6-9, stagger 14, recover 20 | 43-47 (0.72-0.78 s) |
| Knockdown | fly 18-24, bounce 6-8, lie 30, get up 30-40 | 84-102 (1.4-1.7 s) |
| Victory | turn 20-30, move into pose 12, overshoot and settle 12, hold | 45-55 to reach the pose, then loop |

What real numbers these lean on:

- Idle: a vendor guide gives a 2-4 s breathing loop, 25-30 breaths per minute in a combat stance (one breath is 2.0-2.4 s), and only 1-2 cm of chest movement. **Reported** [15]. Breathing in is often slower than breathing out. **Reported** [16].
- Dash: Ryu's forward dash in Street Fighter 6 is 19 frames and his back dash 23 [3]; a Genshin Impact dash is about 20 [5]. **Verified.**
- Get up: a Rivals 2 guide gives 30 frames for a neutral get-up. **Reported** [17].
- Enemy attacks the player should read: a Dark Souls 3 breakdown gives at least 340 ms (about 20 frames) for warning plus attack, and holds the end pose at least 170-240 ms (10-14 frames). **Verified** as that article's figures [10].

### Real frame counts to compare against

"Startup" is the frame on which the hit can first connect. "Active" is how long it can connect.

**Street Fighter 6, Ryu** [3] (**verified**, fan-hosted frame table; totals are my sum)

| Move | Startup | Active frames | Recovery | Total |
|---|---|---|---|---|
| Light punch | 4 | 3 | 7 | 13 |
| Medium punch | 6 | 4 | 11 | 20 |
| Heavy punch | 10 | 5 | 18 | 32 |
| Heavy kick | 12 | 4 | 20 | 35 |
| Crouching heavy kick (sweep) | 9 | 3 | 23 | 34 |
| Heavy uppercut | 7 | 10 | 34 + 12 landing | 62 |
| Level 3 super | 5 | 12 | 71 | 87 |

**Genshin Impact, Keqing (sword)** [6] (**verified**, fan theorycraft table, anime action game)

| Move | Hit lands on frame | Next attack allowed on frame | Hit stop in seconds |
|---|---|---|---|
| Attack 1 | 10 | 15 | 0.03 |
| Attack 2 | 10 | 22 | 0.03 |
| Attack 3 | 14 | 35 | 0.06 |
| Attack 5 (last) | 22 | 66 | 0 |
| Ultimate cast | 56 | 123 | not listed |

What this shows:

- Recovery is 2 to 4 times longer than the wind-up in these games. Fast in, slow out.
- Combo hits get longer as the combo goes on: 15, 22, 35, then 66 frames for the last one.
- Even "heavy" hits connect in 10-12 frames in a fighting game, because the player is waiting. We have more room.

## 2. Spacing and easing

- **Spacing:** how far something moves between one frame and the next. Big gaps look fast, small gaps look slow.
- **Easing:** how speed changes over time. **Ease-in** starts slow and speeds up. **Ease-out** starts fast and slows down.
- Even spacing (same gap every frame) looks like a robot. Change it on purpose.

| Phase | Curve | Why |
|---|---|---|
| Into anticipation | Ease-out | Coils and nearly stops, so the eye reads it |
| Hold at the top of the wind-up | Almost still, tiny drift | A dead stop looks frozen |
| Strike | Ease-in, fastest into contact | Never slow down before the hit |
| Follow-through | Strong ease-out, with overshoot | Weight being braked |
| Recovery | Ease-in and ease-out | Calm, no new event |

- Overshoot size: 5-10% past the final pose. **Reported** (a tutorial seen only in search results; I could not pin down which page). One worked bounce example goes 20% over, 10% under, 5% over, halving each time (**verified** [18]; that is very bouncy, too much for a body). A single frame past the target and back already helps. **Reported** (summary of Skullgirls animator Mariel Cartwright) [9].
- Contact slow-down: a sword guide suggests 2-4 frames of slower motion at contact. **Reported** [19]. Use this or a hit stop, not both stacked.
- In Godot 4, tween curves for this are `TRANS_CUBIC`, `TRANS_QUART` or `TRANS_EXPO` with `EASE_IN` or `EASE_OUT`, and `TRANS_BACK` for overshoot. Not checked against the docs in this research.

## 3. Body-part delay order

**The idea:** the hips start, then each part further out follows. The energy travels like a whip. In sports science this is the "proximal-to-distal sequence" (near the centre first, far end last). Punch studies show joint speeds peaking in that order [13] (**reported**). Animators describe the same: hips usually lead, then chest and head, with exceptions [14] (**reported**).

**The frame delays below are all guesses.** No source I found gives them.

Counted back from the contact frame. "Stops" is counted after contact, not including the hit stop.

| Part | Light: starts moving | Heavy: starts moving | Stops after contact |
|---|---|---|---|
| Back foot and hips | 8 before | 14 before | 0 |
| Chest | 7 before | 12 before | 1 |
| Shoulder and upper arm | 6 before | 10 before | 2 |
| Elbow and forearm | 4 before | 7 before | 3 |
| Wrist and hand | 3 before | 5 before | 4 |
| Weapon | 2 before | 4 before | 6, then settles |

- So each link lags 1-2 frames on a light attack and 2-3 frames on a heavy one.
- "Starts before" overlaps the end of the anticipation: the hips are already going forward while the hand is still going back. This is what stops it looking stiff.
- All parts **arrive** at contact together even though they start apart, so the far parts move fastest.
- Head: keeps looking at the target and moves least.
- Hair, coat, ribbons: move last and settle last (**overlap**: parts that keep moving after the body stops). Let the cloth physics do this. Poses with loose parts also help fill gaps between key poses [9].
- Common beginner mistake: every part gets a key on the same frame. **Reported** [14].

## 4. Hit stop

- Both attacker and target freeze for the same time, and stronger attacks freeze longer. **Verified** [4].
- Shake the target while frozen: side to side on the ground, up and down in the air, big at first and fading. The attacker shakes only slightly. **Verified** [4].
- In Smash, the target blends from the first flinch into the hurt pose over 4 frames during the freeze, so the freeze is not a dead still picture. **Verified** [4].

| Game or source | Hit stop | Mark |
|---|---|---|
| Smash Ultimate | damage x 0.65 + 6 frames, rounded down, cap 30; a 15-damage hit gives 15 | Verified [7] |
| Genshin Impact sword | 0.03 s (about 2 frames) light, 0.06 s (about 4) third hit; unbroken "poise" (stagger resistance) adds 0.06 s | Verified [5][6] |
| Genshin Impact claymore last charged hit | 0.15 s (9 frames) | Verified [5] |
| Genshin Impact | slows the animation to about 1% instead of a full stop | Verified [5] |
| Blog rule of thumb | light 2-4, medium 5-8, heavy 6-10 frames | Reported (search results, page not identified) |

**What the game has today** (`content/presentation/feedback.tres`): light 3, heavy 6, critical 8, kill 10, ultimate 8 frames. These sit inside the ranges above. No change needed from this research.

For multi-hit moves, give the early hits 1-3 frames and only the last hit the big freeze (**guess**).

## 5. Showing speed without looking like a teleport

A move looks like a teleport when the body is in one place, then in another, and nothing tells the eye how it got there. Rule of thumb (**guess**, no source found): if the silhouette (the outline shape) on this frame does not overlap the one on the last frame, add one of the bridges below.

| Trick | What it is | Use it when | Limit |
|---|---|---|---|
| Uneven spacing | Slow, slow, huge gap, slow | Every strike | One big gap per swing (guess) |
| Weapon trail | A ribbon drawn along the blade's path | Any fast swing | Gone in 0.1-0.2 s, 6-12 frames; a developer shortened an axe trail to 0.2 s (verified [20]) |
| Smear frame | One stretched or doubled drawing that stands for motion blur | The biggest gap of the strike | 1-3 frames, along the motion path, not on every frame [11] |
| Stretched or scaled bones | Make a limb longer or bigger for a few frames | Fist or weapon coming at the camera, or a whip-like strike | Only during the strike; normal again by contact or 1-2 frames after (guess). Arc System Works scales bones on each axis separately (verified [1]) |
| Afterimage (ghost) | Fading copies of the character left behind | Dashes, dodges, buffs | 2-4 copies, one every 2-3 frames, faded in 10-15 frames (guess) |
| Motion blur | Engine smears moving pixels | Camera whips, very fast props | Keep weak on characters; it muddies the anime outlines (guess) |
| Hidden-then-reappear dash | Character vanishes, shows up at the target | "Too fast to see" moves | Hidden 3-6 frames; show a puff or streak at the start and end; camera stays put (guess) |
| Speed lines | Lines that show direction | Dashes and the strike | Sparingly [11] |
| Impact frame | 1-2 frames of black-and-white or inverted picture on contact | Critical, kill, finisher only | 1-2 frames (reported [21]); never more than 3 flashes in one second, a safety rule for people with epilepsy (verified [12]) |
| Camera kick and shake | Small camera jolt | On contact | Short and fading; not on every small hit (guess) |

Notes:

- A sword-trail or smear must follow the real path (usually a curve, called the **arc**), not a straight line.
- Smears also help where motion goes suddenly from fast to slow [11].
- One researcher found no experiment proving impact frames increase the felt impact [21]. Treat them as style, and keep them rare.

### When a 1-frame jump is correct

A jump here means: a large change of pose or position in a single frame, with no in-between. It is right only when all of these are true (**guess**, built from [1][9][11]):

1. It happens in the strike or a vanish-dash, never in idle, recovery, return or walking.
2. The wind-up pose before it clearly points where it will go.
3. Something bridges it: a trail, a smear, speed lines or a puff.
4. The pose it lands on is held at least 3 frames (or hit stop holds it).
5. Planted feet do not slide or jump.

Good: blade behind the shoulder, next frame the blade is through the target with a trail, then 4 frames of hit stop. Bad: the hand jumps halfway during recovery, which reads as a glitch.

## 6. "On twos" (held frames) or smooth 60 fps

- **On ones / twos / threes:** a new drawing every 1, 2 or 3 frames. In TV anime (24 fps), twos is 12 drawings a second.
- **Interpolation:** the computer filling in the frames between two key poses.

**What Arc System Works does** in Guilty Gear Xrd (**verified** [1][2]):

- The game renders at 60 fps, but character poses are held: they do not let the computer blend between poses.
- Hold lengths vary per pose, for example 2, 3, 3, 1, 1, 2, 2, 3, 4 frames. So it is not a flat "on twos". Short holds are the fast part, long holds are the part to read.
- One move shown is 54 frames from 20 poses.
- Cutscenes use about 15 poses per second.
- Smooth blending was tried first and looked like 3D that was dropping frames.
- Every pose is hand-adjusted: limbs stretched, face features moved, perspective faked by making a near arm bigger.
- Jumps, projectiles and input still run at 60 fps.

Dragon Ball FighterZ uses the same studio's approach [8] (**reported**; I did not read a developer source on its timings).

**For this game** (**guess**): stay with smooth 60 fps playback, because Honkai: Star Rail is the quality bar and the imported clips are smooth. Borrow only the Xrd habit of **holding key poses** (a few frames nearly still at the top of the wind-up and after contact). Half-converting to held frames on a model not posed for it tends to look like lag. Effects (smoke, slashes) can step at 12-30 per second for a hand-drawn feel.

## 7. Sakuga tricks 3D games can copy

**Sakuga** means the specially well-animated moments in hand-drawn anime.

| Anime trick | 3D version |
|---|---|
| Smear or stretched drawing [11] | Scale bones along the path, or swap in a smear mesh for 1-2 frames |
| Many limbs in one drawing [11] | Extra see-through arm or weapon copies for 1-3 frames |
| Impact frame [21] | Full-screen black-and-white pass for 1-2 frames |
| Off-model pose (deliberately "wrong" shape) [9][11] | Break proportions for the camera's view only |
| Drawn effects stepped on twos | Texture flipbooks (a strip of pictures played in order) |
| Holding one strong pose | Freeze the pose, keep hair, cloth and camera drifting |

One timing note: an anime "1 frame" at 24 fps lasts 2.5 of our frames.

## 8. Quick checklist when a move feels wrong

| Feels | Likely cause | Fix |
|---|---|---|
| Floaty | Strike too long, even spacing | Cut the strike to 3-5 frames |
| Stiff or robotic | All parts move together | Offset hips to weapon (section 3) |
| Teleporting | Big jump with no bridge | Trail or smear, clearer wind-up |
| Weightless | No hit stop, no settle | Add freeze, overshoot, target reaction |
| Sluggish | Wind-up too slow to start | Move most of the way in the first third, then hold |
| Jittery | Overshoot too big or too many shakes | One overshoot, under 10% |

## What I could not get

- Hit stop numbers for Guilty Gear and Street Fighter 6: the main fan wikis refused automated reading.
- Arc System Works' own GDC 2015 talk and handout: the handout server refused the connection; the numbers in section 6 come from 4Gamer's Japanese reporting.
- The video breakdowns (New Frame Plus) and Cartwright's Skullgirls talk were not watched, only summaries.
- No source for body-part delays in frames or for a "moved too far in one frame" limit.

## Sources

1. 4Gamer, Nishikawa Zenji on Guilty Gear Xrd, part 2 (Japanese): https://www.4gamer.net/games/216/G021678/20140714079/
2. 4Gamer, report on the Xrd talk at GDC 2015 (Japanese): https://www.4gamer.net/games/216/G021678/20150317055/
3. Ryu frame data, Street Fighter 6: https://dood.gg/en/street-fighter-6/ryu/frames/
4. Sakurai's Famitsu column on hit stop, fan translation: https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/
5. KQM, Genshin Impact frames and hit stop: https://library.keqingmains.com/combat-mechanics/frames
6. KQM, Keqing frame table: https://library.keqingmains.com/characters/electro/keqing
7. SmashWiki, hit stop (called "hitlag"): https://www.ssbwiki.com/Hitlag
8. Kotaku on the Guilty Gear and FighterZ animation breakdown: https://kotaku.com/breaking-down-the-animation-of-guilty-gear-and-dragonba-1836849279
9. 80.lv, Mariel Cartwright's tips on fluid and powerful animation: https://80.lv/articles/tips-on-making-fluid-and-powerful-animations
10. Game Developer, anatomy of an enemy attack in Dark Souls 3: https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3
11. Canmom, article on smears: https://canmom.art/animation/smears
12. W3C, three flashes rule: https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html
13. Study of body-part order in straight punches (search summary only): https://scholar.lib.ntnu.edu.tw/en/publications/kinematic-analysis-of-proximal-to-distal-and-simultaneous-motion-/
14. Animation tip on overlap (search summary only): https://threadreaderapp.com/thread/1036999704096124929.html
15. MoCap Online (sells animations), idle guide: https://mocaponline.com/blogs/mocap-news/idle-animation-game-dev-guide
16. AnimSchool, breathing in idle animations (search summary only): https://blog.animschool.edu/2024/06/14/breathing-life-into-idle-animations
17. Rivals of Aether 2 workshop, animation states (search summary only): https://rivals2.com/workshop/?p=389
18. VDODNA, overshoot: https://www.vdodna.com/blog/overshoot-the-missing-animation-principle/
19. MoCap Online, sword melee guide (search summary only): https://mocaponline.com/blogs/mocap-news/sword-melee-animation-guide
20. Edgeless Corner, combat attack trails: https://edgelesscorner.blogspot.com/2019/04/vfx-of-combat-attack-trails.html
21. Korean write-up on smears and impact frames (search summary only): https://wikidocs.net/461486
