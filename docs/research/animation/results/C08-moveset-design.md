# C08: Designing a full moveset for one character

Researched and tested on 2026-12-23 against commit `3a44479`. Every outside source was opened on that date unless its line in section 7 says otherwise. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60. Scripts, recipes and outputs are in `C08-scripts/`.

## 1. Read this first

1. **The answer:** design the whole moveset on paper first. Fill in a one-page **sheet** in plain words (who the character is, body, weapon, the real-world skill they move like, three personality words, a speed class, how they come back after a hit, their stance, what they never do, one habit, how big moves end, how they lose, win and enter). Then make the **standard set of about 20 clips** that every Star Rail hero in this repo has, and turn the sheet's words into **four dials** on each attack: wind-up speed, size of the body's movement, the hold after the hit, and the speed of the way home. Everything else stays the same for the whole cast: the strike itself (4 or 5 frames), the hit reactions' timing, and starting and ending on the character's own idle pose. Make the three attacks differ in at least two of five things: swing direction, leading limb, footwork, number of hits, height.
2. **How sure:** sure about the clip list. I measured it on 6 Star Rail heroes and 3 Star Rail enemies in this repo, and it matches the game's own battle slots. Sure that professional studios start a moveset from a written character line and keep one timing standard for the cast (Granblue, Zenless Zone Zero, Wuthering Waves, Overwatch, Smash Bros, read in the makers' own words or press reports of their talks). Star Rail's own clips show it too: the hit and stagger clips have almost the same length for every hero, while the attacks differ. Medium on the dial numbers: the speed-class ratios come from Granblue's developers, the rest are my judgement, checked with our recipe checker only. Nothing here was watched in Godot.
3. **Try first:** before the next character gets any clip, fill in the sheet in section 2.9 and run `moveset_check.py` on it. Then make its basic attack with `persona_dials.py` from the tested base recipe (section 5.2). Both take minutes and cost nothing.

**Marks.** **verified** = I read the original page, paper or file, or ran the measurement or test myself (then it says *measured* or *tested*). **reported** = someone else says so, or I read a press report, a summary or another report in this folder that read the source. **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** Strike and hold timing: A03. Poses and the paper check: A05. Idles: A10. Joining clips: A09. Star Rail in general: B01. Speed classes: B09. Ending gestures: B04. Each kind of move in depth: C01 to C07. Ultimates: F01 to F06. This report owns *which clips a character needs, how to go from a short description to movement choices, how to keep the set consistent and each move different, and the sheet the owner fills in*.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Clip** | One saved animation, such as "basic attack" or "idle" |
| **Moveset** | Every clip one character needs to fight, wait, get hurt, lose, win and enter |
| **Slot** or **moment** | A place in the battle where a clip plays (idle, basic, light hit...). The game's list is `MOMENTS` in `game/content_types/skin_data.gd` plus the move kinds in `move_data.gd` |
| **Recipe** | Our small JSON file of key poses. Each key is `time, x, y, z` rotation for one body part |
| **Key pose** | An important still pose; the computer fills the frames between |
| **Wind-up** | The pull-back before a strike. **Strike**: the fast part. **Contact**: the frame the hit lands. **Hold**: staying still on a pose. **Recovery** or **way home**: coming back to the idle |
| **Stance** | How the character stands while waiting: feet, hips, arms, weapon |
| **Speed class** | A character's tempo: fast, standard or heavy. B09's rule: multiply the wind-up by 0.7, 1 or 1.6 and keep the strike |
| **Dial** | One number we turn to show personality (section 2.5) |
| **Lint** | `python3 tools/anim/lint_recipe.py <recipe> --moment <moment>`, our recipe checker |
| **Paper check** | A05's sums from the recipe numbers: chest swing, hip turn, tilt, feet apart, sink |
| **Laban Effort** | A dancers' system that describes *how* a movement is done with four pairs: strong or light, sudden or sustained, direct or indirect, bound or free |
| **Stagger** (Star Rail *break*, *stun*) | The state after a character's toughness is broken: a start clip, a loop, a recovery |

### 2.2 The full list of clips (measured)

**F1. Every Star Rail hero in our repo has the same core of 14 battle clips, and most have 5 to 8 more.** I listed the `Ani_*` clips in the `imported` library of Archer, Gilgamesh, Mydei, Phainon, Saber and Welt (M1). All six have: `StandBy` (idle), `TeamStandBy` (standing in the lineup), `Skill01` (basic attack), `Skill02` (skill), `Hit_L`, `Hit_H` (light and heavy hit), `Hit_Stun` (hit while staggered), `State_Stun`, `State_Stun_Loop`, `State_Stun_Recover` (stagger start, loop, recovery), `Die`, `Revive`, and two exploration clips (`MazeAttack01`, `MazeSkill01`) that are not used in battle. Five of six also have `Skill01_Ready` and `Skill01_Ready_Loop` (a ready pose before the basic), `Skill03` and `Skill03_Ready` (ultimate). Then each hero adds his or her own extras: transitions between attacks (`Skill01toSkill02`), a follow-up attack (`PassiveSkill_Combo`), a second set of skills for another form (Mydei's `Skill21`, `Skill22`), a held death (`Die_Loop`). Totals: 20 to 26 clips per hero. **verified** (measured, M1; the names' meanings follow B01 section 2.1)

