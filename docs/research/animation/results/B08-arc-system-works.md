# B08: Character animation in Guilty Gear Xrd and Strive, Dragon Ball FighterZ (Arc System Works)

Researched and tested on 2026-12-23 against commit `4bae6cd`. All sources were opened on that date unless the line says otherwise. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** Arc System Works (ASW) games look hand-drawn because an animator places **every shown pose by hand** (no computer in-betweens), each pose is held for its own number of frames (mostly 1 to 9), the body is **bent, scaled and re-shaped for the one camera** that sees it, faces are re-arranged per shot, and nothing is simulated. The timing has a fixed shape: the shortest holds come right before contact, the longest hold sits on the peak just after it, the rest moves in steady threes, and a hit reaction jumps to its hurt pose on the very first frame.
2. **How sure:** sure about the method (the developers' own talk and interviews, 2014 to 2025). Fairly sure about the numbers inside the moves: they come from Strive's own move scripts, shared by a fan modder, and they match the published fan frame data (hurt reactions 12, 14, 16, 19 and 21 frames, exactly the stun times; attack start-up equal in 18 of 19 moves checked). Not sure how they look when carried into smooth 60-frame motion: nobody has watched that in Godot yet.
3. **Try first:** the ASW-timed hit reaction in section 5 (`B08HitLv3.json`, passes the recipe check with 0 warnings), together with A08's fix that shows the hurt pose *inside* the hit-stop. Both copy the one ASW habit that fits a smooth 60-frame game: the hurt pose is on screen on the contact frame.

**Marks.** **verified** = I read the original page, slides or file myself, or ran the measurement or calculation myself (then it says *measured* or *calculated*). The Japanese and English pages were read through a page reader; short Japanese quotes are given for the key claims. **reported** = someone else says so (a fan wiki, a mod, a journalist), or I read only a summary. **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** Stepped (held-frame) playback and why not to copy it: A07. Hit-stop numbers: `../../results/10-…`. The late flinch and its fix: A08. Clip joins and the clip switch fade: A09. Poses: A05. Granblue Fantasy Versus (also by ASW): B09. Hand-drawn effects and sakuga: B11. This report owns *what ASW does, the numbers inside its moves, and what a one-person Godot project can copy from it*.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Pose** (ASW calls it a *cell* or *sprite* in its scripts) | One complete body position that is shown for some frames |
| **Hold** | How many frames one pose stays on screen before the next one |
| **In-between** (interpolation) | Poses that the computer fills in between two key poses. ASW turned this off |
| **Limited animation** (リミテッドアニメ) | The Japanese TV-anime habit of fewer drawings, each held for a while, with sudden snaps. ASW also calls the timing コマ打ち (*koma-uchi*, "how many frames each drawing stays") |
| **Bone scaling** | Making a bone longer, shorter, fatter or thinner during a move (a fist grows in a punch). The project's recipes cannot do this yet |
| **Startup / active / recovery** | Fighting-game words: frames before an attack can hit, frames while it can hit, frames after it until the fighter can act again. On Dustloop, "startup" includes the first active frame [S18] |
| **Hitstun** | Frames the hit fighter cannot act. In ASW games the hurt clip lasts exactly this long |
| **Hit-stop** | The freeze of both fighters at contact (see `../../results/10-…`) |
| **Attack level** | Strive's strength rating of a hit, 0 to 4. It sets hit-stop and hitstun [S17] |
| **BBScript** | ASW's own move-script language. Each move is a list of `sprite: name, frames` lines plus "the hit starts here" and "recovery starts here" markers [S21][S22] |
| **Clip switch fade** | This game's fade that hides the jump when one clip replaces another (`pose_inertializer.gd`, A09) |
| **FOV** (field of view) | How wide the camera sees, in degrees. Godot measures it top to bottom; Unreal measures it side to side |
| **Perspective / parallel projection** | Perspective: far things look smaller, like a real camera. Parallel (orthographic): sizes do not change with distance |

### 2.2 What the developers say about the method

**F1. Every shown pose is set by hand; no in-betweens.** **verified**
- GDC 2015, Junya C. Motomura (lead modeler and technical artist): full animation with interpolated poses "didn't convey the sense that it was 2D", so they removed interpolation; every frame shown is a key pose, posed by the animator "like stop motion" [S1, slide 26].
- 4Gamer 2014, Hidehiko Sakamura (art director and chief animator): they first thinned smooth 60-frame curves; it looked like "コマ落ちした3Dグラフィックス" ("3D graphics dropping frames") and was dropped. The battle script sets "1つのポーズを何フレームで表示するか" (how many frames each pose shows) for every move, for example 2F, 3F, 3F, 1F, 1F, 2F, 2F, 3F, 4F [S2].
- CGWORLD 2025, Sakamura: ASW still keys every frame by hand, "全フレーム手打ち", aiming at "画としてのカッコ良さ" (looking cool as a picture), not at a correct 3D shape [S8]. This covers Strive. **verified**
- DBFZ 2017 interview: battle timing is tuned "技の発生や硬直時間に合わせて，バトル側のスクリプトを細かく調節" (by finely adjusting the battle script to the move's startup and recovery) [S9]. **verified**
- What stays smooth: **jump arcs, projectiles and input run at 60 a second**; only the poses are held [S2]. **verified**

**F2. Cutscenes run on a fixed 15 poses a second.** Xrd: "毎秒15コマを基本としています" [S2]. DBFZ: "毎秒一律15枚" [S9]. TV anime uses 8 to 12, so this is a little smoother. The cutscene engine was switched from seconds to frame counts so the camera and the body stay in step: "フレームベースでの再生へ変更している" [S4]. **verified**. Ultimates belong to the cinematic topics F01 to F05.

**F3. Many bones, heavy scaling, no physics.** **verified**
- About 500 bones per character on average [S1, slide 27]. 4Gamer gives Sol about 460, the most complex about 600, the head about 170 of which about 70 drive the face [S3].
- No cloth or hair simulation: it "doesn't capture anime-style movement" [S1, slide 27]. In Strive, director Akira Katano says hair and cloth sway came from dividing the models carefully, adding bones and "persistence" by the designers, i.e. by hand [S12]. **verified** (interview)
- Scale animation is used "a lot": for exaggeration, for hiding and showing parts, and for squash and stretch. The engine (Unreal Engine 3) could not do it, so programmers added it [S1, slide 27]. The lead programmer changed the engine so bones scale **per axis**; doing it with extra bones would have meant "ボーン数が4倍" (four times the bones) [S2].
- Concrete uses: the fist slightly bigger in punches ("拳を若干大きく表現します"), the leg longer in kicks [S2]; parts near the camera made bigger, far parts thinner and longer [S4]; when an arm thrusts toward the camera they **kept the lens and stretched the arm** ("カメラの画角は変えず") [S2].
- Fighters have big hands and feet and broad shoulders for play; in close-up cutscenes the rig sets the body back to natural proportions [S4]. **verified** (report of the talk)
- Each key pose also gets small mesh "imperfections" and the animator touches "every bone on screen" so the change between poses is not perfectly rigid [S1, slide 28]. In cutscenes they nudge limb thickness, length and hair a little on every pose to fake hand-drawn wobble: "1コマずつ体の太さ、長さ、髪の毛のゆれなどに微調整" [S4]. **verified**

**F4. Faces are arranged for the camera, not for 3D truth.** **verified**
- Eyes, nose and mouth are bone-driven and are moved per shot so they look like the drawings "カメラから見て" (from the camera); in orbiting shots they even move the nose "フレームごとに" (every frame) [S2].
- Battle faces are small on screen, so the battle head is a separate model with bigger features (Millia's eyes enlarged) [S3]. DBFZ uses one face model for all distances because Toriyama's designs read at any size, and spent the time matching the source instead [S9].
- Manga symbols (round eyes, anger marks) are swapped-in parts or textures; Millia's hair-blades are swapped prepared parts [S2]. Revelator added many "固有の表情パーツや小物パーツ" (own expression and prop parts) that animators place "like drawing" [S6]. Strive: each new character must bring "必ず新しい表現をひとつ" (at least one new expression) [S8]; Katano calls facial acting his favourite part and says Strive put several emotions into a single action for the first time [S12].
- Modelling side: ASW's own modelling seminar builds the three-quarter face first, pulls back the far eye's outer corner and the mouth corners, and prefers a face that holds up with little per-angle correction; it warns that rotating face bones also rotates edited normals and can dirty the shading [S16]. **verified** (slides)

**F5. Camera cheats.** **verified** unless marked
- Battle camera: side view that only slides; it moves freely only during supers and finishes: "必殺技などの演出のときだけカメラが動く" (DBFZ, Motomura) [S10]. A Strive stage artist: "you can only really slide from one side to the other" [S26] **reported**.
- **Mixed projection:** characters are drawn with about **30 % perspective and 70 % parallel** projection ("透視投影を3割程度，平行投影を7割程度"), sideways only, so fighters near the screen edges do not look fat and those in the middle thin [S2].
- **Depth push:** when two fighters overlap, the attacker's depth value only is moved about **1 m toward the camera** ("深度（＝Z）値だけを…約1メートルほどオフセット") so its arm is never swallowed by the target's body; for throws the push is tuned so the thrown fighter sits inside the arms [S2].
- Story mode fakes a lens: bones inside the room model shrink or stretch the walls per shot, so "キャラクターは狭い画角、背景は広角" (characters look telephoto, the background wide) [S6]. Foreground objects inside a cylinder around the cutscene camera are hidden automatically [S6]. Stage backgrounds use fighting-game fake perspective, with the horizon tilted [S6].
- A free-camera mod for Xrd resets the FOV to **54°** and calls it the default [S23]. **reported**: it is the mod's reset value and is not confirmed as the battle FOV. If it is, it is a side-to-side value (Unreal), about 32° top to bottom at 16:9 (**calculated**), close to this game's 34° (`battle_presentation.tres`, P1).

**F6. Light is set per character, not by the scene.** Each fighter carries its own light direction inside its shader ("キャラクターごとに，個別のベクトルパラメータを光源として"), tuned per motion; in cutscenes per frame [S3][S1, slide 19]. A fixed light keeps faces from going dark in a fair fight [S3]. Revelator added rim light and point lights that replace, not add to, the ambient light [S6]. Strive can override shading and light on single parts such as hands, legs and weapons, "even when that isn't physically accurate" [S11]. **verified**

**F7. Effects.** Most Xrd effects are 3D models; smoke is modelled frame by frame; Zato's melt swaps the body for an effect model halfway [S2]. **verified**. Strive's effect video (summarised by Game Makers): big effects sit **behind** the fighter so it stays readable, small sparks **in front** for depth; vertex-animation textures; hand-drawn animation added on top of cutscenes [S14]. **reported**

**F8. How DBFZ builds a move from the source.** Battle planners pick a panel and say "このコマのこの絵をモチーフにしてモーションを作ってください" (make the motion from this picture in this panel); since the panel often shows part of a body, the designers fill in the rest so the whole move looks cool [S9]. Supers go storyboard → rough assembly → approval → polish: "一度仮組みをして、それにオーケーが出れば作り込んでいく" [S10]. **verified**. This is the same job the project's small AI model does with a recipe: one reference image per key pose, the rest of the body filled in.

**F9. What Strive changed.** Strive aims for a "Guilty Gear" look rather than copying TV anime (Sakamura) [S11], keeps the toon shading with gradations stable in "outlandish poses" (Takashi Yamanaka) [S11], adds ambient light from the stage (Katano) [S12], and keeps the per-frame care of Xrd, which Katano says is hard to keep up as the team grows [S12]. Tools moved from Softimage to Maya [S8]. **verified**. I found **no developer statement of Strive's or DBFZ's battle hold lengths**; section 2.3 fills that gap from game scripts.

### 2.3 Inside the moves: Strive's own move scripts (measured)

A public GitHub repository of a fan mod, *Guilty Gear -Strive- Plus*, contains the decompiled BBScript of 20 Strive fighters (June 2022) [S21]. Each move lists its poses and holds. I parsed all 20 with my own script and measured them [M1–M5]. A `hit` or `recovery` marker takes effect from the first frame of the pose written just above it (community notes on the script engine [S22]). Script names: A = P, B = K, C = S, D = H, E = D (Dust).

**Check against the shipped game.** The mod changes some gameplay, so I compared 19 ground attacks of Nagoriyuki and Testament with Dustloop's frame data [S19][M11]: start-up is equal in **18 of 19** (Testament 2K is 7 in the script, 6 on Dustloop) and active frames in **8 of 8**. The poses listed after the active frames run longer than Dustloop's recovery (Nagoriyuki 5P: 18 listed vs 9 recovery), because the fighter can act before the settling poses end. So the numbers below are close to the real game. **reported** (fan dump), checked against **reported** (fan wiki).

**Hurt reactions are untouched and match the shipped game.** The standing hurt clips for the five strengths list **12, 14, 16, 19 and 21 frames** in all 20 fighters [M3]. Dustloop's standing hitstun for attack levels 0 to 4 is 12, 14, 16, 19, 21 [S17]. Exact match, so here the dump shows the real game. **verified** (measured) + **reported** (Dustloop)

| Kind of move (20 fighters) | Median hold | Poses a second | Share of 1-2 frame holds | Notes [M2][M4] |
|---|---|---|---|---|
| Ground attacks, wind-up (before contact) | 2 | ~29 | 75 % | Shortest holds of all |
| Ground attacks, active frames | 2 | ~23 | 52 % | |
| Ground attacks, after the active frames | 3 | ~20 | 27 % | Steady threes |
| Whole ground attack | – | 22.5 median (14.7 to 32.5) | – | 117 moves with both markers |
| Hurt reactions | 2 | ~24 | 69 % | First pose always 1 frame (100 of 100) |
| Knockdown and getting up | 3 | ~20 | 26 % | |
| Dashes, landings | 3 | ~20 | 13 % | Dash-stop: 14 poses × 3 frames |
| Entrance | 4 | ~13 | 1 % | Last pose held until the game moves on (20 of 80 states) |
| Win poses | 5 | ~13 | 5 % | Last pose held until the round ends (32 of 40) |
| Defeat | 4 | ~14 | 5 % | Last pose held (14 of 20) |
| Idle loop | 5.4 frames a pose (4.1 to 7.7) | ~11 | – | Loop 127 to 397 frames (Faust 1007); median about 208 (3.5 s) |

Other patterns [M2][M5]:
- **The quickest pose is one of the last two before contact** in 82 % of ground attacks with three or more wind-up poses (47 of 57). Ky's far slash: 2, 4, 4, **1**, then the contact pose on frame 12. This matches Xrd's 2, 3, 3, 1, 1, ... example [S2]. **verified** (measured)
- **The longest hold comes just after contact:** a median of one pose after the first hitting pose [M2]. Sol's rising uppercut: 4, 4, then the hit pose 3, 3, **8**, then twos while he falls [M5].
- **A throw holds the arm out.** Ky's projectile: 3, 3, then the projectile is created at the start of the third pose (frame 7), a **1-frame** snap pose on frame 10, then 6, 6, 6, 6, 7 frames of held follow-through [M5]. The projectile's own start-up lives in its own script, not read here.
- **Idle fidget:** 19 of 20 idles replay the loop with 80 % chance after each cycle; otherwise (when a flag allows) a longer fidget plays (Sol's: 20 poses, 133 frames) [M5]. The flag's meaning is not documented; a counter set to 600 frames sits right before it (**guess**: a 10-second cooldown).
- **Two first hurt poses:** every hurt clip picks one of two first poses by a counter (`cmnDamageCellDiffLand`), so repeated hits do not show the same frame [M3]. **reported** (meaning of the counter not documented)
- **During hit-stop the pose does not advance.** The engine notes for Xrd's script: the pose counter advances "only when not in hitstop" [S22]. So the hurt clip's first pose (the 1-frame one) is what the player sees through the whole freeze. **reported** (community reverse-engineering notes)
- **Air poses are held while the body travels smoothly.** Sol's back-dash: 2, 4, 5, then one pose held up to 60 frames until landing [M5]; the position keeps updating every frame [S2].

### 2.4 Hurt-reaction template (Strive, all 20 fighters)

Every fighter uses the same hold list for each strength (only the drawings differ) [M3]:

| Script level (attack level) | Holds, in frames | Listed total | Hit-stop before it [S17] |
|---|---|---|---|
| Lv1 (0) | 1, 4, 3, 2, 2 | 12 | 11 |
| Lv2 (1) | 1, 3, 5, 3, 2 | 14 | 12 |
| Lv3 (2) | 1, 2, 4, 3, 2, 2, 2 | 16 | 13 |
| Lv4 (3) | 1, 2, 2, 4, 2, 2, 2, 2, 2 | 19 | 14 |
| Lv5 (4) | 1, 3, 6, 3, 2, 2, 2, 2 | 21 | 15 |

(Sol's Lv2 is 1, 3, 4, 2, 2, 2.) Read it as: **snap to the contact pose in 1 frame** (shown through the freeze), **reach the biggest pose 1 to 5 frames later and hold it 4 to 6 frames**, then come back in twos. Stronger hits add poses at the end, not a longer snap. **verified** (measured)

### 2.5 What this project already does, and where ASW differs

- **Our bodies are smooth; theirs are stepped.** A07 tested thinning our clips and recommends staying smooth. ASW itself says thinning smooth curves looks broken [S2]. So copy ASW's **timing shape**, not its stepped playback. **verified** (both sources)
- **Recipes can now ease per key.** The brief says recipes "cannot set easing per key". That is out of date: `pose_lib.gd` and `docs/pipeline/authoring-animations.md` support `"interp": "eased"` with `snap`, `in`, `out`, `inout`, `over` and `hold` per key (P5). `snap` covers about 80 % of the move in the first quarter of the time. This is how a smooth recipe gets ASW's crisp pose changes. **verified** (read the code)
- **The hurt pose arrives late.** In this game the victim's hit clip is switched on during the hit-stop, but neither the clip nor the skeleton advances until the freeze ends, so the old pose stays on screen; then the clip switch fade slides into the new one (P3). My calculation of the fade formula [M6]: for a 0.2 m pose gap the new pose is 19 % shown on frame 1 and 80 % on frame 6; for 0.5 m, 12 % and frame 10. With light hit-stop (6 frames at 60) and heavy (12), the hurt pose shows about 12 and 19 to 22 frames after contact. In Strive it shows on the contact frame. A08 found the same and gives the fix (its rules 13 and 15). ASW's scripts are the strongest evidence for that fix. **verified** (code read and calculated, not watched)
- **The mixed projection is not worth building here.** With our battle camera (P1), an upright 0.8 m wide fighter looks at most **8.3 % wider** than at screen centre (left hero slot) and about 3 % or less in every other slot; ASW's 30/70 mix would cut 8.3 % to roughly 2.5 % (straight-line estimate) [M7]. Godot's camera has perspective, orthogonal and frustum modes but no blend, so the mix would need a custom vertex shader on every mesh. Skip it. **verified** (calculated), **guess** that 8 % is not noticed and for the 2.5 %
- **The depth push is cheap here.** `toon_outline.gdshader` already writes `POSITION` itself and already detects the shadow pass (P4). A depth-only push keeps the screen position exactly and only changes the depth test; my check over 4,000 random vertices found no change in screen position (error 1e-16) and an arm tip 0.5 m inside the target drawn in front with a 1 m push, for both normal and reversed depth [M8]. **verified** (calculated), not run in Godot
- **Bone scaling in Godot has a catch.** Godot bones inherit their parent's scale. Stretching the forearm 20 % along its length also stretches the hand 20 %; counter-scaling the hand fixes it only while the wrist is straight; at a 45° wrist the hand ends up 14 % long one way, 12 % short the other and skewed by 10° [M9]. ASW's custom per-axis scaling and Softimage rig avoided this; Godot does not. Uniform scale of an end bone (a fist) has no such problem. **verified** (calculated on Godot's documented pose model), not run in Godot

## 3. Rules table

Frames at 60 a second. "Recipe" = the project's JSON key-pose files.

| Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| R1. Keep bodies smooth (a new pose every frame). Copy ASW's timing, not its stepped playback | Do not thin clips to twos or threes | All | Script: no stepped tracks; A07 | S1, S2, A07 | verified (ASW's own warning) |
| R2. Make the hurt pose visible on the contact frame and through the hit-stop | Shown 0 frames after contact (Strive); today about 12 (light) and 19 to 22 (heavy) frames late | Every hit reaction | Eye: step a capture frame by frame; pose during the freeze is hurt, not idle. Fix in A08 rules 13 and 15 | M3, S22, M6, A08 | verified (Strive), calculated (ours) |
| R3. Shape a hit reaction like Strive: contact pose at frame 0, biggest pose by frame 3, hold it about 4 frames, then return | Keys at frames 0, 3, 7, 10, 14, 20, end 36; shares of the peak 0.65, 0.9, 0.85, 0.63, 0.36, 0.13, 0 | Light and heavy hit | Script: `lint_recipe.py --moment light_hit` must PASS; section 5 | M3 | verified for Strive's holds; guess for our end length |
| R4. Make stronger hits longer by adding return poses at the end, not by slowing the snap | Strive: 12, 14, 16, 19, 21 frames for 5 strengths; first pose always 1 frame | Hit reactions by strength | Script: compare clip lengths by tier | M3, S17 | verified; guess that it transfers |
| R5. Keep Star Rail's longer returns in turn-based battle | Star Rail light hit 62 to 98 frames, heavy 122 to 137 (B01). Strive's 12 to 21 exist only so the target can act again | Hit reactions | Eye | B01, S17 | guess for the choice |
| R6. Give two first hurt poses and alternate them on repeated hits | Two versions of the first pose | Multi-hit moves, combos | Eye: two hits in a row do not show the same frame | M3 | reported |
| R7. Put the quickest change right before contact | One of the last two poses before the hit changes fastest in 82 % of Strive attacks; in a recipe, the smallest key gap is the one into the contact key, with `snap` | Basic attacks, skills | Script: key spacing before the hit mark is the smallest in the move | M2, S2 | verified (measured); guess for recipes |
| R8. Hold the pose just after contact longest | Strive: longest hold a median of one pose after the first hitting pose; 4 to 8 frames | Attacks, uppercuts | Script: longest near-still stretch starts within about 6 frames after the hit mark; A03's held pose | M2, M5 | verified (measured) |
| R9. After a throw or cast, hold the extended arm | Ky: 3, 3, projectile made, 3, **1**, then 6, 6, 6, 6, 7 frames | Ranged and magic casts | Eye: arm near-still for about 30 frames after the release | M5 | verified (measured) for Ky; guess for magic |
| R10. Pace slow showcase moves at about half the pose rate of attacks | Win, entrance, defeat: median hold 4 to 5 (about 13 poses a second) vs attacks 22.5 | Entrance, victory, defeat | Count keys per second in the recipe | M4 | verified (measured); guess for recipes |
| R11. End victory, entrance and defeat on one pose held until the game moves on | 32 of 40 Strive win states, 20 of 80 entrance, 14 of 20 defeat | Victory, entrance, defeat | Recipe: `hold_end` true for defeat (lint already asks) | M4 | verified (measured) |
| R12. Add a rare idle fidget after a full loop, not inside it | Strive: 80 % replay, else a longer fidget (Sol's 133 frames) | Idle | Eye: the fidget never cuts a breath | M5 | verified for Strive; guess for us |
| R13. Keep travel smooth even when a pose is held | Jumps and projectiles at 60 a second; Sol's air pose held up to 60 frames while he moves | Dashes, lunges, jumps | Eye: the fighter never hops across the floor | S2, M5, A07 R8 | verified |
| R14. Build each move from one reference picture per key pose; fill in the body yourself | One panel or frame per key; the rest of the body made to look cool | Every new recipe | Eye: each key pose matches its reference from the battle camera | S9 | verified (DBFZ's method) |
| R15. Judge every pose from the battle camera only | "カメラから見てイメージどおり" | All | Eye: battle-camera strip, never a free 3D view | S2, S1 | verified |
| R16. Exaggerate toward the camera instead of widening the lens | Keep `camera_fov` 34; stretch the near limb, enlarge the near fist | Punches, thrusts, kicks | Eye | S2, S4 | verified for ASW; guess for us |
| R17. If bone scaling is added to recipes, scale end bones uniformly and stretch only straight limbs | Uniform fist scale is safe; a 20 % forearm stretch with a 45° wrist skews the hand by 10° | Punches, kicks (when the tool exists) | Script: `bone_stretch.py`; eye on the hand | M9, S2 | calculated; amounts are a guess (ASW gives none) |
| R18. Use a depth-only push so the attacker's weapon is never swallowed by the target | Push about 1 m toward the camera, depth only, only during contact; skip it in the shadow pass | Melee hits where bodies overlap | Script: `depth_bias.py`; eye: blade drawn over the target's chest | S2, M8, P4 | verified (ASW), calculated (shader maths), not run |
| R19. Do not build the mixed projection | Edge stretch at most 8.3 % in our camera | Battle camera | Script: `edge_widen.py` after any camera change | M7, S2 | calculated; guess that it is unseen |
| R20. Give each fighter its own fixed light direction in battle | Light does not change with the fighter's place on the stage | Battle look | Eye: faces never go dark when a fighter moves | S3, S1 | verified for ASW; see `../../results/06-…` for ours |
| R21. Hair and cloth: if springs look floaty on a move, key them by hand for that move | ASW uses no simulation; Strive adds bones and keys them | Showcase moves, ultimates | Eye | S1, S12, A06 | verified for ASW; guess for us |
| R22. Put large effects behind the fighter and small sparks in front | Big area effects behind, sparks in front | Skills, hits | Eye: the body stays readable | S14 | reported |
| R23. Cutscenes and ultimates: think in 15 poses a second | 15 a second, frame-based playback in step with the camera | Ultimates only (cinematic skill) | – | S2, S9, S4 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Hits feel weightless; the target stands still in its idle during the freeze | The hurt clip only starts moving after the hit-stop, then fades in (P3) | R2: show the hurt pose inside the freeze (A08 rule 13); R3 shape |
| A hit reaction feels mushy | Smooth `inout` or `cubic` into the first pose; peak too late | R3: contact pose on frame 0, peak by frame 3 with `snap` |
| Combos show the same hurt frame again and again | One first pose for every hit | R6: alternate two first poses |
| The strike has no snap | Even key spacing, or the fast change is far from contact | R7: shortest key gap right before contact, `snap` ease |
| The pose after the strike does not read | No hold at the peak | R8: hold 4 to 8 frames near-still |
| A cast looks like a wave of the hand | Projectile spawns while the arm is still moving | R9: spawn on the extended-arm key, then hold |
| Victory or entrance looks rushed | Attack-speed key spacing | R10, R11: slower poses, end on a held pose |
| The fighter hops across the floor | Body travel held with the pose | R13: hold rotations only, travel smooth |
| The blade disappears inside the target | Depth test against the target's body | R18 depth push, or move the contact pose |
| A stretched arm makes the hand look warped | Non-uniform parent scale inherited by the hand | R17: uniform end-bone scale; straight wrist when stretching |
| A pose looks good in the editor but wrong in the battle | Judged from a free 3D view | R15: judge from the battle camera |
| Stepped test move looks like lag | Smooth curves thinned by script | R1, A07 |

## 5. Worked examples

### 5.1 Five Strive moves frame by frame (from the scripts) [M5]

Frame = first frame the pose is shown. **Bold** = contact or release.

| Move | Poses (frame shown × frames held) | Shape |
|---|---|---|
| **Idle**, Sol | 12 poses × 9 frames = 108-frame loop; fidget after a loop: 5, 6, 9, 9, 3, 4, 5, 6, 6, 7, 7, 6, 9, 6, 6, 11, 6, 12, 5, 5 | Slow, even; the fidget varies its holds |
| **Basic attack**, Ky far slash (sword) | 1×2, 3×4, 7×4, 11×**1**, **12×3 (hit starts)**, 15×3, 18×4, 22×3, 25×3, 28×3, 31×2, 33×2 (34 frames) | 1-frame pose right before contact, then steady threes |
| **Skill**, Ky projectile (Stun Edge) | 1×3, 4×3 (swing sound), **7×3 (projectile created)**, 10×**1**, 11×6, 17×6, 23×6, 29×6, 35×7, 42×5 … (80 frames) | 1-frame snap, long held follow-through |
| **Hit reaction**, any fighter, level 3 | **1×1 (shown through the 13-frame hit-stop)**, 2×2, 4×4, 8×3, 11×2, 13×2, 15×2 (16 frames) | Snap, peak hold, twos back |
| **Return**, Sol dash stop | 14 poses × 3 frames (42 frames); landing 3, 3, 3 | Steady threes |

### 5.2 The hit reaction as a smooth recipe for this game

`B08-scripts/B08HitLv3.json` is the project's own `tools/anim/recipes/Hit.json` (same poses) retimed to the Strive level-3 rhythm by `B08-scripts/make_hit.py`. Its first key is the peak pose of `Hit.json`; its last key is where `Hit.json` settles. Shares are of the peak pose.

| Key | Frame (time) | Share of peak | Ease into it | Strive pose it stands for |
|---|---|---|---|---|
| Contact pose | 0 (0.0 s) | 0.65 | – (clip starts here) | Pose 1, held 1 frame, frozen in hit-stop |
| Peak | 3 (0.05 s) | 0.90 | `snap` | Pose 3 (the 4-frame hold) |
| Peak held | 7 (0.117 s) | 0.85 | `out` | End of that hold |
| Coming back | 10 (0.167 s) | 0.63 | `inout` | Pose 4 |
| | 14 (0.233 s) | 0.36 | `inout` | Poses 5 to 7 |
| Settling | 20 (0.333 s) | 0.13 | `inout` | – (longer for turn-based, R5) |
| Rest | 36 (0.6 s) | 0 | `inout` | – |

Lint result [M10]: `PASS 0 FAIL, 0 WARN` for both `--moment light_hit` and `--moment heavy_hit` (one NOTE: all parts keyed together; offset the head by 1 to 2 frames as in A06 if it looks stiff). The original `Hit.json` gets 2 warnings (no eases; back lean 27° over the 25° limit); the shares above keep the lean at 24°. **Not watched in Godot.** It only looks right with R2 in place: today the game would start it after the freeze.

## 6. What is unknown or disputed

- **Strive's hold lengths in today's game.** The lists come from a 2022 mod dump; they match Dustloop where checked (2.3), but later patches or the mod may have changed single moves. No DBFZ scripts were found at all; DBFZ facts here come from interviews only.
- **The Xrd and DBFZ battle FOV.** No developer number. The 54° is a mod's reset value [S23].
- **Hands.** No source describes swapped hand models or finger posing at ASW. The only hand facts are the enlarged fists in punches and the big hands of the battle proportions (F3).
- **How ASW sets the light per motion** in battle in practice (per move or per pose): only "per motion" is stated [S3].
- **Disputed: stretch rigs.** The GDC talk calls scale animation "totally worth it" [S1], while ASW's later modelling seminar says body *proportions* should come from the mesh and plain bone turns, not special stretch rigs [S16]. Both can be true: proportions from the model, exaggeration from scaling in the animation.
- **Disputed: fade into hits.** A08 asks for a shorter fade into hit clips; A09 keeps the fade. Strive's scripts support "hurt pose at contact", which both accept; the fade length is still open.
- **Could not be opened here:** the CEDEC 2015 slides (login needed on CEDiL [S5]); the New Frame Plus video and its subtitles (A07 read them; here only the Kotaku write-up [S24]); ASW's Strive effect video itself (only a summary [S14]); Dustloop pages other than those listed (blocked to the page reader).
- **Not run in Godot:** the depth push, the bone stretch and the recipe. All three need a capture from the battle camera before the owner judges them.

## 7. Sources

Developer talks, interviews and documents (all opened 2026-12-23 through a page reader; some pages came from the reader's stored copy, fetched 2026-12-19 to 2026-12-23):

| Code | Source | Used for | Mark |
|---|---|---|---|
| S1 | Junya C. Motomura (ASW), "GuiltyGearXrd's Art Style: The X Factor Between 2D and 3D", GDC 2015 slides with notes: https://media.gdcvault.com/gdc2015/presentations/Motomura_Junya_GuiltyGearXrd.pdf (slides 6, 19, 20, 26-28, 30) | F1, F3, F4, F6 | verified |
| S2 | Zenji Nishikawa, 4Gamer, Guilty Gear Xrd graphics part 2, July 2014 (Japanese): https://www.4gamer.net/games/216/G021678/20140714079/ | F1-F5, F7 | verified |
| S3 | 4Gamer, part 1, July 2014 (Japanese): https://www.4gamer.net/games/216/G021678/20140703095/ | F3, F4, F6 | verified |
| S4 | Famitsu, Sakamura at CEDEC 2015, 27 Aug 2015 (Japanese): https://www.famitsu.com/news/201508/27087024.html | F2, F3 | verified (report of a talk) |
| S5 | CEDiL, CEDEC 2015 session "GUILTY GEAR Xrd におけるリアルタイム・リミテッドアニメーション": https://cedil.cesa.or.jp/cedil_sessions/view/1384 | 6 | verified (abstract only) |
| S6 | CGWORLD, Guilty Gear Xrd -REVELATOR- visuals, July 2016 (Japanese): https://cgworld.jp/feature/201607-cgw215t2-guilty.html | F4, F5, F6 | verified |
| S7 | CGWORLD, CEDEC 2016 cel-look report (Motomura on shadow control): https://cgworld.jp/article/201609-cedec-cell.html | background | verified |
| S8 | CGWORLD, ASW feature, Aug 2025 (Japanese): https://cgworld.jp/special-feature/202508-asw.html | F1, F4, F9 | verified |
| S9 | 4Gamer, DBFZ developer interview, 11 Dec 2017 (Japanese): https://www.4gamer.net/games/384/G038402/20171211079/ | F1, F2, F4, F8 | verified |
| S10 | Famitsu, DBFZ creator interview, Aug 2017 (Japanese): https://www.famitsu.com/news/201708/10139088.html | F5, F8 | verified |
| S11 | Unreal Engine, "How Guilty Gear -Strive- hits an ultra combo…": https://www.unrealengine.com/developer-interviews/how-guilty-gear--strive--hits-an-ultra-combo-with-groundbreaking-visuals-and-gameplay | F6, F9 | verified |
| S12 | Inven Global, interview with Akira Katano, 10 June 2021: https://www.invenglobal.com/lol/articles/14229/exclusive-a-glance-into-guilty-gear-strives-art-with-director-akira-katano | F3, F4, F9 | verified |
| S13 | 4Gamer, Strive opening movie and story mode interview, 19 Aug 2021 (Japanese): https://www.4gamer.net/games/527/G052700/20210819060/ | background (no animation numbers) | verified |
| S14 | Game Makers, summary of ASW's video on Strive effects, 10 Oct 2025 (Japanese): https://gamemakers.jp/article/2025_10_10_120081/ | F7 | reported |
| S15 | ASW seminar slides, skinning tips for Xrd models, 2019 (Japanese): https://slideshare.net/ASW_Yokohama/guilty-gear-xrd-tips-208013275 | twist bones (20/50/80 %), joint layouts | verified |
| S16 | ASW seminar slides, anime-style character modelling tips, 2018 (Japanese): https://www.slideshare.net/slideshow/guilty-gear-xrdtips-124324946/124324946 | F4, section 6 | verified |

Fan data, community tools and press:

| Code | Source | Used for | Mark |
|---|---|---|---|
| S17 | Dustloop, Strive attack attributes (stored copy, date unknown): https://dustloop.com/w/GGST/Attack_Attributes | 2.3, 2.4 | reported (fan wiki) |
| S18 | Dustloop, Strive frame-data glossary: https://dustloop.com/w/Template:FrameDataGlossary-GGST | 2.1 | reported |
| S19 | Dustloop, Strive Nagoriyuki and Testament frame data: https://dustloop.com/w/GGST/Nagoriyuki/Frame_Data , https://www.dustloop.com/w/GGST/Testament/Frame_Data | 2.3 check | reported |
| S20 | Dustloop, DBFZ Trunks frame data: https://www.dustloop.com/w/DBFZ/Trunks/Frame_Data | background (DBFZ light 6, heavy 13 startup) | reported |
| S21 | WistfulHopes, *Guilty Gear -Strive- Plus* scripts, commit 065ed98 (25 June 2022): https://github.com/WistfulHopes/Guilty-Gear-Strive-Plus | M1-M5 | reported (fan-mod dump of game scripts) |
| S22 | super-continent, `bbscript` parser and notes, commit dc4127b: https://github.com/super-continent/bbscript (`static_db/ggrev2.ron`, `ggst.ron`, `dbfz.ron`) | 2.3 (sprite holds, no advance in hit-stop) | reported |
| S23 | kkots, `ggxrd_freecam`, commit 1ea0e82 (`Camera.cpp`, README): https://github.com/kkots/ggxrd_freecam | F5 FOV | reported |
| S24 | Kotaku on the New Frame Plus video, 2019: https://kotaku.com/breaking-down-the-animation-of-guilty-gear-and-dragonba-1836849279 | background | reported |
| S25 | GameStar on DBFZ's art style: https://www.gamestar.de/artikel/dragon-ball-fighterz,3325366.html | background (journalist's explanation, not used for rules) | reported |
| S26 | Dexerto, Strive artists, 25 July 2024: https://dexerto.com/gaming/guilty-gear-strive-artists-explain-biggest-challenges-bringing-fighting-games-to-life-2839342 | F5 | reported |

This project's files (commit `4bae6cd`, verified): P1 `content/presentation/battle_presentation.tres`; P2 `content/animation_map/motion_smoothing.tres`, `game/content_types/motion_smoothing.gd`; P3 `game/battle/pose_inertializer.gd`, `game/battle/combatant_view.gd` (`tick`, `freeze_body`, `play_hit`), `game/battle/battle.gd` (`_damage_feedback`, `_hit_stop`), `content/presentation/feedback.tres`; P4 `game/battle/toon_outline.gdshader`; P5 `tools/anim/pose_lib.gd`, `docs/pipeline/authoring-animations.md`; P6 `tools/anim/lint_recipe.py`, `tools/anim/recipes/Hit.json`.

My measurements and tests (scripts in `B08-scripts/`; run with `python3 -I`; the Strive scripts are not copied here, clone S21 and pass its folder):

| Code | What | Script |
|---|---|---|
| M1 | Parser for the BBScript dump | `bbs.py` |
| M2 | Holds by phase in 117 ground attacks; poses a second | `stats2.py` |
| M3 | Hurt-reaction hold lists in 20 fighters | `hitreact.py` |
| M4 | Holds in entrances, wins, defeats, knockdowns, guards, dashes | `stats3.py` |
| M5 | Single moves frame by frame (idle, slashes, Stun Edge, dashes) | `seq.py` |
| M6 | Our clip switch fade: share of the new pose per frame | `switch_fade.py` |
| M7 | Edge stretch in our battle camera | `edge_widen.py` |
| M8 | Depth-only push in a vertex shader | `depth_bias.py` |
| M9 | Bone stretch and the hand under Godot's pose model | `bone_stretch.py` |
| M10 | Retimed hit recipe and its lint result | `make_hit.py`, `B08HitLv3.json` |
| M11 | Script start-up and active frames vs Dustloop | `check_dustloop.py` |

**Searched with nothing usable:** a DBFZ or Strive developer talk at GDC, CEDEC or Unreal Fest on battle animation (English and Japanese); public DBFZ move scripts; a Dustloop or wiki page stating Strive's battle frame rate; GAME Watch's Strive preview (the reporter's own impressions).

**Related topics:** B09 (Granblue Versus, the same studio; its open question on holds per pose is partly answered by section 2.3 for Strive), B11 (effects), A03 (frame counts and holds), A04 (speed and smears), A05 (poses), A06 (overlap and settle), A07 (stepped style), A08 (late flinch), A09 (clip joins), A10 (idle), C01 to C03 (moves and hit reactions), D02 (faces), F01 to F05 (ultimates and cutscenes).
