# B12: what Devil May Cry 5, Bayonetta and Final Fantasy XVI do that makes attacks feel good

Research date: 2026-12-23. Every web page in the source list was opened on that date through a fetch tool; for some pages the tool served a stored copy made a few days or weeks earlier, and the list says so. Every measurement was run on that date on the clips in this repository, at commit `4bae6cd`.

## 1. Read this first

1. **The answer:** all three games make the *release* of an attack very short, spend the time on a readable build-up before it and a held, clearly committed pose after it, never skip frames to look fast, and make the target's reaction fit the blow. For this project the one big gap that these rules expose is the stock motion-capture clips (Mixamo and similar): on Gintoki's skeleton their strikes reach only 24 to 50 degrees per frame and take 8 to 34 frames to speed up, while the game-made Star Rail strikes on the same skeleton reach 81 to 120 and speed up in 0 to 4 frames.
2. **How sure:** high that the makers said these things (their own blogs, interviews and talk reports, mostly in Japanese). Low on numbers from the makers: they published almost none, so nearly every number here is either my own measurement on this repository's clips or a guess, and each one is marked.
3. **Try this first:** when a move uses a stock clip, cut it into three parts in the `.move.json` and play **only the strike part 3 times faster**, with a short hold before it and a 0.4 s hold after it (worked example in section 5). In my test this took Mixamo's horizontal slash from a 14-frame speed-up to 3 frames and from 43 to 95 degrees per frame. It is not yet checked in the engine or by eye.

**How to read the marks**

- **verified**: I read the original source (a developer's own blog post or interview, or a report of the developer's own talk), or I measured it myself. My measurements are called M1 and M2 and can be run again with the scripts in `B12-scripts/`.
- **reported**: someone else says so (a journalist describing what a developer did, an unattributed translation, or an earlier project report I did not repeat).
- **guess**: my judgement. Test it before you trust it.

A report of a talk (for example CGWORLD's report of a CEDEC talk) is marked **verified** for "the speaker said this", because it is the only public record of the talk. Where the reporter adds their own opinion, that part is **reported**.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. All counts here are at 60 frames per second, so 1 frame is 1/60 second. Where a source counts in 30ths, the number is doubled and the line says so. |
| Clip | One saved movement, such as one attack. |
| Wind-up (anticipation, 溜め "tame") | The build-up before the fast part of an attack. |
| Release (開放 "kaihō") | The fast part of the attack, from the end of the wind-up to contact. |
| Strike speed | How fast the attacking limb turns, in degrees per frame, summed over the three bones of one arm or leg (upper arm, forearm, hand; or thigh, shin, foot). Called "peak" when it is the top value in the clip. |
| Rise / fall | Frames from a quarter of the peak speed up to the peak, and from the peak back down to a quarter. Small numbers mean a sharp, snappy strike. |
| Hold | Staying nearly still on a pose so the eye can read it. |
| Recovery | The time after an attack when an action game does not yet let the player act again. |
| Cancel | Cutting an attack short to start another move. Fighting games use cancels to feel responsive. |
| Hit stop | Attacker and target both freeze for a few frames at contact. Square Enix's director calls a slowed version "hit slow" (ヒットスロー). |
| Hit reaction (damage motion, ダメージモーション) | The target's movement when it is hit. |
| Telegraph (予兆, 予備動作) | An enemy's warning movement before its attack, so the player can read what is coming. |
| Motion capture (mocap) | Recording a real performer's movement with a suit or cameras. **Hand keyed** (手付け "tetsuke") means an animator posed it instead. |
| Keren (ケレン味 "keren-mi") | A Japanese word for theatrical, larger-than-life showiness in a pose or action. |
| Stock clip | A free or bought clip made for any character, such as Mixamo's. In this repository they are named `Mix_*` (in a character's `_imported.res`) and `Stock_*` (in `_stock.res`). |
| `.move.json` | The project's join file: a list of parts cut from clips, each with `from`, `to`, `speed`, `hold` and `blend` (see `.claude/skills/animate-moves/SKILL.md`). |

### 2.2 What the project already does, so it is not repeated here

| Topic | Where it is already covered | Status |
|---|---|---|
| Hit stop per tier (light, heavy, crit, kill, ultimate) and the target's shake, squash and push-back during it | `../../results/10-impact-frames-hit-stop-and-game-feel.md`, `A08-impact-and-weight.md`, `game/battle/combatant_view.gd` `react()` | already built (**verified**, read in the code) |
| Strike as a short spike with a hard stop, slow part before it, hold after it, numbers from Star Rail | `B01-honkai-star-rail.md` rules R5 to R7 | already measured (**verified** in B01) |
| Every clip starts and ends on the idle pose, no pops | `A09-transitions.md`, B01 rule R1, skill rule 1 | already a rule (**verified**) |
| Hit reaction picked by tier (light or heavy) and by side (front, left, right, back) | `CombatantView.hit_clip()` and `FeedbackLibrary.hit_side_moment()` | already built (**verified**, read in the code). The side is worked out from where the attacker stands, not from the swing (section 2.6) |
| Hair and coat swinging on their own after the body stops | `../../results/07-cloth-hair-and-physics-bones.md`, B01 R7 | already a plan (**verified**) |
| Head looking at the target, hands on props, by inverse kinematics (IK: code that bends a limb so its end reaches a point) | `../../results/13-animation-quality-and-retargeting.md` (`LookAtModifier3D`, `TwoBoneIK3D`) | already a plan (**verified**) |
| A wind-up slowed and a strike sped up inside one join file | Gintoki's proven "One-handed wooden sword hit" in `.claude/skills/animate-moves/references/real-clips.md`: wind-up at speed 0.5, strike at 1.2 with a 0.45 s hold | already used for a Star Rail clip (**verified**, read in the file). Not yet used for stock clips |

So B12 adds three things: what the three studios say (2.3 to 2.5), what these games agree on (2.6), and a measured fix for stock clips that follows from it (2.7).

### 2.3 Bayonetta (PlatinumGames, 2009; Bayonetta 2, 2014)

**The player's attacks**

