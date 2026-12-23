# C07: Moving with guns, bows, thrown things and magic

Research date: 2026-12-23. Every web page in the source list was opened on that date. Every measurement was run on that date on clips in this repository, with the scripts in `C07-scripts/` (their full output is `C07-scripts/tables_out.txt`).

## 1. Read this first

1. **The answer:** a shot or a spell looks strong when the body does the job that contact does in a melee hit. It aims side-on and goes almost still. It releases in one short burst of 3 to 9 frames that ends in a hard stop or a small kick back toward the body. The hand opens at the release. The effect is fixed to the hand or the weapon tip, grows while the body holds, leaves on the burst's last frame, and the hit lands on the target a short flight later.
2. **How sure:** high for the body numbers, which I measured myself on 5 Star Rail attack clips, 5 Star Rail hold loops and 6 Quaternius clips (bow, cane magic, open-hand command spells, pistol, spell shot, throw). Medium for the archery, throwing and engine facts, which come from coaching texts, a sports-medicine review and engine documentation. Low for how Star Rail itself times its effects against the body: its ability timing data is not in the repository, so those parts are marked guess.
3. **Try this first:** in a ranged move's effect schedule, fix the charge glow to the hand bone from the gather to the release frame, launch the shot from the same bone on the release burst's last frame, and put the hit mark 9 to 12 frames later. Then stop freezing the attacker when a shot lands (the game freezes both fighters today, see 2.7).

**How to read the marks**

- **verified**: I read the original source, or I measured it myself. Measurements are tables T1 to T7 in `C07-scripts/tables_out.txt`.
- **reported**: somebody else says so, including this project's own earlier results when I did not repeat them.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. All counts are at 60 frames per second, so 1 frame is 1/60 second. |
| Clip | One saved movement, such as one attack. |
| Recipe | This project's small JSON file of key poses that a script turns into a clip (`docs/pipeline/authoring-animations.md`). |
| Key pose | A pose set at one time. The computer fills in the frames between. |
| Bone | An invisible stick inside the model that moves part of it. |
| Hip metre (hm) | My unit of distance. Each character is scaled so its hips stand 1.0 above its ankles. For a person about 1.75 m tall, 1 hm is close to 1 m. |
| Aim | Pointing the weapon or the casting hand at the target. |
| Charge | The part where the body holds still while the power builds up. |
| Release | The instant the shot or spell leaves. In archery, letting the string leave the fingers. |
| Burst | The few frames of fast motion at the release. |
| Recoil | The small kick of the hand or body back toward the shooter after the release. |
| Follow-through | What the body keeps doing after the release, such as the archer's drawing hand moving back. |
| Hold | Staying in a pose on purpose. A **moving hold** drifts very slowly so it never looks paused. |
| Side-on | Standing with one shoulder toward the target, the way an archer stands. **Square** means the chest faces the target. |
| Shoulder line turn | How far the line between the two shoulders is turned from square, in degrees. 0 is square, 90 is fully side-on. |
| Arm length used | The distance from shoulder to hand divided by the arm's full length. 1.00 is a straight arm. |
| Finger bend | My measure of how curled the index finger is: the bend at its two main knuckles added up, in degrees. About 20 to 35 is an open hand, about 100 to 160 is a loose to tight fist. In a recipe, `curl` 1.0 bends these two knuckles 175° in total (`tools/anim/pose_lib.gd`), so curl is roughly finger bend ÷ 175 (**guess**: it ignores the rest pose). |
| Kinetic chain | The order in which body parts speed up in a throw: hips, then trunk, then arm, then hand. |
| Effect | A visual effect: a glow, a bolt, a flash, sparks. In this game they are scenes started by a schedule. |
| Effect schedule | This project's list of effect scenes for one move, each with a start time, a place it is fixed to and a length (`content/presentation/fx_schedules/*.tres`). |
| Hit mark | The time inside a clip when a hit lands (`content/clip_marks/<id>.tres`). Damage numbers, the target's flinch and the hit effect fire there. |
| Hit stop | A short freeze of the fighters when a hit lands. |
| Muzzle | The point a shot leaves from. In this game, a marker named `Muzzle` on a held weapon. |

### 2.2 What I measured, and how far to trust it

| Clip | What it is | Why it is useful |
|---|---|---|
| Welt `Ani_Skill01` (his basic attack) | Star Rail. He raises his cane, holds, then slams the arm down: a gravity spell. | A staff or cane cast in the exact game style. |
| Welt `Ani_MazeSkill01` (the game uses it for his heavy) | A very fast cane sweep. | The fastest release I found. |
| Archer `Ani_Skill02` (his heavy) | Star Rail. Starts at full draw of a bow, then three releases. | A real bow release in the target style. |
| Gilgamesh `Ani_Skill01` and `Ani_Skill02` | Star Rail. He waves an open hand and the weapons fire from portals behind him; the skill spreads both arms. | A "command" spell, where the effect does not come out of the hand. |
| Ready loops of Welt, Archer and Gilgamesh, and Welt's idle | Star Rail. The poses held while the player picks a target. | How still an aim hold is. |
| Quaternius UAL `Pistol_Shoot`, `Pistol_Idle_Loop`, `Spell_Simple_Enter`, `Spell_Simple_Shoot`, `Spell_Simple_Idle_Loop`, `OverhandThrow` | Free clips (CC0) in `assets/animations/ual1/`, `ual2/`. | A clean gun shot, a spell shot and a throw. |
| Mixamo `Shooting Arrow`, `Magic Spell Casting`, `Sword And Shield Casting` | In `assets/animations/stock/`. | I tried them, but their finger bones did not survive the conversion and they start sideways, so I use them only where said. |

