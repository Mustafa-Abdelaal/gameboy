# D02: Faces and eyes in combat

Researched on 2026-12-23 against commit `d1637f9`. Every outside source in section 7 was opened on that date. Every measurement was made on that date with the scripts in `D02-scripts/` (outputs in `D02-scripts/out/`). Star Rail's battle data is the public datamine TurnBasedGameData (the game's data files, taken out of the game by fans and published) at commit `9e0b4bda` (game version 4.8.0). **Every frame number is at 60 frames per second** (1 frame = 1/60 s). The game's own hit-stop numbers are written at 30 per second in `feedback.tres`; they are doubled here.

## 1. Read this first

1. **The answer:** in this battle a face is usually 15 to 70 pixels tall, so only three face changes can be seen: **eyes shut or squeezed**, **mouth open**, and **smile**. Brow changes are smaller than a pixel in every ordinary battle shot. A face reads when it changes on a still moment, never during the fast part of a move: the hurt face snaps in on the hit's first frame (inside the hit-stop), the attacker's face changes during the wind-up or on the contact hold, and the automatic blink is switched off while a fighter attacks. Star Rail does exactly that: **123 of its 142 heroes switch their automatic expressions off during their attacks, and about 100 switch the automatic blink off too.**
2. **How sure:** sure about what our game does today (read in the code), about Welt's Star Rail face clips (measured), about Star Rail's switch-off rule (counted in its data) and about the human studies. Medium on the frame numbers I give for our moves: they come from those measurements, but nothing was played in Godot or judged by eye. This environment cannot draw pictures, so no face was looked at on screen.
3. **Try first:** make the hurt face appear **inside the hit-stop**, with no fade. Today the face keeps its old look for the whole freeze and then fades in over 5 frames, so a heavy hit shows the hurt face **17 frames late** (12 frozen + 5 fading). Do it in the same place as A08's fix for the body (`CombatantView.play_hit`): set the hurt expression with `instant = true` and advance the face once while the body is frozen (and the skeleton too, if a test shows the bones need it: section 6). About an hour.

**Marks.** **verified** = I read the original page, file or code, or measured it myself (then it says *measured*). **reported** = someone else says so (a press report, a translation, a summary in another result). **guess** = my own judgement; test it. Codes such as S3, M2 and P1 are listed in section 7.

## 2. Findings

### 2.1 Words used here

| Word | Plain meaning |
|---|---|
| **Expression** | One look of the face, such as "hurt" or "smile". In this game it is a short clip in the face library |
| **Blend shape** (morph target, shape key) | A stored change of a mesh's shape, such as "mouth open", that can be faded in from 0 to 100 % |
| **Face bones** | Small bones inside the head that move the lids, brows and lips. Star Rail faces use these, not blend shapes |
| **Blink layer** | A second player that moves only the eyelids, on top of the expression |
| **Hit-stop** (freeze) | The few frames where both bodies stop on contact so the hit feels strong. Light 6, heavy 12, crit and ultimate 16, kill 20 frames in this game [P4] |
| **Gaze** | Where the eyes point |
| **Saccade** | A quick jump of the eyes from one point to another |
| **Fade** (blend) | Mixing from one pose to the next over a few frames instead of jumping |
| **Snap** | Jumping to the new pose in one frame, with no fade |
| **Hold** | Staying nearly still on a pose so the eye can read it |
| **Pixel size** | How many screen pixels something covers at 1920 × 1080 |

### 2.2 What the game already has

**verified** (code reading [P1]–[P5]; not watched in the running game)

- **`FacePlayer`** (`game/battle/face_player.gd`) moves the face with two hidden players: one plays the expression, one plays a blink on the eyelid bones only. Which expression plays on which moment is data (`content/presentation/face_expressions.tres`): Welt rests on `focused`, plays `focused` on attack, `hurt` on hit and defeat (held 0.9 s), `shout` on ultimate (held 1.6 s), `smile` on victory. Fades take 0.08 s (5 frames). Blinks come every 2 to 5 s at random, only in `focused`, `smile` and `neutral`.
- **Welt's face library** (`assets/characters/welt/welt_face.res`) has six clips built from Star Rail's own face clips: `neutral` (Ani_Default), `focused` (Ani_PhotoGraph_Angry), `shout` (Angry plus a 15 mm lower-lip drop), `hurt` (Ani_Battle_Hit plus 6 mm), `smile` (Ani_PhotoGraph_Gentle plus 6 mm) and `blink` (Ani_Blink) [P3].
- **`HeadLook`** (`game/battle/head_look.gd`) turns the head toward the attacker on a hit and toward the target when attacking: up to 35° sideways and 12° up or down, fading in over 0.25 s (15 frames), holding 0.7 s and fading out over 0.45 s [P6].
- **The face cut-in** at the start of an ultimate is a live close-up of the face (0.7 m away, 22° lens) [P7]. Ultimates belong to the cinematic skill, but it is the one place where every small face detail shows.
- **Nothing moves the eyeballs.** There is no gaze system for the eyes.

**Gap 1: the hurt face waits for the hit-stop to end.** The battle freezes both bodies first and then calls `play_hit`, which calls `FacePlayer.on_moment("hit")` [P2]. That starts the `hurt` clip with a 5-frame fade, but `FacePlayer.tick()` is only called when the fighter's clock moves, and a frozen fighter's clock does not move (`CombatantView.tick()` returns early while frozen) [P1]. So during the freeze the face keeps its old look, and the hurt face fades in only after the freeze. Delay from contact to a full hurt face: light 6 + 5 = **11 frames**, heavy 12 + 5 = **17**, crit 16 + 5 = **21**, kill 20 + 5 = **25** (worked out from the code and `feedback.tres`). This is the same "late flinch" A08 found for the body, one layer up.

**Gap 2: the random blink can land on a strike.** `focused` is both the attack face and a blink face, so the random timer keeps running through the hero's own attack. With a blink every 3.5 s on average and the lids at least half shut for about 4 frames of each blink (M1), any given frame has roughly a 2 % chance of showing half-shut eyes (4 ÷ 210 frames). Over a battle with 50 contacts that is about one contact with the eyes shut (**guess**, simple arithmetic). Star Rail switches the blink off during attacks (2.5).