**F2. Star Rail enemies have a different set: directional hits, an entrance, and no ready poses.** The two small enemies and Flame Reaver all have `StandBy`, `Appear` (entrance), `Skill01` to `Skill03`, `Hit_HF`, `Hit_HB`, `Hit_HL`, `Hit_HR` (hit from front, back, left, right), `Hit_Break`, `Break_Occur`, `Break_Loop`, `Break_Recover` (stagger), and `Die`. Two have `Die_Fly` (thrown away by the killing blow). The boss adds a phase change (`ChangePhase`) and a telegraphed move in two parts (`Skill05_Pre`, `Skill05_Attack`) and a held charge (`Skill04_Loop`). 16 to 20 clips each. **verified** (measured, M1)

**F3. The reactions have one timing for the whole cast; the attacks do not.** Lengths in frames (M1):

| Clip | Archer | Gilgamesh | Mydei | Phainon | Saber | Welt |
|---|---|---|---|---|---|---|
| Stagger start | 110 | 110 | 110 | 107 | 99 | 107 |
| Stagger loop | 150 | 150 | 150 | 150 | 130 | 150 |
| Stagger recover | 100 | 100 | 100 | 130 | 100 | 100 |
| Revive | 90 | 90 | 90 | 90 | 90 | 90 |
| Heavy hit | 137 | 130 | 130 | 130 | 126 | 122 |
| Light hit | 97 | 95 | 91 | 95 | 92 | 62 |
| **Basic attack** | **172** | **130** | **117** | **135** | **163** | **150** |
| **Skill** | **268** | **198** | **200** | **230** | **225** | **206** |

Revive is exactly 90 frames for all six; stagger loop is 150 for five of six. The basic attack ranges from 117 to 172 frames and the skill from 198 to 268. So the studio's clips carry a shared standard for reactions and states, and the character lives in the attacks. That HoYoverse *planned* it this way is a **guess**; the lengths are **verified** (measured, M1).

**F4. The clips our game needs.** Our game's slots (from `skin_data.gd` and `move_data.gd`, **verified** by reading the code) mapped to Star Rail's set:

| Our slot | Star Rail source | Needed for | Notes |
|---|---|---|---|
| `idle` (skin `anim_idle`) | `StandBy` | everyone | loops; personality lives in the stance (A10) |
| `ready`, `ready_loop` | `Skill01_Ready`, `Skill01_Ready_Loop` | heroes, optional | turn start; A09 shows it can shrink the basic's starting jump |
| `basic`, `light`, `heavy` (move kinds BASIC, LIGHT, HEAVY) | `Skill01`, `Skill02`, a third attack | heroes | the three attacks this report keeps distinct |
| `ultimate`, `signature`, `assist`, `support` | `Skill03`, extras | where the character has them | ultimates are cinematics, outside this report |
| `light_hit`, `heavy_hit` | `Hit_L`, `Hit_H` | everyone | |
| `hit_back`, `hit_left`, `hit_right` | enemy `Hit_HB`, `Hit_HL`, `Hit_HR` | enemies, optional for heroes | replace the front hits when the blow comes from that side |
| `stagger_start`, `stagger_loop`, `stagger_recover` | `State_Stun*` / `Break_*` | everyone | |
| defeat (skin `anim_defeat`), `defeat_heavy` | `Die`, `Die_Fly` | everyone; `defeat_heavy` optional | |
| `revive` | `Revive` | heroes | |
| `entrance` | enemy `Appear`; heroes have none | everyone | heroes borrow the ready pose today (plan P05) |
| `victory` | none in hero exports | heroes | heroes borrow `TeamStandBy` today (plan P05) |
| `charge_start`, `charge_loop`, `phase_change` | `Skill05_Pre`, `Skill04_Loop`, `ChangePhase` | bosses | |
| recover clip (skin `recover_clips`) | `Skill02toStandby` and similar | optional | the way home after one move |

**So a full hero moveset is 14 clips** (idle, ready loop, three attacks, two hits, three stagger clips, defeat, revive, entrance, victory) **plus the ultimate, and an enemy's is 13** (idle, entrance, two or three attacks, front hit plus three directions, three stagger clips, defeat). **verified** for the slots; the "must have" choice is mine (**guess**).

**F5. Other games list the same skeleton.** Valve's rules for a Dota 2 creature require a spawn (at most 30 frames at Dota's rate), an idle, a run, a death, a portrait idle, an attack if it attacks and one cast clip per ability, with an optional rare idle that plays after it has waited a while, and "any number of variations" for each. **verified** [S1]. Sakurai's Smash fighters need attacks, specials, walking, running, taking damage, grabs, taunts, celebrations and a Final Smash, planned in a master spreadsheet with written instructions and reference pictures; each character needed at least 12 hit reactions in one game. **reported** [S2, S3]. Granblue Fantasy Relink's busiest character has 47 attack motions. **verified** [S4]. These games are action games; our turn-based list is shorter because nobody walks, jumps or blocks.

### 2.3 How studios go from a description to moves