How I measured: I read the clips with the same Godot-file reader A06 and B03 used (`B03-scripts/`), and the `.glb` files with my own reader (`C07-scripts/gltf_fk.py`). For every frame I worked out where both hands are relative to the hips, how fast they move, how straight the arm is, where it points, how bent the index finger is, how far the shoulders and hips are turned, and the fastest-turning main bone. "Forward" is the way the character faces (+z), which is toward the enemy in a battle clip. Then I cut each clip into beats by hand from the frame-by-frame output (`zoom.py`) and printed the numbers per beat (`c07_tables.py`, table T1).

Limits (**verified** in `pipeline/<id>/clips.json` and the code):

- The Star Rail copies keep body bones and fingers, but not the top bone that carries travel, and some had their start trimmed (Welt's `Ani_MazeSkill01` by 0.05 s, so its frames are 3 earlier than in the game). The ones I lean on most (Welt's basic, Archer's skill, Gilgamesh's basic) were not trimmed at the start.
- The Quaternius clips were made at 30 frames per second, so their fastest steps show as 2 identical frames at 60.
- **The hit marks were not made by Star Rail.** They were found by this project's `tools/anim/detect_hits.gd`, which puts a hit at "the frame of the sharpest slowdown" of a hand or foot. So a mark sitting at the end of a burst proves nothing about Star Rail; it only shows the detector works. I use the marks only as frame numbers.
- I could not see the clips. Words like "slam" and "sweep" describe the measured hand path, not a picture. Welt's hand opening while he holds a cane (2.4) is measured; why the hand opens is not known.

### 2.3 The five beats of a ranged move

Every clip I measured, from all three sources, has the same shape: **aim, charge (a hold), release (a burst), after-release (a stop or a kick back, then a hold), return.** The beats differ in size, not in order (**verified**, T1).

**F1. The aim is side-on, straight-armed and pointed at the target.**

| Clip at its aim pose | Shoulder line turn | Hips turn | Arm length used | Arm points (left-right, up-down) |
|---|---|---|---|---|
| Archer, bow arm, full draw | 72° | 51° | 1.00 | 2°, 3° |
| Archer, drawing arm | | | 0.30 (hand at the face) | |
| Quaternius spell, casting arm | 60° | 41° | 1.00 | 2°, 3° |
| Welt, cane raised before the slam | 64° | 56° | 0.73, hand 0.21 hm above the shoulder | 5°, 34° up |
| Quaternius pistol arm | 16° | 13° | 1.00 | 2°, −1° |
| Gilgamesh, end of the open-hand sweep | 19° | 11° | 0.93 | 37° to the side, −9° |

- Bow, one-arm spell and cane point stand side-on: shoulders turned 60 to 72°, hips 41 to 56°, so the shoulders turn 8 to 21° more than the hips. Welt turns his shoulders 85° while he raises the cane (**verified**, T1, T5).
- Pistol and command gestures stay nearly square (11 to 19°) (**verified**, T5).
- The aiming arm is straight or almost straight (0.93 to 1.00) and points within 3° of straight ahead. Welt's cane aim is the exception: bent (0.73) and pointed 34° up, because the slam comes down from above (**verified**, T5). This means the project's general "never dead-straight elbows" advice (`.claude/skills/animate-moves/references/rules.md`, a guess there) does not hold for an aiming arm; keep it just short of straight instead.
- Real archery says the same: stand sideways, the drawing hand comes "to rest at full draw" at an anchor point on the face, and "holding" is "maintaining a steady bow position at full draw during aiming" (**verified**, World Archery glossary [S1]). The project's first pass also has the sideways stance and string to nose and chin (**reported**, `first-pass/posing-and-moves.md` 4.6).

**F2. The charge is a hold that barely moves.**

| Hold | Frames | Hands move (cm) | Body turn per frame, mean / most |
|---|---|---|---|
| Welt basic ready loop | 101 | 0.7 at most | 0.09° / 0.14° |
| Welt skill ready loop | 101 | 0.5 | 0.12° / 0.19° |
| Archer basic ready loop | 121 | 0.4 | 0.08° / 0.22° |
| Gilgamesh skill ready loop | 121 | 0.6 | 0.07° / 0.19° |
| Gilgamesh skill, hold before the spread | 80 | 0.5 | 0.09° / 0.17° |
| Archer full draw before the first release | 54 | **3.8 (drawing hand creeps back)** | 0.28° / 0.55° |
| Welt basic, charge before the slam | 13 | the hand drifts 0.1 hm down and in while the fingers open | under 4.1° |
| Quaternius spell idle (a free clip, for comparison) | 127 | 7.6 | 0.25° / 0.31° |

(**verified**, T4)

- Star Rail's aim holds are almost frozen: hands move under 1 cm and the body turns about 0.1° a frame. That is as still as Welt's own idle (0.06° / 0.17°). The Quaternius idle moves several times more: 7.6 cm of hand travel and 0.25° a frame (**verified**, T4).
- The one deliberate motion inside a hold is the archer's drawing hand creeping back 3.8 cm over 54 frames before the release (**verified**, T4). In archery the step just before the release is called "expansion" in the shot sequence (**verified**, Human Kinetics excerpt [S2], which lists "Holding", "Expansion and aiming", "Release and follow-through" as steps).
- Welt's short charge (13 frames) is not still: the hand opens from finger bend 110° to 29° and drifts down a little, and only then does the slam start (**verified**, T1).
- How long the hold is: 13 frames before Welt's basic slam, 54 frames before Archer's release, 80 frames before Gilgamesh's skill spread (**verified**). A basic attack keeps it short and a skill can hold over a second (**guess** from these three).