- Bayonetta's lead animator, Kai, wrote that for an action game the first concern is "response and exhilaration", and that the question is "いかに短いフレーム数で力の溜めと開放を表現できるか": how to show the build-up and the release of power in as few frames as possible (**verified**, [S1], Japanese original, 2009-05-01; English version [S2]).
- Early in development the team made a test build in which punches and kicks came out in **1 frame**, to find the feel of the game. Director Hideki Kamiya kept saying that build felt better ("あの頃の方が良かった"), and Kai's goal was to make real motion that felt better than that 1-frame version (**verified**, [S1]). So the bar was: the animation must not cost the player any response compared with no animation at all.
- Kai deliberately gave the very feminine character "masculine, powerful attacks" for contrast, and drew on martial-arts films, wrestling, tokusatsu heroes (Kamen Rider, Ultraman), dance and ballet. Motion-capture performers, who were action and acrobatics professionals, contributed ideas (**verified**, [S1]).
- Bayonetta's body motion was captured, and edited in Softimage after MotionBuilder: "キャラクターの動きにはモーションキャプチャが採用されている" (**verified**, Autodesk's case study [S11], page 3). The facial animation, by contrast, was all hand keyed on a 52-bone face rig, using video of the voice recording as reference (**verified**, [S11], page 2).
- The game runs at 60 frames per second, which the team treated as fixed. Programmers tuned each motion for game feel and cut flourishes that broke the tempo; the animators then revised. One of the speakers, Eijiro Nishimura, put it as "アニメーションのためにキャラクターがいるのではなく、キャラクターのためにアニメーションがある": the animation exists for the character, not the other way round (**verified**, report of the CEDEC 2009 talk [S10]).
- An effects designer showed the same fight with effects on and off: with effects the action is more exhilarating and enemy attacks are easier to understand (**verified**, [S9]).

**Enemies and hit reactions**

- Bayonetta's enemy animator wrote that the core of combat is "a player making a call and seeing a response". Every enemy attack starts with a warning motion, made clearer with effects, that gives the player "about a second to make your decision". Too obvious removes tension; too hard to read leaves only experts able to react (**verified**, Eijiro [S3], 2009-05-17).
- Takaaki Yamaguchi, Platinum's lead animator (ex-Capcom, *Devil May Cry*, *Okami*), explained the studio's method at CEDEC 2017 (**verified**, reports [S5][S6] and Platinum's own note [S7]):
  - Combat is **tension and release** (緊張と解放), repeated in very short units: the enemy's attack is the tension, dodging it and hitting back is the release.
  - Each enemy has three jobs for its animation: **idle** is the base and must be neutral so it does not block the next move (raising the claws in the idle looked aggressive, so the raise was moved into the attack); **attack** must be readable and dodgeable, with contrast and rhythm; **damage** is the player's reward.
  - A jump attack that paused in the air before falling was too hard to dodge, so it was changed to rise and fall at similar timing.
  - Big jumps that leave the screen are avoided; the camera is set so the enemy stays visible.
  - "キャラクターのイメージに合わないアニメーションはノイズとして扱われるので、不可": a motion that does not fit the character is noise, and is rejected.
  - Damage reactions are not strictly needed for play, but they add satisfaction, and **one set of trash enemies has 130 damage variations**, shared between them. Large-damage reactions should suggest to the player that they can win.
  - Rough versions are made fast: a few hours, sometimes tens of minutes, from idea to in-game; animators and programmers pair up without a game designer in the middle. The quality bar: "you can keep playing one mid-boss for hours in invincible mode".
- For *Bayonetta 2*, Yamaguchi (then lead motion designer) wrote that the enemy's reaction "after you've pulled off a killer combo is absolutely critical"; in the first game enemies played the same reaction whatever hit them, while in *Bayonetta 2* the reaction changes with the attack, and enemies have on average **3.5 times as many reactions** (**verified**, [S4], 2014-07-04).
- On *Vanquish* (2010) Yamaguchi wrote that player animation must answer the controls directly, while enemy animation must "build in instants where the player knows that they are about to be attacked" (**verified**, [S8]).
- An unattributed Platinum developer, in a translated question-and-answer page, said an attack from off screen with no sound is unfair: "there must be a sound as a predicator before the attack" (**reported**, [S12]; the original publication is not named).
- **Witch Time** (time slows when the player dodges at the last moment) is the series' best-known reward. I found no developer source on how it was tuned; the only Platinum mention I read is a game designer's note on how the trigger changed during development (**verified** that the note exists, [S13]; nothing on timing).

### 2.4 Devil May Cry 5 (Capcom, 2019)

- Director Hideaki Itsuno: "When you press a button, there should be a clear result on the screen ... It should be visual, audio. You need to hear it." The game "should respond in a way that the player expects" (**verified**, quotes in Kotaku's interview [S14], 2019-03-28).
- Kotaku's writer reports Itsuno's view that "if something hit hard, even if the attack animation only took a few frames ... it was important to stress impact by using a hit-stop—displaying certain parts of the animation for a little longer", a lesson he traced to the bat-on-ball moment in the baseball game *Famista* and to Ryu's shoryuken in *Street Fighter II* (**reported**, the writer's paraphrase [S14]).
- Itsuno, on a punch: "You need to know how a human moves and why they move that way"; the tension in the forearm has to be there (**verified** for the quote, **reported** for the forearm demonstration [S14]).
- **No skipped frames.** Up to *DMC4* the team chained moves with fighting-game style cancels. With photo-real graphics that looked wrong, so in *DMC5* "プレイヤーの入力を即座に反映させつつも、画は飛ばさないようにしています": input takes effect at once, but the picture never jumps. Itsuno calls the problem "the uncanny valley of action" (アクションの不気味の谷). Example: turning round is not instant but a real shift of weight (**verified**, Famitsu interview [S15], 2018-07-27; GAME Watch [S18]).
- Instead of cancels they **built every in-between**: running with the sword drawn, sheathing while running, firing while walking, and the weight shift when changing from moving right to moving left (**verified**, Gamer interview [S17], 2018-09-23). In Itsuno's words to Xbox Wire, the fluid transition animations are what let them have "the most responsive gameplay but still make it look AAA top class" (**verified**, [S19], 2018-09-07).
- Producer Michiteru Okabe: higher-definition visuals cost processing time, which "impacts the feeling of control"; a veteran of the series led the animation, and getting rid of every mismatch took many manual adjustments (**verified**, Capcom's own interview [S20]). Itsuno: the lead animator also animated Dante in the first *Devil May Cry* (**verified**, 4Gamer [S16]).
- The combat motion is motion capture combined in Capcom's RE ENGINE (**verified**, Capcom's own development page [S21]). The coats and hair are driven by RE ENGINE's bone-based "Chain" system, tuned so clothes "match the character's flashy actions"; fast spins often broke the cloth and needed patient tuning (**verified**, report of Capcom's RE:2019 talk [S22]).
- Itsuno: each character's feel is changed "from the way it handles" even when they use the same kind of weapon (**verified**, Famitsu 2021 [S23]). "What makes DMC feel like DMC is the feeling of 'I'm so cool!'" (**verified**, 4Gamer [S16]).
- Itsuno's GDC 2019 talk was about designing from the emotion backwards and about enemy looks that hint at their attacks (the Riot's fin shows at a glance that it rolls), not about animation (**verified**, reports [S24][S25]).
- **Not found:** any Capcom talk or article with *DMC5* attack frame counts, hit-stop lengths or animation rules. Capcom's RE:2019 conference had *DMC5* talks only on destruction, secondary motion and effects [S26].