**Gap 3: the blink pops the lids.** The blink clip holds absolute lid poses taken from the neutral face (M1). When it starts or ends on another expression, the lids jump between that expression's lid pose and the neutral one in one frame: up to **1.07 mm** on `focused` and **0.92 mm** on `smile` (measured, M1). That is under a pixel in ordinary battle shots but about **4 pixels** in the face cut-in (2.3).

### 2.3 How big a face is on screen, and what can be read at that size

Pixel size = size × 1080 ÷ (2 × distance × tan(lens ÷ 2)). Distances come from the battle's camera data [P8]; the struck-enemy and over-the-shoulder distances are rough (marked). Welt's parts are measured from his model (M3, M1). **verified** (calculated); script `screen_size.py`.

| Shot | Distance | Face (0.20 m, guess) | Eye width 35.6 mm | Eye opening 11.2 mm | Mouth open 15 mm | Brow move 2 mm |
|---|---|---|---|---|---|---|
| Fixed battle camera, a hero | 10.9 m | 32 px | 5.8 px | 1.8 px | 2.4 px | 0.3 px |
| Fixed battle camera, an enemy | 21.3 m | 17 px | 2.9 px | 0.9 px | 1.2 px | 0.2 px |
| Enemy's turn, the hero being hit | about 21 m | 15 px | 2.7 px | 0.8 px | 1.1 px | 0.1 px |
| Over the hero's shoulder, the enemy | about 15 m | 19 px | 3.4 px | 1.1 px | 1.4 px | 0.2 px |
| Contact push-in, the struck enemy | about 4.5 m | 71 px | 12.6 px | 4.0 px | 5.3 px | 0.7 px |
| Victory pose, the hero, 8 m in front | 8 m | 41 px | 7.3 px | 2.3 px | 3.1 px | 0.4 px |
| Face cut-in (ultimate), if drawn at full screen height | 0.7 m | fills the panel | 141 px | 44 px | 60 px | 8 px |

- **What people can read at those sizes.** Du and Martinez showed real face photos at five sizes. Happiness was recognised 98 % of the time even at 30 × 20 pixels and 70 % at 15 × 10; surprise 88 % and 55 %. Sadness, anger and fear fell to 39 to 49 % at 30 × 20 and to chance (11 to 16 %) at 15 × 10. They put the practical limit at about 20 × 30 pixels [S1]. **verified**. Smith and Schyns found the same split by viewing distance: happy and surprised faces carry over a wide range of distances, sad and fearful faces only up close [S2][S3]. **verified** (abstract and a later paper by the same group that summarises it). Which parts carry them: "happy" needs the smiling mouth and the eyes, "surprised" the open mouth, fear the wide-open eyes [S3]. **verified**
- **So, in this battle:** most faces are at or below that 30-pixel limit. Only big, dark-against-light changes can be seen: the eyes going shut or squeezed (a dark line replacing the eye), a mouth opening (a dark hole), and a smile. A brow-only change is under a pixel in every shot except the cut-in. Welt's `focused` face differs from `neutral` by **0.9 mm on average in the brows** (measured, M1): it cannot be seen in battle at all. **verified** (calculated); the conclusion is a **guess** from photo studies applied to anime faces, whose big eyes may read at smaller sizes.
- **Arc System Works came to the same conclusion:** battle faces are small on screen, so Guilty Gear Xrd's battle head is a separate model with bigger features (Millia's eyes enlarged) [B08, reported there from 4Gamer].
- **Which faces are seen in the golden battle.** The golden battle's enemies (two Star Rail minions and Flame Reaver) have **no face rig at all** (2.4). The heroes are mostly seen from behind, at 10 to 21 m. A hero's face shows: when they are hit on the enemy's turn (about 15 px), when a finishing pose turns them toward the camera (B10), in the victory pose (about 41 px) and in the ultimate's cut-in. **verified** (camera data and model inventory); the list of moments is a **guess** that ignores camera moves I did not trace.

### 2.4 Which shapes are needed

**What Star Rail ships for every hero.** Its photo-mode table lists exactly five face clips for each of 86 heroes, Welt included: **Angry, Gentle, Shy, Surprise, Trouble** (counted in `ExcelOutput/PhotoGraphEmotionConfig.json` [S4]). **verified** (measured, M2). Welt's export also had `Ani_Default`, `Ani_Battle_Hit` and `Ani_Blink` [P3]; whether every hero has a battle-hit clip was not checked. Star Rail faces are bones only: Welt has 64 face bones and no blend shapes (M3). The game has no open-mouth face clip for Welt, so the project adds a lip drop by hand [P3].

**The faces in our models** (M3, `face_inventory.py`). **verified** (measured)

| Kind | Models | What drives the face |
|---|---|---|
| Star Rail bone faces | Welt, Phainon, Mydei, Saber, Gilgamesh, Archer | 63 to 64 face bones with the same names (`eyeup_M_L`, `lipLower_M`, `brow_Inn_L` ...). The `FacePlayer` already works for this kind; each needs its own face library |
| Genshin blend-shape faces | Alice (49 different shapes; 79 counting the copies on three eye meshes), Raiden Shogun (47), La Signora (47) | `Brow_*`, `Mouth_*` and `Eye_*` blend shapes. `FacePlayer` cannot drive them yet (it plays bone clips) |
| Other bone faces | Gintoki (59 face bones), the four Sonic models (40) | Own bone names; no face clips in the repo |
| No face (10 files) | Kiana (two files), Raiden Mei, the minions `aml_minion02` and `aml_minion03`, Mannequin, Kenshiro, Flame Reaver, Time Eater | Nothing can change the face. Sell these with the body |