**F3. The release is a burst of 3 to 9 frames, and its direction depends on the weapon.**

| Release | Frames | Hand moves (forward / up / sideways, hm) | Top hand speed (hm/s) | What else happens |
|---|---|---|---|---|
| Bow: drawing hand lets go (Archer) | 8 (most of it in 5) | −0.20 / −0.07 / −0.11 | 3.2 | fingers open 97→69°, shoulders jolt 4° |
| Bow: bow hand kicks (Archer, second beat) | 5 | −0.11 / −0.20 / +0.24 | 8.0 | the bow drops and swings out, arm stays straight |
| Pistol (Quaternius, held in both hands, which stay 13 cm apart and kick together) | 3 | −0.06 / 0 / 0 | 1.8 | elbow bends to 0.95, hand tips up 16° by frame 10, shoulders twist 5° |
| Spell shot, arm already out (Quaternius) | 9 | −0.06 / −0.01 / 0 | 1.0 | shoulders turn 15° back toward square, wrist bends back 10° |
| Cane slam (Welt basic) | 5 | −0.11 / −0.48 / −0.02 | 9.8 | arm straightens 0.62→0.86, shoulders turn back 26° |
| Cane sweep (Welt heavy) | 6 | −0.89 / −0.06 / −0.57 | 35.0 | shoulders turn 145°, fingers open 133→31° |
| Open-hand sweep (Gilgamesh basic) | 11 | +0.12 / 0 / −0.45 | 4.8 | fingers open 101→22°, arm straightens 0.65→0.93 |
| Both arms spread (Gilgamesh skill) | 20 | each hand 0.62 out to its side | 5.9 | both hands open 118→32° |
| Overhand throw (Quaternius) | 9 | +1.80 / −0.98 / +0.39 | 27.4 | shoulders turn 127°, body leans forward 55°, fingers open 81→26° |

(**verified**, T1)

- **A shot pushes the hand back; a spell either pushes back or stops dead.** In the bow, pistol and spell shot the hand moves *backward* at the release. That is the opposite of a punch, and it is what tells the eye that something left the hand forward (**verified** for the motion; the reason is a **guess**). In the cane slam, the sweep and Gilgamesh's wave the hand *throws* the spell and then stops hard (**verified**).
- **The burst stops hard.** After Welt's slam the arm is still within 1 frame (speed 2.1 hm/s at frame 64, under 0.1 at frame 65); after Gilgamesh's sweep within 2 frames (**verified**, `zoom.py`). This is the same "hard stop" B01 found for Star Rail strikes (**reported**, B01).
- **The body starts first in a throw.** In the Quaternius throw the shoulders and hips start turning at frame 16 to 17 and the hand peaks at frame 22 to 23 (**verified**). A review of baseball pitching puts the pelvis's top turning speed at 25 to 39 % of the way from front-foot contact to ball release, the upper torso's at 51 to 52 %, the elbow's at 90 to 95 %, and says "each segment starts as the adjacent proximal segment reaches top speed" (**verified**, Seroyer et al. 2010 [S3], reporting earlier studies). That whole stretch takes about 0.145 s, about 9 frames (**verified**, [S3]).

**F4. After the release: a short kick back or a creep, then a long hold.**

| After the release | Size | When it peaks | Back to rest |
|---|---|---|---|
| Archer drawing hand | 0.20 hm in 7 frames, then 0.05 more over 10 frames | frame 60 (7 after the release starts) | it does not come back: it stays back, then returns with the whole recovery |
| Pistol hand | 0.06 hm back | 2 frames | half back by frame 15, all by frame 28 |
| Pistol hand tipping up | 16° | frame 10 | frame 28 |
| Spell shot hand | 0.06 hm back | 8 frames | half back by frame 20, all by frame 29 |
| Hold after Welt's slam | | | 32 frames still (body under 1.9° a frame) |
| Hold after Gilgamesh's sweep | | | 37 frames still (under 0.9° a frame) |
| Hold after Gilgamesh's spread | | | 44 frames |

(**verified**, T1, T2)

- The archer's drawing hand moving back and staying back is the real "follow-through", defined by World Archery as "the backward movement of the drawing hand after the release has been executed" (**verified**, [S1]). A coaching text says "the follow-through is a reaction of losing the force that the bow exerts on you" (**verified**, [S2]).
- The gun kick is fast and the return is slow: 2 frames out, about 26 frames back (**verified**, UAL). Shooting coaches describe the same three steps: the muzzle rises, returns, and realigns, and the shooter should "allow it to rise, allow it to return and allow it to realign" rather than force it back (**verified**, American Rifleman [S4]). A game studio adds that a gun "resets horizontally a bit faster than vertically" (**verified**, Witchfire blog [S5]; that is about the camera of a first-person game).
- The hold after the release is about as long as Star Rail's hold after a melee strike: 13 to 39 frames for most heroes there, only 1 to 4 for two of them (**reported**, B01), 32 to 44 here (**verified**).

**F5. Two kinds of spell.** The clips split cleanly (**verified**, T1):