**F6. Start from one written line about the person, then pose.** Every studio that has explained its process starts from a short written character line before any motion:
- Granblue Versus: "Gran fights like a teenager; his kicks are unpolished, and he has a self-taught sword fighting style. Katalina is a strict swordswoman, so she doesn't use martial arts like punches or kicks." Percival walks with his chin up "with a king's dignity". **reported** (B09 F5, which read Cygames Magazine and Famitsu)
- Zenless Zone Zero writes each character's real skill and personality first and poses from them; an early meditation pose for one character was cut because it did not fit her personality; the team now sometimes designs characters "working backward from the animation team". **reported** (B04 section 2.3, which read the team's interviews)
- Wuthering Waves gives each character a real-world movement theme (dance, rhythmic gymnastics, lion dance with kung fu), and its motion actor works out the personality with the director before recording. A lazy character gets a slower recovery. **reported** (B05)
- Overwatch's Mei was briefed as "a nerdy scientist: she's shy and she's younger than all of the other heroes". Her animator explored idle poses with an off-balance look, made her run "soft, floating in space", and let her weapon's tube limit her movement so she could not make Tracer's sweeping moves. **verified** [S5]
- Overwatch's reloads each show the hero: D.Va spins her pistol and throws the empty magazine on the ground "showing her personality as an arrogant pro gamer"; Genji runs fast while his upper body "remains calm and unshaken"; Junkrat limps on his false leg. **reported** (press report of a GDC 2017 talk [S6])

**F7. Keep the system numbers the same and change the poses.** Granblue Relink: "Basic actions such as walking, running and jumping also have poses that convey each character's personality" (歩き・走り・ジャンプといった「基本行動」も、それぞれのキャラクター性が感じられるポージングとなっている), while jump height and run speed hardly differ. Gran and the Four Knights set the motion standard and the other characters were made against those reference values (それらを基準値としてモーション制作を進めていった). Frames to the first hit: Gran 17, Lancelot 12, Siegfried 27, Vane 25. **verified** [S4]. This is the same thing F3 measured in Star Rail's reactions.

**F8. Give strength a visible cost.** Sakurai keeps characters strong and pairs each strength with a drawback instead of flattening them: Ganondorf hits hard but is slow, Simon's whip reaches far but recovers slowly. Each move is built on four key poses (idle, wind-up, hit, follow-through): the wind-up must tell everyone the attack is coming, the hit pose must show the power during the hit freeze, and the follow-through must show the opening it leaves. King Dedede's hammer swings slowly to show weight; Zero Suit Samus's jab skips the wind-up. **reported** (a summary of Sakurai's videos and columns [S2])

**F9. A character exists before and after each move.** Mike Jungbluth (Zenimax Online) at Nordic Game 2014: "Every character should exist before and after the scene they're in"; how a character swats a bug, quickly or lazily, shows who they are; adding more animations is not the goal, placing the right ones is. **verified** [S7]. Motion actors at CEDEC 2024 said the same about poses: "What matters is the performance before and after; the goal is not the pose" (重要なのは"前後の演技"で目標はポーズではない), and showed one roundhouse kick as a hero and as an eccentric. **reported** (Famitsu report of the talk [S8]). For a moveset this means the wind-up and the way home carry as much personality as the hit pose.

**F10. Animation helps you recognise a character, but the shape comes first.** Riot: silhouettes "also include animation, but ideally that's more of a bonus differentiator rather than a main one"; Lee Sin's shape is generic, so "a lot of his silhouette is carried by his animations"; it should be clear which way a champion faces from the silhouette alone. **verified** [S9]. For our borrowed and stock models, which often look alike, the moves and the stance have to carry more of the difference.

**F11. Enemies can be plainer on purpose.** Persona 5 Strikers made its enemies move without personality, "like a wooden drawing mannequin", against the heroes' style. **reported** (B10 F2, which read the interview). Our Star Rail enemies have no ready poses at all (F2).

### 2.4 Turning words into movement: what research found

**F12. The performing-arts rules most often used for computer characters.** Michael Neff's survey of the acting and dance literature for animators lists (**verified**, I read the chapter [S10]):

| Body feature | Reads as |
|---|---|
| Big reach, movement away from the body | excitement, anger, aggression; full reach for dramatic, grand moves |
| Small, close movements (within about 10 inches, 25 cm) | thought, fear, suspicion; personal actions |
| Balanced on both feet | security, control |
| Off balance | insecurity, fear, indecision |
| Chest high | pride; forward head: a studious mind |
| Expanded torso / contracted torso / relaxed torso | power, excitement / timidity, pain / surrender, laziness |
| Elbows out / elbows in | pride, assertion / low self-respect |
| Limp wrist / firm wrist | weakness / health |
| Arms thrown outward (scattering) / drawn in (gathering) | open, outward / closed, guarded |
| Turning the hips about 20° slowly / 50 to 60° | an old man / a young man |
| Older characters | alternate preparation and bursts, not a uniform slow pace |
| Stillness | can show strong feeling inside |

The chapter warns that these are "an initial, potential interpretation rather than an immutable truth" and that each character should be specific, not a cliché.