### 2.5 Final Fantasy XVI (Square Enix, 2023)

The combat director, Ryota Suzuki, spent 20 years at Capcom (fighting games, *DMC4*, action lead on *DMC5*) and designed nearly all of Clive's actions himself, "from planning and numbers to ordering and animation control", down to the frame counts (**verified**, producer Naoki Yoshida in 4Gamer [S27], 2023-02-08).

- **Few-frame tuning.** Suzuki: the recovery after an attack and the hit-slow time when an attack lands are adjusted "ほんの数フレーム単位刻み" (in steps of just a few frames), and that changes the feel as much as the move's power; "一発ではなかなかOKがでません" (it rarely passes on the first try). He tuned by watching other people play and noting where they felt joy or frustration. Main director Hiroshi Takai recalls late requests like "this is locked at a 5-frame blend, can we change it to 10?" (**verified**, GAME Watch [S28]).
- **The pose shows when you are stuck.** At CEDEC 2023 Suzuki showed the "Lunge" attack. After its spinning slash Clive lowers his centre of gravity, a pose that "clearly shows you cannot move". Dodge, jump and summon are allowed from **frame 28**, normal attacks from **frame 38**, movement from **frame 48**, and the "can't move" pose should last until frame 48 (**verified**, reports [S29][S30]). The same talk gives the parry window as 13 frames, 9 frames (0.15 s) longer than in his earlier action games, which shows these are 60-per-second frames.
- **Exaggerated telegraphs.** "敵の攻撃にはすべて、必ず予兆となる動作を入れることを徹底": every enemy attack must have a warning motion, strictly. A horizontal swing is shown by raising the weapon and twisting the body, exaggerated on purpose ("大げさなくらい"), and the enemy changes stance sharply right before it strikes, so the player feels "now!". The silhouette changes clearly. Melee enemies walk into the camera's view before they attack; only ranged ones may attack from off screen, with a warning on the screen edge (**verified**, [S29][S30]).
- **40 % captured, 60 % hand keyed.** The motion team says the split was roughly 4 to 6, with capture used most for battle, "but animators always add their touch", because capture alone often does not settle it. They aimed at "consistency between response and look", Clive's very fast, unreal moves, weapon weight, and keren, which they asked the performers for already on the capture stage (**verified**, CGWORLD making-of [S31]).
- **Hit reactions built from the blow.** Reactions add the attack's direction and physics, so a different animation comes out each time; some enemies have a separate reaction for being cut from behind; huge enemies that do not play a reaction get a shake instead (**verified**, [S31]).
- **Shot IK.** When Clive casts a spell, the wrist turns toward the target automatically, so no separate clip is needed for ground and air targets (**verified**, [S31]).
- **Weight.** Takai: they settled core questions first, such as how to make movement feel heavy (**verified**, [S28]). For the giant Eikon fights Yoshida wanted "a giant pro wrestling match, something that had a lot of weight to it", drawing on *Evangelion*, *Godzilla* and *Ultraman* (**verified**, Game Informer [S32]). Those are cinematics and belong to the separate cinematic skill.
- **Secondary motion.** The in-house solver Bonamik allows up to 48 groups per character; Jill has 26 (hair, ribbons, skirt); a cape had to hold up under dynamic moves; physics can be switched off for chosen moments with a clip (**verified**, [S31][S33]). Clive's rig has more than 600 bones; the face rig has "just over 100" bones and no blend shapes (**verified**, [S31][S33]).
- **Cut-scene to play.** Yoshida: at the end of a cut-scene Clive stops with his right shoulder forward, and player control continues from exactly there; the only place his facing can jump is the battle result screen (**verified**, [S28]).
- Some motion was captured at home during remote work with an inertial suit (Perception Neuron Studio) and phone video (MediaPipe). The report does not say which battle moves were captured this way (**verified**, [S34]).

### 2.6 What the three agree on

| Shared idea | Bayonetta | DMC5 | FFXVI | Mark |
|---|---|---|---|---|
| The release is as short as possible; the time goes into the build-up and the hold | Kai's "as few frames as possible"; the 1-frame prototype bar [S1] | hit-stop "displaying certain parts ... a little longer" [S14] | recovery and hit-slow tuned in few-frame steps [S28] | verified (the ideas) |
| The pose after the attack tells the player what is happening | idle neutral, attack readable [S5] | weight shift on turns [S15] | the "can't move" pose held to frame 48 [S29] | verified |
| Never skip frames to buy speed; build the in-betweens | 60 fps fixed, tempo-breaking flourishes cut [S10] | "画は飛ばさない" [S15] | 5 to 10 frame blends argued over [S28] | verified |
| Captured motion is a starting point; animators push it further | capture plus editing [S11] | capture combined in-engine, many manual fixes [S20][S21] | 40 % capture, 60 % hand, keren asked for on stage [S31] | verified |
| The reaction fits the blow, and big hits look big | 3.5× reactions in *Bayonetta 2*; 130 shared variations; big reactions say "you can win" [S4][S5] | not found | direction plus physics; back hits; shake for giants [S31] | verified (Bayonetta, FFXVI) |
| Enemy attacks always warn, with an exaggerated, silhouette-changing build-up | about 1 second [S3]; flash then "wham" [S12] | enemy looks hint at attacks [S24] | strict rule, exaggerated, stance change just before [S29] | verified |
| Stay on screen | jumps kept in view [S5] | not found | melee enemies enter the view first [S29] | verified |
| Effects and sound are part of the move | effects make attacks readable [S9] | "visual, audio" [S14] | not found in the sources read | verified |