- **Projected spells** come out of the hand or weapon: the Quaternius spell shot, Welt's cane magic (the project's own effect leaves from the cane tip, `welt_basic.tres`). These use the side-on aim and the push-back or slam.
- **Command spells** happen somewhere else and the hand only gives the order: Gilgamesh's weapons fire from portals behind him. These use a square stance, an open-hand sweep or a spread of both arms, a hard stop, then a long hold. Their power comes from the size and stillness of the pose, not from a kick. (**guess** for the split as a rule; the two patterns are measured.)

### 2.4 Hand shapes and gestures

- **The casting hand opens at the release.** Welt's hand opens from 110° to 29° in the 13 frames before the slam; Gilgamesh's from 101° to 22° during the sweep and 118° to 32° during the spread; the Quaternius throw from 81° to 26°; the archer's drawing fingers from 97° to 69° within 3 frames. The pistol hand does not change (65° all through) (**verified**, T1). In recipe terms: from curl about 0.6 to 0.8 down to about 0.15, except the gun hand, which stays on the grip.
- **Open hands are not fully flat.** The open hands end at 22 to 34° finger bend, so curl about 0.1 to 0.2, not 0 (**verified** for the angles; the curl conversion is a **guess**).
- **The wrist bends back for a push.** In the spell shot the hand tips 10° up at the release (**verified**). The project's first pass suggests 30 to 50° back for an open-palm release (**reported**, `first-pass/posing-and-moves.md`). The measured clip uses less.
- **Gestures are timed to the effect.** For *Doctor Strange* the director hired the dancer JayFunk, a "tutting" dancer (tutting is a street-dance style of precise finger and hand shapes), and asked for "gestures that will last this amount of time to build this" (**verified** as the article's report [S9]; the director's words are **reported**). The same idea is in Star Rail's held charge: the hand shape changes while the effect builds (F2).
- **One hand works, the other balances.** In every one-arm release the other hand moves 1 to 3.4 cm at under 0.7 hm/s, while the working hand moves at 1 to 10 hm/s: Archer's bow hand during the string release, Welt's free hand during the slam, Gilgamesh's during the sweep, the Quaternius spell shot's free hand (**verified**, T7). The Quaternius pistol is held in both hands, so both kick together. The first pass warns against both arms doing the same thing (**reported**).
- Sign-like hand seals (ninja seals, mudras) were not in any clip here, and I found no developer source on them. B07 (Naruto Storm) may cover them.

### 2.5 Where effects attach, and how the body times them

**What engines do.** Unreal's animation "notifies" are events "synchronized to Animation Sequences"; a particle notify "spawns the particle system at" a chosen "bone or Socket", and with "Attached" on, "the particle system ... follow[s] the Socket for its full duration", with an offset (**verified**, Unreal documentation [S6]). Godot's equivalent is `BoneAttachment3D`, "a node that dynamically copies or overrides the 3D transform of a bone" (**verified**, [S7]).

**What this game can already do** (**verified**, in the code):

- An effect schedule entry (`game/content_types/fx_schedule_entry.gd`) can be fixed to `BONE` (a named bone, for example `RightHand`), to `WEAPON` (the right-hand weapon, "so effects lie along the blade"), to the attacker's or target's feet, the enemies' centre, the stage or the camera. With `fly_seconds` above 0 it becomes a projectile that starts where its attach point is "at that moment" and flies to `fly_to` above the target's feet. With `stretch_to_target` it is a beam from the attach point to the target. `upright` and `face_enemies` keep it from tipping with the bone.
- A move timeline's own `vfx` cue can only place an effect at the target, the attacker's feet, the enemies' centre or each enemy (`timeline_cue.gd`). **So a hand-fixed charge or a hand-launched bolt must go in an effect schedule** (an `fx_schedule` cue), not in a `vfx` cue.
- The simple gun style draws its flash and tracer from `muzzle_position()`: the held weapon's `Muzzle` marker, or else a fixed spot in front of the chest (`combatant_view.gd`, `effects_player.gd`). A bare-hand caster with no weapon fires from that fixed spot, not from the hand.

**What the project's own schedules do** (**verified**, `content/presentation/fx_schedules/`; how the times were chosen is not written down, so they are **reported** as the project's choice):

| Move | Charge | Launch | Flight | Hit |
|---|---|---|---|---|
| Welt basic | on the cane tip (`WEAPON`, offset −1.07 m along it), 0.35 to 0.85 s | 0.85 s, from the cane tip | 0.20 s (12 frames) | clip mark 1.067 s |
| Welt light | on the cane tip, 0.16 to 0.38 s | beams from the cane at 0.34, 0.99, 1.22 s | instant (`stretch_to_target`) | marks 0.417, 0.967, 1.100 s |
| Archer heavy (schedule times; add 0.033 s for clip time) | on the left (bow) hand bone for the whole 2.45 s | arrows from the bow hand at 0.84, 1.31, 1.91 s | 0.16 s (10 frames) | impact effects at 1.0, 1.47, 2.07 s; clip marks 1.0, 1.283, 1.667 s |

Against the body: Welt's orb launches at frame 51, while the hand is in its charge drift, and lands at frame 63, the frame the slam stops (frame 64). So the visible "throw" of the body lines up with the *hit*, not the launch. For a near-instant spell that reads well (the body crushes as the target is crushed), and it is a pattern to copy on purpose (**verified** for the frames; the reading is a **guess**). Archer's first arrow launches at clip time 0.873 s (frame 52; the schedule starts at timeline frame −29 at 30 per second) and the drawing hand starts its release at frame 53: launch and release agree within 1 frame (**verified**).

