# G08: From a written description to a good animation, with a small model

## Read this first

1. **Answer:** Haiku should fill in a form and choose from short lists. Scripts should do the searching, the numbers and the checking. A stronger model writes the form from the owner's sentence once per move. Haiku should not invent body shapes, and should not judge left and right from pictures.
2. **How sure:** sure about the search index and the form checker, because I built and ran both. Sure about the published results I quote. **Not proven:** nobody has run Haiku on this form yet, and none of the four filled forms has been built or watched in the game.
3. **What is missing in our tools:** the game cannot yet make an enemy dodge, rise, hang in the air or fly away on cue. Example B needs that. Example A needs a "vanish" cue. Alice's basic and heavy need **single-finger control**: our pose tool bends all four fingers together, so it cannot make a flick or a one-finger poke (section 5).

Words used all through: a **clip** is a stored movement. A **beat** is one small part of a move, such as "the kick". **Contact** is the frame where the blow touches. A **frame** is 1/60 of a second here, unless I say otherwise. **Marks:** [M] measured by me on this PC, [R] measured in an earlier report of this folder, [S] stated by a paper or a tool's maker, [I] my own inference or starting value.

## Top 10 findings, best first

1. **Pick, do not invent.** With a small language model planning a motion from three found examples, one 2026 system roughly halved its error score (1.091 to 0.561). A large model reached 0.252 with the same help. More than three examples gave no gain ([LaMoGen](https://arxiv.org/html/2603.11605)) [S]. So: show Haiku **three** candidates per beat, never thirty.
2. **Search by numbers first, then let the model read.** A good published motion search finds the right clip first only 5.7% of the time in a whole test library, but 67% of the time in groups of 32, and in the top three 87% of the time ([TMR](https://arxiv.org/abs/2305.00976)) [S]. Hard filters (which limb, which way, how high) must shrink the pile before anyone reads sentences.
3. **We can describe every clip automatically.** My script turned 185 of our Star Rail clips (6 heroes, 3 enemies) and 149 free fight clips into numbers plus a plain sentence. On the 31 free clips whose names say left or right for a punch or kick, it named the correct limb **31 times out of 31** [M].
4. **149 fight and run clips are one download away, no login.** Ohio State's ACCAD set has jabs, hooks, uppercuts, a dozen kinds of kick, ducks, dodges, blocks and runs. It fills the biggest hole in our Star Rail set, which is unarmed fighting [M].
5. **Never ask a small model "is that the left or right arm?" from a picture.** On videos of people, most models tested scored 50 to 61%, where guessing scores 50% ([LR-Bench](https://arxiv.org/abs/2612.30357)) [S]. I saw no Claude model in that table. Print the side from the skeleton instead.
6. **One clock for both fighters, counted from contact.** The attacker, the enemy and the distance between them each get rows on the same clock. A script can then prove that the hit touches, the dodge starts in time and nobody reacts early. My checker catches all 19 deliberate mistakes I planted. It missed one at first (the wrong foot named), so I added a rule for it [M].
7. **No free clip shows a launch and an air hit between two people** in anything I found. Build it: the height is a curve from a formula, and the body on top plays a tumbling clip. We already have two such clips (`Ani_Die_Fly` on two minions) [M].
8. **Text-to-motion now fits the owner's PC, on paper.** A C++ version of NVIDIA's Kimodo runs on Windows with about 2.6 GB of graphics memory and a 9.3 GB download ([kimodo.cpp-windows](https://github.com/TheLocalLab/kimodo.cpp-windows)) [S]. The PC has 6 GB. This removes the hurdle report E03 described. I did not install or run it.
9. **Most edits are safe only inside narrow limits.** Speed 0.85 to 1.3, joins between poses less than 0.2 m apart, layering only above the waist (report E05) [R]. Outside them, take another clip.
10. **Models do not fix their own work without an outside check.** One study saw answers get worse after self-review (95.5% to 89.0%), another small-model score halved (75.8% to 38.1%) (sources in E01) [S]. Every round must therefore start from a script's FAIL line, not from "look again".

## 1. The path from sentence to motion

| Step | Who | What comes out | Where a small model fails |
|---|---|---|---|
| 1. Expand the sentence | Strong model, once per move, with the owner | The filled form (section 6) | Skips the enemy, the pauses and the "must not" list |
| 2. Check the form | Script `check_form.py` | FAIL lines or "ok" | Adds up frames wrongly; forgets that the enemy must react |
| 3. Find clips, beat by beat | Script `find_clip.py`, three results per beat | A short list with reasons | Picks by the clip's name, not by what it does |
| 4. Choose | **Haiku** | One clip name per beat, or `NOTHING FITS` | Forces a bad match. `NOTHING FITS` must be a normal, praised answer |
| 5. Trim, retime, join | **Haiku** fills the join file, `move.sh try` builds it | A clip and two picture strips | Guesses blend times (seen in our own runs, `where-the-time-goes.md`) |
| 6. Fill holes | Section 4 | Missing beats | Writes poses by hand when a real clip was better (also seen) |
| 7. Check the motion | Scripts: hit time, side, height, foot slide, joint limits | FAIL lines naming the beat | Misreads pictures: missed "a finger of blade shows" |
| 8. Enemy, props, face, effects, camera, sound | **Haiku** copies the form's rows into the timeline | Cues | Drifts to seconds or 30 frames a second. A script should convert |
| 9. Feel | The owner | "Smoother here", "heavier there" | Nobody else can do this |

**What published work agrees on:**

- **Name key body parts, in plain directions.** Re2MoGen asks its model only for the pelvis, both ankles and both wrists, as a move from the previous pose in words such as forward or up, not as raw coordinates. One attempt without a search over plans often contradicted the description. Forcing exact times made its motion unnatural ([paper](https://arxiv.org/abs/2604.17807)) [S].
- **Say what the source clip already does.** Stanford's editing work feeds the model one line about the existing clip, because without it nobody knows which leg "kick higher" means. The model then writes a short program made of a few allowed edits, and errors are sent back to it ([Goel, 2025](https://purl.stanford.edu/kn893wv9740)) [S].
- **Use one fixed vocabulary.** Motion search gets worse when the question is worded unlike the library's descriptions ([cross-dataset study](https://arxiv.org/abs/2405.16909)) [S]. So the form, the index and the dictionary below use the same words.
- **Body-part sentences beat one long sentence** (74% to 26% in a preference test, FreeMotion, in E01) [S].

**What this means for "training" Haiku.** We are not changing the model. We give it a form, lists, three examples and a checker. The library is what improves: every kept move goes into the index with its form, so the next similar sentence finds an approved example first [I].

## 2. Finding a near reference

### 2.1 What we can search

| Source | Size and format | Good for | Can an agent get it? |
|---|---|---|---|
| **Star Rail characters in the game** (6 heroes, 3 enemies) | 185 clips, already on our skeletons | Weapons, stances, leaps, holds, finished poses, hit and defeat | Yes, indexed [M] |
| **More Star Rail exports** (the owner's Downloads/hsr folder) | 12 characters, about 880 files including face and effect clips | Same | Yes, `hsr-export` skill [M] |
| **Stock clips in the repo** | 38 Mixamo, 86 in two Quaternius files (including two T-poses) | Flip kick, flying kick, hook, "Getting Smashed", sheathing, roll, knockback | Yes. Alice already has the Mixamo ones as `Stock_*` [M] |
| **[ACCAD](https://accad.osu.edu/research/motion-lab/mocap-system-and-data)** male set 2 | 149 BVH, 30 a second, 7.2 MB, CC BY 3.0 | Punches, kicks, dodges, blocks, runs, turns | Yes, plain download [M] |
| **[CMU mirror](https://github.com/una-dinosauria/cmu-mocap)** | 2,548 BVH with a text list | Acrobatics, falls, jump kicks, karate, boxing, runs | Yes, file by file [M] |
| **[SFU](https://mocap.cs.sfu.ca/)** | 46 BVH, 120 a second, research use | Kendo forms, wushu kicks, rolls, vaults | Yes [M] |
| **[LaFAN1](https://github.com/ubisoft/ubisoft-laforge-animation-dataset)** | 77 long takes, 5 are fights | Runs, fights, getting up | Address answers; not unpacked by me |
| **[KinemIQ free pack](https://kinemiq.itch.io/free-game-animations)** | 35 clips, FBX and GLB, CC0 | Punches, hits, death, get up | Page opens; the larger set needs an account [S] |
| **[KayKit](https://kaylousberg.itch.io/kaykit-character-animations)** | About 161 clips, CC0 | Simple melee | Page opens; toy-like proportions [S] |
| **[BONES-SEED](https://huggingface.co/datasets/bones-studio/seed)** | 142,220 motions, up to six descriptions each | The best match on paper | **No.** Needs the owner's login and accepted terms |
| **MMD** (fan animation format) | Mostly dances | Entrances, victory poses | Few free fights found; terms differ per file |
| **Two-person sets** ([InterHuman](https://arxiv.org/abs/2304.05684), [Inter-X](https://arxiv.org/abs/2312.16051)) | About 6,000 and 11,000 pairs | Who leads and who reacts | Not tested; different body format |

**Coverage:**

| Need | State |
|---|---|
| Sword cuts, draws, lunges, held end poses | Good |
| Punches, kicks, ducks, blocks | Good **once ACCAD is imported** |
| Runs | Good; the fast forward-leaning run needs an arm change |
| Leaps, spins, flips | Fair |
| Being hit, falling, flying | Fair: two flying deaths, CMU falls |
| Open-hand swipes while running | **None found** |
| Launch plus air punch as a pair | **None found** |

Real fighters move less than anime fighters: in the ACCAD clips the hips hardly drop [M]. They need a deeper stance and a stretched wind-up [I].

### 2.2 The index: fields per clip

Lengths are in **hip heights** (1.0 = floor to hips when standing, roughly 0.9 m on our heroes) so different bodies compare fairly.

| Field | Meaning | How the script gets it |
|---|---|---|
| `id`, `length` | Source/name, seconds | File |
| `blows[]` | One entry per fast beat, with the fields below | Fastest limb above 45% of the clip's top speed (and above 4 hip heights a second), at least 10 frames apart |
| ... `kind` | arm swing, kick, step | A foot that never rises above the floor band is a step |
| ... `limb` | R hand, L hand, R foot, L foot | The fastest one |
| ... `way` | up, down, forward, back, to its left, to its right | Limb's path measured from the hips |
| ... `highest`, `ends` | overhead, head, chest, waist, knee, floor | Against this body's own head, neck, hips |
| ... `contact`, `speed`, `reach`, `hold` | Seconds, hip heights a second, distance from hips, seconds held after | Contact = first frame under 35% of the peak speed |
| ... `pose` | height, hip drop, lean, feet apart, chest turn, both hand heights | At contact |
| `start`, `end` | Same pose fields | First and last frame |
| `start_gap`, `end_gap` | How far hands and feet are from that hero's idle | Under 0.2 joins well |
| `air[]` | Leaves the floor, lands, how much the hips rise | Both toes above 7% of hip height |
| `lowest`, `turn`, `tilt`, `travel`, `forward`, `still[]` | Deepest moment, spin, tipping over, path | Hips and spine |
| `words` | One plain sentence made from the above | Template |
| **To add by hand or later** | `weapon`, `mood`, `approved` (owner liked it), `form` (link to the filled form), `body` | Not automatic |

Real output [M]: `accad/Male2_E8_UppercutRight: Starts upright. Beat 1: R hand arm swing up and forward, highest head, body upright, feet wide.`

**Known weak spots [M]:**

- The guessed contact can be off by up to about 0.2 s (seen on `mydei/Ani_Skill01`). Use the clip's hit mark or `detect_hits.sh` when one exists.
- Characters that float all the time are always "in the air".
- Runs show each stride as a low "kick".
- Long takes with slow parts lose their slower beats. Cut them into pieces first.
- The script cannot load Alice's or Gintoki's libraries yet (they lack a `*_reset.res` file).

### 2.3 Searching for the owner's two examples [M]

| Beat wanted | Best results | Verdict |
|---|---|---|
| Kick up, right foot, overhead | `Male2_G11_RoundhouseLeadingRight` (1.20 s), `Male2_G16_DoubleKick` (1.20 s) | Usable |
| Right palm across at head height | `Male2_E4_CrossRight` (0.57 s) | Usable with an open hand |
| The same from the left | `Male2_E11_BackfistLeft` (0.63 s), or the right one mirrored | Usable |
| Body tipping through the air | `aml_minion02/Ani_Die_Fly`, `aml_minion03/Ani_Die_Fly` | Usable for the enemy |
| Punch in the air | `mydei/Ani_Skill03_Full` (6.23 s), `gilgamesh/Ani_Skill03` (1.02 s) | Candidates |
| Low run, both hands in front | `Male2_C27_CrouchToRun` for the body | **No arm match**: legs from the run, arms from a recipe |
| Finger flick, one-finger poke, clap | The index has no finger data | **No match**: recipe over an idle or a casting clip |

These matches are by numbers only. I did not look at them on a hero. Sword clips for example A come from our hand-written clip list for Gintoki.

**Search rule for Haiku:** give kind, limb, way and height first. Read the sentences of the top three. The script prints `NOTHING FITS` when the best clip gets under two thirds of the possible points (my cut-off; tune it on the test set). A high score only means the numbers match. If the sentence does not describe your beat, the answer is still `NOTHING FITS`.

**A trap I hit:** at first the best "right hand across the head" was an enemy **being hit**, because its arm flies the same way. The script now leaves out hit, stun and defeat clips unless you ask for them with `--role reaction`.

## 3. Changing a near reference so it fits

"Hand gap" is how far the hands and feet must jump between two poses, measured from the hips.

| Edit | Safe range | Breaks when | Certainty |
|---|---|---|---|
| Cut a piece out | Cut where hands move under 10% of top speed | Cut in mid-swing | [R] E05 |
| Change speed, whole attack | 0.85 to 1.3 | At 1.5, 4 of 10 strikes lasted under 3 frames | [R] E05 |
| Change speed, loop | 0.8 to 1.2 | Feet slide | [R] E05 |
| Change speed by phase | Strike and 6 frames each side stay at 1.0; stretch wind-up, wait, return | Strike slowed | [R] E05 |
| Long wait | Play a still piece at 0.3 to 0.4 | A true freeze looks dead | [R] E05 |
| Join two clips | Gap under 0.2 m: blend 5 to 9 frames. 0.2 to 0.5 m: 9 to 15 | Over 0.5 m: add a pose between | [R] E05 |
| Cut one clip in pieces and rejoin | Blend 0; next `from` = last `to` + speed / 60 | Default blend freezes 9 frames | [R] E05 |
| Mirror left and right | Exact for the body | Weapon ends in the other hand; odd costume bones | [R] E05 |
| Arms from A, legs from B | Hips stay with the legs; A only from the spine up; hands within 0.2 m; 12-frame fade; hips and arms peak within 2 frames | The blow comes from the hips or shoulders: kicks, heavy swings | [R] E05; the 2 frames are [I] |
| Add a lean | Up to 15 degrees, split 35/35/30 over the three back bones; total back lean under 60 | More: hands and gaze miss | Limit [R]; 15 is [I] |
| Make it bigger | Back, neck, head, upper arms x1.15 to 1.5 | Forearms from x1.15; whole body slides the feet | [R] E05 |
| Aim a hand at a point | Move it up to 0.15 m near contact, fade 6 frames in and 10 out | More: elbow locks. Move the body instead | [I] |
| Aim a blade | Wrist turn up to 25 degrees more, never past 60 in total | Broken wrist | Limit [R]; 25 is [I] |
| Lower the hips, feet planted | Up to 0.12 m | Knees point inward | [I] |
| Move to a different body | Strike speed 1.1 to 1.2 to repair lost hand speed (14 to 29%) | Very different arm length | [R] E05 |

**Order matters:** cut, mirror, move to the hero, retime, join, layer, lean, aim, then re-check the hit time. Aim last, because every earlier step moves the hand [I].

**At most two shape edits per beat** (layer, lean, bigger, aim, lower). If a beat needs three, choose another clip [I].

**Tool gap:** the join file (`<Name>.move.json`) supports `clip, from, to, speed, hold, blend, swap`. It has no mirror per part and no upper-body layer. A constant turn on one bone can already be baked with `fixes.json`.

## 4. When nothing fits

| Way | Runs free on this PC? | Good at | Weak at |
|---|---|---|---|
| **Text to motion: Kimodo.cpp** | On paper yes: 2.6 GB graphics memory, 9.3 GB download, Vulkan graphics driver. Building it needs Visual Studio and CMake [S] | Whole-body beats of 1 to 5 s: runs, kicks, falls | One person only, no fingers. The C++ version **cannot take pinned poses** yet |
| **Text to motion: official Kimodo** | Maybe: under 3 GB graphics memory with the text part on the processor, but heavy on normal memory [S] | Same, plus pinned poses | Harder setup |
| **Video to motion: [RGB MoCap](https://github.com/toyxyz/toyxyz_RGBMocap)** | On paper yes: lowest settings peak at 2.8 to 3.9 GB. Install is about 72.5 GB; some models need a login [S] | Copying a real performance, several people, fingers | Drawn anime, cuts, fast strikes, hidden limbs (F06) |
| **Key poses from a stronger model, then `polish_recipe.py`** | Yes, today | Held poses, exact hands, bridges, beats under 0.5 s | Long moves look stiff; shapes need checking |

**My order [I]:**

1. **Held pose, bridge, arm change, or a beat up to 30 frames: key poses from a stronger model.** Nothing to install, exact hands, and too short to look stiff.
2. **Missing full-body beat longer than 30 frames: Kimodo.cpp. Set this up first.** It needs no reference video, an agent can run it by command, and fighting is in its training data. Ask for one action per prompt, "A person...", 2 to 4 seconds, four tries. Choose with the index script. Then re-time the strike.
3. **Video to motion only when a clean source exists:** one shot, whole body visible, one camera angle. 3D game footage or real stunt work suits it; drawn anime does not. From anime, take the **timing and the key poses** by eye instead (F06).

E03 said video tools need 12 GB or more. RGB MoCap's October 2026 numbers change that on paper. **None of these was tested on an attack by us.** Test one missing beat with Kimodo.cpp before anyone considers the 72 GB install [I].

## 5. Two bodies in one move

**One clock.** Frame 0 is the main contact. Everything before is negative. Three sets of rows share it: attacker (`A`), enemy (`E`), and places (`G`: hero position, enemy position, both heights). The contact rows (`C`) tie them together.

**Rules, all checked by `check_form.py` unless marked:**

1. A hit row needs an enemy reaction that starts on **exactly** that frame.
2. A miss needs an enemy dodge that starts **3 to 10 frames before** the hand passes, with a gap of 0.08 to 0.25 m. Closer looks like a hit; farther looks like bad aim.
3. Before the first hit the enemy may only stand, notice, brace or dodge.
4. Hero travel: 0.30 m a frame at most, never on planted feet, unless hidden.
5. The hit-stop (the short freeze on contact) is **not** written in the form. The impact level adds it, or the form's freeze column overrides it. For a body blow it must freeze **both** bodies and the height curve (by eye). When a **thrown thing** hits, only the target should freeze (report C07); today the game freezes both.
6. The camera must see both bodies at every contact (by eye).

**Who moves whom.** The body clip never contains the big path. The game moves the character; the clip only poses it.

**Launch numbers.** Real gravity is too slow: rising 2 m takes 38 frames. Use a stronger pull and hold the top a moment [I]:

| Part | Preset | Frames | Path |
|---|---|---|---|
| `POP` | Up 0.5 m | 24 in the air | Up 10, down 14 |
| `LAUNCH` | Up 2.0 m, back 0.1 m | 24 up | 95% of the height by frame 18, then slowing |
| `HANG` | Drifts 0.05 m or less | 10 to 14 | Slow turn, 10 to 20 degrees |
| `FLY_AWAY` | Back 5 m, falls 2 m | 27 | Sideways at an even speed; height = 2 - 9.9 x t x t (t in seconds) |
| `SKID` | 1.0 m more | 20 | Fast, then braking |
| Hero jump to meet it | Up 1.6 m | 16 up, 24 down | Falls with the same pull as the enemy |

**Meet at the top.** The hero's jump must end while the enemy hangs. Work backwards: air contact = kick + 38; launch takes 24, hang 14; the hero uses follow 8, crouch 8, rise 16, strike 4 before contact, and starts 2 frames after the kick.

**What the game needs (Godot 4.8).** `TimelineCue` already has travel, return, hit-stop, clip, camera, effects and sound. It has nothing that poses or lifts the enemy before or between hits. Add these kinds, with their numbers in the timeline's data file under `content/`:

| New cue | Fields | Does |
|---|---|---|
| `foe_clip` | clip, speed, blend | Plays a named reaction or dodge on the target |
| `foe_path` | height, distance, frames, preset | Moves the target's visual root, not its battle position |
| `foe_reset` | frames | Brings the target back, or leaves it hidden if defeated |
| `vanish` | hide frames, new place, effect | Hides the actor, moves it, resets cloth physics, shows it in the next pose |
| `miss` | lane, gap | Marks a pass that must not deal damage or play a hit |
| `prop` | scene, state, path, size, frames | Shows, grows, shakes, throws and removes a spark, orb or bomb |
| `face` | expression, eyes, frames | Face change on a chosen frame |

The rules engine still decides the damage. If the enemy survives a "launch", it must get up or hop back before the next turn, so `foe_reset` is required every time.

**Hands.** `pose_lib.gd` has one curl number per hand. Alice's flick and boop need one curl per finger. Report D03 worked out that change; it also halves the finger error on every other pose [R]. Do it before Alice's basic.

## 6. The template

A strong model fills this with the owner. Haiku then builds from it. Every word in a column comes from the lists below, except the short sentences.

**How to read the numbers.** 60 frames a second. Frame 0 is the main contact. `-32>-26` means "from frame -32 to frame -26". Freeze frames are not on this clock; they are added on top. To convert the owner's texts (30 a second): **double his frame, then subtract twice his contact frame. After the hit, also subtract the freeze.**

### 6.1 The rows

| Row | Fields | Needed? |
|---|---|---|
| Top lines | `MOVE, HERO, KIND, TARGET, SENTENCE, FEEL, REFERENCE, MUST_READ_AS` (3 at most)`, MUST_NOT, WEAPON, COLOUR` | Always |
| `A` hero's body | frames, verb, lead limb, way, stance, lean, feet, speed, pose sentence, source clip | Always |
| `E` other body: enemy or ally | frames, verb, sentence | Always |
| `C` contact | frame, what touches, where, kind, gap in metres, level, freeze (`-` = the level's own), effect, sound | Always |
| `G` places | frame, hero position, enemy position, enemy height, hero height (metres) | Always |
| `F` face | frames, expression, eyes on, head | If a face is seen |
| `H` hands | frames, right shape, left shape | Casters, bare hands |
| `P` prop or thrown thing | frames, name, state, place or path, size, note | If there is one |
| `V` effect | frames, preset (report G03), colour role, place, size | Always one or more |
| `M` camera | frames, shot, move, amount, what must be in frame | Normal moves: 4 rows at most |
| `W` world | frames, what changes, note | Ultimates mostly |
| `T` time | frames, speed (1.0 or 0.2), note | Slow motion only |
| `D` drag and settle | frames, part (hair, coat, sleeve), what it does | Always one or more |

Hit points in `C` (`head, chin, chest, waist, legs, floor, body`) are places on the target. Kinds: `hit`, `miss`, `give` (a buff reaches an ally), `release` (the thing leaves the hand).

### 6.2 The lists

- **KIND** (whole length with freezes): `basic` 1.5 to 3 s, `light`, `heavy` and `followup` 2 to 4 s, `ultimate` 5 to 8 s. These are the owner's guidelines, so the checker only warns.
- **Hero verbs** (allowed frames): ready 6-60, draw 6-30, gather 8-40, wait 6-30, cast 12-60, run 16-90, step 10-24, pounce 6-20, vanish 2-10, strike 3-8, toss 6-14, follow 6-16, hold 10-60, gesture 12-60, rise 8-30, air 4-60, hover 12-200, fall 8-40, land 3-12, sheathe 16-60, settle 20-60, home 20-60.
- **Enemy verbs:** stand, unaware, notice, brace, sway, duck, hop_back, jolt, stagger, skid, launch, hang, fly, tumble, lie, recover, dissolve. **Ally verbs:** stand, notice, receive, power_up.
- **Lead:** R_hand, L_hand, both_hands, R_finger, L_finger, R_foot, L_foot, blade, body, head, none.
- **Way:** forward, back, up, down, left, right, up_forward, down_forward, left_forward, right_forward, none. Left and right are always the **character's own**.
- **Stance:** upright, bent, deep, kneel, air, lying. **Lean:** back, none, slight, lean, deep, flat.
- **Feet:** planted, step_L, step_R, run, slide, off_floor, hidden.
- **Speed:** build, burst, brake, drift, ease, even, rise, fall, freeze.
- **Face:** neutral, half_smile, wide_smile, grin, focused, cold, angry, pain, surprised. **Eyes on:** target, hand, prop, ally, up, down, camera, closed.
- **Hands:** relaxed, open, claw, fist, grip, point, flick, pinch, cup, flat.
- **Prop states:** appear, grow, rattle, spin, held, fly, open, hover, lock, burst, fade. **Places and paths:** R_hand, L_hand, between_hands, straight, low_arc, high_arc, above_target, around_target, on_target, floor, behind_hero.
- **Shots:** neutral, hand, shoulder, low_wide, wide, target, face, behind, high. **Camera moves:** still, push, pull, follow, whip, orbit, cut, return, shake. Ultimates use the named shots of report G01.
- **Impact level** (report G01): L1 light, L2 heavy, L3 finisher, L4 ultimate's last hit.

### 6.3 Filling rules for the strong model

1. Write `MUST_READ_AS` first. Everything else serves those three lines.
2. When the text offers a choice ("shields her eyes **or** fixes her hat"), pick one and tell the owner.
3. Always write a `wait` between `gather` and `strike`.
4. Name one lead limb per beat. Say what the other hand does in the sentence.
5. Fill the enemy rows as carefully as the hero rows.
6. Run `python3 -I check_form.py <file>` until there is no FAIL.

### 6.4 Owner example A: the vanishing cut

Alice has no weapon, so this one needs a sword hero.

```form
MOVE: Unsheathe_Vanish_Cut
HERO: a sword hero (tested stock: Gintoki; Alice carries no weapon)
KIND: heavy
TARGET: one enemy
SENTENCE: He slides a finger of blade out and tips forward; the next moment he stands behind the enemy, sword out, and the enemy is cut.
FEEL: calm, then sharp
REFERENCE: samurai quick-draw duel, one cut, pause before the wound shows; clips HSR_Draw_Stand, HSR_Saber_LowReady, HSR_Follow_LongLunge
MUST_READ_AS: a finger of blade shows before he goes; he was in front, now he is behind; the wound opens late
MUST_NOT: a full draw before the dash; a visible run; the enemy flinching early; the hero turning to look back
WEAPON: sheathed > finger_out (-60) > drawn (-26) > sheathed (+52)
COLOUR: hero's element row, one colour
A | -84>-74  | ready    | none   | none     | upright | none   | planted   | ease  | stands side-on, left hand on the sheath | HSR_Draw_Stand
A | -74>-60  | draw     | R_hand | forward  | bent    | slight | planted   | ease  | thumb and right hand push the hilt out 0.06 m; blade glints | HSR_Draw_Stand
A | -60>-48  | gather   | body   | down_forward | deep | lean  | planted   | build | sinks 0.20 m, chest 20 degrees forward, eyes on the enemy | HSR_Saber_LowReady 0.10-0.15
A | -48>-32  | wait     | none   | none     | deep    | lean   | planted   | drift | the coiled pose, only 1 to 2 degrees of drift | same clip at speed 0.3
A | -32>-26  | strike   | body   | forward  | deep    | deep   | step_R    | burst | front knee drives, body tips to 35 degrees | HSR_Saber_LowReady, next 0.10 s
A | -26>-20  | vanish   | blade  | forward  | deep    | deep   | hidden    | even  | not seen; one straight line of light through the enemy | no clip
A | -20>-10  | land     | blade  | forward  | deep    | lean   | slide     | brake | already in the end pose, slides the last 0.4 m, dust at the feet | HSR_Follow_LongLunge 1.80-1.90
A | -10>22   | hold     | blade  | forward  | deep    | lean   | planted   | drift | long low lunge, sword arm straight ahead, back to the enemy, face calm | HSR_Follow_LongLunge at speed 0.3
A | 22>52    | sheathe  | R_hand | back     | bent    | slight | planted   | ease  | rises, blade slides home; click on the last frame | HSR_Follow_LungeToStand, Mix_Sheathe
A | 52>106   | home     | body   | back     | upright | none   | off_floor | ease  | hop home | C04_HopBack
E | -84>-56 | stand    | in its idle
E | -56>-26  | notice   | head turns to the hero, guard comes up 10 cm
E | -26>0    | unaware  | frozen in the guard pose, looking at the empty spot
E | 0>24     | jolt     | chest thrown back and to its right as the cut line opens
E | 24>60    | stagger  | folds over the cut, one knee drops
E | 60>106   | recover  | stands up, or dissolves if this kills
C | 0 | blade | chest | hit | 0.00 | L3 | - | SLASH_ARC HEAVY, one straight line 2.4 m | quiet 8 frames, then cut + low boom
G | -84 | 0.0 | 6.3 | 0.0 | 0.0
G | -32  | 0.0 | 6.3 | 0.0 | 0.0
G | -26  | 0.5 | 6.3 | 0.0 | 0.0
G | -20  | 7.6 | 6.3 | 0.0 | 0.0
G | -10  | 8.0 | 6.3 | 0.0 | 0.0
G | 0    | 8.0 | 6.3 | 0.0 | 0.0
G | 24   | 8.0 | 6.5 | 0.0 | 0.0
G | 52   | 8.0 | 6.5 | 0.0 | 0.0
G | 106  | 0.0 | 6.3 | 0.0 | 0.0
```

### 6.5 Owner example B: run, two misses, kick up, punch away

It is 5.8 s long, which is ultimate length. Two run steps fewer, one swipe fewer and no held landing bring it to 4.3 s, close to a heavy. Clip names are candidates found by numbers, not yet looked at.

```form
MOVE: Pounce_Swipes_Launch_Punch
HERO: alice (unarmed, open hands)
KIND: ultimate
TARGET: one enemy
SENTENCE: She runs low with both hands reaching out in front of her face like catching a bug, swipes twice at the head and misses, kicks the enemy into the air, jumps and punches it far away.
FEEL: wild, playful, then heavy
REFERENCE: a cat chasing a moth; ninja run with the arms in front; clips Male2_C3_Run, mydei/Ani_Skill21, Male2_E4_CrossRight, Male2_G11_RoundhouseLeadingRight, mydei/Ani_Skill01
MUST_READ_AS: hunting run, hands first; two misses by a hair; one kick up, one punch away
MUST_NOT: arms swinging in the run; closed fists before the punch; the enemy standing still during the swipes; the enemy hanging after the punch
WEAPON: none; hands claw (curl 0.3) until +18, right fist (curl 1.0) from +18
COLOUR: Alice's element row; white only on the two hits
A | -152>-138 | gather | body       | down     | deep    | deep   | planted   | build | drops low, both hands rise in front of the face, eyes between them | recipe
A | -138>-84  | run    | both_hands | forward  | bent    | deep   | run       | even  | three steps, hands held 0.45 m ahead of the face, palms facing, head still | legs Male2_C3_Run at 1.2, arms recipe
A | -84>-74   | pounce | both_hands | forward  | air     | deep   | off_floor | even  | last leap, right arm opens to the side | mydei/Ani_Skill21 leap
A | -74>-66   | land   | L_foot     | down     | bent    | lean   | step_L    | brake | left foot lands, right hand is back beside the ear | recipe
A | -66>-60   | strike | R_hand     | left_forward | bent | lean  | planted   | burst | open right palm sweeps across at head height | Male2_E4_CrossRight, hand open
A | -60>-46   | follow | R_hand     | left     | bent    | lean   | step_R    | brake | arm carries past, which winds the left arm up | same clip
A | -46>-40   | strike | L_hand     | right_forward | bent | lean | planted   | burst | open left palm sweeps back the other way | the same piece mirrored
A | -40>-26   | follow | L_hand     | right    | deep    | slight | planted   | brake | turns with the miss, sinks onto the left leg | same clip
A | -26>-14   | gather | R_foot     | back     | deep    | lean   | planted   | build | right knee folds, hips turned 40 degrees away | Male2_G11 0.85-1.05
A | -14>-6    | wait   | R_foot     | none     | deep    | lean   | planted   | drift | coiled on the left leg, chin down | same clip at speed 0.35
A | -6>2      | strike | R_foot     | up_forward | upright | back | planted   | burst | leg whips straight up under the chin, body leans away | Male2_G11 1.05-1.20
A | 2>10      | follow | R_foot     | down     | bent    | slight | planted   | brake | foot comes straight down into a crouch, eyes up | Male2_G11 1.20-1.45
A | 10>18     | gather | both_hands | down     | deep    | lean   | planted   | build | crouch, arms back, looking up at the enemy | C04_LeapIn 0-8
A | 18>34     | rise   | body       | up       | air     | back   | off_floor | rise  | leaps, right fist drawn back past the ear, left hand points at the enemy | mydei/Ani_Skill01, body stretched
A | 34>40     | strike | R_hand     | down_forward | air | lean   | off_floor | burst | fist drives through the chest, body snaps straight | mydei/Ani_Skill03_Full near 6.2
A | 40>50     | air    | R_hand     | down_forward | air | lean   | off_floor | drift | holds the finished punch, hair and skirt catch up | freeze of the same clip
A | 50>74     | fall   | body       | down     | air     | slight | off_floor | fall  | feet come under the body | recipe
A | 74>82     | land   | both_hands | down     | kneel   | lean   | planted   | brake | lands low, one hand on the floor | recipe
A | 82>112    | hold   | body       | none     | deep    | lean   | planted   | drift | crouched like a cat, watching the enemy land | recipe
A | 112>166   | home   | body       | back     | upright | none   | off_floor | ease  | hop home | C04_HopBack
E | -152>-84  | stand  | in its idle
E | -84>-70   | notice | head turns, weight goes to the back foot
E | -70>-52   | sway   | upper body leans back 25 degrees, feet stay
E | -52>-34   | duck   | knees bend, head drops 0.30 m under the palm
E | -34>0     | brace  | comes up into the kick, off balance
E | 0>24      | launch | chin first, back arched, arms and legs trail behind
E | 24>38     | hang   | almost stops, turning slowly, belly up
E | 38>65     | fly    | folded around the punch, shoots away and falls
E | 65>85     | skid   | hits the floor on its back, slides, dust
E | 85>166    | lie    | lies still, then dissolves or gets up off screen
C | -63 | R_hand | head  | miss | 0.12 | none | - | thin arc, opacity 0.4 | light whoosh
C | -43 | L_hand | head  | miss | 0.10 | none | - | thin arc, opacity 0.4 | light whoosh, higher
C | 0   | R_foot | chin  | hit  | 0.00 | L2 | - | BLUNT_HIT HEAVY, spikes up | heavy whoosh, thud, enemy grunt
C | 38  | R_hand | chest | hit  | 0.00 | L4 | - | BLUNT_HIT FINISHER, lines along the flight | 8 quiet frames, crack + boom
G | -152 | 0.0 | 6.3 | 0.0 | 0.0
G | -138 | 0.0 | 6.3 | 0.0 | 0.0
G | -84  | 3.4 | 6.3 | 0.0 | 0.0
G | -74  | 5.4 | 6.3 | 0.0 | 0.0
G | 0    | 5.4 | 6.3 | 0.0 | 0.0
G | 18   | 5.4 | 6.4 | 1.9 | 0.0
G | 34   | 5.8 | 6.4 | 2.0 | 1.6
G | 38   | 5.9 | 6.4 | 2.0 | 1.6
G | 50   | 5.9 | 8.6 | 1.6 | 1.6
G | 65   | 5.9 | 11.4 | 0.0 | 1.0
G | 74   | 5.9 | 12.1 | 0.0 | 0.0
G | 85   | 5.9 | 12.4 | 0.0 | 0.0
G | 112  | 5.9 | 12.4 | 0.0 | 0.0
G | 166  | 0.0 | 12.4 | 0.0 | 0.0
```

### 6.6 Alice's basic, from the owner's text

The length comes out at 1.67 s, the same as his text (his frame 21 is our 0).

```form
MOVE: Alice_Basic_TinySpark
HERO: alice (no weapon)
KIND: basic
TARGET: one enemy
SENTENCE: She tilts her head, smiles and flicks a small folded-paper spark at the enemy, where it pops like a mini firework.
FEEL: playful, lazy, crisp
REFERENCE: Herta and Sparkle basics (Star Rail), Klee's normal attack; clips for the body: Shared_welt_idle, Stock_Magic_Spell_Casting
MUST_READ_AS: she makes no effort; one finger flick sends it; one clean pop on the chest
MUST_NOT: a step forward; a big arm swing; a spell-chanting pose; smoke that hides the enemy
WEAPON: none
COLOUR: crimson and gold; white-gold only in the pop
A | -42>-36 | ready   | none     | none    | upright | none   | planted | ease  | turned a little off the enemy, weight on the back hip, right hand near the waist | her idle
A | -36>-23 | gather  | R_hand   | up      | upright | back   | planted | build | hand floats up in front of the collarbone, wrist turned out | recipe over idle
A | -23>-17 | wait    | R_finger | none    | upright | back   | planted | drift | middle finger pressed on the thumb, spark glows there | recipe, held
A | -17>-13 | strike  | R_finger | forward | upright | none   | planted | burst | fingers snap open, wrist tips forward 25 degrees, arm hardly moves | recipe
A | -13>-5  | follow  | R_hand   | up      | upright | none   | planted | brake | hand drifts up and out, fingers spread | recipe
A | -5>8    | hold    | R_hand   | none    | upright | none   | planted | drift | hand stays up, she watches the pop | recipe, held
A | 8>54    | settle  | R_hand   | down    | upright | none   | planted | ease  | hand flutters down in two small waves, hips shift back | recipe into idle
E | -42>0   | stand   | in its idle
E | 0>10    | jolt    | chest snaps back 15 to 20 degrees, short squash
E | 10>54   | recover | swings back to idle, no step
C | -14 | R_finger | spark | release | 0.00 | none | 0 | small gold flash at the fingertip, 4 frames | finger snap, light whoosh
C | 0 | spark | chest | hit | 0.00 | L1 | 4 | white-gold star 0.9 m, thin ring to 1.0 m, 14 glitter bits | crisp pop, small sparkle tail
G | -42 | 0.0 | 6.3  | 0.0 | 0.0
G | 0   | 0.0 | 6.3  | 0.0 | 0.0
G | 10  | 0.0 | 6.45 | 0.0 | 0.0
G | 54  | 0.0 | 6.3  | 0.0 | 0.0
F | -42>-36 | neutral    | target | level
F | -36>8   | half_smile | target | tilts 12 degrees to her right
F | 8>54    | half_smile | target | back to level
H | -42>-30 | relaxed | relaxed
H | -30>-17 | flick   | relaxed
H | -17>54  | open    | relaxed
P | -23>-14 | spark | appear | R_hand       | 0.03 > 0.12 m | folds itself like paper, spins slowly
P | -14>0   | spark | fly    | low_arc      | 0.15 m        | rises 0.25 m, spins twice
P | 0>4     | spark | burst  | on_target    | 0.15 > 0 m    | swallowed by the star
V | -14>10  | PROJECTILE LIGHT, ember ribbon | BODY | behind the spark | 1.2 m long, each point lives 10
V | 0>10    | BLUNT_HIT LIGHT, star and ring | CORE | target's chest   | 0.9 m, ring 1.0 m
V | 1>30    | glitter puff                   | BODY | target's chest   | 14 bits, 0.03 m, they fall
M | -42>-20 | hand    | push   | 10% closer, starts slowly         | three-quarter front, chest height
M | -14>0   | target  | follow | pans with the spark, no cut       | both bodies in frame at contact
M | 8>40    | neutral | return | smooth                            | battle view
D | -13>30  | right sleeve                | trails the wrist by 6 frames
D | 8>48    | cape, hair, left sleeve     | one soft swing, then still
```

### 6.7 Alice's heavy, from the owner's text

The length comes out at 3.00 s, the same as his text (his frame 33 is our 0).

```form
MOVE: Alice_Heavy_TooMuchPowder
HERO: alice (no weapon)
KIND: heavy
TARGET: enemy line (main target in the middle; the others copy the E rows 2 to 6 frames later)
SENTENCE: She grows a huge rattling bomb between her hands, boops it with one finger, and it flies down the lane and explodes far bigger than she planned.
FEEL: playful, growing danger, then huge
REFERENCE: Klee's Jumpy Dumpty, Guinaifen and Hook blasts (Star Rail), Naruto Storm impact frames; clips for the body: Stock_Magic_Spell_Casting, Shared_stock_spell_cast
MUST_READ_AS: the bomb is far too big and unstable; one finger sends it; silence, then a huge blast she enjoys
MUST_NOT: effort or strain in her body; a throw; the blast starting during the freeze; the blast hiding her final pose
WEAPON: none
COLOUR: crimson and gold; white and black only in the impact frame; dark slate smoke
A | -66>-58 | ready   | none       | none    | upright | none   | planted | ease  | faces the enemy, hands loose | her idle
A | -58>-32 | cast    | both_hands | up      | upright | back   | planted | ease  | hands meet at the chest, elbows up, then are pushed apart as the bomb grows | Stock_Magic_Spell_Casting, arms from a recipe
A | -32>-23 | gather  | R_finger   | back    | upright | slight | planted | build | left hand steadies the bomb, right hand draws back, one finger out | recipe
A | -23>-17 | wait    | R_finger   | none    | upright | slight | planted | drift | finger hangs in the air, bomb wobbles | recipe, held
A | -17>-13 | strike  | R_finger   | forward | upright | lean   | planted | burst | leans in and boops it, only the wrist and elbow move | recipe
A | -13>-3  | follow  | R_hand     | up      | upright | slight | planted | brake | finger stays out, then points up | recipe
A | -3>34   | hold    | none       | none    | upright | none   | planted | drift | still and pleased; the blast wind hits her at 6 | recipe, held
A | 34>72   | gesture | R_hand     | up      | upright | back   | planted | ease  | back of the right hand shades her eyes, chin up | recipe
A | 72>104  | settle  | R_hand     | down    | upright | none   | planted | ease  | hand comes down, weight back on one hip | recipe into idle
E | -66>-14 | stand   | in its idle
E | -14>0   | brace   | arms up, leans away from the bomb
E | 0>30    | skid    | folds deeply at the waist, thrown back, feet scrape the floor
E | 30>70   | stagger | drops into a low recoil pose, one hand near the floor
E | 70>104  | recover | stands up and returns to its place
C | -14 | R_finger | bomb | release | 0.00 | none | 0 | small gold ring at the fingertip, 8 frames | tiny boop, then a hiss and deep whoosh
C | 0 | bomb | body | hit | 0.00 | L3 | 10 | IMPACT_DRAWING for the whole freeze, speed lines inward; blast starts on the first frame after it | silence in the freeze, then crack + deep boom + long tail
G | -66 | 0.0 | 6.3 | 0.0 | 0.0
G | 0   | 0.0 | 6.3 | 0.0 | 0.0
G | 30  | 0.0 | 8.8 | 0.0 | 0.0
G | 70  | 0.0 | 8.9 | 0.0 | 0.0
G | 104 | 0.0 | 6.3 | 0.0 | 0.0
F | -66>-50 | half_smile | prop   | looks down at the spark
F | -50>-13 | wide_smile | prop   | chin follows the bomb as it grows
F | -13>34  | grin       | target | level
F | 34>104  | grin       | target | tilts 8 degrees to her left
H | -66>-58 | relaxed | relaxed
H | -58>-32 | cup     | cup
H | -32>0   | point   | open
H | 0>104   | flat    | relaxed
P | -58>-50 | bomb | appear | between_hands | 0.05 > 0.10 m | crimson dot
P | -50>-32 | bomb | grow   | between_hands | 0.10 > 0.90 m | in 3 jumps, not evenly; gold belts, rings turn
P | -32>-14 | bomb | rattle | between_hands | 0.90 m        | shakes 0.01 > 0.04 m, floats free of her hands
P | -14>0   | bomb | fly    | low_arc       | 0.90 m        | rises 0.4 m, rolls once, squashed along the path
P | 0>2     | bomb | burst  | on_target     | 0.90 > 0 m    | gone behind the first flash
V | -58>-14 | CHARGE_GATHER HEAVY            | BODY  | the bomb           | plus white steam jets every 8 frames, orange sparks
V | -14>20  | PROJECTILE HEAVY, scorched wind | DEEP  | behind the bomb    | 2.0 m long, ash and cinders on the floor
V | 0>48    | BLAST_BEAM HEAVY, ball version | BODY  | under the target   | 3.6 m wide, mushroom in 3 layers, rises to 4.5 m
V | 2>30    | GROUND_SLAM HEAVY, 3 hex rings | CORE  | floor at the target | start 6 frames apart, up to 6 m
V | 6>90    | smoke and falling embers       | SMOKE | blast centre       | thins from 50, clear of her face
M | -66>-20 | low_wide | push   | slow, camera rolls to 3 degrees | she is in front, enemies behind
M | -14>-4  | wide     | whip   | 10 frames, roll back to 0       | whole impact zone in frame
M | 0>24    | wide     | shake  | kill strength, dies out in 24   | starts after the freeze
M | 50>90   | neutral  | return | smooth pull back                | battle view, she is clear of smoke
W | 0>30 | bomb light | crimson light on floor and bodies, fades out
D | 6>40  | hat brim, hair, coat | pushed back by the blast, then two swings
D | 72>100 | sleeves, coat | one soft swing
```

**Choices I made for the owner to confirm:** she shades her eyes (his text also offers the hat). The freeze is 5 of his frames, as in his detailed text; his short version says 3 to 5 and his table says 4. The basic's freeze is his 2 frames, shorter than our light level (3).

**All four forms pass the checker with no FAIL** [M]. That proves the plan is consistent, not that it looks good.

### 6.8 What the four Alice texts ask for that no field covers

I added the face, hands, prop, camera, world, time and settle rows because of these texts. The rest is still open:

| In the text | Which move | Why no field holds it | My suggestion |
|---|---|---|---|
| What the bomb, gadget, grimoire or seal **looks like** (gold belts, runes, clock parts) | All | A form describes motion, not a design | One picture or model per prop, named in `P` |
| An orb that **splits into three frames** which lock into a sigil | Light | A prop has one state at a time | Give each part its own `P` name: `orb`, `hex_1`, `hex_2`, `hex_3`, `sigil` |
| A beam that comes **from the sigil**, not from her | Light | `C` knows limbs and props that fly in | Use `lock` for the sigil, then a hit by `sigil` |
| The arena **folds into a paper diorama**, and later shatters | Ultimate | `W` can name it, but someone must build that scene | A separate scene task, before the animation |
| Shots **through** something ("past the enemy silhouettes, up at her") | Ultimate | `M` has the shot, not what stands in front | Write it in the last `M` field; a stronger model sets the camera |
| Enemies **trapped behind walls** | Ultimate | Enemy verbs have no "trapped" | Use `brace`; the wall is a prop |
| Several enemies hit at **slightly different times** | Heavy, ultimate | One `E` lane | `TARGET` line says "2 to 6 frames later"; a script spreads them |
| How the shake or the smoke **fades** | Heavy, ultimate | Only a length is given | Taken from the effect preset |
| "Effortless", "whimsical", "cheeky" | All | A feeling | `FEEL`, `MUST_NOT` and the owner's eye |

**Two of our own rules clash with these texts.** (1) The owner now wants little camera work in normal moves, but his basic and heavy each describe three or four camera moves. I kept them small and without cuts. (2) Faces are usually only 15 to 70 pixels tall in battle, so only shut eyes, an open mouth and a smile can be seen (report D02). Half-smiles need the camera push to be noticed. Alice's model does have the shapes for all of it, including smiles, a smug mouth and winks [M].

## 7. Word-to-number dictionary

Frames at 60 a second. Degrees unless marked. "Back lean N" is split over Spine, Chest and UpperChest as 35/35/30%. Values marked * come from earlier reports; the others are my starting values. Body limits still win: back 60 forward and 25 backward, neck 40, wrist 60, elbow 145.

**Size and speed words**

| Word | Value |
|---|---|
| barely | 2 to 3 degrees, or 0.02 m |
| slightly | 8 to 12 degrees, or 0.05 m |
| clearly | 20 to 25 degrees, or 0.15 m |
| fully | 85% of the joint's limit* |
| slowly | 36 frames, `inout` |
| quickly | 10 frames |
| suddenly, in a snap | 4 frames, `in`, after a wait of 8 or more |
| instantly, the next moment | hidden for 6 frames, then the end pose |
| lazily | 24 frames, `inout`, no wait |
| a beat, a pause | 12 frames with 1 degree of drift |
| a long pause | 30 frames, clip at speed 0.3* |
| heavy | wind-up 26, wait 14, strike 5, hold 28*; hips 0.12 m down |
| light (attack) | wind-up 16, wait 6, strike 4, hold 15* |

**Body words**

| Word | Value |
|---|---|
| lean back | back lean -15 |
| lean, slight / normal / deep | 10 / 20 / 35 |
| flat (body nearly level) | back 45, hips tipped 20 |
| ninja run lean | back 35, head lifted 25 so the eyes stay forward |
| tilt the head | head side tilt 12 |
| nod | head forward 12 in 8 frames, back in 12 |
| look over the shoulder | neck and head turned 60 in total, chest 15 |
| twist, coil | hips 25 to 40 away, chest 15 more* |
| uncoil | hips lead by 2 frames, chest by 1* |
| bent knees | hips 0.10 m down* |
| crouch, sink | 0.20 m down* |
| kneel | about 0.45 m down, back knee 0.03 m off the floor |
| wide stance | feet 0.55 m apart |
| on tiptoe | heels 0.06 m up, hips 0.04 m up |
| weight on one hip | hips 0.05 m sideways, 5 side tilt |
| puff the chest | chest -8, shoulders back 6 |
| slump | back 20, head 15, shoulders 0.02 m down |
| shrug | both shoulders 12 up, 8 frames, back in 14 |
| recoil (own shot) | hand 0.06 m back in 3 frames, home in 16 |
| tremble | 1 degree, 2 frames each way, 12 frames at most |
| breathe | chest 1.5 degrees, 150 to 240 frames a cycle |

**Hand and arm words** (`curl`: 0 straight, 1 fist)

| Word | Value |
|---|---|
| open hand | curl 0.05* |
| relaxed hand | 0.3, little finger bent most* |
| claw, catching hand | 0.35, fingers spread, wrist back 25 |
| fist | 0.9 to 1.0* |
| grip | 0.7* |
| point, poke | index 0.05, the others 0.8 **(needs finger control)** |
| flick | middle finger 0.7 under the thumb, then 0.05 in 3 frames; wrist forward 25 **(needs finger control)** |
| snap the fingers | the same with thumb and middle, 3 frames, hand 0.03 m down |
| boop | hand 0.12 m forward in 4 frames, stops dead, no follow-through in the body |
| hands in front of the face | hands 0.45 m ahead, chin height, 0.25 m apart, palms forward |
| cup, hold a ball | palms facing, gap = ball size + 0.03 m, curl 0.4 |
| shade the eyes | back of the hand 0.08 m before the brow, elbow at shoulder height |
| clap lightly | hands meet at the chest in 6 frames, part 0.10 m in 12 |
| lob, underhand toss | hand from hip to chest in 10 frames, opens 2 before the end |
| unsheathe a finger of blade | hilt 0.06 m out of the sheath in 10 frames |
| swipe | hand crosses 0.8 m in 5 to 6 frames, palm leading |
| jab / hook / uppercut | 3 to 4 / 5 / 5 frames; straight / level curve / waist to head |

**Moving words**

| Word | Value |
|---|---|
| step in | 0.25 m, 12 frames |
| lunge | 0.60 to 0.90 m, 8 frames, front knee over the toes |
| run | about 0.06 m a frame at clip speed 1.0; at most 1.2 |
| prowl, stalk | crouch, lean 35, 24 frames a step, head level within 0.02 m |
| pounce | both feet off the floor, 10 frames, 0.20 m a frame |
| dash | off the floor, 0.30 m a frame at most*, 16 frames |
| vanish | take-off pose held 6 or more*, hidden 6, end pose at once |
| hop back | 0.6 to 1.2 m, 11 to 21 frames* |
| slide to a stop | 0.4 m, 10 frames, `out`, dust |
| jump small / big | 0.25 m in 27 frames* / 1.0 m in 54* |
| land softly / hard | hips 0.08 m down in 4 frames / 0.25 m in 3, hold 8 |
| hover | 0.4 m up, drift 0.03 m over 120 frames |
| spin | 360 in 24 frames, head turns last and arrives first |

**Fight words**

| Word | Value |
|---|---|
| wind up | 16 / 26 / 34 frames for basic / heavy / finisher* |
| strike | 4 to 5 frames, `in`; never under 3 or over 8* |
| follow through | 7 to 12 frames, 20 to 30 degrees past contact* |
| evade, sway | upper body 25 back or sideways, 10 frames, starts 7 before the pass |
| duck | head 0.30 m down in 8 frames |
| by a hair | gap 0.08 to 0.12 m |
| flinch | chest 6, 4 frames, home by 24 |
| snap back (light hit) | chest 15 to 20, 4 frames*, home by 45 |
| reel, stagger | chest 30, one step 0.35 m, 40 frames |
| knocked back | 0.5 m heavy*, 2.5 m blast, 30 frames, `out` |
| launch | up 2.0 m in 24 frames, hang 14 |
| sent flying | 5 m in 27 frames, then skid 1 m in 20 |
| fold (belly hit) | back 50, arms and legs trail 4 frames |

**Prop, effect and settle words**

| Word | Value |
|---|---|
| palm-sized / waist-high | 0.12 m / 0.90 m |
| zips | flight of 10 to 14 frames, straight or 0.25 m arc |
| lobbed | flight of 40 frames, 2.5 m high |
| swells | grows in 3 jumps of 6 frames, each overshoots 8% |
| rattles | shakes 0.01 to 0.04 m, new place every 2 frames |
| pop / burst / blast | effect 0.9 m / 1.5 m / 3.6 m wide, levels L1 / L2 / L3 |
| flutter down | 36 frames, two small waves of 6 degrees |
| overlap, drag | sleeve or hair trails by 4 to 6 frames |
| soft settle | one swing past by 10%, still within 30 frames |

## 8. Presets a small model can copy

| Name | Use for | Hero verbs in order (frames) | Checks to run |
|---|---|---|---|
| `STEP_AND_HIT` | Basic with a weapon | gather 16, wait 6, strike 4, follow 7, hold 15, settle 26 | Hit time, side |
| `LEAP_AND_HIT` | Heavy at a distance | gather 8, pounce 16, land 3, gather 20, wait 14, strike 5, follow 9, hold 28, home 54 | Travel under 0.30 m a frame |
| `VANISH_CUT` | Example A | draw 14, gather 12, wait 16, strike 6, vanish 6, land 10, hold 32, sheathe 30, home 54 | Enemy frozen until 0 |
| `MISS_MISS_HIT` | Example B's middle | strike 6, follow 14, strike 6, follow 14, gather 12, wait 8, strike 8 | Dodge starts 3 to 10 early |
| `LAUNCH_AND_CHASE` | Kick up, punch away | strike 8, follow 8, gather 8, rise 16, strike 6, air 10, fall 24, land 8, hold 30 | Meets at the top |
| `FLICK_CAST` | Alice's basic | gather 13, wait 6, strike 4, follow 8, hold 13, settle 46 | Flight 9 to 14, release on the strike |
| `GROW_AND_SEND` | Alice's heavy | cast 26, gather 9, wait 6, strike 4, follow 10, hold 37, gesture 38, settle 32 | Prop grows in steps |
| `BUFF_ALLY` | Buff | gather 16, wait 8, strike 6 (release), hold 24, settle 30; ally: receive 12, power_up 40 | Contact kind `give` |

**Brief to give Haiku with each form** (copy as it is):

> Build this form. For each A row: search, read the top three, pick one or write NOTHING FITS. Never change a frame number. Never write a joint angle unless the row says "recipe". Never judge left or right from a picture; use the script's line. After each try, fix only the first FAIL. Stop after 4 tries and report what still fails.

The limit of four tries is my starting value. Our own runs cost roughly $0.20 to $0.41 a round on Haiku (`where-the-time-goes.md`) [R].

## 9. What makes it look cheap

| Failure | Fix | Script check |
|---|---|---|
| The clip matches the word, not the beat | Pick by the index sentence | Compare limb, way and height with the form row |
| Left and right swapped | Use the character's own side everywhere | `check_form.py` (form); the index line of the built clip |
| No wait before the strike | Add 6 to 14 frames of drift | `check_form.py` warns |
| The enemy reacts early, or never | Reaction row starts at 0 | `check_form.py` |
| A miss looks like a hit | Gap of 0.08 to 0.25 m; dodge starts earlier | `check_form.py`; hand-to-head distance in the built scene (**to build**) |
| Sliding feet | Travel only off the floor or hidden | `travel_check.py` (report C04) |
| The launched enemy floats up like a balloon | 95% of the height in 18 of 24 frames | Height at three frames |
| The punch passes beside the body | Move the hero, not the arm | Hand-to-chest distance at contact under 0.05 m (**to build**) |
| Three clips stitched, three characters | Same source hero, or bodies of the same build; two clips per move if possible | Count the sources |
| Everything has the same speed | Vary the beat lengths | Longest beat at least 4 times the shortest |
| The bomb moves smoothly, so it feels light | Grow in jumps, rattle, squash along the path | Size curve has steps |
| The caster strains | Only wrist and elbow move; hips under 0.03 m | Hip travel in the strike |
| The blast hides her final pose | Smoke thins by frame 50 | Broken-things check on a still at frame 60 |
| Four "improving" rounds make it worse | Fix one FAIL per round; keep the best try | Compare the number of FAILs |

## 10. How to prove Haiku can do it

**Setup.** Ten forms. For each: one fresh Haiku session, the skill, the form, four tries at most, no help. Record tries, cost and time. Do the first five, repair the skill, then run all ten again. The last three (8, 9, 10) stay unseen until the final run, so we do not only teach it the test.

| No. | Description | What it tests |
|---|---|---|
| 1 | Alice flicks a paper spark at the enemy (form 6.6) | Fingers, small motion |
| 2 | Alice boops a huge bomb down the lane (form 6.7) | Prop, scale, silence |
| 3 | A sword hero vanishes and reappears behind the enemy (6.4) | Hidden travel, late wound |
| 4 | Run, two misses, kick up, punch away (6.5) | Two bodies, air hit |
| 5 | A calm swordsman steps in and cuts once, right to left | The plain case: should pass first time |
| 6 | A heavy hero drags a hammer overhead and slams the floor | Weight, both hands |
| 7 | A caster blesses an ally, who glows and stands taller | Ally target, no hit |
| 8 | A thief hops back from a blow, then stabs twice, low and high | Dodge first, two hits, left hand |
| 9 | A bored fighter blocks with one hand while yawning, then slaps | Mood against action |
| 10 | "She bows, the bow becomes a spinning heel kick" | Nothing fits exactly: must bridge or say so |

**Pass or fail, per move**

Scripts decide (all must pass):

1. The form checker shows no FAIL.
2. Main contact within 2 frames of the form.
3. Lead limb, way and height match the form in every strike row.
4. Strike 3 to 8 frames; a wait exists before it.
5. Touch distance at a hit under 0.05 m; at a miss 0.08 to 0.25 m.
6. No sliding foot; no travel over 0.30 m a frame unless hidden.
7. No joint past its limit; no jump over 0.2 m between two frames at a join.
8. The enemy moves only when its rows say so, and ends where the next turn needs it.
9. Length within 10% of the form.

A blind reader decides: show a strong model the picture strip **without** the form. It writes what happens in one sentence. Pass if all `MUST_READ_AS` points appear and no `MUST_NOT` does. Skip left and right here.

The owner decides: watch once at full speed, then answer "ship, fix or throw away", and one word for the worst part.

**Goal [I]:** 8 of 10 pass the scripts within four tries, 7 of 10 pass the blind reader, and the owner ships at least 5 without a redo. **Baselines:** run numbers 1 and 5 with a stronger model and the same skill. If it fails too, the skill or the tools are at fault, not Haiku. Also run number 5 once without the form, to learn how much the form helps.

## 11. Build order for our tools

1. Per-finger curl in `pose_lib.gd` (blocks Alice's basic and heavy).
2. Import ACCAD, index it, look at 20 clips on one hero to confirm the search.
3. The enemy, vanish, prop and face cues.
4. A script that turns a passed form into the join file and the timeline, so Haiku never converts frames by hand.
5. A two-body distance check in the battle scene.
6. Mirror and upper-body layer per part in the join file.
7. Kimodo.cpp, tested on one missing beat.

## 12. Not proven, and open

- **Haiku was not run.** I was not allowed to start other agents.
- **No clip from ACCAD, CMU or SFU was imported** onto our heroes. Its bones have the usual names, so I expect it to work.
- **The launch, hang and flight numbers are mine.** Watch them once before copying them anywhere.
- **Stage space:** example B throws the enemy about 12 m from the hero's place. I did not check whether the arena and camera allow it.
- **Alice's long skirt and big hat** may pass through her body in kicks and crouches.
- **Text-to-motion and video-to-motion quality** on attacks: no numbers found, none tested by us.
- **Index:** no fingers, no weapon path, no mood. Alice's and Gintoki's own libraries are not in it yet.
- **Left and right test:** 31 of 31 covers straight punches and kicks by one actor, not weapon moves.

**Files:** `G08-scripts/` holds the form checker, the search, the index builder and a ready index of 358 clips. See its README.