**What does not carry over to a turn-based fight:** cancels, dodge windows, parry windows, input buffers and the "about a second to decide" telegraph all exist so a player can react in real time. Here nobody presses a button during the attack. What carries over is the *look* those rules create: the sharp release, the readable holds, the reaction that fits the blow, and enemy wind-ups that read clearly even though no one dodges them (**guess**, reasoned from the sources).

### 2.7 Test M1: stock motion-capture strikes against game-made strikes on one skeleton

The sources say captured motion needs an animator's pass to feel sharp. The project uses stock clips, which are captured and not polished for any game. I measured both kinds on the same model, Gintoki, with `B12-scripts/strike_scan.py`, which reuses B01's reader and speed formula. Gintoki's library stores clips at 30 samples per second, so the script converts every count to 60ths of a second (one 30th = two 60ths, which makes these counts coarser by one frame). The fastest arm or leg chain is measured.

Table T1 (**verified**, M1, full numbers in `B12-scripts/strikes_gintoki.json`):

| Clip | Made by | Peak strike speed (°/frame) | Rise (frames) | Fall (frames) | Near-still frames right before the burst |
|---|---|---|---|---|---|
| `HSR_Archer_Basic` | Star Rail | 120 | 0 | 2 | 0 |
| `HSR_Saber_Basic` | Star Rail | 100 | 4 | 6 | 0 |
| `HSR_Acheron_Basic` | Star Rail | 81 | 2 | 6 | 14 |
| `Mix_HorizontalSlash` | Mixamo | 43 | 14 | 18 | 0 |
| `Stock_Stable_Sword_Outward_Slash` | Mixamo | 50 | 8 | 4 | 8 |
| `Stock_Stable_Sword_Inward_Slash` | Mixamo | 27 | 10 | 6 | 0 |
| `Stock_Hook_Punch` | Mixamo | 25 | 30 | 10 | 0 |
| `Stock_Kicking` | Mixamo | 24 | 34 | 12 | 0 |
| `Stock_Mma_Kick` | Mixamo | 32 | 28 | 6 | 0 |
| `Stock_Martelo_2` | Mixamo | 38 | 14 | 20 | 0 |
| `Stock_Flying_Kick` | Mixamo | 49 | 8 | 0 | 0 |

What this means:

- On the same body, the stock strikes peak 1.6 to 5 times slower than Star Rail's (24 to 50 against 81 to 120 °/frame) and take 8 to 34 frames to speed up instead of 0 to 4. B01 found the same shape on Welt at a full 60 samples a second: rise 1 to 3, fall 2 to 6, peak 72 (**verified**, B01 T2).
- The stock clips also have no near-still "loaded" moment before the burst (0 frames in 8 of 9), which B01 found in Star Rail (Welt: 13 frames).
- This is exactly what Kai's rule and Square Enix's 40/60 split describe: real performers move with a smooth, even build-up; game animators compress the release and stretch the moments around it (**guess** that this is the cause; the numbers themselves are **verified**).
- Limits: Gintoki's Star Rail copies were cut and retimed when imported (several peak on frame 1 because their wind-up was cut off), so only whole basic attacks are in the table. The "body holds after the strike" measure from B01 gave 0 frames for every Gintoki copy, including Star Rail's, so it could not be compared here; I left it out of T1.

### 2.8 Test M2: playing only the strike part faster

The join file can give each part its own `speed` and `hold`. I resampled the stock clips the way such a join would, at 60 frames a second, and measured again (`B12-scripts/speed_test.py`; outputs in `speed_test_out.jsonl`). The script does not model the join file's `blend` between parts, so the engine's result may be a little softer (**verified** for the resampled numbers; the engine result is untested because Godot is not installed in this research machine).

Table T2 (**verified**, M2):

| Clip and parts (seconds of the source clip) | Peak (°/frame) | Rise | Fall | Body still after the strike (frames) |
|---|---|---|---|---|
| `Mix_HorizontalSlash`, played as it is | 43 | 14 | 19 | 1 |
| Same, wind-up 0.35 to 0.8 (hold 0.12), strike 0.8 to 1.25 at **speed 1** (hold 0.4), 1.25 to 1.5 | 43 | 10 | 16 | 24 |
| Same, but the strike part at **speed 3** | **95** | **3** | **5** | 24 |
| `Stock_Standing_Melee_Attack_Horizontal`, strike 0.7 to 1.35 at speed 2.5 (hold 0.35) | 67 | 7 | 7 | 21 |
| Same, wind-up 0 to 0.7 at speed 0.8 (hold 0.15), strike 0.7 to 1.35 at speed 3 (hold 0.4) | 94 | 5 | 6 | 24 |
| Same, wind-up 0 to 0.8 at speed 0.8 (hold 0.15), strike 0.8 to 1.25 at speed 3 (hold 0.4) | 94 | 3 | 5 | 24 |
| Same, wind-up 0 to 0.7 at speed 0.8 (hold 0.15), strike 0.7 to 1.35 at speed 4 (hold 0.4) | 115 | 4 | 4 | 24 |
| `Stock_Hook_Punch`, played as it is | 25 | 30 | 11 | 21 |
| Same, strike 0.55 to 1.2 at speed 3, wind-up at 0.8 (hold 0.15) | 63 | 8 | 4 | 24 |

What this means:

- Holding alone does not sharpen the strike (row 2). Speeding up **only** the strike part does: at speed 3, a strike window of about 0.45 s around the peak gives rise 3 and fall 5, inside Star Rail's range.
- A tighter strike window (peak ± about 0.2 s) gives a sharper rise than a wide one at the same speed.
- The punch stays softer (rise 8) because its build-up is long and slow in the capture; it needs either a tighter window or a hand-keyed recipe (**guess**).
- Speed 4 adds peak but makes the arm travel in fewer frames; watch for the skill's flicker rule ("strike keys closer than 0.08 s apart flicker") on the pictures (**guess**).

### 2.9 Two gaps in the game code that these sources point to

Both are battle code, not clip work, so a moves session should list them in its report, not change them.

1. **The reaction does not follow the swing.** `Battle._blow_dir()` takes the direction from the attacker's position to the target's. With a fixed camera and attackers that dash to the front, nearly every blow counts as "front", so the enemies' `Ani_Hit_HL`, `Ani_Hit_HR` and `Ani_Hit_HB` clips (which exist for Flame Reaver and both minions) rarely play (**verified** that the code works this way; how often they play is a **guess**). *Bayonetta 2* and FFXVI choose the reaction from the attack itself [S4][S31]. A hit cue could carry the swing's direction (a right-to-left slash pushes the target to its left) and pass that instead (**guess**).
2. **Light and heavy look the same on enemies.** The three enemy skins map both `light_hit` and `heavy_hit` to `Ani_Hit_HF` (**verified**, `content/skins/*.tres`). Platinum's rule is that big damage must look big [S5]. Until an enemy has a heavy clip, the heavy tier's larger push-back and shake from A08 are the only difference (**guess** that this is enough; test by eye).

## 3. Rules table