**What Star Rail's own effect files show.** Earlier research decoded Star Rail's particle files for Welt's basic attack and Archer's skill (`docs/research/results/02-vfx-decode/`). Their "start delays" (how long after the effect is started each layer appears) show the shape, but not when the game starts the effect:

- Welt's basic "start01" effect bursts its layers 0.72 to 0.79 s after it is started (**verified**, `summary.json`). If it is started with the clip, that is frame 43 to 47, exactly when his raised arm stops at the aim (frame 46). **guess**: the start time is not in the repo.
- Archer's skill: the effect on the weapon starts its layers spread over 0 to 1.0 s, the "ready" effect over 0 to 1.0 s, while the "boom" and "hit" effects start within 0 to 0.05 s and 0 to 0.3 s (**verified**, `archer_skill02_summary.json`). So the charge is built from many layers that come in one after another, and the hit arrives all at once (**verified** for the delays; that this is the design intent is a **guess**).
- That matches the League of Legends effects style guide as summarised by an effects school: a short anticipation, an impact at "the absolute peak of value and saturation, fully activating within the first quarter of the effect's lifespan", then a clean fade; and the leading edge of a moving projectile should have "the highest brightness value" (**reported**, VFX Apprentice [S8]; Riot's own PDF redirected and could not be read).

### 2.6 Weight lives in the target too

- Naughty Dog's weapon designer for *The Last of Us Part II* says weapon feel "is almost entirely hit reactions", after listing camera shake, kick and firing patterns as the usual answers (**verified**, GDC 2024 notes [S10]).
- For ranged attacks Capcom freezes only the target, and Wuthering Waves gives pistols 0 frames of attacker hit stop (**reported**, A08 rule 12 and B05).
- So a shot's body motion should be small and crisp, and the big reaction goes on the target (**guess** combining these).

### 2.7 What is already in the project, and what to change

- **The attacker freezes on every hit, shots too.** `battle.gd` `_hit_stop()` calls `freeze_body` on the attacker and on the target (**verified**). The projectile timelines (`light_projectile`, `heavy_projectile`, `welt_basic`, `archer_heavy`, `alice_light`) all have a `hitstop` cue at the contact (**verified**). A08 already asked for a target-only freeze on shots (**reported**). With a 9 to 12 frame flight the attacker is in its after-release hold when the hit lands, so a freeze there looks like a stutter.
- **The `Shoot` recipe** (`tools/anim/recipes/Shoot.json`, 0.35 s) kicks the gun arm 18° by 0.05 s and is back by 0.15 s (**verified**). That kick is about the right speed, but the return is 3 times faster than the measured gun's (all back by frame 28, 0.47 s), and it has no hold after the shot. Rules R9 and R13 give the numbers.
- **Alice's cast recipes** and the first-pass tables already use open hands and charge holds. Their numbers can now be checked against the rules below.

## 3. Rules table

Numbers at 60 frames per second. "hm" is hip metres (2.1). Recipe channels are named where they help.

| # | Rule (an instruction) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Stand side-on to aim a bow, a one-arm spell or a staff | Shoulder line turned 60-72° from square, hips 40-56° (shoulders 8-21° more than hips) | Bow, projected spell, staff or cane point | Script: shoulder-line angle at the aim frame (`c07_lib.py`) | T5, [S1] | verified (measured); for us: guess |
| R2 | Stay nearly square for a pistol or a command gesture | Shoulders and hips under 20° | Gun, open-hand command spell | Same script | T5 | verified (measured); for us: guess |
| R3 | Point the aiming arm at the target and keep it almost straight | Arm length used 0.93-1.00, never past straight; points within 5° of the target's chest | Bow arm, gun arm, spell push | Script: arm length used and aim angles | T5 | verified |
| R4 | A staff or cane cast may aim high and bent, then strike down | Arm 0.73, hand 0.2 hm above the shoulder, 30-35° up; then down 0.5 hm in 5 frames | Staff cast that "brings down" a spell | Eye on the strip | T1 Welt | verified (one clip) |
| R5 | Make the aim or charge hold almost frozen | Hands move under 1 cm; body turn about 0.1°/frame, never over 0.3 | Ready loops, charge holds | Script: `holds.py` | T4 | verified |
| R6 | Let only the bow's drawing hand creep back during the hold | About 4 cm over 54 frames | Bow at full draw | Script: drawing-hand forward position | T4, [S2] | verified (one clip) |
| R7 | Hold the charge for 10-15 frames in a basic attack and 30-80 in a skill | Measured holds: 13, 54, 80 frames | Every ranged or casting move | Count still frames before the burst | T1, T4 | verified (range); split: guess |
| R8 | Release in one burst | 3-9 frames for one hand (11-20 for a sweep or both arms) | Every release | Script: frames with hand speed over a quarter of its top (`events.py`) | T1 | verified |
| R9 | Gun: kick the hand back, tip it up, then return slowly | Hand back 0.06 hm in 2 frames, elbow to 0.95; hand tips up 16° by frame 10; shoulders twist 5°; half back by frame 15, all by frame 28 | Pistol shots | Script: `zoom.py` on the gun hand | T2, [S4] | verified (one clip) |
| R10 | Spell shot with the arm already out: push the body back a little | Hand back 0.06 hm over 8 frames as the shoulders turn 15° toward square; wrist up 10°; back to rest by frame 29 | Palm bolt, spell shot | Same | T2 | verified (one clip) |
| R11 | Bow: open the drawing fingers and let that hand fly back, keep the bow arm up | Hand back 0.20 hm in 7 frames, 0.05 more in the next 10; fingers 97→69° (curl 0.55→0.4) in 3 frames; shoulders jolt 4°; bow arm stays straight | Bow shots | Script: `zoom.py` on both hands | T1, T2, [S1] | verified |
| R12 | Command spell: sweep the open hand across, stop dead, hold | Hand 0.45-0.6 hm sideways in 11-20 frames; fingers 100-120° → 22-32°; stops within 2 frames; hold 37-44 frames | Spells that fire from somewhere else | Eye: the hand stops before the effect peaks | T1 Gilgamesh | verified |
| R13 | After the release, hold before recovering | 28-44 frames, body under 1-2°/frame | Every ranged or casting move | Script: still frames after the burst | T1, B01 | verified |
| R14 | Open the casting hand at or just before the release; keep a gun hand closed | Finger bend down by 70-110° over 8-13 frames, ending at 22-34° (curl about 0.15, not 0) | Spells, throws, bow drawing hand | Script: finger bend; recipe: `curl` keys | T1 | verified (angles); curl conversion: guess |
| R15 | Start the body first, the hand last | Throw: shoulders and hips start 6 frames before the hand's peak. Small casts: hips 2 frames before the chest, chest 1 frame before the arm, wrist and fingers 1 frame after the arm | Throws; any release | Linter NOTE "keyed at the same instants" should not appear | T1, [S3], A01 | verified (throw); small offsets: guess |
| R16 | Throw: wind up, then whip with the whole body | Wind-up 16 frames (hand back 0.6 hm and up 0.9, shoulders turned away 60°, lean back 17°); whip 9 frames (shoulders turn 127°, lean forward 55°, hand to 27 hm/s); fingers open during the whip | Thrown things | Script: `zoom.py` | T1, [S3] | verified (one clip and the review) |
| R17 | Fix the charge effect to the hand bone or the weapon tip | Effect schedule entry `attach = BONE` with `bone = &"RightHand"` (or `WEAPON` with the tip offset), `upright`, from the gather to the release frame | Every spell or charged shot | Look: the glow stays on the hand when the arm moves | [S6], [S7], P1 | verified (can do); timing: guess |
| R18 | Launch the shot from the same point on the burst's last frame | Entry with `fly_seconds` starts at the release frame | Bolts, arrows, thrown things | Frame of launch = last fast frame ± 1 | P2 (Archer within 1 frame) | verified (one move); rule: guess |
| R19 | Give a basic bolt a short flight and put the hit mark after it | Flight 9-12 frames (0.15-0.20 s); hit mark = launch + flight | Travelling shots | Compare clip mark and schedule | P2 | reported (project's choice) |
| R20 | A beam has no flight: it starts and hits on the release frame | `stretch_to_target`; hit mark 0-2 frames after the release | Beams, instant spells | Same | P2, B05 | reported |
| R21 | For a near-instant spell, make the body's hard stop land with the hit, not the launch | The slam or sweep stops on the hit frame (± 1) | Gravity, crush, explosion at the target | Frame of the body's stop vs the clip mark | T1 Welt, P2 | verified (frames); rule: guess |
| R22 | Build the charge effect up in layers, and make the hit effect arrive at once | Charge layers start spread over the hold (Star Rail: 0-1.0 s); hit layers within 0.05 s, brightest in the first quarter of their life | Effect scenes | Read the scene's particle start delays | P6, [S8] | verified (Star Rail delays); [S8] reported |
| R23 | Do not freeze the attacker when a shot lands; freeze and shake only the target | Attacker 0 frames | Every move whose hit leaves the body | Watch the shooter during the target's freeze | A08, B05, [S10] | verified (sources); for us: guess |
| R24 | Put most of the impact in the target's reaction, not in a bigger kick | Kick sizes as R9-R11; the target gets the full hit reaction | Guns above all | Eye | [S10] | verified (quote); rule: guess |
| R25 | Keep the other arm calm | Free hand moves 1-3.5 cm, under 0.7 hm/s, during a one-arm release; a two-hand gun grip kicks both hands together | One-arm casts and shots | Script: other hand's range during the burst | T7 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The spell feels weak, as if nothing came out | The hand pushes forward like a punch, or nothing moves at the release | Kick the hand back 0.06 hm (R9, R10), or slam and stop dead (R4, R12) |
| The shot looks like it comes from nowhere | The bolt starts at the default spot in front of the chest or at the feet | Launch from the hand bone or the weapon in an effect schedule (R17, R18) |
| The glow slides off the hand | The charge effect was placed once and does not follow the bone | Attach it (`BONE` or `WEAPON`), not at the feet or target (R17) |
| The caster stutters when the bolt lands | The attacker is frozen with the target | Freeze the target only (R23) |
| The aim looks nervous or the pose "breathes" too much | Idle-sized motion in the hold | Hands under 1 cm, body about 0.1°/frame (R5) |
| The aim looks lifeless | A frozen hold with nothing changing | Let the fingers open slowly, or (bow) the drawing hand creep back 4 cm (R6, R14) |
| The archer looks like a statue after the shot | The drawing hand stays at the face | Let it fly back 0.2 hm and stay back (R11) |
| The gun bounces like a spring | Kick and return equally fast, or several overshoots | 2-frame kick, slow 26-frame return, no overshoot (R9) |
| The throw looks like an arm only | Hips and shoulders do not turn, or turn with the hand | Wind the shoulders away 60°, turn them 127° in the whip, start them 6 frames before the hand (R15, R16) |
| Everything peaks on the same frame (the linter says "keyed at the same instants") | All body parts have keys at the same times | Offset the release keys: hips, chest, arm, wrist (R15) |
| The spell looks flat from the battle camera | Square stance for a projected spell | Turn side-on (R1) |
| The open hand looks like a paddle | `curl` 0 | Use about 0.1-0.2 (R14) |
| The hit lands before the body has finished | Hit mark at the launch, though the bolt flies | Mark = launch + flight (R19), or a beam (R20) |
| Both hands do the same thing | Mirrored arms | Keep the other arm calm (R25); mirror only for a two-arm spread (R12) |

## 5. Worked example: a one-hand palm bolt (basic attack)

A right-handed caster gathers power at the chest, raises the hand toward the enemy, holds while the hand opens, pushes, kicks back a little and holds. The recipe is `C07-scripts/C07_PalmBolt.json`. It passes `tools/anim/lint_recipe.py --moment basic` with no warnings (**verified**). I could not build it into a clip or look at it, because Godot is not available here, so treat it as a first draft to look at in the strip (**guess** until then). The wrist numbers (`R_Hand x` negative for a hand bent back) follow the project's own `AliceCastSigil` recipe; check the direction in the strip first.

Length 100 frames (1.667 s). Eased recipe.

| Frame (s) | Beat | Pose (recipe numbers) | Why |
|---|---|---|---|
| 0 (0.0) | Start | the standing pose | ends and starts on idle |
| 12 (0.2) | Gather | crouch 0.03 m, weight back 0.02 m; hips turned 8° right, back turned 14° right; right upper arm `-30, 0, 54`, elbow bent 110 (`R_LowerArm -110`); `R_curl` 0.6; left arm a little forward, `L_curl` 0.45; head counter-turned 8° to keep looking ahead | wind away, hand closed at the chest (R14, R15) |
| 24 (0.4) | Aim | right arm forward and a little up (`R_UpperArm -27, 88, 0`), elbow bent 60, wrist up 15 (`R_Hand -15, 0, 0`), `R_curl` 0.35; back almost square again (hips −3°) | arm toward the target (R3) |
| 24-34 (0.4-0.567) | Charge hold, 10 frames | almost the same pose; upper arm creeps 1°, `R_curl` 0.35 → 0.15 | still hold, fingers open (R5, R7, R14) |
| 36 (0.6) | Release starts: hips | hips turn to 4° left, weight forward 0.03 m (`snap`) | body first (R15) |
| 37 (0.617) | chest, neck, head, left arm | back turns 11° toward the target (`snap`); left arm swings back a little | |
| 38 (0.633) | arm (**launch frame**) | right arm straight ahead (`R_UpperArm -37, 88, 0`, `R_LowerArm -8`), `snap` | burst of 4 frames (R8); launch here (R18) |
| 39 (0.65) | wrist and fingers | wrist bent back 45 (`R_Hand -45`), `R_curl` 0.05 | hand opens last (R15) |
| 42-45 (0.7-0.75) | Kick back | hips, then chest (lean back 3°), then arm (elbow bends to 18), then wrist (35), `out` | small push-back (R10) |
| 45-70 (0.75-1.167) | Hold, 25 frames | the same, wrist 33, `R_curl` 0.12 | hold (R13) |
| 70-100 (1.167-1.667) | Return | back to the standing pose | ends on idle |

The effect schedule for it (`attach` names as in `fx_schedule_entry.gd`; times are clip seconds when the timeline's `fx_schedule` cue sits at frame −(hit mark × 30), as in `welt_basic.tres`):

| Entry | Start | Seconds | Attach | Notes |
|---|---|---|---|---|
| Charge glow | 0.20 | 0.43 (to frame 38) | `BONE`, `RightHand`, offset 0.08 m forward, `upright` | grows during the hold (R17, R22) |
| Release flash | 0.633 | 0.15 | `BONE`, `RightHand` | brightest at once (R22) |
| Bolt | 0.633 | 0.30 | `BONE`, `RightHand`, `fly_seconds` 0.167, `fly_to` (0, 1.1, 0) | 10 frames of flight (R19) |
| Impact | 0.80 | 0.5 | `TARGET`, offset (0, 1.1, 0) | |

Hit mark: 0.80 s (frame 48). Timeline: target hit stop only (R23).

**Two shorter key tables built straight from the measured clips** (no recipe yet):

*Bow shot, from Archer's skill (right hand draws, frames from the start of the release):*

| Frame | Drawing hand | Bow arm | Body |
|---|---|---|---|
| −54 to 0 | at the face, arm length used 0.30; creeps back 4 cm | straight (1.00), level, at the target | shoulders 72° side-on, hips 51° |
| 0 to 7 | flies back 0.20 hm and down 0.07; fingers 97→69° | still | shoulders jolt 4° and back |
| 7 to 17 | creeps back 0.05 more | still | still |
| 20 to 24 | | (second beat) drops 0.2 and swings out 0.24 in 5 frames | |
| then | hold, then the recovery | | |

*Pistol shot, from Quaternius `Pistol_Shoot` (frames from the trigger):*

| Frame | Gun hand | Body |
|---|---|---|
| 0 | arm straight at the target | shoulders 15° from square |
| 2 | 0.06 hm back, elbow 0.95 | shoulders twist 5° more |
| 10 | hand tipped up 16° | |
| 15 | half way back | |
| 28 | back on target | back |

## 6. What is unknown or disputed

- **Star Rail's own effect timing.** When the game starts each effect against the clip lives in its ability files, which are not in the repo. The 0.72-0.79 s match with Welt's aim stop (2.5) is a lead, not a fact.
- **How Star Rail makes these moves** (hand keyed or motion capture). HoYoverse has published nothing on it (**reported**, B01's search). I found nothing new.
- **Only one clip per weapon type.** Bow (Archer), gun (one Quaternius clip), throw (one Quaternius clip). The numbers are real but from one performer each. The Mixamo clips could not be used for fingers or facing.
- **Gun recoil in real life.** I found coaching descriptions (rise, return, realign) but no measured times for a pistol. The 2-frame kick is from one game clip.
- **The meaning of Welt's hand opening.** He holds a cane in the project; whether Star Rail's cane is a separate prop that floats in that move could not be seen.
- **Whether the burst should push back or throw forward** depends on the fantasy of the spell. Both are in the clips; I chose by weapon type, which is a guess.
- **Hand seals and finger poses** beyond open and closed. No source found; the recipe only has one `curl` per hand.
- **Recipe limits.** The recipe cannot set a separate pose per finger, and it cannot add effects; the effect schedule has to be written next to it.
- **The League of Legends style guide** itself could not be opened (its link redirects to the game's home page); only a school's summary was read.

## 7. Sources

Web pages, all opened 2026-12-23:

- **S1** World Archery, *Archery glossary* (coaches' resources): https://extranet.worldarchery.sport/documents/index.php/Coaches/Resources/ARCHERY_GLOSSARY.pdf
- **S2** Human Kinetics, "A well-defined shot sequence increases the probability of a consistent outcome" (book excerpt): https://us.humankinetics.com/blogs/excerpt/a-well-defined-shot-sequence-increases-the-probability-of-a-consistent-outcome
- **S3** Seroyer S.T. et al., "The Kinetic Chain in Overhand Pitching", *Sports Health* 2(2), 2010, 135-146: https://pmc.ncbi.nlm.nih.gov/articles/PMC3445080
- **S4** Steve Tarani, "The Three Rs of Performance Shooting: Rise, Return & Realignment", *American Rifleman*, 28 May 2026: https://www.americanrifleman.org/content/the-three-rs-of-performance-shooting-rise-return-realignment/
- **S5** Adrian Chmielarz, "Making gun come to life" (Witchfire), The Astronauts, 13 March 2019: https://www.theastronauts.com/2019/03/making-gun-come-to-life/
- **S6** Epic Games, "Animation Notifies in Unreal Engine": https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-notifies-in-unreal-engine
- **S7** Godot documentation, `BoneAttachment3D`: https://docs.godotengine.org/en/stable/classes/class_boneattachment3d.html
- **S8** VFX Apprentice, "10 Design Tips from the League of Legends VFX Style Guide", 22 October 2026 (summary of Riot's guide by Jin Ho Yang): https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips . Riot's original, which could not be opened: https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf
- **S9** Germain Lussier, "Meet the man behind Doctor Strange's spellcasting", Gizmodo, 4 November 2016: https://gizmodo.com/meet-the-man-behind-doctor-stranges-spellcasting-1788581070
- **S10** Derek Mattson (Naughty Dog), speaker notes, GDC 2024: https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Mattson_Derek_ASecondShot_Notes.pdf

Also read, with nothing usable for this topic: Riot's "Clarity in League" (https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/, not opened in full), the CEDEC 2016 motion matching session page (https://cedec.cesa.or.jp/2016/session/VA/14910.html, about walking, not shooting), a University of Cape Town thesis on rifle shooting (https://open.uct.ac.za/bitstreams/4505ca73-91fc-4f1f-bf2e-03455898d539/download, rifle only, 4.1° mean barrel lift).

Clips and code in this repository:

- **T1-T7** my measurements: `C07-scripts/c07_tables.py`, output `C07-scripts/tables_out.txt`; frame-by-frame views with `C07-scripts/zoom.py`.
- **Clips** `assets/characters/{welt,archer,gilgamesh}/*_imported.res`; `assets/animations/ual1/UAL1_Standard.glb`, `ual2/UAL2_Standard.glb` (Quaternius, CC0, source in `docs/assets.md`); `assets/animations/stock/*.fbx` (Mixamo).
- **P1** `game/content_types/fx_schedule_entry.gd`, `fx_schedule.gd`, `timeline_cue.gd`.
- **P2** `content/presentation/fx_schedules/{welt_basic,welt_light,archer_heavy}.tres`, `content/presentation/timelines/*.tres`, `content/clip_marks/*.tres`, `tools/anim/detect_hits.gd`.
- **P3** `game/battle/battle.gd` (`_hit_stop`), `game/battle/cue_player.gd`, `game/battle/combatant_view.gd` (`muzzle_position`), `game/battle/effects_player.gd`.
- **P6** `docs/research/results/02-vfx-decode/summary.json`, `archer_skill02_summary.json` (decoded Star Rail particle files).
- Earlier results used: A01, A08, B01, B02, B05, B11, B12 in this folder; `first-pass/posing-and-moves.md`; `tools/anim/recipes/Shoot.json`; `tools/anim/pose_lib.gd`; `docs/pipeline/authoring-animations.md`.
