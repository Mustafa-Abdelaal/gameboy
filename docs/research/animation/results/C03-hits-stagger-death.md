# C03: Hit reactions, stagger, knockdown and death

Researched and tested on 2026-12-23 against commit `1d8dccb`. Outside sources were opened on that date. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** every reaction snaps in on frame 1 and differs from the others in three ways only: **how far** the body travels, **how low** it goes and **how long** it stays there. Pick one of six reactions from the hit's strength and the target's state: shake only, light hit, heavy hit, block, stagger (start, loop, recover) and defeat. Star Rail builds its long states the same way every time: a one-frame snap into a hurt pose, a small rebound, a slow sag into a slumped pose, then a still loop. Its heroes die in five beats: struck (frames 0 to 10), hang on (about 30 frames), collapse onto **one knee** (15 to 24 frames), fold forward (about 10 frames), hold.
2. **How sure:** sure about what the game does (read in the code) and about the Star Rail clips (measured: 6 heroes and 3 enemies, 57 clips). Sure that developers sort reactions into the same few kinds and want no fade into them (several sources agree). **Not sure** about block numbers (only fighting-game data exists, and this game has no block yet) or about any knockdown for a fighter that gets up again: Star Rail has none, and no source gives one for a turn-based game.
3. **Try first:** give the skins a "hit while down" clip. Today a staggered unit that is hit plays its normal **standing** light-hit clip, whose first frame is **67 to 121°** away from the slumped pose (largest bone), so the body stands up through the fade and slumps again. Star Rail ships a clip for exactly this (`Ani_Hit_Stun`, `Ani_Hit_Break`), and in 7 of 9 models it starts and ends within **1.3°** of the stagger loop. It needs a new `stagger_hit` moment in `skin_data.gd` and one line in `play_hit` (about an hour).

**Marks.** **verified** = I read the original page, file or code, or measured it myself (then it says *measured*). **reported** = someone else says so (a translation, a wiki, a press summary). **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** The single light or heavy hit, the freeze, the shake, the squash and the push-back: **A08** (read it first; this report does not repeat it). Joining clips: A09. Defeat as a showcase pose and the breathing hold after it: C05. This report owns the choice between reactions, blocks, direction, the stagger state, knockdown and the fall itself.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Reaction** | Any clip the target plays because it was hit |
| **Tier** | The game's strength class for a hit. Two exist: the *hit tier* from `hit_tiers.tres` (flinch, light, medium, heavy, launch) and the *feedback tier* (light, heavy, critical, kill, ultimate) |
| **Poise** | A number on each fighter. A hit's *impact* minus the target's *poise* picks the hit tier. Genshin and many action games use the same idea |
| **Stagger** | A long helpless state: the fighter is down until something ends it. In this game: a broken boss charge, or a unit whose toughness layers are all broken. Star Rail calls its version *Weakness Break* |
| **Stagger start / loop / recover** | The three clips of a stagger: going down, staying down (repeats), getting back up |
| **Slumped pose** | The pose the stagger loop holds: knees bent, chest and head hanging forward, arms loose |
| **Hit while down** | A reaction played *from* the slumped pose that ends back in it |
| **Block** | The target defends: it takes the blow on a guard and is pushed, but does not flinch |
| **Knockdown** | The fighter falls to the ground and later gets up |
| **Launch** | The fighter is thrown up or away |
| **Defeat** | The clip played when HP reaches 0. The game then dissolves an enemy or hides a hero |
| **Beat** | One stage of a move that the eye can name: struck, hang on, collapse, fold, hold |
| **Fade** | The game's blend from the old clip into the new one (at least 6 frames today) |
| **Snap** | A key reached in 1 to 4 frames with no ease-in |
| **Recipe** | A small JSON file of key poses that the project turns into a clip |
| **Lint** | `tools/anim/lint_recipe.py`, the project's recipe check |

### 2.2 What the game already does (do not build it again)

All **verified** by reading the code at `1d8dccb` [P1]–[P6]. I did not run the game.

| Part | What happens now |
|---|---|
| Which hit clip | A side or back blow plays `hit_left`, `hit_right` or `hit_back` when the skin has them. Otherwise the light feedback tier plays `light_hit` and every other tier (heavy, critical, kill, ultimate) plays `heavy_hit` [P1] |
| Hit tier | `impact - poise` picks flinch, light, medium, heavy or launch (`hit_tiers.tres`: 0, 8, 20, 35, 55). Tier 3 (heavy) and up counts as the heavy feedback tier. **Flinch still plays the full light-hit clip** [P2] |
| Stagger | A broken boss charge or broken toughness layers call `begin_stagger()`: `stagger_start` once, then `stagger_loop` until `end_stagger()`, then `stagger_recover`, then the idle. A broken boss also rocks 9° side to side, 5 swings of 0.14 s [P1][P3] |
| Hit while down | The body still shakes and flashes. During `stagger_start` no new clip plays. After it, the tier is forced to light and the **standing** light-hit clip plays, then the loop is queued again [P1] |
| Death | `defeat_heavy` when a heavy move or an ultimate kills and the skin has one; else the map's `death` rule (two enemies fly with `Ani_Die_Fly` at hit tier 3+); else the skin's defeat clip. The hold is the clip length (at least 0.6 s), then an enemy dissolves over 0.7 s and the body is hidden. A skin's `defeat_drop` lowers a body whose clip ends in the air [P1][P4] |
| Block | No block exists in the rules. Two models carry guard clips (`gintoki`: `Set_Block`, `HSR_Guard_Push`; `raiden_mei`: `Set_Block`) [P5] |
| Revive, `Ani_Die_Loop` | In the files but nothing plays them [P1] |

