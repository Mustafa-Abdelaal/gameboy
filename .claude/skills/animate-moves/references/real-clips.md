# Catalogue of real Star Rail clips on Gintoki

A clip is a ready-made piece of movement. These were made by the game's animators and moved onto
Gintoki. **Pick real clips before hand-writing poses.** To use one as part of a move, write
`{"clip": "imported/<name>"}` in a `.move.json` (SKILL.md).

## Read this first

- **Travel:** no `imported/` clip moves him across the floor. He only goes up and down (crouch,
  jump). If he must get from here to there, the move or the battle code does that.
- **Times** are seconds inside the clip. "Freeze" is a good single moment to hold as a pose.
  They were read from 9 pictures per clip, so check them on your own strip.
- **Swords:** `bokuto` is the wooden sword, `katana` the steel one.
  - `hip` = both swords at the hip, hands empty
  - `katana` = steel sword in the right hand, wooden one at the hip
  - `stick` = wooden sword in the right hand, katana sheathed at the hip
  - `both` = katana right hand, bokuto left hand
- **Standing** = he is upright at that end, so it joins well onto the idle.
- The black trousers or legs sometimes poke through the white robe. That is the model.

## Proven formulas (the "Best picks")

Each of these was run with `move.sh try`, passed its checks and was looked at (2026-12-23). Copy
the JSON, then change one number at a time. A **part** is one piece cut from one clip. `from`/`to`
are seconds inside that clip, `speed` plays it faster or slower, `hold` freezes the last moment,
`blend` is the time spent sliding into the **next** part, and `swap` lets a sword change hands.

### Lazy idle. Looks good

Relaxed stand, one lazy hand up to his face and brow, back down. The breathing is faint and the
arms hang a little away from the body.

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 3.0},
  {"clip": "imported/HSR_Idle_HeadScratch", "from": 0.6, "to": 4.8, "blend": 0.5},
  {"clip": "imported/Mix_Idle", "from": 6.0, "to": 8.33, "blend": 0.6}
], "loop": true}
```

### One-handed wooden sword hit (basic). Good

Crouch, stick raised high overhead, a big chop down into a deep lunge held about 0.5 s, back to the
idle (2.6 s). Passed with no problems. Weak point: after the hold he goes straight back to the idle
with no rise of its own.

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 0.1, "swap": true},
  {"clip": "imported/HSR_Phainon_Basic", "to": 0.3, "speed": 0.5, "hold": 0.1, "blend": 0.12, "swap": true},
  {"clip": "imported/HSR_Phainon_Basic", "from": 0.3, "to": 0.65, "speed": 1.2, "hold": 0.45, "blend": 0.3, "swap": true},
  {"clip": "imported/Mix_Idle", "to": 0.5, "blend": 0.4}
]}
```

### Quick-draw and pass (light). Weak, improve before using

A side-on stance with both hands on the hilt for about 0.7 s, a step into a very deep lunge held
for about 0.8 s, a short rise, a sheathe, back to the idle (3.5 s). The held lunge looks good.
Weak points: the stance is not a low crouch, the draw cut itself is hardly visible (the blade is a
thin line and his arms cover it in front view), and the sheathe is hurried. He also turns his back
in the stance and his arm crosses his face during the draw.

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 0.1, "swap": true},
  {"clip": "imported/HSR_Draw_Stand", "from": 0.6, "to": 0.9, "hold": 0.4, "blend": 0.3, "swap": true},
  {"clip": "imported/HSR_Follow_LongLunge", "from": 1.2, "to": 1.7, "hold": 0.35, "blend": 0.06},
  {"clip": "imported/HSR_Follow_LungeToStand", "from": 1.0, "to": 1.6, "speed": 1.6, "blend": 0.1},
  {"clip": "imported/Mix_Sheathe", "from": 0.9, "to": 1.4, "speed": 1.6, "blend": 0.25, "swap": true},
  {"clip": "imported/Mix_Idle", "to": 0.3, "blend": 0.3}
]}
```

### Two-sword string (heavy). Good, the best of the set

Swings, low crouch, leap with the swords crossed overhead, tumble, deep lunge, back to the idle.
The big X cut reads more as a crossed wind-up and a lunge than as a clear X. The rise from the
lunge to the idle is quick.

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 0.1, "swap": true},
  {"clip": "imported/HSR_TwoSword_String", "to": 1.5, "speed": 1.3, "blend": 0.2, "swap": true},
  {"clip": "imported/HSR_Two_CrossCut", "from": 0.1, "to": 1.6, "speed": 1.2, "hold": 0.25, "blend": 0.18, "swap": true},
  {"clip": "imported/Mix_Idle", "to": 0.5, "blend": 0.4}
]}
```

