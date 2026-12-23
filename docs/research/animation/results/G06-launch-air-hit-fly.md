# G06: two bodies. Evading, launching, hitting in the air, sending flying, landing

Researched 2026-12-23. Nothing here was watched in our game yet.

## Read this first

1. The reaction animations we need already exist. Our two minion enemies have Star Rail clips for being launched, floating, being hit in the air, crashing, bouncing and getting up. They are in the export folder but were never imported.
2. The game cannot move a body along a curve today. It can only slide the attacker along the floor. Launches need new code (size: medium).
3. The formula is: freeze on contact, shoot up fast, hang almost still, come down much faster than real gravity, bounce twice, get up.

## Words used here

| Word | Meaning |
|---|---|
| f (frame) | One sixtieth of a second. 60 f = 1 second |
| BH (body height) | The victim's standing height, about 2 m for our minions |
| Contact | The frame where the blow lands |
| Freeze (hit-stop) | Both fighters stop for a few frames at contact |
| Hang | The body stays almost still near the top of a jump or flight |
| Ease out / ease in | Fast then slowing / slow then speeding up |
| Arc | Up and down along a parabola, the curve a thrown ball makes |
| Hips | The bone at the pelvis. Its height and tilt show where the whole body is |
| Clip | One saved animation |
| † | The number comes from a sakugabooru clip (see "Where the numbers come from") |

## Where the numbers come from