### 2.3 Developers sort reactions into the same few kinds

- A God of War combat designer's blog (Combat Recall) lists the kinds a combat system needs: a **standard hit** (the most common, "low frame count (10-25)", little built-in travel, needs the most variety), a **stagger or stumble** ("double or triple" the standard hit's frames, for stronger attacks), a **flyback** (pushes the enemy away, ends a combo), a **launch**, a **crumple or stun loop** ("extremely long ... possibly indefinite") and a **knockdown**. Direction: "snapping the character's facing to match the hit location on impact". Blend: "a standard blend time of anywhere from 3-6 frames ... will cause the hit reaction to feel sluggish and soft". First frame: if it "does not appear extremely different than the initial pose, it will also feel soft or weak" [S1]. **verified** (I read the post; the author is named as Vince Napoli only in a Chinese translation [S2], **reported**)
- Genshin: no reaction, shake, light, heavy, heavy pushed further, airborne, chosen by poise (B02). **reported**
- Punishing: Gray Raven: light left, light right, heavy left, heavy right, knock-up, knock-down, suppress; knocks are kept for the last hit of a chain; every reaction cuts in with a **3-frame** fade (B06). **verified** (game data, in B06)
- Sakurai (Smash Bros.): nine hurt animations per character, sorted by "a little damage, some damage, or a lot of damage", plus knockback; "the damaged pose ... noticeably different than the standby pose" [S4][S5]. **reported** (press summaries)
- PlatinumGames, CEDEC 2017: several damage motions are needed by the amount of damage, and the heavy-damage motion tells the player "this I can win" [S8]. **reported** (event report)
- A Chinese indie developer's design note: hurt1 (bent back), hurt2 (knocked down), hurt3 (sent flying); a ground-slam always knocks down; a giant monster's hurt3 can be just "a pause" [S7]. **reported**

**What it means.** Six reactions cover a turn-based battle: shake only, light, heavy, block, stagger and defeat. Knockdown and launch matter only if the game lets a fighter get up again (2.9). The game's five hit tiers already map onto them (rule 1).

### 2.4 Light, heavy, critical

A08 covers these in full: jolt by frame 4, light vs heavy travel (hips 0.07 m vs 0.27 m), heavy peaks earlier (frame 13 vs 26), holds 6 vs 32 frames, total push per tier. Two additions:

- **Critical** plays the heavy clip today [P1]. No source gives a separate critical reaction. Keep the heavy clip and let the game's bigger freeze, flash and push carry the difference. **guess**
- **Flinch tier** (hit tier 0, impact barely above poise) plays the whole light-hit clip today [P2]. Genshin's "shake" level plays no clip at all (B02). For a flinch, play only the game's shake and flash, or the light clip from its jolt and back within about 20 frames. **guess** (idea reported for Genshin)

### 2.5 Blocked hits

There is no block in this game yet, and no anime RPG source gives block numbers. Fighting games do:

| Guilty Gear Strive attack level | 0 | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| Standing hit reaction (frames) | 12 | 14 | 16 | 19 | 21 |
| Ground block reaction (frames) | 9 | 11 | 13 | 16 | 18 |
| Block ÷ hit | 75 % | 79 % | 81 % | 84 % | 86 % |