### Near misses (look better in one place, but failed a check, so not formulas)

- **Lower quick-draw stance:** in the light formula, replace the `HSR_Draw_Stand` part with
  `{"clip": "imported/HSR_Saber_LowReady", "from": 0.1, "to": 0.15, "hold": 0.8, "blend": 0.22, "swap": true}`,
  give the first idle part `"blend": 0.25`, and use follow-through `"hold": 0.5`. The crouch is
  far better, but the left hand turns 61 degrees in one frame going into it (limit 60).
- **Spread-swords finisher:** in the heavy formula, replace the `HSR_Two_CrossCut` part with
  `{"clip": "imported/HSR_Archer_Basic", "from": 0.3, "to": 1.35, "hold": 0.3, "blend": 0.3, "swap": true}`.
  The held wide pose facing us is the best finisher seen, but the right elbow bends backwards in
  the join from the string (17 to 18 degrees).
- `HSR_March_Enhanced` from 0 to 1.45 (speed 1.1, hold 0.3) in the same place **passes**: overhead
  wind-up, knee, held deep lunge. Not clearly better than the current cross cut, so not swapped in.

## What does NOT exist

- **No sheathing clip from Star Rail.** The only one is `Mix_Sheathe`, from Mixamo (a free animation
  library).
- **No true low quick-draw with a clear grip.** `HSR_Saber_LowReady` is properly low with the
  hands near the waist, but the grip on the hilt is not clearly visible. `HSR_Draw_Stand` has the
  hands on the hilt, but he is only slightly bent. `HSR_Draw_Crouch` is low with the hands in front
  of the chest.
  `Mix_Draw` at 0.43 also has a hand on the hilt, but he is only slightly bent.
- No relaxed idle from Star Rail that really breathes. The other characters' stand-by clips
  (archer, phainon, welt, mydei) are one frozen arms-out pose. `Mix_Idle` (Mixamo) is the one that
  breathes, faintly.
- No big clear X cut with two swords.

## Idle

All standing to standing, swords `hip`.

- `Mix_Idle` (8.33, Mixamo, loops) relaxed stand, arms down, swords at the hip, faint breathing and
  weight shift. **The base idle.** Start and end attacks on it.
- `HSR_Idle_Welt` (1.67) **do not use**: frozen, with the right arm held out sideways, palm open.
- `HSR_Idle_HandOnHip` (4.43) right fist on his hip (0.6 to 2.8), then both arms hang slightly out.
  Freeze 1.6.
- `HSR_Idle_HeadScratch` (11.0) arms relaxed, lifts the right hand to his face and over his brow
  (1.4 to 7), reaches out, touches the swords (9.6), relaxes. A bored fidget. The arm looks
  stretched out around 7.2 to 8.4, so cut at 4.8.
- `HSR_Idle_ChestHand` (6.75) right hand to chest, then chin, then holds it out to the front
  (about 4.5), back down by 6.
- `HSR_Idle_OpenHand` (2.0) almost still, left hand raised open at chest height.

## Basic attacks (`Skill01`)