| Mark | Source | How sure |
|---|---|---|
| **HSR** | Star Rail animation data for our two minions (`Downloads/hsr/aml_minion02`, `aml_minion03`), read frame by frame with `G06-scripts/hsr_root.py` | measured, exact |
| **SM** | Super Smash Bros data: [ultimateframedata.com/stats](https://ultimateframedata.com/stats) (robots rules allow it), [SmashWiki Hitstun](https://www.ssbwiki.com/Hitstun) | measured by those sites |
| **†** | Anime clips from sakugabooru, fetched **before** I was told that site's rules forbid automated tools. I made no request after that and deleted every clip. **Judge these separately.** Read by eye, about ±5 f | weaker |
| guess | My own suggestion, not tested | low |

I also made one page request to dustloop.com, which answered "403 forbidden"; its robots rules block Anthropic's tools, so no Dustloop number is used here. No numbers come from the trailer clips other agents downloaded (I only looked at a few).

## Top 10 findings (most useful first)

1. **Import the seven "thrown" clips** per minion: `Throw_Start`, `Throw_Loop_1` to `3`, `Hit_Throw`, `Throw_End`, `Throw_Recover_Break`. Our imported libraries have none of them. They carry their height in the hips bone, so the import should keep it. (HSR)
2. **Gravity is faked hard.** A minion thrown down drops 0.93 m in 4 f; real gravity needs 26 f. A leap slam drops 0.9 m in 12 f. A hop home is 3.4 times real gravity. (HSR)
3. **Fast, slow, fast.** A launch reaches its height in 4 to 8 f, then floats in a 30 f loop. A leap attack gets half its height in the first 4 f, eases for 28 f, then slams down in 12 f. (HSR)
4. **Star Rail launches are low:** hips rise 0.19 to 0.31 BH. The anime look is higher. (HSR)
5. **A hit in the air is a jolt, not a new launch:** dip for 3 f, tilt 16 to 19 degrees more, then drift up and settle in 30 to 40 f. (HSR)
6. **Landing is two bounces:** 0.07 BH over 12 f, then 0.035 BH over 10 f, lie about 24 f, get up in 25 to 40 f and rise a bit too high before settling. (HSR)
7. **A dodge starts before the blow arrives**, about 8 to 12 f early. Starting at contact looks like the victim was hit. (SM: a spot dodge is safe from its 3rd frame to its 17th; † agrees)
8. **The attacker goes home in the air or not at all.** The minion either blinks home in 4 f or leaps back in a 32 f arc, 1.2 m high for 3.9 m. It never slides. (HSR)
9. **Our camera has room:** an enemy's head leaves the top only when its feet are 3.5 m up. Flying straight back never leaves the screen; at 10 m it only shrinks to about 70%. (measured with `G06-scripts/arena_limits.py`)
10. **Big distance reads better as burst, then drift:** 12 f of fast travel, then a long slow float while turning. A killed minion does exactly this: 0.55 m in 12 f, then about 1 m per second for 64 f. (HSR; † agrees)

## The measured examples

### From Star Rail data (16 examples, exact)

| # | What | Timing (f) | Height and distance | Body angle and pose |
|---|---|---|---|---|
| 1 | Minion A launched (`Throw_Start`) | 4 | hips +0.63 m (0.31 BH): 0.04, 0.09, 0.29, 0.21 per frame | turns 68 degrees, leans back |
| 2 | Minion B launched | 8 | dips 0.21 m for 3 f, then +0.57 m in 5 f | turns 39 degrees |
| 3 | A floating (`Throw_Loop`) | 30 per loop | bobs 0.19 m up and down, sways 0.1 m | pose frozen |
| 4 | B floating | 10 per loop | same idea | pose frozen |
| 5 | A hit in the air (`Hit_Throw`) | 40 | dip 0.07 m by f3, back 0.1 m by f5, up to +0.12 m at f16, settle f40 | tilts +19 degrees by f4 |
| 6 | B hit in the air | 30 | dip 0.04 m by f2, back 0.17 m by f7, up +0.08 m at f14 | tilts +16 degrees by f2 |
| 7 | A crash and bounce (`Throw_End`) | fall 3; bounce 12; bounce 10 | bounces 0.14 m then 0.07 m | flat (89 degrees) |
| 8 | B crash and bounce | fall 4; bounce 15 | drops 0.93 m, bounces 0.09 m | flat (90 to 108 degrees) |
| 9 | A gets up | lies to f54, up by f92, settled f153 | hips overshoot 0.16 m | pushes up, slow first 15 f |
| 10 | B gets up | lies to f60, up by f84, settled f130 | hips overshoot 0.37 m (it hovers) | same |
| 11 | A killed (`Die`) | burst 12, drift 64, last jerk 8 | back 0.55 m and up 0.29 m in the burst | tumbles |
| 12 | A killed in the air (`Die_Fly`) | 80 | rises 0.43 to 1.40 m, drifts back 1.4 m | turns over from lying flat |
| 13 | A dashes to attack (`Skill01`) | push 8, travel 32, land | 4.9 m, peak about 12.7 m/s, hips hop 0.18 m | pelvis leans 48 to 55 degrees (26 when standing) |
| 14 | A dashes home after it | 4 | 3.5 m in a blink | hidden by speed |
| 15 | A leaps and slams (`Skill02`) | rise 32, fall 12, hold planted 48 | +0.9 m (0.45 BH) | fast start, slow top |
| 16 | A hops home (`Skill02`) | 32, then settle 29 | back 3.95 m, peak +1.17 m at the middle | arc |

### † From anime clips fetched before the stop (judge separately)

| # | Clip (sakugabooru post) | What I read |
|---|---|---|
| †1 | Naruto movie 3 (167512), ducking a spinning kick | duck starts 10 to 15 f before the foot passes, stays low 10 f |
| †2 | same, leaning from a low kick | lean starts 5 to 8 f before |
| †3 | same, punch into a wall | run-in 25 f; blur and shake 15 f; cracks at 20 to 35 f; cut; near-still victim 60 f |
| †4 | Fullmetal Alchemist 2003 ep 34 (108301), jump kick dodged | dodge starts 10 to 15 f before the leg's top |
| †5 | same, kick to the head in the air | victim's head stays thrown back 25 f; attacker flips over and hangs 25 f |
| †6 | Dragon Ball ep 96 (31295), sweep knockdown | victim flat in the air 50 f, then rolls 20 f; attacker holds the kick pose 45 f |
| †7 | same, two leaps | up in 10 f, hang 35 to 45 f, down in 5 to 15 f |
| †8 | same, kicked into the sky | gone out of the top in 20 f; cut; falls into the new shot for 60 f; skids 25 f |
| †9 | My Hero Academia S4 ep 25 (281606), blasted away | out in 10 f, almost still 35 f, rushes at the camera in 10 f |
| †10 | Jujutsu Kaisen opening 2 (164045) | ducks a punch, kicks up from below, contact held 10 f |
| †11 | Naruto ep 71 (121916), recovery | handspring to feet 30 f, crouch 10 f |

## The seven questions

### 1. Each beat in one table

| Beat | Victim | Attacker | Source |
|---|---|---|---|
| Evade back | hop 24 f, 0.5 BH back, 0.12 BH high | swing carries through | HSR shape, size guess |
| Evade sideways | like evade back, 0.4 BH | same | guess |
| Duck | down in 10 f, hold 10, up 14; hips -0.2 BH | swing passes over | † , SM |
| Blocked hit | chest back 4 to 8 degrees, slide 0.05 to 0.1 BH in 8 f | arm bounces back 15 to 25 degrees | earlier report C03 (borrowed from a 2D game) |
| Launch up | freeze, then 8 to 12 f up, tilt back 40 to 70 degrees | holds the kick pose | HSR |
| Rise | ease out, most height early | | HSR |
| Air hang | 30 to 45 f, sinking slightly | crouches, then leaps | HSR, † |
| Hit in the air | jolt 30 to 40 f | strike pose held 20 f in the air | HSR |
| Fly away | burst 12 f, drift, fall | falls and lands | HSR kill clip, † |
| Hit a wall | stick 30 to 60 f, then drop; cracks 15 to 35 f after | | † only |
| Bounce | 12 f, then 10 f | | HSR |
| Slide | 1 BH in 30 f, ease out | | guess; earlier report C03 has 4.9 m in 87 f, half by f27 (another game) |
| Land (on feet) | | crouch 8 f, rise 12 f | guess |
| Get up | lie 24 f, up 25 to 40 f, overshoot, settle 50 f | | HSR |

### 2. How the victim's path is faked

- **Freeze first.** Our game already has freeze lengths (`content/presentation/feedback.tres`, counted at 30 per second): heavy 12 f, critical 16 f, kill 20 f in our 60 per second.
- **Not one parabola.** Use three pieces: up (ease out), hang (slow straight drift), down (ease in). A single parabola with real gravity looks like the moon.
- **Fall strength:** 3 to 6 times real. Real fall of 2 m takes 38 f; use 10 to 14 f. (HSR)
- **Slow at the top:** at least half of the air time is spent in the top fifth of the height. (HSR leap, †7)
- **Long flights** drop speed early. Smash starts the launch at its fastest and takes a fixed amount off every frame (0.051 units, Smash 4 only, SM). Smash characters also get a "fast fall" 1.6 times quicker, which shortens a full jump from 56 f to 39 f (SM). Games cheat gravity on purpose.
- **Rotation sells it.** A body that stays upright while flying looks like it is on a string. Tilt 40 to 70 degrees on a launch, 90 (flat) on a blast or crash. (HSR)

### 3. Attacker up to the victim and back, without sliding feet

- The one rule, from report C04: **move the whole body only while both feet are off the floor, or while it is hidden.**
- Up: crouch 8 f with feet still, leave the floor, travel, strike in the air, fall, crouch 8 f on landing with feet still.
- Back: either a blink (hidden 4 f) or a 32 f arc. Both measured in the minion clips.
- The minion's run-in is not a run. It is a push of 8 f, then one long low flight with the pelvis pitched 25 degrees further forward than standing.

### 4. Camera needs when the camera hardly moves

Measured on the default battle camera (position -8, 4.8, 9; view angle 34 degrees):

| Limit | Value |
|---|---|
| Enemy's head leaves the top | feet 3.5 m up |
| Whole enemy gone | feet 5.3 m up |
| Flung straight back 5 m / 10 m | shows at about 83% / 71% size, never leaves |

So keep launches at **1.2 BH (2.4 m) or less**. Our strike shots are tighter than the default shot; I did not measure those limits.

How others handle leaving the frame: let the body go out of the top in about 20 f, then cut to a low shot where it falls back in (†8); or show a small body far away that barely moves (†9); or blink the fighter (HSR). Our cheapest answer is to never leave the frame.

### 5 and 6. Presets and the owner's example

See the next two sections.

### 7. What the code needs

See "How to do it in Godot".

## Presets a small model can copy

Heights and distances are in BH. "Start" is measured from contact (C); minus means before it. For a miss, C is the frame the hand passes where the head was. Every row is complete: pick a name, copy the numbers.

### Attacker: getting there (pick one)

| Name | Use when | Attacker does | Path | Height | Stops | Frames | Source |
|---|---|---|---|---|---|---|---|
| `E_POUNCE` | "runs like hunting" | 8 f low crouch (chest forward 50 degrees, hands in front of head), one long bound, 6 f land | arc, even speed | 0.15 | 0.6 short of victim | 8 + 30 + 6 | HSR shape; angle guess |
| `E_DASH` | plain melee | 8 f push, fly, land | ease in and out | 0.1 | 0.6 short | 8 + 32 + 6 | HSR |
| `E_VANISH` | ninja, teleport | hidden, then already there | none | 0 | 0.6 short | 4 | HSR |

### Attacker: in the air

| Name | Use when | Does | Path | Height | Frames | Source |
|---|---|---|---|---|---|---|
| `A_LEAP_UP` | follow a launched victim | 8 f crouch, then leap | ease out | 0.1 under the victim | 8 + 12 | HSR |
| `A_AIR_HOLD` | right after an air hit | keep the strike pose, frozen in the air | none | same | 20 | †6, guess |
| `A_FALL` | after the hold | drop, then crouch and rise | ease in | to floor | 12 + 8 + 12 | HSR fall |

### Attacker: going home (pick one)

| Name | Use when | Does | Path | Height | Frames | Source |
|---|---|---|---|---|---|---|
| `X_HOP` | default | 6 f crouch, leap back, 8 f land | arc | 0.55 | 6 + 32 + 8 | HSR |
| `X_BLINK` | the move is too long | hidden, then home | none | 0 | 4 | HSR |

### Victim: a swing misses (pick one)

| Name | Use against | Victim does | Start | To furthest | Hold | Back | Size | Source |
|---|---|---|---|---|---|---|---|---|
| `V_LEAN` | swing at the face | upper body back 25 degrees, feet stay | -8 | 8 | 6 | 14 | head moves 0.15 | †2, SM |
| `V_DUCK` | high sweep | bend knees, head down and forward 30 degrees | -12 | 10 | 10 | 14 | hips -0.2 | †1, SM |
| `V_HOPBACK` | big swing, lunge | small jump back, both feet off | -12 | 24 (airborne) | 0 | land 8 | back 0.5, up 0.12 | HSR shape; size guess |
| `V_SIDE` | straight thrust | small jump sideways | -12 | 24 | 0 | land 8 | side 0.4, up 0.08 | guess |

After `V_HOPBACK` or `V_SIDE` the attacker must step or bound to the new spot before the next swing.

### Victim: the blow lands (pick one; "start" is 0 for all)

| Name | Use when | Freeze | Then | Path | Height | Distance | Angle | Frames | Source |
|---|---|---|---|---|---|---|---|---|---|
| `H_BLOCK` | guard | 6 | jolt back, return | ease out | 0 | 0.08 | chest 6 | 8 + 16 | C03 |
| `H_LAUNCH_LOW` | small uppercut | 12 | up, float 30, fall 10 | up ease out, down ease in | 0.35 | back 0.15 | 40 | 8 + 30 + 10 | HSR |
| `H_LAUNCH_HIGH` | kick upwards | 12 | up, float 40 (sink 0.1), fall 12 | same | 0.9 | back 0.25 | 60 | 12 + 40 + 12 | HSR shape, height † |
| `H_AIRHIT` | punch a floating body | 16 | dip 0.04 in 3 f, then rise 0.05 and settle | as described | +0.05 | back 0.08 | +18 | 36 | HSR |
| `H_BLAST` | the finishing hit | 16 | burst 60% of the distance, drift 25%, fall 15% | ease out, straight, ease in | +0.3 over hit height, never above 1.2 | 4 | to 90 | 12 + 24 + 10 | HSR `Die`, †9 |
| `H_SWEEP` | leg sweep | 12 | short flat flight | arc | 0.2 | 1.0 | 90 | 24 | †6, guess |
| `H_WALL` | crack plane behind enemy | 16 | fly flat, stick, drop | straight, then ease in | hit height | to the plane | 90 | 12 + 40 + 10 | † , guess |

### Victim: coming down (after any launch or blast)

| Name | Use when | Does | Height | Frames | Source |
|---|---|---|---|---|---|
| `L_BOUNCE` | default | bounce, bounce, lie, get up with overshoot | 0.07, then 0.035; overshoot 0.08 | 12 + 10 + 24 + 40 | HSR |
| `L_SKID` | low, fast flights | one small bounce, slide with dust, lie, get up | 0.05; slides 1.0 | 12 + 30 + 24 + 40 | guess |
| `L_HOME` | then always | `X_HOP` back to its slot | 0.55 | 46 | HSR |

### The move form a small model fills

```
ENTRY:  E_POUNCE | E_DASH | E_VANISH | none
MISS 1: none | V_LEAN | V_DUCK | V_HOPBACK | V_SIDE
MISS 2: (same list)
HIT:    H_BLOCK | H_LAUNCH_LOW | H_LAUNCH_HIGH | H_SWEEP | H_BLAST | H_WALL
FOLLOW: none | (A_LEAP_UP + H_AIRHIT + H_BLAST + A_AIR_HOLD + A_FALL)   only after a launch
LAND:   none | L_BOUNCE | L_SKID
EXIT:   X_HOP | X_BLINK
```

Spacing rules for the code (not for the model):
- Misses are at least 28 f apart (a dodge needs to finish before the next starts).
- An air hit's contact must fall inside the victim's float, at least 20 f after the launch freeze ends.
- The victim's freeze and the attacker's freeze are the same length.

## The owner's example, written out

"Run forward leaning low, 2 open-hand swings at the head, they evade, kick them up, punch them far away."

Form: `E_POUNCE`, `V_LEAN`, `V_DUCK`, `H_LAUNCH_HIGH`, follow-up, `L_BOUNCE`, `X_HOP`.
Game damage: one hit, shown at the punch. The kick is show only.

| f | Attacker | Victim |
|---|---|---|
| 0 to 8 | low crouch, chest forward 50 degrees, open hands in front of head | stands |
| 8 to 38 | one long bound (the only floor travel) | stands |
| 38 to 44 | lands 0.6 BH short | |
| 40 to 54 | swing 1, right open hand (fingers almost straight): wind to 50, strike 50 to 54 | f46 starts `V_LEAN`, furthest at f54 |
| 66 to 82 | swing 2, left open hand: wind to 78, strike 78 to 82 | back upright by f74; f70 starts `V_DUCK`, low at f80 to 90 |
| 84 to 100 | kick: pull leg back to 96, strike up 96 to 100 | rising out of the duck |
| **100** | **kick contact** | **hit** |
| 100 to 112 | frozen, leg high | frozen |
| 112 to 124 | holds kick to 120 | rises to 0.9 BH, tilts back 60 degrees |
| 120 to 128 | feet down, crouch | hang starts f124 |
| 128 to 140 | leaps to 0.8 BH | hang |
| 140 to 150 | punch: pull back to 146, strike 146 to 150 | hang, slightly sinking |
| **150** | **punch contact**, damage number | **hit** |
| 150 to 166 | frozen in the air | frozen |
| 166 to 178 | holds punch pose | bursts 2.4 BH away |
| 178 to 186 | holds punch pose | drifts, turning to flat |
| 186 to 198 | falls | drifts to f202 |
| 198 to 212 | crouch, rise | falls, lands at f212, 4 BH back |
| 212 to 252 | `X_HOP` home (leaves floor f212, lands f244) | two bounces to f234, lies |
| 252 to 282 | settles into idle | lies to f258, up by f298, hops home by f344 |

Attacker: 282 f (4.7 s). Victim busy: 344 f (5.7 s). **This is long.** Report C02 suggests 1.8 to 3 s for a skill. Cuts, in order: `X_BLINK` instead of the hop (saves about 1 s); start the next turn while the enemy is still getting up; drop swing 1 (saves about 0.5 s).

## What makes it look cheap

| Failure | Fix | Script check |
|---|---|---|
| Victim takes off with no freeze | freeze 12 f or more first | a freeze cue exists at contact |
| Victim floats up and down evenly (moon) | up ease out, hang, down ease in | fall frames are under half of rise plus hang |
| Victim stays upright in the air | tilt 40 degrees or more | hips tilt at mid-flight |
| Kick misses by a visible gap, victim flies anyway | stop distance 0.6 BH, check the foot | foot to victim's chest or chin distance at contact |
| Dodge starts at or after contact | start -8 or earlier | evade start is at most C - 8 |
| Air punch lands after the victim fell | keep it inside the float | contact between hang start + 4 and hang end |
| Feet slide while the body travels | travel only when airborne or hidden | `C04-scripts/travel_check.py` |
| The round shadow flies up with the body | pin the shadow to the floor, shrink it with height | shadow height is the floor height |
| Body leaves the picture | cap 1.2 BH | project the peak with `G06-scripts/arena_limits.py` |
| Landing with no bounce or dust | `L_BOUNCE` plus a dust effect | two height peaks after touchdown |
| Fighter snaps back to its slot | it must hop or blink | no jump over 0.3 m per frame while visible |

## How to do it in Godot 4.8 (our code)

How a fighter moves today:
- `CombatantView.move_to()` (`game/battle/combatant_view.gd`, the node that shows one fighter) slides it from A to B in a straight line. It adds a backward pull of 12% and an overshoot from `content/animation_map/motion_smoothing.tres`, even when a timeline asks for an even speed.
- A `travel` cue (a timeline cue is one "do this at this frame" line) moves only the attacker, only towards the target (`cue_player.gd`, `_travel()`); `return` glides it home.
- On a hit, `react()` pushes the victim back along the floor, shakes and squashes it, and returns it. It cannot go up or turn.
- The round shadow is a child of the fighter (`effects_player.gd`, `add_blob_shadow()`), so it would rise too.

| Work | Size | Notes |
|---|---|---|
| Import the seven `Throw` clips for both minions | small | pipeline job. Check the hips height survives. Other enemies need their own, or `Hit_Break` plus code tilt |
| A `path` cue for **either** body: who, end offset (forward, up, side), seconds, ease (`linear`, `in`, `out`, `arc`), peak height | medium | one tween on a 0 to 1 number writing the position; register it with `_track_move` so freeze and slow motion hold it |
| Turn off the pull-back and overshoot for `path` | small | or it undoes the preset |
| Keep the shadow on the floor and shrink it with height | small | |
| Tilt the body around the hips during a flight | small to medium | on a new node, so it does not fight the hit squash |
| Hide and show cue for blinks | small | |
| Named victim reactions in the timeline (lean, duck, hop, launch) | medium | lean and duck can be code tilts; hops use `path` |
| Do not add height twice | part of the above | `Throw` clips already lift the hips 0.2 to 0.3 BH; the `path` height should be the preset height minus that |

A simple arc is `height = 4 * peak * t * (1 - t)` for t from 0 to 1. Ease out is `1 - (1 - t)^2`, ease in is `t^2`.

The game rules (`BattleSim`) do not change: all of this is presentation, so extra swings and the kick deal no damage.

## Not proven / open

- **Nothing was watched in our game.** Preset numbers are a first draft.
- **High launches** (0.9 BH) and most **dodge** sizes rest on † anime readings or guesses. Star Rail data only shows low launches and no dodges. To replace the † numbers, record the real games or buy and step through clips whose rules allow it.
- **Wall hits** rest on † only, and our arena has no wall. Agents studying single impacts own the crack and shockwave look.
- **Sideways dodge, slide, landing on feet:** guesses.
- The minion clips are one rig family. The boss (Flame Reaver) and future enemies may have no thrown clips.
- `Throw_End` starts from a lying or tipped pose, not from minion A's float pose, so the join needs a short blend. Not tested.
- Screen limits are for the default camera only, not the strike shots.

**Owner decisions**
1. A move like your example takes about 4.7 s. Keep it long, or cut to about 3 s with a blink home and one swing? Recommended: cut; keep the long version for heavy moves.
2. Is a launch low like Star Rail (0.35 BH) or high like anime (0.9 BH)? Recommended: high for heavy hits, low for light ones.