From Dustloop [S3]. **reported** (fan wiki; B08 matched the hit row against the game's own scripts, **verified**). So a block lasts about **four fifths** of the matching hit. Capcom's Street Fighter V guide adds that a standing block walks the character back and a crouching one stays in place [S9]. **verified**

**Rule (guess, built on S3 and A08):** a block keeps the guard pose; nothing flinches. The forearms and chest take the blow (chest back 4 to 8°, forearms 10 to 15° toward the body), the whole body slides back 0.1 to 0.2 m with the feet planted, the head does not whip, and the pose holds, then returns over about 0.8 × the hit clip's length. The attacker **recoils** instead of following through (A08 rule 7).

### 2.6 Direction

- The game already picks side and back clips from the blow when a model has them [P1]. Star Rail enemies have front, back, left and right; its heroes have only light and heavy (A08). **verified**
- Combat Recall: snap facing to the hit; any travel must go the right way [S1]. **verified**
- Killing Floor 2's deaths "fall in a direction based on the shot's origin" [S6]. **reported** (PC Gamer's summary)
- Star Rail's death and stagger clips have **no direction**: all 6 hero deaths go back first and then fold forward, whatever hit them [M1]. **verified** (measured)

**What it means.** Direction matters most for the ordinary hit (A08 rules 16 and 17). For stagger and defeat, one clip per model is enough, as long as the first beat goes *away* from the blow. The cheap way: turn the whole body 0 to 20° toward the attacker before the defeat clip starts, so the "struck back" beat points away from the blow. **guess**

### 2.7 How Star Rail builds a stagger

Measured on the 6 heroes (`Ani_State_Stun`, `_Loop`, `_Recover`, `Ani_Hit_Stun`) and 3 enemies (`Ani_Break_Occur`, `_Loop`, `_Recover`, `Ani_Hit_Break`) [M1]. All **verified** (measured). "Speed" adds the turning of 20 main bones in one frame.

| Clip | Length (frames) | What happens |
|---|---|---|
| Stagger start, heroes | 108 (99-110) | Frame 1 is the fastest frame of any clip: 692°/frame (203-775). In 4 of 6 the hips dip 0.16-0.20 m within 5 frames (the other two start already crouched), rebound almost to standing by frame 15-25, then **sag** forward over frames 35-60. Still from frame 77 (66-101). Ends on the slumped pose |
| Slumped pose (end of start = loop) | — | Hips 0.05-0.08 m lower than standing (Welt, Archer, Gilgamesh), body leaning forward 12-28° (median 16°), knees 33-45°, arms hanging |
| Stagger loop, heroes | 150 (130-150) | Almost still: hips move 0.2-2.1 cm, lean changes under 3.4° |
| Hit while down, heroes | 80 (80-87) | Snap on frame 1 (366°/frame), lean thrown **back** 18-28°, hips dip 1-7 cm, back in the slumped pose by frame 45-60, still from frame 67 |
| Stagger recover, heroes | 100 (100-130) | Slow: fastest at frame 19 (13-33) and only 23-44°/frame. Head and chest come up first, knees straighten by frame 10-40, still from frame 73 |
| Enemy break start | 71 (70-145) | Snap on frame 1-4, then sinks 0.25-0.36 m over 45 frames (the big flame reaver only 0.05 m) |
| Enemy break loop | 120 | Keeps moving slowly (3-6°/frame), never fully still |
| Enemy recover | 70 (64-90) | Fastest at frame 6 (4-7): enemies get up faster than heroes |

**Joins** (largest bone difference between the end of one clip and the start of the next; under 2° is invisible) [M1]:

| Join | Heroes | Enemies |
|---|---|---|
| Start's last frame → loop | 0.0-0.1° | 0.1-1.4° |
| Loop seam | 0.0° | 0.0° |
| Loop → recover's first frame | 0.1-9.3° | 0.1-12.8° |
| Recover's last frame → idle | 0.0-0.1° (Welt 12°, Saber 20°) | 0.1-0.2° |
| Loop → hit while down → loop | 0.0-1.3° | 0.1-9.7° (one model 66° at the start) |
| **Loop → standing light hit** (what the game plays now) | **71-96°** | **67-121°** |

What it means:
- The stagger is a set of four clips built on **one shared pose**. Every clip in the set starts or ends on it. **verified**
- The start is a **snap, rebound, sag**: the hurt pose is reached on frame 1-2, the body half-recovers, and only then gives in. That reads as "tried to stay up and couldn't". **verified** (measured shape); reading: **guess**
- Getting up is slow: two to three times slower at its fastest than going down. B01 and A03 found the same for revive. **verified**
- Star Rail's break lasts until the enemy's next turn [S10]. **reported** (wiki). So the loop may run for many seconds; it must be dull to look at (no big breath, no fidget). **guess**

### 2.8 How Star Rail builds a death

All 6 heroes' `Ani_Die` clips follow the same five beats [M1]. **verified** (measured; table built from `C03-scripts/summarize.py`).

| Beat | Frames (median, range) | What the body does |
|---|---|---|
| 1. Struck | 0 → 9 (8-19) | Snap on frame 1-2. Hips pushed **back** 0.13-0.49 m and down about 0.15 m; the back foot steps back 0.25-0.68 m; chest and head thrown back up to 7-24° |
| 2. Hang on | 10 → about 35 (27-36) | The body rises again almost to standing (hips 0.85-0.96 m against 1.03 standing) and slowly comes forward. The fighter is still on its feet |
| 3. Collapse | starts 45 (35-48), knee down by 63 (52-66): **16 frames** (15-24) | The knees give way together (from about 50° to 140-160°); the **back knee** hits the floor, the front knee stays up (checked on Welt, Archer and Gilgamesh). Hips fall to 0.27-0.36 m. Fastest movement of the clip |
| 4. Fold | ends 68 (62-73) | The upper body folds forward to 34-59° (hips-to-head line); hands reach the front knee or the floor; head drops to 0.57-0.72 m |
| 5. Hold | still from about 96 (84-103); clip ends at 117 (86-120) | Kneeling on one knee, head down. Three heroes have a still `Ani_Die_Loop` (120-135 frames); it starts where `Ani_Die` ends for Gilgamesh (0.1°) and Welt (2.2°), but 59° off for Phainon |

- **Heroes kneel, they never lie down.** None of the 6 ends lying flat. **verified** (measured)
- **The enemies fall away and over.** Both minions' death clips push the hips back 0.87-1.43 m and tip the body over backwards (hips-to-head line past 120° from upright); their clips end with the body in the air, which is why the skin's `defeat_drop` lowers it [P4][M1]. The flame reaver (a large boss) rises 0.34 m instead and stays upright, which suits a body that burns away. **verified** (measured; the reaver's reading is a **guess**)
- PGR's death clip lasts 120 frames and slides the body back about 1 m (B06). **verified** (game data, in B06)
- Doom's producer: "that killing blow has to communicate itself in some fashion" [S6]. **reported**

**What it means.** A defeat is not one fall. It is a struck beat like a heavy hit, a short refusal to fall, then a fast collapse and a slow settle. The "hang on" beat is what makes it read as a death rather than a trip. **guess** (reading of the measured shape)

### 2.9 Knockdown and launch

- Star Rail's heroes and enemies have **no** knockdown or get-up clip [M1]. **verified** (clip lists read)
- PGR's knockdown slides the target 4.9 m in 87 frames, half of it by frame 27 (B06). Guilty Gear poses knockdowns and get-ups at about 20 poses a second (B08). **verified** (game data, in B06 and B08)
- Combat Recall: a knockdown "instantly floors the enemy"; a launch's height is built into the clip so the next hit can follow [S1]. **verified**
- The game already has a "launch" hit tier (impact 55 above poise) but uses it only to pick a flying death [P2][P4]. **verified**

**What it means.** In a turn-based battle nobody follows up while the target lies there, so a knockdown that gets up again is just a slower heavy hit. Use the **stagger set** for "knocked off its feet" (a deeper start that ends kneeling), and keep real launches for kills (the existing `Ani_Die_Fly` rule). **guess**

### 2.10 Corrections to what our files say

| Where | Says | What is true | Mark |
|---|---|---|---|
| `combatant_view.gd`, `play_hit`, comment "a downed unit only flinches" | A downed unit flinches | It plays the standing light-hit clip, 71-121° away from its slumped pose, so it stands up through the fade and slumps again | verified (code + measured) |
| `references/timing.md`, `stagger_start` row | Strike lasts 2 frames, settle 40 | Snap on frame 1, rebound by 15-25, sag 35-60, still from 77. "Settle 40" misses the sag | verified (measured) |
| `references/timing.md`, `defeat` row | Hips end 0.6 m lower, 3-frame strike | Right for heroes (0.68-0.70 m on Welt, Archer and Gilgamesh). Add the hang-on beat (about 30 frames) before the collapse | verified (measured) |
| `tools/anim/recipes/Defeat.json` | Falls back and lies down (`Hips` +80°) | Star Rail heroes go back first, then kneel on one knee and fold forward. The shared recipe has no hang-on beat and a frozen last pose (C05 R17) | verified (read + measured) |
| `tools/anim/lint_recipe.py` | `stagger_start` with `hold_end: true` fails | A stagger start must end on the slumped pose, not the stance. Lint it with `--part` (it then passes), or let lint accept `hold_end` for `stagger_start` | verified (tested) |

## 3. Rules table

"Lint" is `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`. "Join check" is `C03-scripts/measure.py` (the JOIN lines) or comparing the two keys by eye. "M" sources are my measurements, "P" the project's files, "S" outside sources (section 7).

### 3a. Choosing the reaction

| Rule (an instruction) | Numbers (frames at 60, degrees, metres) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 1. Pick the reaction from the hit tier | flinch → shake and flash only (or the light clip cut to about 20 frames); light → light hit; medium → light hit; heavy → heavy hit; launch → heavy hit, and a flying death if it kills | All hits | Read `hit_tiers.tres` and `feedback.tres` | P2, S1, B02 | idea reported; mapping guess |
| 2. A critical hit uses the heavy clip | Same clip; the game adds freeze 16, push 0.8 m | Critical hits | Already built | P1, A08 | verified (code) |
| 3. Never fade into a reaction for long | 0-3 frames (today 6 at least) | Every reaction | Read `motion_smoothing.tres` | S1, B06 | verified |
| 4. Make the first frame unlike the last pose | Largest bone ≥ 20° away by frame 2; stagger start 200-775°/frame on frame 1 | Every reaction | Lint (hit moments); measure "speed f1" | S1, S5, M1 | verified |
| 5. A bigger reaction is longer, lower and farther, not just bigger | Standard hit 10-25 fighting-game frames, stagger 2-3 ×; here light 94, heavy 130, stagger start 108 + loop | Light, heavy, stagger | Clip length; hips drop; hips travel | S1, A08, M1 | verified |

### 3b. Block

| Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 6. A block keeps the guard pose; nothing flinches | Chest back 4-8°, forearms 10-15° toward the body, head still | Block | Eye: no head whip | S3, S9, A08 | guess |
| 7. A block slides, it does not knock back | Whole body back 0.1-0.2 m, feet planted, `out` over 6-10 frames | Block | Script: hips travel | S9, A08 | idea verified; numbers guess |
| 8. A block lasts about four fifths of the same hit | 0.75-0.86 × the hit clip's length | Block | Clip length | S3 | reported |
| 9. The attacker recoils off a block | Weapon arm back 15-25° in 3-5 frames (A08 rule 7) | Attacks into a block | Eye | A08, S2 of A08 | idea verified; numbers guess |

### 3c. Direction

| Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 10. Turn to the blow, then travel away from it | Ordinary hits: A08 rules 16-17 | All hits | A08 | S1, A08 | verified |
| 11. One stagger and one defeat clip per model is enough | Make the first beat go away from the blow: turn the body 0-20° toward the attacker before the clip | Stagger start, defeat | Eye | M1, S6 | measured (no direction in Star Rail); turn guess |

### 3d. Stagger

| Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 12. Build the stagger as four clips on one slumped pose | Start ends on it, loop starts and ends on it, hit-while-down and recover start on it | Stagger set | Join check under 2° | M1 | verified (measured) |
| 13. The slumped pose: knees bent, body forward, arms loose | Hips 0.05-0.08 m down (aim 0.06), lean 12-28° forward (aim 16), knees 33-45°, head down 7-10° more than the chest | Stagger loop | Script: hips height, lean | M1 | verified (measured); aims guess |
| 14. Stagger start: snap, rebound, sag | Snap at frame 1-4 (hips 0.14 m down, chest back 6-8°, head back 10°); rebound by frame 15-25 to 0.04 m down; sag frames 35-60, slightly past the slumped pose; settled by about 75; clip about 108 | Stagger start | Lint `--moment stagger_start --part`: 0 FAIL | M1 | verified (measured) |
| 15. The loop is nearly still and dull | Hips under 1 cm, chest 2-3°, 130-150 frames | Stagger loop | Lint `--moment stagger_loop` | M1, S10 | verified (measured) |
| 16. A hit while down flinches **back** from the slumped pose and returns to it | Snap frame 1; lean thrown back 18-28°; hips down 1-7 cm; back by frame 45-60; clip 80 | Hit while down | Join check; lint `--moment light_hit --part` | M1, P1 | verified (measured) |
| 17. Getting up is slow | Fastest at frame 13-33, arms under 10°/frame (lint), head and chest up first, still from about 73; clip 100 | Stagger recover | Lint `--moment stagger_recover` | M1, B01 | verified (measured) |
| 18. A boss's rock and the clip should not both swing | Today: clip plus 9° × 5 swings. Keep the rock only for models with no stagger clips | Boss break | Slow look | P3 | guess |

### 3e. Defeat

| Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 19. Build a defeat in five beats | Struck 0-10; hang on to about 35; collapse 16 frames (15-24) from about 40-48; fold by about 68; hold from about 90; clip about 117 | Defeat | Script: hips height curve (`timeline.py`) | M1 | verified (measured) |
| 20. Struck beat: back and down, back foot steps back | Hips back 0.13-0.49 m (aim 0.25) and 0.12-0.15 m down; back foot 0.25-0.45 m back; chest back 6-24° | Defeat | Script | M1 | verified (measured) |
| 21. Hang on before falling | Hips rise back to 0.85-0.93 of standing height for about 25-30 frames, drifting forward | Defeat | Script: hips height | M1 | verified (measured) |
| 22. Collapse fast, onto one knee | Back knee to the floor in 15-24 frames, `in`; hips to about a third of standing height (0.27-0.36 m on a 1.03 m hips height); front knee stays up | Hero defeat | Lint warns "hips drop very low" (expected) | M1 | verified (measured) |
| 23. Fold forward last | Hips-to-head line 34-59° forward; hands to the front knee; head to about 60 % of standing hips height | Hero defeat | Script: lean | M1 | verified (measured) |
| 24. Hold, and keep breathing | Still from about frame 90; chest drift 1-3° per 2 s (C05 R17) | Defeat | Lint `--moment defeat` (hold); C05's drift check | M1, C05 | verified |
| 25. Enemies may fall away and over | Hips 0.87-1.43 m back, tipped past 90°; lower the body with `defeat_drop` if the clip ends in the air | Enemy defeat | Script | M1, P4 | verified (measured) |
| 26. Use a flying death only for a heavy or launching kill | Hit tier 3+ (already the rule for two minions) | Enemy defeat | Read the animation map | P4, B06 | verified (code) |

### 3f. Knockdown

| Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 27. No get-up knockdown in this game; use the stagger set | "Knocked off its feet" = a deeper stagger start that ends kneeling | Ground slams, launches that do not kill | Read the move | M1, S1, S7 | guess |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| A staggered unit stands up when hit, then slumps again | The standing light-hit clip plays from the slumped pose (71-121° jump) | Rule 16: a `stagger_hit` moment with Star Rail's `Ani_Hit_Stun` / `Ani_Hit_Break`, or a recipe like section 5.3 |
| The stagger looks like a trip, not a blow | Start goes straight down with no snap and no rebound | Rule 14 |
| The body pops when the stagger loop starts | The start does not end on the loop's first pose | Rule 12; join check |
| Getting up looks like a spring | Recover as fast as a hit | Rule 17 |
| The stagger loop catches the eye for the whole wait | Big breathing or a fidget in the loop | Rule 15 |
| A boss's break looks like jelly | Stagger clip and the game's 9° rock at the same time | Rule 18 |
| The defeat reads as tripping over | No hang-on beat: the knees give way at once | Rules 19 and 21 |
| The defeat looks slow and weak | Collapse longer than 25 frames, or eased `out` | Rule 22: 15-24 frames, `in` |
| The fallen hero looks like a doll | Last pose frozen, or the body lies flat | Rules 23 and 24 |
| An enemy floats after dying | Its clip ends in the air | Rule 25: `defeat_drop` |
| A flinch-level hit looks as big as a light hit | Flinch tier plays the full light clip | Rule 1 |
| A block looks like getting hit | Head whip or flinch pose in the guard | Rules 6 and 7 |
| Every kill looks the same | One death for all hits | Rule 26: a flying death for heavy and launching kills |

## 5. Worked examples

Four recipes written for this report, all in `C03-scripts/recipes/`. Lint results [M2]:

| Recipe | Moment | Lint |
|---|---|---|
| `C03_StaggerStart.json` | `stagger_start --part` | PASS, 0 FAIL, 0 WARN |
| `C03_StaggerLoop.json` | `stagger_loop` | PASS, 0 FAIL, 0 WARN |
| `C03_StaggerRecover.json` | `stagger_recover` | PASS, 0 FAIL, 0 WARN |
| `C03_Defeat.json` | `defeat` | PASS, 0 FAIL, 1 WARN ("hips drop very low", expected for a fall) |

None was built into a clip or looked at in Godot (section 6). The axis signs follow `docs/pipeline/authoring-animations.md`: back bones x positive leans forward; `Hips_pos` y negative is down, z negative is back.

### 5.1 The stagger set (one slumped pose)

The shared slumped pose: `Hips_pos` [0, -0.06, -0.02], `Hips` 3°, `Spine` 6°, `Chest` 5°, `UpperChest` 4°, `Neck` 7°, `Head` 9° (all forward), upper arms -12° forward and hanging (z ∓60°), forearms -26°, fingers curled 0.4, right foot 0.12 m back.

**Stagger start** (108 frames, `hold_end` true, linted with `--part` because it ends on the slumped pose):

| Frame | Seconds | Ease | Key pose |
|---|---|---|---|
| 0 | 0 | — | Standing (the stance) |
| **4** | 0.067 | `snap` | **Impact:** hips 0.14 m down and 0.08 m back, back bones 6-8° back; arms flung forward and out (frame 5); neck and head thrown back 12° and 10° (frame 6, so the head whips after the body); right foot steps 0.18 m back |
| 20 | 0.33 | `out` | **Rebound:** almost up again, hips 0.04 m down, back bones 3-4° back |
| 50 | 0.83 | `inout` | **Sag:** past the slumped pose (back bones 25 % further forward, hips 0.08 m down) |
| 70 | 1.17 | `inout` | Slumped pose |
| 70 → 108 | | | Held (the loop takes over at 108 from the same pose) |

**Stagger loop** (150 frames, loops): slumped pose at 0 and 150; at frame 75 the hips are 0.7 cm lower, the upper chest 2.5° and the head 2° further forward, the arms 2° forward. Nothing else moves.

**Stagger recover** (100 frames): slumped pose at 0; frame 17 the head and neck have come up to 2° (the head leads); frame 51 nearly up (hips 0.03 m down, neck 3° back, arms 8° forward); frame 100 standing (the builder adds the return).

### 5.2 The defeat (`C03_Defeat.json`, 120 frames, `hold_end` true)

Built on Star Rail's five beats (section 2.8), for a hero.

| Beat | Frame | Seconds | Ease | Key pose |
|---|---|---|---|---|
| Struck | **6** | 0.1 | `snap` | Hips 0.14 m down, **0.25 m back**; back bones 4-6° back; neck and head 10° and 8° back (frame 8); arms thrown forward and out (frame 7); right foot **0.40 m back** |
| | 12 | 0.2 | `out` | Hips travel on to 0.30 m back, rise to 0.12 m down |
| Hang on | 32 | 0.53 | `inout` | Hips up to 0.08 m down (0.92 of standing); back bones 1-3° back; head starts to drop (4° forward); arms hang |
| | 40 | 0.67 | `inout` | Hips 0.11 m down, spine 1° forward: the knees are about to give |
| **Collapse** | 57 | 0.95 | `in` | **Back knee on the floor**: hips 0.66 m down; right foot 0.45 m back and 0.08 m up, toes pointed down (`R_Foot` 60°); back bones 4-8° forward. 17 frames from 40 |
| | 60 | 1.0 | `out` | Settle into the floor: hips 0.69 m down |
| Fold | 70 | 1.17 | `out` | Upper body folds forward (hips 10°, spine 16°, chest 14°, upper chest 10°, neck 14°, head 12°: 50° in total to the upper chest, 76° to the head); hands reach for the front knee |
| | 85 | 1.42 | `inout` | Settles back 1-2° |
| Hold | 85 → 120 | | `inout` | Upper chest and head drift 1.5° forward over 35 frames (a moving hold, C05 R7) |

On top of the clip, from the game: the killing hit's freeze (kill tier 20 frames, shake 0.08 m, push 1.2 m and no slide home), then the clip, then dissolve or hide. The struck beat (hips 0.25-0.30 m back) adds to the game's push; A08 rule 21 says to count both.

### 5.3 A hit while down (no recipe, use Star Rail's clips)

From Welt's `Ani_Hit_Stun` (87 frames) [M1]:

| Frame | What the body does |
|---|---|
| 0 | The slumped pose (0.1° from the loop) |
| 1 | Fastest frame (238°/frame): chest and head snap **back** |
| 5 | Lean from +16° forward to about -10° (thrown up and back), hips 1-3 cm down |
| 10-45 | Sags forward again |
| 45-60 | Back in the slumped pose |
| 84 → 87 | Still; ends on the loop (0.1°) |

### 5.4 The same steps for any reaction

1. Read the hit tier and the target's state (standing, staggered, defeated).
2. Standing: rule 1 picks shake, light or heavy; A08 says how to build them.
3. Staggered: play the hit-while-down clip; never a standing clip (rule 16).
4. HP reaches 0: the defeat in five beats (rules 19-24), or a flying death for a heavy or launching kill (rule 26).
5. Check every join on the shared pose (rule 12) and every hold with lint.

## 6. What is unknown or disputed

- **Not run in Godot.** Godot is not on the machine I worked on, and installing a downloaded program needs the owner's yes. So the four recipes were checked by lint only, and the "hit while down" gap was found by reading the code and measuring the clips, not by watching the game. A one-evening check: build the recipes with `tools/anim/move.sh … try`, break a boss in rehearsal, hit it while it is down, and watch the jump.
- **Block numbers** come from Guilty Gear only. No anime RPG publishes them, and this game has no block. The four-fifths length is borrowed.
- **Knockdown** for a fighter who gets up: Star Rail has none and no turn-based source gives one. Rule 27 is my judgement.
- **The defeat's meaning.** That the hang-on beat is what makes a fall read as a death is my reading of the measured shape, not a developer's statement.
- **Direction of defeats.** Star Rail's deaths ignore the blow's direction. Killing Floor 2 picks it from the shot [S6]. Rule 11 is a cheap middle way, untested.
- **The 3-frame fade** (rule 3) comes from PGR's data and Combat Recall. A09 advises keeping the game's fade; A08 already flagged this as disputed. Try A08 rule 13 first.
- **The boss rock.** Whether the 9° rock plus a stagger clip looks bad (rule 18) is a guess from reading the code; it may look fine.
- **Not found:** any developer talk or interview on how Star Rail, Genshin or any anime RPG animates breaks, stuns or deaths; frame counts for death animations from any developer; the full text of "Anatomy of a Hit Reaction" (Mike Jungbluth, Agents of Mayhem), whose page shows only a teaser and a video I could not watch here; the body of the CryEngine "Hit and Death Reactions" page (it did not load).

## 7. Sources

All opened on 2026-12-23. "verified" means I read the original; "reported" means someone else's account, a translation or a wiki.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | "Reaction Animations", *Combat Recall* blog, 7 May 2018: http://combatrecall.blogspot.com/2018/05/reaction-animations-reaction-animations.html | 2.3, 2.6, 2.9 | verified |
| S2 | waiwaixi, "译介丨战斗回想：硬直动画" (Chinese translation naming the author as Vince Napoli, combat designer on *God of War*), GCORES: https://www.gcores.com/articles/160022 | 2.3 (author) | reported |
| S3 | Dustloop, *Guilty Gear Strive* attack attributes: https://dustloop.com/w/GGST/Attack_Attributes | 2.5 | reported (fan wiki) |
| S4 | Gameranx, summary of Masahiro Sakurai's video on hit animations: https://gameranx.com/updates/id/474375/article/masahiro-sakurai-reveals-insane-details-put-into-hit-animations-for-smash-bros/ | 2.3 | reported |
| S5 | GoNintendo, "Masahiro Sakurai's latest video talks about damage animation": https://www.gonintendo.com/contents/25030-masahiro-sakurai-latest-video-talks-about-damage-animation | 2.3, rule 4 | reported |
| S6 | PC Gamer, "The dark art of creating gorgeous death animations" (Doom, Killing Floor 2, Sniper Elite 4 developers): https://www.pcgamer.com/the-dark-art-of-creating-gorgeous-death-animations | 2.6, 2.8 | verified (quotes); reported (summaries) |
| S7 | 无良印品, "自己做动作游戏：硬直系统的理论研讨" (designing a stagger system), GCORES, 2019: https://www.gcores.com/articles/113494 | 2.3 | reported |
| S8 | CGWorld, CEDEC 2017 report on PlatinumGames' action animation: https://cgworld.jp/feature/201709-cedec2017-platinum-4.html | 2.3 | reported |
| S9 | Capcom, *Street Fighter V* SF Seminar column on defending: https://game.capcom.com/cfn/sfv/column/131405?lang=en | 2.5 | verified |
| S10 | Honkai: Star Rail Wiki, "Toughness": https://honkai-star-rail.fandom.com/wiki/Toughness | 2.7 | reported (fan wiki) |
| S11 | 80 Level, interview with Skai Chow on *Doom: The Dark Ages* animation: https://80.lv/articles/preparing-character-animations-for-doom-the-dark-ages | (a "dazed state for a few seconds" before an execution; supports a long stun loop) | verified |

Also read, with nothing usable: Nikoff's "Hit Reaction Animations for Combat Systems" (tiers but no numbers or sources); a CGWorld interview with Kōji Motoume (general principles only); a Game Developer blog on common animation mistakes (blending only); the gameanim.com page for "Anatomy of a Hit Reaction" (teaser only); a GCORES article for animators (no reactions).

**Earlier results used** (in this folder): A08 (single hits, all of 2.4), B01 (Star Rail clip speeds), B02 (Genshin poise levels), B06 (PGR reaction types, 3-frame fade, knockdown and death travel), B08 (Guilty Gear hurt lengths, knockdown pose rate), C05 (defeat hold, drift).

**This project's files** (commit `1d8dccb`, verified)

| Id | File |
|---|---|
| P1 | `game/battle/combatant_view.gd` (`play_hit`, `hit_clip`, `_play_clip`, `begin_stagger`, `end_stagger`, `wobble`, `play_defeat`) |
| P2 | `content/animation_map/hit_tiers.tres`, `game/battle/animation_resolver.gd` (`tier_for`), `game/content_types/feedback_library.gd`, `content/presentation/feedback.tres` |
| P3 | `game/battle/battle.gd` (`LAYERS_BROKEN`, `LAYERS_REFILLED`, `_present_break`, `UNIT_DEFEATED`), `content/presentation/vfx.tres` (break wobble) |
| P4 | `content/presentation/battle_presentation.tres` (defeat and dissolve times), `content/skins/*_default.tres` (`moments`, `defeat_drop`), `content/animation_map/aml_minion02.tres`, `aml_minion03.tres` |
| P5 | `game/content_types/skin_data.gd` (`MOMENTS`), the clip lists of all models in `assets/characters/` |
| P6 | `.claude/skills/animate-moves/references/timing.md`, `tools/anim/recipes/Defeat.json`, `tools/anim/lint_recipe.py` |

**My own tests** (scripts and recipes in `C03-scripts/`; nothing in the game or its tools was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | 57 clips of 6 heroes and 3 enemies (stagger, break, hit while down, death, death loop, revive, plus idle and light hit for the joins), read from `assets/characters/<id>/<id>_imported.res` and posed frame by frame (`measure.py`, `timeline.py`, `summarize.py`; the reader and posing code are A08's `rsrc.py` and `fk.py`) | Bone lengths from the `.glb` files; not checked against Godot's own pose, but standing heights come out right (Welt's hips 1.03 m, head 1.63 m). "Speed" sums 20 main bones. Enemy readings are for non-human bodies |
| M2 | The four recipes through `lint_recipe.py` | Lint reads keys only; not built or rendered |

**Related topics:** A08 (single hits), A09 (joins and fades), B01 (Star Rail clips), B06 (PGR reactions), C05 (defeat as a pose), D04 (feet and the kneel), E04 (automatic checks: the join check here is one).