**F13. Open and closed bodies.** Namco veteran Masataka Ishiguro at CEDEC 2025: an expanded pose "spreads the body outward from its centre" and reads as masculine, bright, positive and bold; a contracted pose reads as feminine, passive and timid; an expanded lower body with a contracted upper body reads as skilled (技巧的). **reported** (4Gamer's report of the talk [S11]; A10 rule 17 uses it). Motion actors at CEDEC 2024: the higher the arms go, the stronger the excitement reads. **reported** [S8]

**F14. Laban's four pairs, and how well people see them.** A punch is strong, sudden and direct; floating is light, sustained and indirect. **verified** [S10]. In a 2021 study, viewers watched trained performers do five everyday actions in each quality: they recognised *sudden* 82 % of the time, *sustained* 69 %, *bound* 66 %, *indirect* 64 %, *strong* 62 %, *free* 61 %, *direct* 52 % and *light* only 41 %. Qualities came in pairs in viewers' eyes: indirect with free, direct with bound, light with free, strong with bound. **verified** [S12]. So **timing (sudden or sustained) is the most reliable personality signal**, and "light" is the least reliable: a dainty character needs more than lightness to read.

**F15. A tested mapping from those words to animation numbers.** The EMOTE system (University of Pennsylvania, about 2000) turned the Laban pairs into settings on ordinary key poses: *direct* or *indirect* set how straight or curved the hand's path is; *strong* adds a pull-back before the move; *sudden* moves the fastest point later and sharpens acceleration; *free* lets the hand swing past the target (overshoot); *indirect* adds arm twist and a wavy elbow. **verified** [S13]. That is close to what our recipes can do: timing, overshoot, curved paths through extra keys, and wrist angles.

### 2.5 The four dials

I reduced F6 to F15 to four numbers that our recipes and `move.json` join files can already change, so a small model never has to invent a pose to show personality:

| Dial | Words that set it | Values | What it changes | Mark |
|---|---|---|---|---|
| **Wind-up speed** (speed class) | fast, quick, nimble / steady / heavy, huge, slow | × 0.7 / × 1.0 / × 1.6 on the wind-up and wait. The strike stays 4 (basic) or 5 (heavy) frames | when the hit lands | verified ratios [S4]; tested in lint (M3) |
| **Body size** (extent) | bold, proud, aggressive / plain / shy, careful, cold | × 1.2 / × 1.0 / × 0.8 on the hips' turn and tilt, the back's tilt, the hips' sink and the stance width | how much of the body takes part | sources F12, F13; numbers **guess**; tested in lint (M3) |
| **Hold after the hit** | confident, showy, calm / plain / nervous, hasty | + 6 / 0 / - 8 frames on the held pose after the follow-through | how long the viewer sees the hit pose | B10, B11 for the long hold; numbers **guess**; tested (M3) |
| **Way home** (recovery) | lazy, sleepy, relaxed / plain / brisk, disciplined, eager | × 1.4 / × 1.0 / × 0.8 on the time from the end of the hold to the idle | how the move ends | B05 (lazy = slower recovery); numbers **guess**; tested (M3) |

Two more choices are words, not numbers, and go into the description of each move:
- **Limbs and contact**: what the character hits with and what they never use (F6). A strict swordswoman never kicks.
- **One habit and one ending gesture** that repeat across moves: Gintoki's bokuto on the shoulder, a sheathe with a click, brushing the coat (B04 rule Z17 and its ending moves).

What the dials must *not* do: change the strike length (A03), make the body smaller than A05's paper check floor (section 2.7), or move hit and stagger timing away from the cast's shared numbers (F3).

### 2.6 Keeping the set consistent and each move different

**Consistent (one character, all clips):**
- Every clip starts and ends on that character's own idle pose, or on its ready loop (B01, A09). Then the character never pops between moves. **verified** in those reports.
- One stance for idle, ready and victory; the weapon rests in the same place (A10 rule 18).
- One personality line, applied to every move, including hits and defeat: Percival looks displeased when defeated (F6).
- The same dial settings on all three attacks, so the character keeps one tempo.

**Consistent (whole cast):** one timing table per move type (A03, B09); reactions and stagger clips share one length (F3); small characters lunge further so every first hit lands at the same distance (B09 F17).

**Different (the three attacks of one character).** In Star Rail, a hero's basic and skill reach clearly different first big poses. I compared the pose two frames after the first strong burst of movement in each clip (M2; this picks the first strike or near it, not always the exact contact):

| Hero | Basic: pose distance from idle | Skill: distance from idle | Basic against skill | Light hit against heavy hit |
|---|---|---|---|---|
| Archer | 43.5° | 33.3° | 56.1° | 26.1° |
| Gilgamesh | 16.6° | 19.9° | 22.4° | 32.6° |
| Mydei | 39.2° | 49.2° | 54.3° | 35.9° |
| Phainon | 50.6° | 37.8° | 37.4° | 29.1° |
| Saber | 57.0° | 53.3° | 50.6° | 28.2° |
| Welt | 15.5° | 23.0° | 21.1° | 33.4° |
| **Middle value** | **41.4°** | **35.6°** | **44.0°** | **30.9°** |

(Average angle between the two poses over the 20 main bones; **verified**, measured.) The basic and the skill of one hero differ about as much as each differs from standing still. Where a hero's two attacks are close (Gilgamesh, Welt, about 21°), the difference comes mostly from the arms (Gilgamesh: arms 39.7°, torso 11.3°): both of them stand and gesture, and the effects carry the rest. The arms differed most in four of six heroes (M2).

My rule for a small model, which needs words rather than angles: **each pair of attacks must differ in at least two of five tags**: swing direction (down, across, up, thrust, many), leading limb (right, left, both, foot), footwork (stand, step, low, turn, leap), number of hits, and height (low, middle, high, all). `moveset_check.py` checks this. **guess** for the rule; it matches F8's advice and the Star Rail distances above.

**Escalation.** Stronger moves get a longer wind-up wait, more hits, a longer hold and a longer way home, never a slower strike (A03). In Star Rail the skill is 1.3 to 1.7 times the basic's length (F3 table). **verified** (measured)

**Readable.** Each attack's wind-up, hit and hold must each pass A05's paper check, and the hit pose must read from the battle camera (A05, B10). Smash: the wind-up warns, the hit pose shows power, the follow-through shows the opening (F8).

### 2.7 Tests

**M3. The four dials on one base attack.** Base: `B10Control`, A03's light slash timing as used in B10 (80 frames, contact at frame 26). I made four variants with `persona_dials.py` and checked each with lint (moment `basic`) and A05's paper check:

| Recipe | Dials | Contact frame | Length | Lint | Chest swing | Hip turn | Feet apart | Sink |
|---|---|---|---|---|---|---|---|---|
| `B10Control` (base) | none | 26 | 80 | 0 fail, 0 warn | 70.0° | 22° | 0.34 m | -0.11 m |
| `C08BoldBasic` | wind-up 0.7, hold +6, home 0.8, size 1.2 | 19 | 73 | 0 fail, 0 warn | 75.6° | 26.4° | 0.41 m | -0.13 m |
| `C08TimidBasic` | wind-up 1.3, hold -8, home 1.0, size 0.8 | 33 | 79 | 0 fail, 0 warn | 64.4° | 17.6° | **0.27 m** | -0.09 m |
| `C08LazyBasic` | home 1.4 | 26 | 91 | 0 fail, 0 warn | 70.0° | 22° | 0.34 m | -0.11 m |
| `C08GintokiBasic` | wind-up 0.7, hold +6, home 1.4 | 19 | 90 | 0 fail, 0 warn | 70.0° | 22° | 0.34 m | -0.11 m |

**verified** (tested; recipe numbers only, not built on a model, not watched). Findings:
- My first bold version scaled the back's twist too and got a lint warning (back twist 36°, limit 35°). Putting the extra turn in the hips fixed it. So the size dial changes the hips, the back's tilt, the sink and the feet, and leaves the back's twist and the arms alone.
- The timid version's feet end 0.27 m apart, below A05's 0.35 m paper mark (the base itself is at 0.34 m). **Shrinking the whole body makes the pose dull before it makes it shy.** Use F13 instead: keep the stance (lower body) and contract the upper body: elbows in, shoulders up a little, head down, eyes still on the target. That needs a hand-made key, not a dial, so it is a word in the move's description.
- All five stay inside the basic's length budget in `animate-moves` (1.2 to 2.0 s, 72 to 120 frames).

**M4. The sheet checker.** On the example sheet in section 5.1: PASS with 2 LOOK lines (two "never" phrases only a reader can judge). On a copy where the light attack had the same tags as the basic except height, and the sheet said "Never: kicks" while the heavy mentioned a kick: 2 FIX lines, exactly those two faults. On today's `pipeline/gintoki/moves.md`: 25 FIX lines, because it predates the sheet (no sheet fields, no tags, no lines for hits, stagger, defeat, victory, entrance). **verified** (tested)

### 2.8 The steps for a small model

1. Read the owner's description and the model. Fill in every line of the sheet (2.9). Where the owner gave no word, write the plainest choice (standard, normal) and mark it `(my guess)` for the owner.
2. Run `python3 docs/research/animation/results/C08-scripts/moveset_check.py pipeline/<id>/moves.md`. Fix every FIX line.
3. Make the clips in this order, because each one is used by the next: idle (stance, A10), ready loop, basic, light, heavy, hits, stagger, defeat, victory, entrance. Take real clips first (`animate-moves`).
4. For each attack, apply the sheet's four dials with `persona_dials.py` or with the same numbers in a `move.json` join file (`speed`, `hold`, `blend`).
5. Lint each, then picture it, then check it against the sheet: does it obey "Never", does it show the habit or ending gesture, does it differ from the other two attacks in two tags.

### 2.9 The fill-in sheet

Put this block at the top of `pipeline/<id>/moves.md`, then the move lines. Every answer is plain words. The three lines with fixed choices are what `moveset_check.py` and the dials read.

```
## Sheet

Who: <one line: who they are, in the owner's words>
Body: <short / medium / tall>, <light / medium / heavy build>
Weapon: <what, which hand, where it rests while waiting>
Moves like: <a real skill or sport: kendo, boxing, ballet, a brawler>
Personality: <three words>
Speed class: <fast / standard / heavy>
After a hit: <brisk / normal / lazy>
Stance: <open / closed / open legs, closed arms>
Never: <things they never do, separated by commas: kicks, turns their back>
Habit: <one small gesture they repeat>
Big moves end with: <the ending gesture: sheathe, weapon on the shoulder, brushes the coat>
Defeat: <how they lose: angry, surprised, calm>
Victory: <how they win>
Entrance: <how they arrive>

## Moves

- <Name> | idle | <what it looks like>
- <Name> | ready | <what it looks like>
- <Name> | basic | <what it looks like> | swing=<down/across/up/thrust/many> lead=<right/left/both/foot> feet=<stand/step/low/turn/leap> hits=<number> height=<low/middle/high/all>
- <Name> | light | <...> | swing= lead= feet= hits= height=
- <Name> | heavy | <...> | swing= lead= feet= hits= height=
- <Name> | light_hit | <...>
- <Name> | heavy_hit | <...>
- <Name> | stagger_start | <...>
- <Name> | stagger_loop | <...>
- <Name> | stagger_recover | <...>
- <Name> | defeat | <...>
- <Name> | victory | <...>
- <Name> | entrance | <...>
```

How the words become dials:

| Sheet line | Dial |
|---|---|
| Speed class: fast / standard / heavy | wind-up × 0.7 / 1.0 / 1.6 |
| After a hit: brisk / normal / lazy | way home × 0.8 / 1.0 / 1.4 |
| Personality has bold, proud, fierce, wild | size × 1.2 |
| Personality has shy, careful, cold, gentle | size stays 1.0; contract the upper body by hand (2.7) |
| Personality has confident, calm, showy, cool | hold + 6 frames |
| Personality has nervous, hasty, eager | hold - 8 frames |

## 3. Rules table

| Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 1. Fill in the whole sheet before making any clip | 14 sheet lines | all | `moveset_check.py`: no FIX | F6, M4 | verified practice; tested script |
| 2. A hero needs 14 clips plus the ultimate; an enemy 13 | list in F4 | all | the sheet has a line for every moment; `tools/pipeline.sh board` shows none missing | F1, F2, F4 | verified (measured) for Star Rail; guess for "must" |
| 3. Keep one timing for reactions and states across the cast | stagger start about 107, loop 150, recover 100, revive 90, heavy hit about 130, light hit about 93 frames (Star Rail lengths) | hits, stagger, revive | script: clip lengths within about 10 % of the cast's | F3 | verified (measured) |
| 4. Put the personality in the attacks, stance and ends of moves, not in bigger idle motion | | attacks, idle, defeat, victory | eye: read the sheet, then the picture strip | F3, F6, A10 | verified sources; guess for our use |
| 5. Speed class on the wind-up only | × 0.7 / 1.0 / 1.6; strike 4 or 5 frames | basic, light, heavy | lint; contact frame ÷ base contact ≈ factor | F7, B09 | verified ratios; tested (M3) |
| 6. Way home slower for lazy, quicker for brisk | × 1.4 / 1.0 / 0.8 | basic, light, heavy | frames from end of hold to idle against the template | B05, M3 | reported idea; guess numbers; tested |
| 7. Hold longer for confident, shorter for nervous | + 6 / - 8 frames | basic, light, heavy | lint; total length stays in budget | B10, B11, M3 | guess numbers; tested |
| 8. Size up for bold: hips' turn and tilt, back tilt, sink, stance | × 1.2; back twist stays under 35° | basic, light, heavy | lint (back twist warning), paper check | F12, F13, M3 | guess numbers; tested |
| 9. Never shrink a timid character's stance; contract the upper body instead | feet stay 0.35 m or more apart at contact; elbows in, head down | attacks, idle | paper check feet ≥ 0.35 m | F13, M3 | tested |
| 10. Make the three attacks different | each pair differs in at least 2 of 5 tags (swing, lead, feet, hits, height) | basic, light, heavy | `moveset_check.py` | F8, M2 | guess rule; measured support |
| 11. Escalate by time around the strike | the next attack is about 1.3 to 1.7 × longer; more hits, longer wait and hold | basic → light → heavy | clip lengths | F3, A03 | verified (measured) |
| 12. Every clip starts and ends on the character's own idle or ready pose | largest bone difference under 1° (B01) | all except defeat | `move.sh try` (A09 pop check) | B01, A09 | verified in those reports |
| 13. Respect the "Never" line in every move, hits and defeat included | | all | `moveset_check.py`, then eye | F6 | verified practice |
| 14. Repeat one habit or ending gesture across the big moves | at least light and heavy | light, heavy, victory | eye | F6, B04 | reported |
| 15. Let the weapon limit the body | a heavy or tied weapon allows no sweeping, light moves | all | eye | F6 (Mei) | verified |
| 16. Show the cost of a strong move | longer recovery after the heavy than after the basic | heavy | frames from contact to idle | F8 | reported |
| 17. Use timing as the main personality signal, not lightness | sudden or sustained first; never rely on "light" alone | attacks | eye | F14 | verified (study) |
| 18. Plainer enemies are fine | no ready pose, no ending gesture | enemies | none | F2, F11 | verified (measured); reported |
| 19. Write the move description as what the viewer sees, before and after the hit too | one line per move | all | eye | F9 | verified |
| 20. Mark every guess on the sheet for the owner | `(my guess)` after the word | sheet | read the sheet | this report | guess |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Two characters feel the same | same clips and timing, no sheet | fill in the sheet; give them different dials and a different stance (rules 1, 4) |
| One character's three attacks look alike | they share swing, lead and feet | change two tags on one of them (rule 10) |
| A shy character looks dull, not shy | the whole body was shrunk | keep the stance, contract the upper body (rule 9) |
| A heavy character feels slow and annoying | the strike or the reactions were slowed too | slow only the wind-up and the way home; keep strike and hits at the cast's numbers (rules 3, 5) |
| A lazy character looks broken at the end of a move | the recovery was slowed but still pops into the idle | end on the idle pose exactly (rule 12), then slow the blend |
| A character gets hit "out of character" | hit and defeat clips taken from a stock set with no thought | write hit and defeat lines in the sheet; check "Never" (rule 13) |
| The heavy does not feel stronger than the basic | same length, same hold | longer wait, longer hold, more hits, longer way home (rule 11) |
| The move breaks the turn's pace | dials stacked: slow wind-up, long hold, lazy return | check the total against `animate-moves` budgets; take the hold down first |
| A move fails lint after the size dial | the back's twist was scaled | scale the hips, not the back (rule 8) |
| The weapon floats through sweeping moves | moves chosen without the weapon in mind | rule 15: pick moves the weapon allows |

## 5. Worked example

### 5.1 A filled-in sheet: Gintoki

The owner's own words in `pipeline/gintoki/moves.md` are: "He is lazy when waiting and very sharp when he strikes", two swords at the left hip, a quick-draw light attack and a two-sword heavy. The rest of this sheet is my example of how a small model would fill it in (**guess**: the owner should correct it). It is saved as `C08-scripts/example_moves.md` and passes `moveset_check.py` (M4).

```
Who: a lazy-looking samurai who is very sharp when he strikes
Body: medium height, medium build
Weapon: wooden sword (bokuto) and a katana in its sheath, both at the left hip, right-handed
Moves like: kendo and iaido (quick-draw), with rough street-fight kicks only when he is losing
Personality: lazy, unbothered, sharp
Speed class: fast
After a hit: lazy
Stance: open legs, closed arms
Never: rushes back home, poses heroically before a strike
Habit: rests the bokuto on his shoulder
Big moves end with: rests the bokuto on his shoulder, or slides the katana home with a click
Defeat: sits down heavily, annoyed rather than hurt
Victory: scratches his head, bokuto on the shoulder
Entrance: walks in slouching, then turns to face the enemy
```

The three attacks' tags: basic `swing=down lead=right feet=step hits=1 height=high`; light `swing=across lead=right feet=low hits=1 height=middle`; heavy `swing=many lead=both feet=turn hits=4 height=all`. Basic and light differ in swing, feet and height; both differ from the heavy in four or five tags.

Dials from the sheet: speed class fast → wind-up × 0.7; after a hit lazy → way home × 1.4; "sharp" and "unbothered" read as confident → hold + 6; no bold word → size 1.0.

### 5.2 One move in key poses: `C08GintokiBasic`

```
python3 docs/research/animation/results/C08-scripts/persona_dials.py docs/research/animation/results/B10-scripts/B10Control.json C08GintokiBasic.json --beats 16,22,26,33,48,76 --windup 0.7 --hold 6 --recover 1.4 --extent 1.0 --name C08GintokiBasic
python3 tools/anim/lint_recipe.py C08GintokiBasic.json --moment basic      # PASS, 0 FAIL, 0 WARN
```

| Beat | Base frame | Gintoki frame | What happens |
|---|---|---|---|
| Wind-up reached | 16 | 11 | hips turned back 22°, right arm drawn back, head turned 22° toward the target |
| End of the wait | 22 | 15 | the same pose held 4 frames (6 in the base): fast, no show before the strike |
| Contact | 26 | 19 | the arm whips across in 4 frames; hips lead by 2 frames, back by 1 (A03) |
| Follow-through | 33 | 26 | hips turned 20° the other way, arm across the body |
| End of the hold | 48 | 47 | held 21 frames (15 in the base): he looks at the result, unbothered |
| Home | 76 | 86 | 39 frames back to the idle (28 in the base): lazy |
| Length | 80 | 90 (1.5 s) | inside the basic's 1.2 to 2.0 s budget |

The hips' keys sit at 9, 13, 17, 26, 47 and 84, two frames ahead of the arm, as in the base. What this recipe does not yet show from his sheet: the draw from the left hip and the bokuto on the shoulder at the end. Those come from a real clip or a hand-made key in the join file, as `animate-moves` says. **verified** (tested, recipe only; not built on his model, not watched)

### 5.3 The same attack for three other characters

| Character (sheet words) | Command dials | Contact | Length |
|---|---|---|---|
| bold, fierce, fast, brisk | `--windup 0.7 --hold 6 --recover 0.8 --extent 1.2` | 19 | 73 |
| shy, careful, standard, normal | `--windup 1.3 --hold -8` (size stays 1.0 by rule 9; contract the upper body by hand) | 33 | 79 |
| calm, standard, lazy | `--recover 1.4` | 26 | 91 |

The shy row is saved as `C08-scripts/C08ShyBasic.json`: lint 0 fail, 0 warn, feet 0.34 m apart as in the base (**tested**). The timid recipe in M3 used size 0.8, which rule 9 now forbids.

## 6. What is unknown or disputed

- **No studio has published a full clip list for a turn-based anime game.** The list in F4 is what Star Rail's exported files contain and what our game's slots need; that HoYoverse treats these as its required set is a **guess**.
- **That Star Rail planned shared reaction lengths** (F3) is my reading of measured lengths; it could also come from a shared rig template.
- **The dial numbers** (1.2, 0.8, + 6, - 8, 1.4) are my judgement. Only the speed-class ratios come from a developer (F7). Nobody has watched the variants in Godot, and the owner has not judged them.
- **Personality reading differs between viewers.** The arts literature says its mappings are starting points, not truths (F12), and in the 2021 study even trained performers' "light" movement was recognised only 41 % of the time (F14). Cultural differences in body language were not studied here.
- **The pose distances in M2** use the pose two frames after the first strong burst, not a hand-marked contact frame, and local bone angles; they show the size of the difference, not where the hit lands.
- **Personality in hits and defeat**: Granblue and Overwatch show it in walk, reload and defeat, but I found no published numbers for how much a hit reaction can change before it stops reading as a hit. Keep hits at the cast's timing (rule 3) and change only the pose and face.
- **Sakurai's own words** were read through a summary (F8); the original videos were not watched.
- Riot's animation blog posts (for example on Xayah and Rakan) no longer open; only the clarity article could be read.

## 7. Sources

| Code | Source | Used for | Mark |
|---|---|---|---|
| S1 | Valve, Dota 2 Workshop, "Creating Non Player Characters": https://dota2.com/workshop/requirements/npcs | F5 | verified |
| S2 | Mark Brown (Game Maker's Toolkit), "How a Smash Bros. Fighter is Designed", a summary of Sakurai's videos, columns and talks: https://gmtk.substack.com/p/how-a-smash-bros-fighter-is-designed | F5, F8 | reported |
| S3 | Gameranx, 30 August 2023, on Sakurai's video about hit animations: https://gameranx.com/updates/id/474375/article/masahiro-sakurai-reveals-insane-details-put-into-hit-animations-for-smash-bros/ | F5 | reported |
| S4 | CGWORLD, "キャラクターの個性と爽快感を両立するための工夫～『グランブルーファンタジー リリンク』（3）アクション編", 29 May 2024: https://cgworld.jp/article/202405-cgw309-relink03.html | F5, F7 | verified |
| S5 | 80.lv, "David Gibson: Animating Mei in Overwatch", 23 June 2016: https://80.lv/articles/david-gibson-animating-mei-in-overwatch | F6 | verified |
| S6 | Inven Global, "How Overwatch's first-person animation breathed life into heroes" (Matt Boehm, GDC 2017): https://labs.invenglobal.com/articles/1187/how-overwatchs-first-person-animation-breathed-life-into-heroes | F6 | reported |
| S7 | Game Developer, "Conveying character personality through animation" (Mike Jungbluth, Nordic Game 2014), 21 May 2014: https://www.gamedeveloper.com/design/conveying-character-personality-through-animation | F9 | verified |
| S8 | Famitsu, CEDEC 2024 report on motion actors (Hideki Sugiguchi, Mao), 28 August 2024: https://www.famitsu.com/article/202408/15778 | F9, F13 | reported |
| S9 | League of Legends, "Clarity in League", 12 March 2021: https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/ | F10 | verified |
| S10 | Michael Neff, "Lessons from the Arts: What the Performing Arts Literature Can Teach Us About Creating Expressive Character Movement" (book chapter, about 2014): https://www.cs.ucdavis.edu/~neff/papers/LessonsFromTheArts.pdf | F12, F14 | verified |
| S11 | 4Gamer, CEDEC 2025 report on Masataka Ishiguro's talk, 6 August 2025: https://www.4gamer.net/games/991/G999104/20250728051/ | F13 | reported |
| S12 | Kim, Neff and Lee, "The Perceptual Consistency and Association of the LMA Effort Elements", ACM Transactions on Applied Perception, 2021: https://www.cs.ucdavis.edu/~neff/papers/TAP__The_perceptual_consistency_and_association_of_the_LMA_Effort_Elements.pdf | F14 | verified |
| S13 | Chi, Costa, Zhao and Badler, "The EMOTE Model for Effort and Shape", SIGGRAPH 2000: https://www.cis.upenn.edu/~badler/siggraph00/emote.pdf | F15 | verified |
| S14 | PlatinumGames blog, Hiroshi Katagiri's posing seminar, 21 June 2017: https://www.platinumgames.com/official-blog/article/9457 (a pose's "directional flow" and centre of gravity carry the character; small changes to an arm angle or a twist change the impression) | background for F12 | verified |
| S15 | Game Developer, "Making a splash: how Wuthering Waves' characters draw players into its world", 23 July 2024: https://gamedeveloper.com/design/making-a-splash-how-wuthering-waves-characters-draw-players-into-its-world (idles that show a side of the character, intro and menu moves) | background for F6 | reported (a writer's reading of the game) |

Reports in this folder used as sources: A03, A05, A09, A10, B01, B04, B05, B09, B10, B11 (each marked where used).

**Measurements (all run on 2026-12-23 on this repo, commit `3a44479`):**

| Code | What | Script and output |
|---|---|---|
| M1 | Clip list and length of every `Ani_*` clip of 6 heroes and 3 enemies | `C08-scripts/m1_clips.py` → `m1_out.txt`, `m1_clips_out.json` |
| M2 | Pose distances: basic and skill from idle and from each other; light against heavy hit | `C08-scripts/m2_distinct.py` → `m2_out.txt`, `m2_out.json` |
| M3 | Four dial variants of `B10Control`, lint and paper check | `C08-scripts/persona_dials.py`, `paper_check.py`; recipes `C08*.json` (plus `C08ShyBasic`, section 5.3) |
| M4 | Sheet checker on the example, a broken copy and today's Gintoki sheet | `C08-scripts/moveset_check.py`, `example_moves.md` |