In Star Rail `Ani_Skill01` **is** the basic attack and `Ani_Skill01_Ready` its ready stance
(`Skill02` is the skill, `Skill11` March 7th's enhanced attack, `Maze*` the overworld). All end
standing.

- `HSR_Phainon_Basic` (2.25) `stick`. Crouch, sword raised high overhead (0.3), chops down into a
  deep lunge held 0.6 to 1.05, small hop (1.3), stands with the sword upright (1.7 on). **Best
  one-handed hit.**
- `HSR_Saber_Basic` (2.77) `katana`. Very low crouched slide (0.2 to 0.4), rises into a wide stance
  held 0.75 to 1.5, hop (1.9), lands with the sword held level.
- `HSR_Saber_LowReady` (0.35, the crouch cut from Saber's basic) katana **at the hip**. Very low,
  hunched, hands low by the waist (not clearly gripping the hilt). **The quick-draw stance.**
- `HSR_Acheron_Basic` (2.83) `katana`. Back to us, low twisting step (0.4 to 0.6), wide stance with
  the sword arm high behind (0.75 to 1.3), knee up, relaxed stand from 2.3.
- `HSR_March_Basic` (2.50) `both`. Swords raised, crouch, big flying spin (0.7 to 1.1), crossing
  steps, second jump (2.0). Showy, leaves the ground twice.
- `HSR_March_Enhanced` (3.67, `Skill11`) `both`. Swords wound up overhead, drop to a knee (0.7),
  deep lunge held 1.0 to 1.6, hop (2.0), stands.
- `HSR_Archer_Basic` (2.92) `both`. Crouch, turning cuts (0.4 to 0.6), low gather, then a wide
  stance facing us with both swords spread high and out (1.0 to 1.5), jump, stands. **Best
  two-sword finisher.**
- `HSR_Saber_BasicReady`, `HSR_Acheron_BasicReady` `katana`, `HSR_Phainon_BasicReady` `stick`: all
  settle within 0.4 s into a calm upright side-on stand. None is a low stance.

## Basic hit (one-handed, wooden sword)

All `stick`, standing to standing. No Star Rail one here shows the hand pulling the stick off the hip: the stick is
already in his hand at time 0. Do the take-from-hip as a part before the clip.

- `HSR_Basic_LeapCut` (2.58, March 7th) jumping crouch, stick raised overhead (by 0.12), strikes
  down very fast, stands with the stick low to the side. Best wind-up.
- `Mix_HorizontalSlash` (2.40, Mixamo) clear sideways wind-up, wrapped low finish. Turns the hips a
  lot, so joining back to the idle can snap.
- `HSR_Basic_KneelCut` (2.40) **no readable hit**. Drops low onto a knee with the stick held forward (0.3 to 0.9),
  sweeps it up (1.2), rises to standing (1.8 on). Freeze 0.6.
- `HSR_Basic_StickThrust` (2.50) stick swings back low, then straight out in front at arm's length
  (0.62), up over his head (0.94), held level at the waist, small twirl at the end. Stays upright.
  Freeze 0.62.
- `HSR_Basic_StickTwirl` (3.62) stick raised beside the head, then held level and twirled, ends
  standing still (1.8 on). Casual, not really a hit.

## Stance (held ready poses)

- `HSR_Draw_Stand` (1.33) `katana` sheathed with a finger of blade showing. A calm side-on stance,
  both hands at the left hip on the hilt, knees only slightly bent. **Not a low crouch.**
- `HSR_Draw_Crouch` (1.30) `katana` sheathed with a finger of blade showing. From standing, one arm
  sweeps up, then a deep low crouch, hunched forward (0.5 to 1.3). Hands are not on the hilt.
  Ends crouched. Freeze 0.6.
- `HSR_Stance_TwoSword` (2.33) `both`. Stands still, katana low on the right, stick held level on
  the left. Standing.
- `HSR_Stance_TwoHandGuard` (2.00) `katana`. Side-on, wide feet, sword held across the chest with
  the right hand; the left hand does not grip it. Still pose.
- `HSR_Stance_OneSword` (2.00) `katana`. Katana held straight up at shoulder height. Still pose.
- `HSR_Stance_FightOpenHand` (2.33) `hip`. Wide leaning brawler stance, left hand up like a claw.
  Still pose.
- `HSR_Stance_Kneel` (2.50) `both`. Starts crouched, kneels on one knee with the swords crossed
  and raised (freeze 1.4), stands by 1.9.
- `HSR_Sword_RaiseWide` (1.00) `both`. On one leg, both swords spread wide, held. Heavy wind-up.

## Follow-through (the end of a cut)

- `HSR_Follow_LongLunge` (3.75) `katana`. Low crouch, sword wound up by the head (0.5 to 0.9), then
  a very deep long lunge, both arms stretched forward, held 1.4 to 3.75. **Ends in the lunge.**
  Freeze 1.9.
- `HSR_Follow_LungeToStand` (2.50) `katana`. Starts in that same lunge (0 to 0.9), rises (1.25),
  stands with the sword held level near his chest (1.6 on). Join straight after `LongLunge`.
- `HSR_Follow_ArmBack` (0.95) `katana`. Wide stance, small hop with a knee up (0.4), lands wide
  with the sword arm straight out behind him and the other hand by his face. **Ends low.**
  Freeze 0.83.
- `HSR_Follow_DeepLunge` (0.60) `katana`. Wide stance, then a very low lunge with the hilt by his
  face (0.22 to 0.45), turns and crouches. Ends low. Freeze 0.3.
- `HSR_Follow_WideToStand` (4.67) `katana`. Deep lunge with the sword arm back and up (0.6),
  crouch (1.2), stands with the sword raised over his head (1.8 to 2.9), turns away and lowers it.
  Ends standing, turned partly away.
- `HSR_AfterCut` (1.60) `katana`. Sword comes down, he stands half turned away, blade low.
- `HSR_Cut_Crouch` (2.80) `katana`. Blade already out: very low hunched crouch (0.35 to 1.4), draws
  the sword across (1.75), stands relaxed (2.1 on). Freeze 0.7.
- `HSR_Cut_KneelBack` (2.25) `katana`. Lunge with the sword high behind (0.3), kneels holding it
  low behind (0.6 to 1.1), hop (1.4), stands with it raised. Freeze 0.85. His back is to us
  there, so joining to a front-facing clip snaps the hips.
- `HSR_Cut_SpinDraw` (2.83) `katana`. Back to us, turning cut with the arm high behind (0.7 to 1.1),
  knee up with the sword level in both hands (freeze 1.77), stands wide. Starts standing turned
  away, ends standing.

## Sheathe and draw

These two are Mixamo clips, not Star Rail. Both are `katana`, in a wide bent-knee stance, upright.

- `Mix_Sheathe` (1.67) sword held low on the right (0 to 0.3), lifted high (0.5), brought across with
  the blade angled to the left hip (0.7 to 1.2), in the sheath by 1.45, arms down. Freeze 1.2 for
  "almost sheathed", 1.67 for done. For the slow anime re-sheathe, play it at half speed or slower.
- `Mix_Draw` (1.50) stands with both swords at the hip, right hand reaches to the hilt (0.43), pulls
  the blade out over his head (0.86), ends with it held out on the right (1.07 on). Freeze 0.43 for
  "hand on hilt".
- `HSR_Show_BladeLevel` (4.50) `katana`. Rises from a crouch and holds the sword level in front of
  his chest with both hands (0.6 to 1.7), then lowers it. Not a sheathe, but a quiet "after" pose.

## Two swords (heavy attack)

All `both`, standing to standing unless said.

- `HSR_TwoSword_String` (1.90) swings, a turn, a low lunge that holds. **Ends low.** The katana
  hangs a bit low in that last lunge.
- `HSR_Two_CrossCut` (2.00, March 7th) leap with both swords crossed overhead, tumble, deep lunge
  with the katana forward and the stick raised.
- `HSR_Two_LungeCut` (2.58) wide low lunge, katana cocked behind the head, stick pointing forward
  (0.3 to 0.95), low sweep (1.3), stands. Freeze 0.65. Very readable.
- `HSR_Two_SpinSpread` (2.92) spins into a crouch (0.4 to 0.7), wide low stance with both swords
  spread (1.1 to 1.45), jumps (1.8), lands with swords crossed (2.2), stands. Freeze 1.3.
- `HSR_Two_CockedLunge` (3.67) starts back to us, turns, deep lunge with the katana over his head
  (0.9 to 1.4), knee up (1.8), stands. Freeze 1.1.
- `HSR_Two_AirSpin` (2.50) leaps and spins through the air (0.6 to 2.2), lands. Very showy, he
  leaves the ground.
- `HSR_Two_Guard` (2.17) stick up over his head like a block (freeze 0.27), then held slanted
  behind the shoulder, quick katana flick (1.4), stands.

## Return to standing

- `HSR_Return_TwoSword` (1.40) `both`. From swords raised, settles into a relaxed stand by 0.5.
- `HSR_Return_LowerSword` (3.33) `katana`. From a crouch with the sword raised, stands (0.4), slowly
  lowers the blade, relaxed stand from 1.7.
- `HSR_Follow_LungeToStand` (see Follow-through) is the way out of the long lunge.
- `HSR_Return_KneelSalute` (2.53) `katana`. On one leg with the sword upright in front of his face
  (0 to 0.6), then lowers it to point sideways. **Ends on a bent leg, not a plain stand.**

## Other

- `HSR_Hit_Light` (1.67) `hip`. Takes a hit: leans back and twists, recovers. Standing to standing.
- `HSR_Hit_Heavy` (2.33) `hip`. Bent over, staggers a step, recovers. Standing to standing.

## Do NOT use these (the name is wrong)

They are in `gintoki_imported.res`, but do not show what they are called.

- `HSR_Resheath`: no sheathing. He only stands with the katana held out to the side.
- `HSR_Guard_Push`: no guard push. His right hand goes to his chest and never reaches the sword.

## Import a new one

1. If the clip needs swords in his hands, add its name to `pipeline/gintoki/clip_weapons.json`
   first. Same format as a recipe's `"weapons"`: `[time, place, slide]`, times in seconds of the
   NEW clip. Places: `hip`, `right_hand`, `left_hand`, `none`. A sword you do not name stays on the hip.

   ```json
   "HSR_MyClip": {"katana": [[0, "right_hand"]], "bokuto": [[0, "left_hand"]]}
   ```

2. Run the import (one Godot run at a time):

   ```bash
   tools/anim/import_clip.sh gintoki pipeline/gintoki/work/sword_src/mar_7th/anim.glb \
     --name HSR_MyClip --anim Avatar_Mar_7th_10_Ani_Skill11_Alt \
     --segments 0.1-1.3@1.25,1.3-2.1@1.25+0.3 \
     --bonemap tools/anim/bonemaps/hsr_unity.json --in-place --fingers --fit-body
   ```

   The other folders in `sword_src/` are `acheron`, `archer`, `mydei`, `phainon`, `saber`, `welt`.
   Animation names look like `Ani_Skill03_End`. Leave `--bonemap` out and the import fails.

3. Look at it before using it:

   ```bash
   tools/anim/sheet.sh res://assets/characters/gintoki/gintoki_model.tscn \
     assets/characters/gintoki/gintoki_imported.res HSR_MyClip /tmp/HSR_MyClip.png 8 front,side
   ```

## Cutting and speeding up

| You want | Write |
|---|---|
| Keep only 6.9 s to 7.9 s | `--trim 6.9,7.9` |
| Keep it and play it 1.5 times as fast | `--trim 6.9,7.9 --speed 1.5` |
| Fast wind-up, then freeze 0.3 s | `--segments 0.1-0.7@1.5,0.7-1.4@2+0.3` |

In `--segments`, each piece is `from-to@speed+hold`. `@speed` and `+hold` can be left out.
Times are in the original clip and must go upwards. Do not mix it with `--trim` or `--speed`.

## Good to know

- Importing again under the same name replaces the clip. `pipeline/gintoki/clips.json` keeps the
  command used.
- The source files are in a git-ignored folder, so a fresh clone cannot re-import until they are
  copied back. The imported clips themselves are saved in `gintoki_imported.res`.