Numbers are frames at 60 per second unless the column says degrees, seconds or metres.

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Make the release short: the strike must speed up and slow down in a few frames. | Rise 1 to 3 (at most 4), fall 2 to 6, peak at least 70°/frame on the striking arm or leg | Basic attacks, skills | `B12-scripts/strike_scan.py` on the built clip (or B01's T2) | Kai [S1]; numbers B01 T2, M1 | verified (idea and Star Rail ranges); the 70 °/frame floor is a guess |
| R2 | When a move uses a stock (captured) strike, cut it into wind-up, strike and the rest, and play only the strike part faster. | Strike part: the peak ± 0.2 to 0.25 s, `speed` 3 (2.5 to 4); wind-up `speed` 0.8 to 1 with `hold` 0.1 to 0.15; strike `hold` 0.35 to 0.45 | Any move built on `Mix_*` or other stock clips | `speed_test.py` before building; `strike_scan.py` after; then the pictures | M2; Square Enix 40/60 split [S31] | verified (resampled numbers); look is a guess |
| R3 | Put the time into the build-up and the hold, not into the strike. Give the build-up a short, nearly still "loaded" moment. | Loaded moment 7 to 15 frames (Star Rail Welt 13, Acheron copy 14); stock clips have 0 | Basic attacks, skills | `strike_scan.py` column "quiet before" | Kai [S1]; B01 R6; M1 | verified |
| R4 | After the strike, hold a pose that clearly shows the character is committed, and keep it until the clip starts its return. Do not let it drift back to the idle early. | Hold 18 to 40 frames (B01: 13 to 39; Gintoki's proven formula 27); FFXVI holds its "can't move" pose to frame 48 of the Lunge | Basic attacks, skills, heavy | `speed_test.py` "body still after"; eye on the fast strip | Suzuki [S29][S30]; B01 R7 | verified (FFXVI fact); numbers for this game are B01's |
| R5 | Never jump the picture to look fast. Join parts with a blend, and build in-between moves (a turn, a sheath, a weapon change) instead of cutting straight to the next pose. | Blends: 0.15 to 0.25 s between attacks, 0.45 s to settle, 0.05 s only for a deliberate snap (skill rule 3) | All | The `try` report's pop check | Itsuno [S15][S17][S19]; A09 | verified |
| R6 | When a character turns toward a target, shift the weight (hips and feet lead, chest and head follow) instead of rotating on the spot. | No source gives frames. Start with 6 to 10 frames, hips first, chest 2 frames later | Turning to face, dash start | Eye on the side strip | Itsuno [S15][S17] | verified (idea); numbers guess |
| R7 | Tune hit stop and the recovery after a hit in steps of a few frames, by watching it played, not by reasoning. | Steps of 1 to 5 frames; the starting values are in `feedback.tres` (see result 10 and A08) | All hits | `--rehearse` and the owner's eye | Suzuki [S28]; Itsuno [S14] | verified (method); values belong to 10 and A08 |
| R8 | Make the target's reaction fit the blow: its side and its weight. A heavy hit must look clearly bigger than a light one. | *Bayonetta 2*: 3.5 times the reactions of the first game; one trash family shares 130 | Hit reactions | Eye; count distinct hit clips per skin | Yamaguchi [S4][S5]; Square Enix [S31] | verified |
| R9 | For a huge enemy that should not stagger, play no reaction clip; shake it instead. | No numbers published; use the existing victim shake (A08) | Bosses, giant enemies | Eye | Square Enix [S31] | verified (idea) |
| R10 | Every enemy attack has an exaggerated warning that changes its silhouette, with a sharp stance change just before the release. | Bayonetta: about 1 second (60 frames) of warning. For a turn-based fight with no dodging, 30 to 60 frames | Enemy attacks | Silhouette strip: the warning pose must read as a different black shape from the idle | Eijiro [S3]; Suzuki [S29][S30]; Yamaguchi [S8] | verified (rule); turn-based numbers guess |
| R11 | Keep every move inside the battle camera's frame. No jump or lunge that leaves the screen. | 0 frames off screen | All, most of all jumps and dashes | Full-front strip: the whole body visible in every picture | Yamaguchi [S5][S6]; Suzuki [S29] | verified |
| R12 | Keep the idle neutral. A raised weapon or claws belongs in the attack's build-up, not the idle. | See A10 for idle numbers | Idle | Eye | Yamaguchi [S5][S6]; A10 | verified |
| R13 | Reject any motion that does not fit the character, however good it looks; give each character its own feel even with the same weapon. | none | All | Eye against the character sheet | Yamaguchi/Platinum [S6]; Itsuno [S23] | verified |
| R14 | Push captured poses further than the capture: larger contact poses, clearer silhouettes. | No numbers published. Square Enix's split is 40 % captured, 60 % hand keyed, always with a hand pass | Moves built from stock clips | Silhouette strip | [S31] | verified (fact); how far to push is a guess |
| R15 | Spells and shots aim the hand at the target with IK instead of a clip per target height. | Use result 13's `TwoBoneIK3D` / `LookAtModifier3D` setup | Casts, shots | Target at three heights: the hand points at it | Square Enix [S31]; result 13 | verified (idea) |
| R16 | Let hair, coats and ribbons move on their own during and after the action, tuned per character so fast spins do not break them. | FFXVI: up to 48 groups per character, Jill 26 | All | Eye on the fast strip | Capcom [S22]; Square Enix [S31][S33]; result 07 | verified |
| R17 | End each clip on the pose the next one starts from, so control (or the next clip) continues without a jump. | Largest bone difference under 1° (B01 R1) | All | B01 T3 | Yoshida [S28]; B01 R1 | verified |
| R18 | The effects and sound are part of the move: a strike without its trail, flash and sound will read weaker than it is. | none | All attacks | Judge with effects on | Kudo [S9]; Itsuno [S14] | verified (idea); see D05 and D06 |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| A stock-clip attack looks "floaty" or like a rehearsal | Captured strike: rise of 8 to 34 frames, peak 24 to 50°/frame (T1) | R2: play only the strike part at speed 3 |
| Sped up the whole clip and now everything looks frantic | Speed applied to the wind-up and return too | R2: speed only the strike part; keep the wind-up at 0.8 to 1 |
| The strike is fast but still looks weak | No loaded moment before it, or it drifts straight back | R3: 7 to 15 nearly still frames before; R4: hold 18 to 40 after |
| The character turns to the target like a turntable | Rotation with no weight shift | R6: hips and feet lead, chest and head follow |
| A pop between two parts | A cut with no blend, or a blend shorter than 0.1 s that is not meant as a snap | R5: blend 0.15 to 0.25 s |
| Light and heavy hits on an enemy look identical | The skin maps both to one clip | R8: a heavier clip, or at least the heavy tier's push and shake (A08) |
| Every enemy flinches the same way whatever hits it | The blow direction is taken from positions, not from the swing (2.9) | List it as battle work: pass the swing's direction |
| A boss flinching like a minion looks silly | A full reaction clip on a giant | R9: shake only |
| An enemy's attack is hard to follow | No clear warning pose, or it looks like the idle | R10: a silhouette-changing warning, 30 to 60 frames, sharp change just before the release |
| Part of a jump attack is off screen | Arc too high or too far for the fixed camera | R11: lower the arc, or let the camera follow (cinematic skill) |
| The idle looks like it is about to attack | Aggressive pose in the idle | R12: move the raised weapon into the attack's build-up |
| Strike looks right but hit stop feels off | Hit stop values not tuned by play | R7: change 1 to 5 frames at a time in rehearsal |

## 5. Worked example: Gintoki's basic sword hit from Mixamo's horizontal slash

This shows R1 to R4 on a stock clip that is already in Gintoki's library (`imported/Mix_HorizontalSlash`, 2.4 s, its strike peaks at 1.0 s). As it is, the slash rises in 14 frames and falls in 19 (T2). It is an example to test, not a proven formula: the numbers below come from the resampling test, and nobody has looked at the pictures yet.

**Join file** (`pipeline/gintoki/recipes/<Name>.move.json`):

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 0.1, "blend": 0.25, "swap": true},
  {"clip": "imported/Mix_HorizontalSlash", "from": 0.35, "to": 0.8, "hold": 0.12, "blend": 0.05},
  {"clip": "imported/Mix_HorizontalSlash", "from": 0.8, "to": 1.25, "speed": 3, "hold": 0.4, "blend": 0.05},
  {"clip": "imported/Mix_HorizontalSlash", "from": 1.25, "to": 1.5, "blend": 0.35},
  {"clip": "imported/Mix_Idle", "to": 0.2, "swap": true}
]}
```

The two 0.05 s blends are there because the parts are pieces of the same clip that already meet, so a long blend would only soften the strike (**guess**; the skill uses 0.05 s for deliberate snaps). The total is about 2.0 s, inside the skill's basic-attack range of 1.2 to 2.0 s.

**Key poses** (frames at 60 per second, counted from the start of the slash's first part; the idle part and blends in front add a few frames, so get the real contact time with `tools/anim/detect_hits.sh` afterwards):

| Pose or phase | Frames | What the body does | Numbers (from M2) |
|---|---|---|---|
| Wind-up | 0 to 27 | The captured pull-back, at its own speed | Arm up to 27 °/frame |
| Loaded hold | 28 to 34 | Held still on the pulled-back pose (0.12 s) | 0 °/frame |
| **Strike** | 35 to 43 | The captured swing, 3 times faster | 46, 35, 58, **95** (frame 38), 78, 68, 65, 53, 51 °/frame; rise 3, fall 5 |
| Contact hold | 44 to 67 | Held on the end of the swing (0.4 s) | Body still for 24 frames |
| Return | 68 to 82 | The start of the captured recovery, then a 0.35 s blend home | Arm up to 17 °/frame |
| End | about 120 | Idle | Must match the idle's first pose (R17) |

**One thing to watch:** in the resampled version the arm goes from 51 °/frame to 0 in one frame at frame 44, because the hold starts straight after the fast part. Star Rail stops hard but not that hard (Welt: 72, 39, 3 °/frame, B01). If the stop looks like a jolt, end the strike part 0.05 s later (`"to": 1.3`) so its own slow-down is kept (**guess**).

**Steps to try it** (the skill's normal loop):

1. Write the file above, run `tools/anim/move.sh gintoki try <Name> --moment basic`, fix every `FIX` line.
2. Look at both pictures. The contact hold must read as a clear shape with the blade out, not mid-swing; if the hold lands mid-swing, move the strike part's `to` 0.05 s later.
3. If the swing flickers on the fast strip, lower `speed` to 2.5 (rise 7, fall 7 in T2) before anything else.
4. Get the new hit time for the report with `detect_hits.sh`; the old timeline's hit time belongs to the old clip.

**The same idea for an enemy's attack** (R10, **guess** for the numbers): a warning pose that changes the silhouette, held 30 to 60 frames with a slow creep (0.1 to 0.3 °/frame, B01 R10), then a sharp stance change in 3 to 6 frames, then the release as in R1. FFXVI's horizontal swing is the model: weapon raised and held level, body twisted the other way, exaggerated [S29].

## 6. What is unknown or disputed

- **No frame data from the makers for ordinary attacks.** None of Capcom, PlatinumGames or Square Enix has published strike lengths, hit-stop lengths or wind-up lengths for *DMC5*, *Bayonetta* or FFXVI that I could find. The only published frame numbers are FFXVI's Lunge (28, 38, 48) and its parry window (13), *Bayonetta*'s 1-frame prototype, and *DMC4*'s 1-frame timing that Itsuno mentioned for Nero's charge [S24]. Fan-made frame data exists for some of these games, but I did not use it, because I could not check it against the games.
- **I could not measure the games themselves.** Video sites are blocked for this research machine, and the project holds no clips from these three games. Every "how fast" number for this project comes from Star Rail clips (B01, M1) and the stock-clip tests.
- **The engine result of R2 is untested.** M2 resamples the clips in Python and leaves out the join file's blends; Godot is not installed here. Build it with `move.sh try` and look at it before calling it a rule.
- **Witch Time and hit slow.** Both slow time as a reward or emphasis, but no source gives their lengths. Whether a slowed moment suits a turn-based crit is a question for the cinematic skill and result 10.
- **The 1-second telegraph** comes from *Bayonetta*, where the player must decide what to do. Without dodging, a shorter warning may read fine; 30 frames as the lower end is my guess.
- **Kotaku's hit-stop sentence** is the writer's paraphrase of Itsuno, not his words.
- **The "An Audience with PlatinumGames" pages** [S12] do not name the interviewee or the original publication, so their content is only reported.
- **Which talks I could not read:** IGN Japan's longer report of Yamaguchi's CEDEC 2017 talk is blocked for this machine; the talk's slides are not public. Square Enix's video "スクエニの創りかた" on summon abilities is a video only, with no transcript I could open. CEDEC session pages were not opened; the reports were.
- **What Gintoki's Star Rail copies can show.** They are retimed and cut pieces at 30 samples a second, so they are good for the stock-versus-game comparison on one skeleton but not as a new Star Rail reference; use B01 for that.

## 7. Sources

All web pages opened on 2026-12-23 through a fetch tool that summarises the page; check the original before quoting word for word. "Stored copy" means the tool served a copy it had made on the date given.

**PlatinumGames (Bayonetta, Bayonetta 2, Vanquish)**

- **S1** Kai, "ベヨネッタのデザイン：モーション", Bayonetta development blog, 2009-05-01, Japanese. Read. https://www.platinumgames.co.jp/dev-bayonetta/article/23
- **S2** Kai, "Bayonetta In Motion", PlatinumGames official blog, 2009-05-08 (English version of S1). Read (stored copy 2026-12-22). https://www.platinumgames.com/official-blog/article/1334
- **S3** Eijiro, "Rooting for the Enemy", PlatinumGames official blog, 2009-05-17. Read (stored copy 2026-12-22). https://www.platinumgames.com/official-blog/article/1349
- **S4** Takaaki Yamaguchi, "Figuring Out Damage Motion", PlatinumGames official blog, 2014-07-04. Read (stored copy 2026-12-23). https://www.platinumgames.com/official-blog/article/6647
- **S5** Kenji Ono, CGWORLD report of Yamaguchi's CEDEC 2017 talk "アクションゲーム・アニメーションの極意！", 2017. Read. https://cgworld.jp/feature/201709-cedec2017-platinum.html
- **S6** Gamer, report of the same talk, 2017-08-31. Read. https://www.gamer.ne.jp/news/201708310076/
- **S7** PlatinumGames Japanese blog post about the CEDEC 2017 talk, 2017-09-11. Read; it points to press reports for the content. https://www.platinumgames.co.jp/official-blog/article/13070
- **S8** Takaaki Yamaguchi, "The Feel of the Game" (Vanquish), PlatinumGames official blog, 2010-10-07. Read (stored copy 2026-12-15). https://www.platinumgames.com/official-blog/article/2673
- **S9** Kudo, "Effecting Bayonetta", PlatinumGames official blog, 2009-07-06. Read. https://www.platinumgames.com/official-blog/article/1574
- **S10** GameBusiness.jp, report of the CEDEC 2009 Bayonetta talk (Hashimoto, Nishimura, Saito), 2009-09-07. Read. https://www.gamebusiness.jp/article/2009/09/07/336.html
- **S11** Autodesk AREA Japan, BAYONETTA case study, 2010-08-24, pages 2 and 3. Read. https://area.autodesk.jp/case/game/bayonetta/index-2.html and https://area.autodesk.jp/case/game/bayonetta/index-3.html
- **S12** The Let's Play Archive, "Bayonetta, An Audience with PlatinumGames", parts 3 and 5 (unattributed translated Q&A). Read; original source not named. https://lparchive.org/Bayonetta/Update%2049/ and https://lparchive.org/Bayonetta/Update%2051/
- **S13** Yama-chan, "The Ever-Changing Game Design of Bayonetta", PlatinumGames official blog, 2009-12-02. Read. https://www.platinumgames.com/official-blog/article/2155

**Capcom (Devil May Cry 5)**

- **S14** Heather Alexandra, "Devil May Cry 5's Director Tells Us How They Made Combat Feel So Damn Good", Kotaku, 2019-03-28. Read (stored copy 2026-12-22). https://kotaku.com/devil-may-cry-5s-director-tells-us-how-they-made-combat-1833642299
- **S15** Famitsu, "『デビル メイ クライ 5』開発陣インタビュー！", 2018-07-27, Japanese. Read (stored copy 2026-12-22). https://www.famitsu.com/news/201807/27161031.html
- **S16** 4Gamer, "「デビル メイ クライ 5」インタビュー。ライバルはハリウッド映画！", 2018-09-19, Japanese. Read. https://www.4gamer.net/games/422/G042238/20180919061/
- **S17** Gamer, "よりスタイリッシュなゲームへ―「デビル メイ クライ 5」開発者インタビュー", 2018-09-23, Japanese. Read. https://www.gamer.ne.jp/news/201809230002/
- **S18** GAME Watch, "「デビル メイ クライ5」開発者インタビュー キーマン3人が目指す「DMC」のアクションとは", 2018-09-23, Japanese. Read (stored copy 2026-12-18). https://game.watch.impress.co.jp/docs/interview/1142941.html
- **S19** Xbox Wire, "Diving Deep Into Devil May Cry 5 with Game Designer Hideaki Itsuno", 2018-09-07. Read (stored copy 2026-12-23). https://news.xbox.com/en-us/2018/09/07/diving-deep-into-devil-may-cry-5-with-game-designer-hideaki-itsuno/
- **S20** Capcom IR, creator interview vol. 3, Michiteru Okabe, 2018. Read. https://www.capcom.co.jp/ir/english/interview/2018/vol03.html
- **S21** Capcom IR, "The Apex of Action Games, DMC is Back! Devil May Cry 5", 2018. Read. https://www.capcom.co.jp/ir/english/data/oar/2018/develop/dmc.html
- **S22** CGWORLD, report of Capcom's RE:2019 talk "「デビルメイクライ5」におけるシミュレーション ～破壊と二次アニメーション～" (Takami Taki), 2019. Read (stored copy 2026-12-22). https://cgworld.jp/feature/201911-re2019-03.html
- **S23** Famitsu, Devil May Cry 20th anniversary interview with Hideaki Itsuno, 2021, Japanese. Read. https://www.famitsu.com/news/202111/03239135.html
- **S24** GAME Watch, report of Itsuno's GDC 2019 talk, 2019, Japanese. Read (stored copy 2026-11-18). https://game.watch.impress.co.jp/docs/news/1176012.html
- **S25** Famitsu, report of Itsuno's talk at Game Creators Conference 2019, 2019-04, Japanese. Read (stored copy 2026-12-23). https://www.famitsu.com/news/201904/06174356.html
- **S26** Capcom, CAPCOM Open Conference RE:2019 session list. Read. https://www.capcom.co.jp/RE2019/

**Square Enix (Final Fantasy XVI)**

- **S27** 4Gamer, interview with Naoki Yoshida, Hiroshi Takai and Ryota Suzuki, 2023-02-08, Japanese. Read. https://www.4gamer.net/games/529/G052958/20230208103/
- **S28** GAME Watch, interview with Yoshida, Takai and Suzuki, page 2, 2023, Japanese. Read (stored copy 2026-12-15). https://game.watch.impress.co.jp/docs/interview/1477683-2.html
- **S29** Famitsu, report of Suzuki's CEDEC 2023 talk "FINAL FANTASY XVI ～オールレンジのプレイヤーに向けたコンバットデザイン～", 2023-08-25, Japanese. Read (stored copy 2026-12-13). https://www.famitsu.com/news/202308/25314438.html
- **S30** GameMakers, report of the same talk, 2023-10-11, Japanese. Read. https://gamemakers.jp/article/2023_10_11_48669/
- **S31** CGWORLD, "物語への没入感とバトルの爽快感をもたらす多種多様なモーション〜『FINAL FANTASY XVI』（3）モーション篇" (reprint from CGWORLD vol. 301), 2023-09, Japanese. Read. https://cgworld.jp/article/202309-cgw301-ff16-03.html
- **S32** Wesley LeBlanc, "Godzilla, Evangelion, Pro Wrestling, And More: The Inspiration Behind Final Fantasy 16's Eikon Combat", Game Informer, 2023-02-28. Read. https://gameinformer.com/feature/2023/02/28/godzilla-evangelion-pro-wrestling-and-more-the-inspiration-behind-final-fantasy
- **S33** GameMakers, report of Square Enix's CEDEC 2023 character rig talk, 2023-12-12, Japanese. Read. https://gamemakers.jp/article/2023_12_12_57060/
- **S34** 4Gamer, report of the CEDEC 2023 talk "FINAL FANTASY XVI：おうちDEモーションキャプチャ", 2023-08-26, Japanese. Read (stored copy 2026-12-01). https://www.4gamer.net/games/529/G052958/20230826005/

**This repository (read or measured at commit `4bae6cd`)**

- **R1** `docs/research/animation/results/B01-honkai-star-rail.md` and `B01-scripts/` (reader and speed formula reused by M1 and M2).
- **R2** `docs/research/animation/results/A08-impact-and-weight.md`, `A09-transitions.md`, `A10-idle-and-life.md`.
- **R3** `docs/research/results/07-cloth-hair-and-physics-bones.md`, `10-impact-frames-hit-stop-and-game-feel.md`, `13-animation-quality-and-retargeting.md`.
- **R4** `game/battle/combatant_view.gd` (`hit_clip`, `react`), `game/battle/battle.gd` (`_blow_dir`), `game/content_types/feedback_library.gd` (`hit_side_moment`), `content/skins/*_default.tres`.
- **R5** `.claude/skills/animate-moves/SKILL.md` and `references/real-clips.md`; `tools/anim/move.py` (only `_imported.res` clips can be used in a join file).
- **R6** `assets/characters/gintoki/gintoki_imported.res` and `gintoki_stock.res` (measured in M1 and M2).
- **M1, M2** `B12-scripts/strike_scan.py`, `B12-scripts/speed_test.py`; outputs `strikes_gintoki.json`, `speed_test_out.jsonl`. Run from the repository root, for example:
  `python3 -I docs/research/animation/results/B12-scripts/speed_test.py docs/research/animation/results/B01-scripts assets/characters/gintoki/gintoki_imported.res Mix_HorizontalSlash '[[0.35,0.8,1,0.12],[0.8,1.25,3,0.4],[1.25,1.5,1,0]]'`