**Measured Genshin shapes** (Alice; Raiden Shogun's are the same kind) (M4, `morphs.py`). **verified** (measured); what each one *looks* like is a **guess** until someone renders a sheet:
- **The names mislead.** `Mouth_Open01` moves the mouth by at most **1.6 mm**, a barely parted mouth. The real open mouths are `Mouth_A01` and `Mouth_Smile02` (mouth vertices move down by up to **14.8 mm**) and `Mouth_Fury01` (**18.4 mm**). The models are in metres (Alice's body is 2.06 m tall with her hat, Raiden Shogun's 1.75 m), so these are true sizes.
- **Every `Eye_Wink*` shape works on one eye only** (`_L` moves only vertices on the model's left side). A blink is the `_L` and `_R` shape together. `Eye_WinkA` brings the upper lid down 12.3 mm and the lower lid up 11.5 mm, so the lids meet: probably the plain closed eye. `Eye_WinkB` pushes the upper lid down 19.2 mm: probably the happy closed eye (an upward arc). `Eye_WinkC` is close to A. Check with a picture before use.
- `Eye_Hostility` (upper lid down 11.5 mm), `Eye_Jito` (flat stare, 7.2 mm) and `Eye_Tired` (10.6 mm) narrow the eyes; `Eye_WUp` and `Eye_Ha` open them. `Brow_Angry` moves the brow ends 9 mm in opposite directions (the angry V); `Brow_Down` lowers the whole brow 12.4 mm.

**The set a character needs for combat.** One expression per battle moment, chosen for what reads at battle size (2.3) and what pain and effort look like:

| Expression | Battle moments | What must be in it | Star Rail clip | Genshin shapes (guess) |
|---|---|---|---|---|
| neutral | idle | Relaxed | Ani_Default | defaults |
| focused | attack wind-up, ready | Brows down, lids a little narrower. Invisible at battle size; keep it cheap | Ani_PhotoGraph_Angry | Brow_Angry, Eye_Hostility at 50 % |
| shout | heavy or skill contact, ultimate start | focused plus **mouth wide open** (12 mm or more) | Angry + lip drop (as now) | Brow_Angry, Eye_Hostility, Mouth_Fury01 |
| hurt | hit, heavy hit, defeat start | **Eyes squeezed shut**, brows pulled down, mouth open a little | Ani_Battle_Hit (+ lip drop) | Eye_WinkA_L+R or WinkC_L+R, Brow_Squeeze, Mouth_Angry03 |
| surprised | broken or staggered | **Eyes wide, mouth open** (reads at small size) | Ani_PhotoGraph_Surprise | Eye_WUp, Mouth_A01 |
| smile | victory | **Smiling mouth** and softer eyes (reads at small size) | Ani_PhotoGraph_Gentle (+ lip drop) | Mouth_Smile01, Brow_Smily |
| eyes closed | defeated (end) | Lids shut, face slack | (none found; use hurt with lids held or Trouble) | Eye_WinkA_L+R |
| blink | automatic | Lids only | Ani_Blink | Eye_WinkA_L+R, fast |

- **Why "hurt" is squeezed eyes.** The face of pain that people show across many studies is four actions: brows lowered, the area around the eyes tightened, the upper lip or nose pulled up, and **the eyes closed** [S5][S6]. **verified** (one paper read; the 2008 abstract read). Star Rail's own `Ani_Battle_Hit` starts with the lids squeezed (5.0 mm on average away from neutral, 7.2 mm at most) and lets them relax to 1.1 mm over **32 frames** while the brows and mouth stay put (M1). **verified** (measured)
- **Why the mouth matters most.** At 15 to 70 px only the mouth hole and the eye line are big enough to see (2.3). Welt's game files have no open-mouth face, which is why the project adds a lip drop by hand [P3].
- **Strong emotion in anime games is swapped, not nudged.** CyberConnect2 swaps in drawn eyes and mouths for strong emotions instead of moving face bones a little [B07, verified there]; Arc System Works places separate expression parts "like drawing" [B08, verified there]. Wuthering Waves uses a fixed list of thirteen emotions for every character [B05, reported there]. **reported** (summarised from those results)

### 2.5 Timing relative to the body

**Change the face before or after a big move, not during it.** John Lasseter (Pixar, 1987): a change of expression is a secondary action; it should come before or after the main move, because a change made during the move "will go unnoticed" [S7]. **verified** (paper read). In a battle move the still moments are the **wind-up hold**, the **contact freeze** (hit-stop) and the **finishing hold** (C01, A08, B10). So:

- **Attacker:** start the attack face at the start of the wind-up, so its 5-frame fade is finished before the body's fast part. For a shout, snap the open mouth on the contact frame: the hit-stop holds the body still for 6 to 20 frames, so the change lands on still frames. Go back to the rest face during the finishing hold or the return, not during the swing. **guess** (Lasseter's rule applied to our move beats)
- **Target:** snap the hurt face on the hit's first frame, inside the freeze. Reasons: (1) hit reactions should snap in with no fade, and a 3-to-6-frame fade makes a hit feel "sluggish and soft" (a God of War combat designer, quoted in C03 [C03, verified there]); (2) Sakurai (Smash Bros.) shows the first flinch frame and then takes four frames "during hitstop" to reach the hurt pose [A08, reported there]; (3) a person's startle blink starts 20 to 40 ms (1 to 2 frames) after a sudden stimulus [S8]; (4) Star Rail's own hurt face is at its most squeezed on its first frame (M1). **verified** for each source; the combination is my **guess**.
- **Eyes lead, the head follows, the body last.** Lasseter: "the eyes will usually lead the head in an action" [S7]. In people the eye jump starts 25 to 40 ms (about 2 frames) before the head turn [S9]. Animation Mentor's 2025 blink tutorial says the head "often follows our gaze" and that blinks often coincide with head turns [S10]. **verified**
- **How long a new expression must stay.** Brian Lemay's timing notes (via C05): about 12 frames at 24 per second (0.5 s, **30 frames at 60**) is "just about enough for a facial expression to register" [C05, verified there]. The project's hurt hold (0.9 s, 54 frames) and shout hold (1.6 s) already pass. **reported** (through C05)
- **What Star Rail does during attacks, measured in its data.** Each hero has an animation-event file that runs actions when the body enters or leaves a clip. **M2, verified (measured)** in `Config/ConfigAnimEvents/Avatar/Designer*/` [S4]:
  - Of **142** heroes, **120 switch their automatic expressions off** on entering their basic attack (`Skill01`), **123** on their skill (`Skill02`) and **123** on their ultimate (`Skill03`), and switch them back on when the clip ends. **99 to 102** also switch the **automatic blink** off for those clips.
  - **115** switch the expressions off during the ultimate's ready pose and its loop (`Skill03_Ready`, `Skill03_Ready_Loop`), where the hero waits for the player, and **92** of them the blink too.
  - Some switch it off for heavy hits (`Hit_H`, 19), death (`Die`, 17; `Die_Loop`, 50), stun and stagger (14 to 38), and even the idle (`StandBy`, 44).
  - **None** switch it off for the ordinary hit clips: the files name `Hit` in 111 event groups and `Hit_Stun` in 112, and not one of them turns the automatic face or blink off. Victory and entrance clips do not appear in these files at all. So on ordinary hits the automatic system keeps running.
  - Welt switches both off for `Skill01`, `Skill02`, `Skill03`, `Skill03_Ready` and `Skill03_Ready_Loop`.
  - What drives the face while the automatic system is off is **not in the data**: our imported Star Rail body clips hold the 64 face bones still (they change by at most 0.13° within a clip, measured, M5; B01 says the same). Maybe the original clips carry face keys that the export dropped, maybe the face simply holds. **unknown**
- **Hit-stop holds the face too, once it is showing.** The `FacePlayer` and `HeadLook` both advance on the fighter's own clock, so a freeze holds the face and stops the blink timer [P1][P6]. That is right; only the start of the hurt face is late (Gap 1). **verified** (code)

### 2.6 Cheap automatic blinking

**What a blink looks like, frame by frame.**

| Source | Close | Shut | Open | Total | Mark |
|---|---|---|---|---|---|
| **Star Rail's own `Ani_Blink`** (Welt) | **3 frames** (1 → 4) | **1 frame** (4 → 5) | **4 frames** (5 → 9) | 8 frames, 0.13 s; upper lid travels 9.4 mm | verified (measured, M1) |
| Live2D Cubism's default auto-blink | 0.10 s (6 frames) | 0.05 s (3) | 0.15 s (9) | 0.30 s; straight-line timing | verified (source code, S11) |
| Bloop Animation, "regular blink" | 2 frames | 1 | 3 | frame rate not stated; at the usual 24 per second that is 5 + 2.5 + 7.5 frames at 60 | verified (S12) |
| Animation Mentor (2025) | 3 to 5 frames | "a brief hold" | 2 to 4 | frame rate not stated | verified (S10) |
| People, voluntary blink (high-speed camera) | 76 ms (4.6 frames) | 58 ms (3.5) | 438 ms, mostly a slow tail | 572 ms | verified (S13) |
| People, spontaneous blink | | | | 100 to 400 ms | reported (A10) |

- **Closing is faster than opening** in people ("much faster closing action than opening action", about 1.5 times at peak speed [S13]) and in Star Rail (3 frames against 4). Bloop agrees; Animation Mentor's numbers say the reverse. Follow the measurements. **verified**
- **How often.** People blink 11 (men) to 19 (women) times a minute, every 3 to 5 s, far less while reading or concentrating (4 to 5 a minute) [A10, verified there]. Live2D waits a random 0 to 7 s (mean 3.5 s) between blinks [S11]. Our 2 to 5 s (mean 3.5 s) is in that range. **verified**
- **When not to blink.** Star Rail switches the automatic blink off during attacks and ready poses (2.5). VRM, the open avatar format, lets every expression "block" or "blend" the automatic blink, because a blink on top of a closed-eye expression closes the eyes "twice" so the eyelids "pierce cheeks" [S14]. Wuthering Waves switches the automatic blink off in 521 of its face entries [B05, reported there]. Our `blink_in` list already keeps blinks out of `hurt` and `shout`. **verified**
- **When to blink on purpose.** In people, the lid muscle fires with 97 % of eye jumps larger than 33°, and with every eyes-closed head turn over 17°, starting about 39 ms before the head moves [S15]. Animators use the same habit: a fast head turn "would almost always" bring a blink [S12]. **verified**. So the cheapest added life is a blink when `HeadLook` starts a large turn (I suggest 20° or more), plus one as the hero turns back home after an attack. **guess** for the 20°.
- **Blink on top of any expression without popping.** Make the blink an offset from the current lid pose, not an absolute pose. Two cheap ways: bake one blink clip per blinking expression at import time (`blink_focused` = focused lids + (blink − neutral)), or switch the blink player to add on top of the expression in an `AnimationTree` (Godot's node for mixing several clips at once). **guess** (Gap 3 measured; the fixes untested)

### 2.7 Cheap gaze

- **Eye turns are invisible at battle size.** Welt's iris sits on bone `eyeEnd_L`, 13.8 mm in front of the eye's pivot bone `eye_L`, which has no vertices of its own; the whole eye area (lids included) hangs on `eye_All_L` (M3, `weights.py`). Turning `eye_L` by 10° moves the iris about 2.4 mm: **0.2 to 0.9 pixels** in every ordinary battle shot, about 10 pixels in the cut-in. **verified** (bones measured; the iris shift is calculated)
- **So in battle the head is the gaze.** The project's `HeadLook` already turns the head toward the attacker on a hit and toward the target on an attack. Star Rail does a version of this too: four heroes (Phainon, Evanescia, Rappa, Silver Wolf) make **all enemies turn their heads to look at the hero** during a move (`HeadLookAt` with performer "AllDarkTeam" or "AllEnemy" and target "Caster") (M2: the events are **verified**; what the field names mean is my reading).
- **Anime eyes turn only a little.** VRM's example settings map a gaze 90° off to only **10°** of eye-bone turn [S16]. **verified** (the spec's example values, not a rule)
- **For close-ups only** (the cut-in, a victory push-in), add eye aim: the eyes jump first (2 frames before the head, from [S9]), reach the target within 1 to 3 frames (at 1.5 to 3 ms per degree [S9], a 10° to 15° jump travels for 15 to 45 ms, calculated), and stay on it while the head catches up, turning back in the head as it arrives (the eyes counter-rotate at about the head's speed [S9]). Godot 4.8's `LookAtModifier3D` (a bone helper that turns one bone toward a target node every frame) does the "stay on target" part by itself: put one on each eye bone after the head-look helper, with a target node, a short `duration` (time-based ease when the target changes) and an angle limit; its docs name the eyes as a use for `origin_offset` [S17]. **verified** (sources); the setup is a **guess**, untested.
- **Small eye darts make a still face look alive in close-ups.** Naughty Dog animated small saccades inside The Last of Us Part II's face idles, "sitting on top of the eye-aim" [S18]. **verified** (official blog quoting the animator). At battle size they cannot be seen, so they belong to the cinematic skill.

### 2.8 What other studios do (short)

| Studio, game | What they do in combat | Mark |
|---|---|---|
| HoYoverse, Star Rail | Five photo expressions per hero; a separate face clip set on face bones; automatic expressions and blink **off during attacks**, left on during ordinary hits | verified (data, M2) |
| Naughty Dog, The Last of Us Part II | Nearly 20 emotional states per character, layered on neutral idles; eye darts on top of eye aim; six breathing levels, open or closed mouth by distance to an enemy; for melee a "fierce" and an "exhausted" set | verified (official blog [S18]) |
| CyberConnect2, Naruto Storm | Eyes and mouths swapped to drawn versions for strong emotion; face bones that let a punched face squash | verified (via B07) |
| Arc System Works, Guilty Gear | Faces re-arranged for the camera every shot; bigger features on the battle head | verified (via B08) |
| Cygames, Granblue Relink | Faces adjusted automatically by camera angle; mouth frames skipped "like limited" animation in cut-ins | verified (via B09) |
| Kuro Games, Wuthering Waves | Thirteen shared emotion names; automatic blink switched off on closed-eye faces | reported (via B05) |

### 2.9 What to change in the game (ranked)

| # | Change | Effort (guess) | Why |
|---|---|---|---|
| 1 | Snap the hurt face inside the hit-stop: `set_expression(hurt, true)` and one face advance while frozen, next to A08's body fix | 1 hour | Gap 1; every hit taken |
| 2 | Pause the random blink from `play_attack` (and ready loops) until the attack clip ends | 1 hour | Gap 2; Star Rail does it for ~120 heroes |
| 3 | Blink when `HeadLook` starts a turn of 20° or more | 1 hour | Free life; matches human blinks |
| 4 | Offset blink (bake `blink_<expression>` at import) | 2 hours | Gap 3; matters in the cut-in |
| 5 | Import Welt's `Surprise` and `Trouble` clips into his face library (two lines in `face_clips.json`) and add moments `stagger` and `broken` | 30 min + moment wiring | A face that reads at small size for the stagger state |
| 6 | A `face` cue kind in move timelines (`TimelineCue`), timed from contact, so a move can set the face before contact or on the freeze | 2 to 3 hours | Lets the guide time faces per move instead of per moment |
| 7 | Blend-shape support in `FacePlayer` / `face_import` (blend-shape tracks: Godot `Animation.TYPE_BLEND_SHAPE` [S19]) for the three Genshin models | half a day | Their faces never change today |
| 8 | Eye aim for close-ups (`LookAtModifier3D` on `eye_L` and `eye_R`) | 2 hours | Only the cut-in and victory push-in gain |

## 3. Rules table

Frames at 60 per second. "Script" means the files in `D02-scripts/` or the game's tools (`tools/anim/face_live.sh` draws `FacePlayer` next to a playing body clip, one picture per moment; `tools/anim/face_sheet.sh` draws a strip of a face library's expressions).

| # | Rule | Numbers | Moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| F1 | Show the hurt face on the hit's first frame, inside the hit-stop, with no fade | Full hurt face by contact + 1 frame; fade 0 frames (today 11 to 25 frames late) | All hits | Code: `play_hit` sets the face instantly and advances it while frozen; `face_live.sh` picture at contact + 1 with a freeze | P1, P2, C03, A08, S8, M1 | verified (gap, code); fix guess |
| F2 | Make the hurt face eyes squeezed shut, brows down, mouth a little open; let the lids relax slowly | Squeeze at its peak on frame 0; lids relax over about 32 frames; brows and mouth held | Hits, defeat start | Script: `face_curves.py` on the hurt clip (lids fall from 5 mm to 1 mm over 32 frames); eye | M1, S5, S6 | verified (measured) |
| F3 | Change the attacker's face before the fast part or on a still moment, never during the swing | Fade starts at least 6 frames before the fast part (5-frame fade + 1); shout snaps on the contact frame | Basic, skill, heavy | Timeline: face change frame vs the move's fast frames | S7, C01 | idea verified; numbers guess |
| F4 | Switch the random blink off while the fighter plays its own attack, skill, ultimate or ready loop; switch it back on when the clip ends | 0 random blinks inside those clips | Attacks, ready | Script: log blink starts against clip windows | M2 | verified (Star Rail does it for 99 to 102 of 142 heroes) |
| F5 | Keep the automatic face and blink running for ordinary hits | Star Rail: 0 of 111 `Hit` and 0 of 112 `Hit_Stun` event groups switch them off | Light hits, hit while down | Data | M2 | verified (victory and entrance are not in those files: unknown) |
| F6 | Blink fast: close faster than open | Close 3, shut 1, open 4 frames (Star Rail); a hand-made blink may run 3 to 6 / 1 to 3 / 4 to 9 (Live2D's default is 6/3/9) | All blinks | Script: `face_curves.py` on the blink clip | M1, S11, S13 | verified (Star Rail, Live2D); range guess |
| F7 | Wait a random time between blinks | 2 to 5 s (today), mean about 3.5 s; people 11 to 19 a minute | Idle, holds | Script: `face_live.sh` blink count over 60 s of idle: about 11 to 29 (today's settings give about 16) | P5, A10, S11 | verified |
| F8 | Never blink on top of an expression whose eyes are shut or squeezed | `blink_in` excludes hurt, shout, eyes closed | All | Data check in `FaceSet.validate()` (already lists `blink_in`) | P5, S14 | verified |
| F9 | Blink when the head starts a big turn | Head turn ≥ 20°: blink starts on the turn's first frame (people: all turns over 17°, 97 % of eye jumps over 33°) | Hit look, attack look, turn home | Script: log `HeadLook.look()` angle and blink start | S15, S12 | verified (people); threshold guess |
| F10 | Make the blink an offset from the current lid pose | Lid jump at blink start and end ≤ 0.2 mm (today up to 1.07 mm) | All blinks | Script: lid bone positions one frame before and after a blink over `focused` | M1 | verified (gap); fix guess |
| F11 | At battle size use only changes big enough to see: eyes shut or squeezed, mouth open, smile | Face under 30 px: only happy and surprised faces stay readable; a brow move of 2 mm is 0.1 to 0.7 px | All battle faces | Script: `screen_size.py` for the shot; eye at 1:1 in a 1080p capture | S1, S2, M6 | verified (studies, calculation); applied to anime faces guess |
| F12 | Give effort and pain faces an open mouth | Lower lip down 12 mm or more (Welt shout 15 mm = 1 to 5 px in battle) | Heavy contact, skill contact, hurt, ultimate start | Script: lip bone or blend-shape drop; eye | P3, M4, S3 | measured; 12 mm guess |
| F13 | Hold any new expression long enough to read | 30 frames or more (hurt 54 and shout 96 today) | All except blinks | Data: `hold_seconds` ≥ 0.5 | C05 (Lemay) | reported |
| F14 | Snap the hurt face; fade other changes | Hurt 0 frames; others 5 frames (0.08 s, today) | All | Data | C03, S7 | verified idea; 5 frames from the project |
| F15 | Use a smiling mouth for victory | Smile on from the start of the victory pose's hold; hold ≥ 30 frames | Victory | Eye from the victory camera (face about 41 px) | S1, C05 | verified (readability); timing guess |
| F16 | Use a surprised face (eyes wide, mouth open) for broken or staggered | Star Rail `Ani_PhotoGraph_Surprise`; Genshin `Eye_WUp` + `Mouth_A01` | Break, stagger start | Eye | S1, M2, M4 | readability verified; choice guess |
| F17 | Close the eyes at the end of a defeat and switch the blink off | Eyes shut by the last frame; 0 blinks after | Defeat | Eye; blink log | M2 (Star Rail turns blink off on `Die`, `Die_Loop`) | verified (Star Rail); look guess |
| F18 | Do not animate eye turns for battle-size faces; turn the head instead | 10° of eye turn = 0.2 to 0.9 px in battle shots | All battle moves | Script: `screen_size.py` | M3, M6, P6 | verified (calculated) |
| F19 | In close-ups, let the eyes lead the head | Eyes start 2 frames before the head; reach target in 1 to 3 frames; eye turn ≤ 10°; eyes stay on target while the head arrives | Cut-in, victory push-in | Eye, frame by frame | S7, S9, S16, S17 | verified (sources); setup guess |
| F20 | Make targets look at the attacker | Head turn ≤ 35°, in over 15 frames (today) | Hits, big skills | Eye | P6, M2 | verified (exists; Star Rail does it on 4 heroes' moves) |
| F21 | On a Genshin model, open the mouth with `Mouth_A01`, `Mouth_Smile02` or `Mouth_Fury01`, not `Mouth_Open01` | 14.8 to 18.4 mm against 1.6 mm | Genshin faces | Script: `morphs.py` | M4 | verified (measured) |
| F22 | On a Genshin model, blink with the `_L` and `_R` wink shapes together | Each `Eye_Wink*` shape moves one eye only | Genshin faces | Script: `morphs.py`; eye on a sheet to pick A, B or C | M4 | verified (one eye each); which letter guess |
| F23 | Spend no face work on models without a face rig | 10 files: Kiana (2 files), Raiden Mei, both minions, Mannequin, Kenshiro, Flame Reaver, Time Eater | Those models | Script: `face_inventory.py` (0 face bones and 0 shapes) | M3 | verified |
| F24 | Build each hero's face library from the five Star Rail photo expressions plus default, battle hit and blink | Angry, Gentle, Shy, Surprise, Trouble; Default; Battle_Hit; Blink | Star Rail heroes | Data: list the hero's `Emo_*` clips | M2, P3 | verified (86 heroes have the five) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The target's face stays calm through the hit's freeze, then goes hurt after | `FacePlayer` is not ticked while frozen; the hurt face also fades over 5 frames | F1: snap it and advance once inside the freeze |
| The eyes are shut on the exact frame of a strike | Random blink running during the attack | F4: pause the blink during attack clips |
| The eyelids twitch at the start or end of a blink (close-ups) | The blink holds neutral lid poses, not the current expression's | F10: offset blink |
| Eyes close "twice" or lids push through the cheeks | Blink on top of a squeezed or closed-eye face | F8: keep that expression out of `blink_in` |
| The hero's angry face makes no difference in battle | Brow-only change, under a pixel | F11, F12: open the mouth or narrow the eyes, or accept that it only shows in close-ups |
| A face change goes unnoticed | It happens during the swing | F3: move it to the wind-up hold or the contact freeze |
| The face flickers from one expression to another | New expression held under 30 frames, or two moments in a row | F13: hold 30 frames or more; one change per beat |
| A Genshin model's face never changes | `FacePlayer` plays bone clips; the face is blend shapes | Change 7 in 2.9; F21, F22 |
| "Open mouth" on a Genshin model barely opens | `Mouth_Open01` moves only 1.6 mm | F21: use `Mouth_A01` or `Mouth_Fury01` |
| Eyes look still and dead in the ultimate's cut-in | No eye movement or blink in the close-up | F19 (eye aim and small darts, cinematic skill) |
| The face is calm while the body says "hurt" during a stagger | No face moment for stagger | Change 5: `surprised` or `hurt` on stagger |

## 5. Worked examples

These are face tracks to lay over existing body timings. None was played in Godot (this environment cannot draw), so every frame here is a **guess** built from the rules above. "Fade" = the face player's 5-frame fade.

### 5.1 The attacker: C01's sword basic (`C01BasicSword`, 120 frames, contact on 37)

Body frames from C01 section 5.1; light hit-stop adds 6 frozen frames at contact (the clip waits).

| Frames | Body (C01) | Face | Blink |
|---|---|---|---|
| 0 | Idle pose | Rest face (`focused` for Welt) | Random blink allowed until 13 |
| 14 → 19 | Starts to wind up (hips reach the wind-up at 20) | Fade to `focused` (no change for Welt, whose rest face is already `focused`; for a character resting on `neutral` this is the attack face) | Random blink **off** from 14 (F4) |
| 20 to 33 | Wind-up and loaded wait (a hold) | Hold. Close-up only: eyes already on the target (F19) | Off |
| 35 to 38 | **Contact on 37** (fast part 33 to 40) | No change during 33 to 40. Heavy or skill only: snap to `shout` on 37 | Off |
| 37 + 6 frozen | Hit-stop | Held (the face freezes with the body) | Off |
| 48 to 57 | Settled hold | Shout only: fade back to `focused` from 48 (11 frames after contact plus the 6 frozen ones; F13's 30 frames are not met, so keep the shout for skills and heavies, where the hold is longer). Today's shout hold is 1.6 s, so ending it here needs change 6 (a face cue) or a shorter hold | Off |
| 66 to 72 | End of hold | Hold | Back **on** at the clip's end |
| 96 to 104 | Turns home, head first at 96 | Fade to the rest face if different | **One blink at 96** if the head turns 20° or more on the way home (F9); otherwise leave it to the random blink |
| 120 | Idle | Rest face | Random |

### 5.2 The target: a heavy hit (12 frozen frames at 60), Welt's face library

| Frames from contact | Body | Face | Blink, head |
|---|---|---|---|
| 0 | Freeze starts; shake and squash (A08); A08's fix shows the hurt pose by 4 | **Snap to `hurt`** (instant, F1): lids squeezed 5.0 mm average from neutral, brows down, lower lip down 6 mm | No blink (`hurt` is not in `blink_in`). `HeadLook` starts toward the attacker but holds with the freeze |
| 0 to 12 | Frozen | Held at the squeezed peak | Held |
| 12 to 20 | Hit clip plays on | `hurt` clip runs: lids begin to relax between clip frames 4 and 8 | Head turns over 15 frames |
| 20 to 44 | Recoil and settle | Lids relax to about 1 mm from neutral by clip frame 32 (eyes half open); brows and mouth hold | |
| 54 | Back toward idle | `hurt` hold (0.9 s) ends: fade to rest face over 5 frames | First random blink allowed from 59 |

Light hit: the same, with 6 frozen frames. Kill: the same start, then F17 (eyes close at the end, no blink).

### 5.3 Victory (camera 8 m in front, face about 41 px)

`smile` from the first frame of the victory hold (change it before the pose's big move or at its hold, F3), held for the whole pose (C05 asks for 30 frames or more). One blink 30 to 60 frames into the hold, then random blinks every 2 to 5 s while the pose holds (C05 rule R8, F7).

## 6. What is unknown or disputed

- **What drives a Star Rail face during an attack.** The data says the automatic expressions and blink are switched off (M2). Our exported body clips hold the face still (M5). Whether the original clips carry face keys, or the face simply freezes, could not be found.
- **Star Rail's blink interval** is not in the data I read (the emotion graph is a binary asset, `Avatar_Male_Welt_00_GraphEmotion.asset`, not in the datamine as text).
- **Whether every Star Rail hero has `Ani_Battle_Hit`.** Only Welt's export was in the repo.
- **What each Genshin shape looks like.** I measured how far vertices move, not the picture. The meaning of `Eye_WinkA/B/C`, `Eye_Ha` and `Eye_Wail` needs a rendered sheet.
- **Small-face studies used real photos.** Anime faces have bigger eyes and simpler shapes; they may read at smaller sizes than Du and Martinez's 20 × 30 pixel limit. No study of anime faces at battle size was found.
- **Blink frames disagree.** Animation Mentor (3 to 5 frames to close, 2 to 4 to open) against Bloop, Star Rail and the high-speed camera study (closing faster). I follow the measurements.
- **Whether a face bone change made while the skeleton is frozen shows on screen.** `CombatantView` freezes the skeleton's own advance too. If bone poses written by `AnimationPlayer.advance` only show after the skeleton advances, fix F1 must also advance the skeleton once (as A08's fix does for the body). Test it with `face_live.sh`.
- **The exact camera distances** for the struck-enemy push-in and the over-the-shoulder shot are rough (2.3); the fixed battle camera and victory distances come straight from the data.
- **Kwon's numbers are for voluntary blinks** (asked for), not spontaneous ones.
- **The Smith and Schyns paper itself (2009) was not readable in full**; its result is taken from its abstract and from two later papers that summarise it [S1][S3].
- **The pain-face study** is about people in real pain, not about game characters; using it for "hurt" is my choice.

## 7. Sources

All web pages opened on 2026-12-23.

| Code | Source | Used for | Mark |
|---|---|---|---|
| S1 | Shichuan Du and Aleix M. Martinez, "The resolution of facial expressions of emotion", *Journal of Vision* 11(13):24, 2011: https://pmc.ncbi.nlm.nih.gov/articles/PMC3702732 | Recognition by face size (Table 1); summary of Smith and Schyns | verified (full text) |
| S2 | F. W. Smith and P. G. Schyns, "Smile through your fear and sadness: transmitting and identifying facial expression signals over a range of viewing distances", *Psychological Science* 20(10):1202-1208, 2009: https://eprints.gla.ac.uk/64201 and https://ueaeprints.uea.ac.uk/id/eprint/81164 | Distal and proximal expressions | verified (record and abstract only) |
| S3 | Philippe G. Schyns, Lucy S. Petro and Marie L. Smith, "Transmission of facial expressions of emotion co-evolved with their efficient decoding in the brain", *PLoS ONE* 4(5):e5625, 2009: https://pmc.ncbi.nlm.nih.gov/articles/PMC2680487 | Which parts carry which expression; happy and surprise over distance | verified |
| S4 | Dimbreath, TurnBasedGameData, commit `9e0b4bdad9cb742669d712f1b89569db39614746` (game 4.8.0, 2026-12-23), sparse clone: `Config/ConfigAnimEvents/Avatar/Designer/`, `.../DesignerBaked/`, `ExcelOutput/PhotoGraphEmotionConfig.json`, `Config/ConfigCharacter/Avatar/Avatar_Welt_00_Config.json`: https://gitlab.com/Dimbreath/turnbasedgamedata | Star Rail switch-off rule, photo emotions, head look events | verified (community datamine; read as data) |
| S5 | Patrick Lucey, Jeffrey Cohn, Simon Lucey, Iain Matthews, Sridha Sridharan and Kenneth M. Prkachin, "Automatically detecting pain using facial actions", ACII 2009, doi 10.1109/ACII.2009.5349321: https://pmc.ncbi.nlm.nih.gov/articles/PMC3296481 | The four core pain actions (AU4, AU6/7, AU9/10, AU43) | verified |
| S6 | Kenneth M. Prkachin and Patricia E. Solomon, "The structure, reliability and validity of pain expression: evidence from patients with shoulder pain", *Pain* 139(2):267-274, 2008: https://experts.mcmaster.ca/display/publication1478251 | Pain face as one unit including eye closing | verified (abstract) |
| S7 | John Lasseter, "Principles of traditional animation applied to 3D computer animation", SIGGRAPH 1987 (sections 2.3, 2.5, 2.10): https://www.ics.uci.edu/~fowlkes/class/ics162/exercises/lasseter.pdf | Expression change before or after the move; eyes lead the head | verified |
| S8 | Wikipedia, "Startle response" (cites M. Davis, "The mammalian startle response", 1984): https://en.wikipedia.org/wiki/Startle | Startle blink 20 to 40 ms | reported |
| S9 | Edward G. Freedman, "Coordination of the eyes and head during visual orienting", *Experimental Brain Research* 190(4), 2008 (doi 10.1007/s00221-008-1504-8): https://pmc.ncbi.nlm.nih.gov/articles/PMC2605952 | Eyes start 25 to 40 ms before the head; 1.5 to 3 ms per degree; counter-rotation | verified (text; citation details from the DOI link) |
| S10 | Animation Mentor (Natasha Krinsky), "Tutorial: animate blinks and eye movement", 22 Sep 2025: https://www.animationmentor.com/blog/tutorial-animate-blinks-eye-movement/ | Blink frames; blinks with head turns; head follows gaze | verified |
| S11 | Live2D, CubismNativeFramework `src/Effect/CubismEyeBlink.cpp`, branch `develop` at `45de21229a9faab9675525bc59deddbe089b0e95`: https://github.com/Live2D/CubismNativeFramework ; manual: https://docs.live2d.com/en/cubism-sdk-manual/autoeyeblink | Default blink 0.10 / 0.05 / 0.15 s; random interval | verified (code) |
| S12 | Morr Meroz, "How to animate blinks and eye movement", Bloop Animation, 30 Jun 2013 (updated 2022): https://www.bloopanimation.com/blinking-animation/ | Blink frames; blink on head turns; eye darts 3 frames | verified |
| S13 | K.-A. Kwon, R. J. Shipley, M. Edirisinghe, D. G. Ezra, G. Rose, S. M. Best and R. E. Cameron, "High-speed camera characterization of voluntary eye blinking kinematics", *J. R. Soc. Interface*, 2013: https://discovery-pp.ucl.ac.uk/1396599/1/J._R._Soc._Interface-2013-Kwon-.pdf | Closing 76 ms, shut 58 ms, opening 438 ms | verified |
| S14 | VRM Consortium, VRM 1.0 specification, `VRMC_vrm-1.0/expressions.md`, commit `94e82dd346fa6cf0337c4421728640e5252dd38e`: https://github.com/vrm-c/vrm-specification | Expression presets; blink overrides (block, blend) and why | verified |
| S15 | C. Evinger, K. A. Manning, J. J. Pellegrini, M. A. Basso, A. S. Powers and P. A. Sibony, "Not looking while leaping: the linkage of blinking and saccadic gaze shifts", *Experimental Brain Research* 100(2):337-344, 1994: https://researchconnect.stonybrook.edu/en/publications/not-looking-while-leaping-the-linkage-of-blinking-and-saccadic-ga/ | Blinks with gaze shifts over 33° and head turns over 17° | verified (abstract) |
| S16 | VRM 1.0 specification, `VRMC_vrm-1.0/lookAt.md`, same commit as S14 | Range map example 90° → 10° | verified |
| S17 | Godot Engine, `doc/classes/LookAtModifier3D.xml` at tag `4.8-stable` (`6b1d9928daae3867beddb1110a99468b4b09cf34`): https://docs.godotengine.org/en/4.8/classes/class_lookatmodifier3d.html | Bone look-at helper: duration, limits, origin offset "such as the eyes" | verified (class reference source) |
| S18 | Gillen McAllister, "The story behind The Last of Us Part II's staggeringly realistic in-game character facial animation", PlayStation Blog, 28 Aug 2020 (quoting animator Keith Paciello): https://blog.playstation.com/2020/08/28/the-story-behind-the-last-of-us-part-iis-staggeringly-realistic-in-game-character-facial-animation/ | Gameplay face system, saccades on eye aim, melee sets | verified |
| S19 | Godot Engine, `doc/classes/Animation.xml` and `MeshInstance3D.xml` at tag `4.8-stable` | `TYPE_BLEND_SHAPE` tracks; `set_blend_shape_value` | verified |

**Earlier results used** (in this folder): A08 (hit-stop gap on the body, Sakurai's four frames), A10 (blink rates), B01 (Star Rail faces on bones, still in body clips), B02 (Genshin blend shapes), B05 (Wuthering Waves faces), B07 (CyberConnect2 swapped eyes and mouths), B08 (Arc System Works battle heads), B09 (Granblue faces by camera), B10 (finishing pose toward the camera), C01 (sword basic timing), C03 (hits snap in, no fade), C05 (Lemay's hold times, alive holds).

**Measurements** (scripts and outputs in `D02-scripts/`; Python, run with `python3 -I`):

| Code | What | Script → output |
|---|---|---|
| M1 | Welt's face library: per-frame bone movement by region for every clip; blink frames; hurt relax; lid pop sizes | `face_curves.py`, `dump_face.py` (+ `godot_res.py`, the Godot resource reader from B01) → `out/welt_face_curves.txt` |
| M2 | Star Rail face events in 142 heroes' animation-event files; photo emotions of 86 heroes | `tbgd_face_events.py` → `out/tbgd_face_events.txt` |
| M3 | Face bones and blend shapes in all 23 character models; Welt's eye bones, weights and sizes | `face_inventory.py`, `weights.py` → `out/face_inventory.json`, `out/welt_eye_weights.txt` |
| M4 | Size and side of every blend shape on Alice and Raiden Shogun | `morphs.py` → `out/alice_morphs.txt`, `out/raiden_shogun_morphs.txt` |
| M5 | Face bone tracks in Welt's imported Star Rail body clips (Skill01, Hit_L, Hit_H, Die, StandBy): 64 tracks, at most 0.13° of change | inline check with `godot_res.py` on `assets/characters/welt/welt_imported.res` |
| M6 | Face and part sizes in pixels for each shot | `screen_size.py` → `out/screen_size.txt` |

**Project files** (commit `d1637f9`, verified by reading):

| Code | File |
|---|---|
| P1 | `game/battle/combatant_view.gd` (`tick`, `freeze_body`, `play_hit`, `play_attack`, face calls) |
| P2 | `game/battle/battle.gd` (`_hit_effects`, `_hit_stop`) |
| P3 | `docs/pipeline/face-expressions.md`, `pipeline/welt/face_clips.json`, `assets/characters/welt/welt_face.res` |
| P4 | `content/presentation/feedback.tres`, `game/content_types/feedback_library.gd` |
| P5 | `game/battle/face_player.gd`, `game/content_types/face_set.gd`, `game/content_types/face_expressions.gd`, `content/presentation/face_expressions.tres` |
| P6 | `game/battle/head_look.gd`, `content/presentation/head_look.tres` |
| P7 | `content/presentation/face_cutin.tres`, `game/content_types/face_cutin.gd` |
| P8 | `content/presentation/battle_presentation.tres`, `content/presentation/camera/*.tres`, `content/presentation/camera/moves/victory_pose.tres` |
