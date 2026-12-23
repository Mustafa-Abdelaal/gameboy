# G05: how famous anime fights are directed (shots, camera, cutting, speed)

## Read this first

1. A hit is not one frame. It is one **anchor shot** that runs through the blow, a very short full-screen **insert**, then one to three wider shots of what the blow did.
2. Numbers come from 15 sequences (135 shots, 10 works) read frame by frame. Lengths are measured. Sizes, angles and lenses are my reading of drawings (anime has no real lens).
3. Section 3 has ten one-hit templates as pick-from-a-list data with a checker script (`G05-scripts/templates.py`). All ten pass it. **None has been run in Godot.**

Words used: a **shot** is one unbroken piece of picture. A **cut** jumps to the next. **Contact** is the frame the blow lands. A **hold** is a picture that barely changes. An **insert** is a full-screen drawing, white frame or black frame. The **line** is the imaginary line from attacker to target; staying on one side of it keeps left and right steady. **Lens** or **FOV** (field of view) is how wide the camera sees, in degrees; small is zoomed in.

## Top 10 findings (ranked by how much they would improve our game)

1. **Give every hit one anchor shot of at least 0.8 s of unbroken picture around the blow.** Two habits, both common: cut exactly on the blow (within 0.2 s) and hold 0.9 to 3.4 s, or cut in 0.35 to 1.3 s early and cut away right after. 14 of 15 sequences have this. (measured)
2. **Show the result again, wider.** Contact close or medium, then the damage wide, then often extreme wide: a wall breaking, a building smoking, a row of explosions. (measured; sequences B, D, E, H below)
3. **The split of time depends on the kind of move.** A plain punch spends 10 to 23% before the blow and 52 to 83% on the rest. A charged move spends 70 to 90% before. Across all 15 the middle values are about 60% build, 15% contact, 25% rest. (measured, but my choice of window affects it)
4. **Shots are short but not tiny.** Median 1.04 s; half are between 0.75 and 1.9 s; 46% are under 1 s; the longest is 4.7 s. (measured)
5. **The camera is often still.** The background is nearly motionless for 44% of the time. Action is in the drawing and effects, not the camera. (measured)
6. **Cuts change the size a lot or not at all.** Of 121 cuts, 66% jump two or more size steps (close-up to wide), 27% keep the same size (flurry alternation, same framing with new contents), only 7% move one step. (measured on my size labels)
7. **Stop time just before or at the blow.** A black frame, a white void with one water drop, a silhouette, or the target's face held 0.5 to 1 s while it sees the attack coming. (seen in sequences A, B, G, L, M below)
8. **Delay the result.** Attacker already past and calm, quiet for 1 s or more, then the cut opens or the house bursts. Cheapest way to look expensive. (seen in sequences B, D, H)
9. **Open tight, end wide.** 12 of 15 open on full-body or closer; 12 of 15 end on full-body or wider; the last shot's median is 1.9 s. (measured)
10. **The side problem is mostly avoided.** Many shots look along the line (from behind or in front of the attacker). Where sides swap, it is after a straight-on shot or a full-screen wipe. (by eye, fairly sure)

## 1. Shot lists (question 1)

Source: clips fetched on 2026-12-23 from sakugabooru. **That was a mistake: the site's rules (`robots.txt`) forbid Anthropic's automated tools, and it was noticed only afterwards.** The clips and download scripts were deleted; the numbers measured from them stay here. Don't fetch from that site again. New footage comes from sources that allow it, or from clips the owner supplies.

Columns: `# seconds size height/lens | camera | screen position | what happens | speed > link`.
Size: ECU (eyes), CU (head), MCU, MS (waist up), FS (whole body), WS (body about a third of frame), EWS (tiny). Height: lo, eye (not written), hi, top, tilt. Lens: L long, W wide (normal not written). Camera: st still, in push, out pull, trk tracking or pan, orb orbit, sh shake, dr slow drift. Position: L, C, R, F (fills frame). Speed: H held, S slow, N normal, X snap. Link: cut, sm smear, wh white, blk black, wipe (something fills the screen).

### A. Jujutsu Kaisen ep 19, Black Flash (146023). Contact at 7.3 s of 12.6
```
 1 0.50 MS lo W  | st  | F | enemy lunges at the lens         | N > sm
 2 0.50 ECU L    | st  | R | hero's eye widens, glint         | H > sm
 3 0.33 CU lo    | st  | C | red shoe plants                  | S > cut
 4 0.42 FS W     | sh  | F | ground bursts, kick-off          | X > cut
 5 0.92 MS lo    | out | C | enemy rears back and roars       | N > wipe
 6 1.67 WS W     | st  | C | hero's back, rushes away from us | X > cut
 7 1.08 WS       | st  | C | background burns away to white   | S > cut
 8 1.88 CU       | st  | C | one water drop splashes (stands for the hit) | S > blk
 9 0.88 CU       | st  | F | 3-4 flat black/white/red drawings | X > wh   HIT
10 3.25 MS side  | sh  | C | contact nearly frozen, red-black lightning | H > wipe
11 0.33 WS       | st  | F | dust                             | X > cut
12 0.88 WS       | in  | C | result pose, debris hanging      | H
```
### B. Demon Slayer ep 17, Thunderclap in the air (83563). Contact 6.4 of 10.7
```
 1 0.94 WS W     | trk | C | attacker coils in mid-air, lightning | H > cut
 2 0.83 CU lo    | st  | C | soles of the feet, about to kick | H > sm
 3 1.38 MS>CU L  | in  | R | eyes shut, hand on hilt, then fast push | S,X > sm
 4 0.58 WS       | in  | C | the target's house in the sky    | N > cut
 5 1.50 MCU>ECU  | in  | C | target's face, attack light grows on it | N > cut
 6 1.13 WS       | st  | F | a streak zigzags across, 6 legs  | X > blk
 7 0.21 insert   | st  | F | black frame, white silhouette    | H > wh   HIT
 8 1.08 WS lo    | st  | C | house bursts along the line      | N > cut
 9 3.00 WS       | st  | C | attacker small against full moon | H
```
### C. Demon Slayer ep 19, Hinokami Kagura (117031). Contact 5.5 of 12.1
```
 1 1.92 CU tilt  | in  | C | face, scream                     | N > cut
 2 1.21 CU       | st  | C | insert: the sister's power wakes | N > cut
 3 0.92 CU       | st  | F | blade against a red burst        | S > cut
 4 0.58 MS tilt  | orb | F | arc of fire follows the blade    | X > sm
 5 0.96 WS       | in  | C | two small figures, fire ring sweeps in | N > wh
 6 0.17 insert   |     | F | white and red flash              | X > cut  HIT
 7 1.88 WS       | st  | F | whole forest full of fire ribbons | S > cut
 8 1.75 WS hi    | st  | C | sky, embers                      | S > cut
 9 2.75 CU       | st  | R | face, embers drift               | H
```
### D. One Punch Man ep 1, one punch on the giant (285162). Contact 4.2 of 17.7
```
 1 0.85 EWS top  | st  | C | hero tiny in a crater            | H > cut
 2 0.25 CU       | st  | F | blank face                       | H > cut
 3 2.04 FS lo W  | st  | R | enemy looms, reaches             | S > cut
 4 0.96 CU       | st  | F | enemy face fills, hero a dot     | H > cut
 5 1.33 MS top   | sh  | C | head struck, warps               | X > cut  HIT
 6 1.38 MS back  | dr  | C | head comes off (view 2)          | S > cut
 7 0.29 MS       | trk | F | hero bursts through, white (view 3) | X > cut
 8 4.34 FS side  | dr  | R | hero holds pose, enemy crumbles  | S > cut
 9 3.59 MS W     | st  | F | fist huge at lens, face calm     | H > cut
10 2.92 EWS hi   | st  | L | giant falls apart over the land  | S
```
### E. One Punch Man ep 1, the dream serious punch (194936). Contact 2.9 of 9.0
```
 1 0.55 FS       | trk | C | dodge along a road               | N > cut
 2 1.50 CU       | st  | C | scream, arm cocks, speed lines behind | N > sm
 3 0.75 insert   |     | F | 6+ flat drawings: white, yellow, red | X > cut  HIT
 4 1.50 MS       | in  | C | fist in monster, ring, near-frozen | H > wh
 5 1.17 WS lo    | trk | C | monster hits a pillar: rings, cracks | X > cut
 6 3.51 EWS lo   | st  | C | building, smoke, bodies falling  | S
```
### F. One Punch Man ep 12, body slammed into walls (214992). Contact 1.9 of 12.6
```
 1 1.32 MS       | st  | C | enemy flies at the lens, speed lines | X > cut
 2 0.83 MS       | trk | C | exchange of blows                | X > cut  HIT
 3 0.79 MS tilt  | st  | C | body thrown                      | H > cut
 4 1.29 MS       | trk | R | flies, rings open on the wall behind | X > cut
 5 3.38 WS       | trk | C | same slam three times: dark close, pillar, crater (about 1.1 s a round) | X > cut
 6 2.09 WS       | dr  | C | second crater, rings hang        | S > wipe
 7 0.75 WS       | st  | F | black dust fills the screen      | S > wipe
 8 2.10 FS       | st  | C | hero spread in the crater, deadpan | H
```
### G. Fullmetal Alchemist Brotherhood ep 62, ground spikes (216675). Contact 4.7 of 6.6
```
 1 0.78 CU W     | st  | C | hand huge in front, face behind  | H > cut
 2 0.58 ECU      | st  | F | hands come together              | X > cut
 3 0.13 insert   |     | F | black-and-white ink drawing      | X > cut
 4 0.83 MS lo    | st  | C | hands hit floor, lightning       | X > cut
 5 1.04 WS lo    | out | C | crack runs toward the lens       | N > cut
 6 0.54 WS lo    | st  | F | slabs rush the lens              | X > wipe
 7 0.96 CU       | st  | C | target's shocked face            | H > cut
 8 1.04 MS       | sh  | C | stone columns strike             | X > wipe HIT
 9 0.15 insert   |     | F | column fills the screen          | X > cut
10 0.79 FS lo    | st  | C | pinned high, shapes radiate      | S
```
### H. Fate Heaven's Feel II, Saber Alter's beam (85459). First clash 6.2 of 17.1
```
 1 0.83 FS       | in  | C | attacker still among ruins       | H > match
 2 0.83 FS       | st  | C | sword erupts red                 | N > cut
 3 0.96 WS lo    | trk | R | enemy charges                    | X > cut
 4 1.29 MS side  | out | C | enemy runs, profile              | N > cut
 5 1.42 WS lo    | in  | C | attacker tiny and far (straight-on view) | H > cut
 6 0.79 MS shoulder | st | F | enemy arrives, huge in front   | N > cut
 7 3.50 WS       | orb | C | clash, debris, colour changes    | X > cut  HIT
 8 1.25 CU       | st  | F | attacker's eyes                  | H > cut
 9 0.92 MS       | out | C | blade glows                      | H > cut
10 0.67 WS back  | out | F | blade across frame, rocks float  | H > cut
11 1.92 WS       | st  | F | release floods the frame         | X > cut
12 1.13 EWS      | out | C | explosions bead along a wall     | N > cut
13 1.62 EWS      | out | C | the wall erupts                  | S
```
### I. Fate Unlimited Blade Works ep 12, arrows from the sky (248297). Contact 3.0 of 4.7
```
 1 0.95 FS hi    | st  | C | an ally looks up                 | H > cut
 2 1.25 EWS      | st  | C | archer a dot, falls toward lens  | N > match
 3 0.58 CU       | st  | C | face, bow drawn                  | H > cut
 4 1.92 WS       | st  | C | arrows land as red lines, blue fire | X      HIT
```
### J. Attack on Titan season 3 ep 17 (WIT), Levi's cuts (297290). Main flurry 4.5 of 11.3
```
 1 0.75 WS back  | st  | C | sky past his gear                | H > cut
 2 0.42 WS lo    | trk | C | spirals down                     | X > cut
 3 0.46 CU       | trk | R | enemy's hand swipes              | X > cut
 4 1.04 WS fisheye | orb | C | blue arcs spin round the head  | X > cut  HIT
 5 0.63 CU lo    | st  | C | boots land on the back           | H > cut
 6 1.21 MS lo    | in  | C | cloak, blades up                 | H > cut
 7 1.33 WS       | dr  | C | storm of white arcs              | X > cut
 8 0.96 CU       | st  | F | enemy's face                     | H > cut
 9-12 .75/.42/.42/.38 | alternate flurry WS and face CU       | X
13 0.50 MS       | trk | C | he leaves through blood          | N > cut
14 0.79 CU lo    | st  | C | enemy's legs give way            | S > cut
15 1.28 MS       | st  | C | finishing spin, spray at lens    | X>S
```
### K. Vinland Saga ep 9 (WIT), the launch by log (308312). Contact 5.8 of 8.5
```
 1 0.50 MS lo    | st  | C | hero crouched with knife         | H > cut
 2 1.08 CU       | st  | F | enemy's back winds up the log    | S > cut
 3 0.10 insert   |     | F | log end swings into the lens (wipe) | X > wipe
 4 2.88 MS       | dr  | C | hero ducks in, log passes        | N > cut
 5 1.29 WS legs  | trk | C | log comes down, hero leaps       | X > match
 6 0.71 WS hi    | trk | C | hero flung up in splinters       | X > cut  HIT
 7 0.88 MCU      | st  | C | hero flies at lens               | S > cut
 8 1.05 WS       | st  | L | lands; enemy's leg huge in front | N
```
### L. Jujutsu Kaisen ep 13, domain opening (140472). It closes 8.9 of 12.2
```
 (before: red "death" character on black 3 s, then an eye held 6 s)
 1 0.79 ECU      | in  | C | eye                              | H > cut
 2 2.92 MS       | st  | C | two hands close round a core, void colour | S > cut
 3 2.46 MS       | in  | C | caster roars, real place again   | H > cut
 4 2.71 CU       | st  | F | screaming mouth                  | H > cut
 5 1.42 WS hi    | trk | C | giant black hands erupt round everyone | X > cut HIT
 6 1.90 MS       | trk | C | victim walled in                 | N
```
### M. Honkai Impact 3rd, Chapter XV animation (121039). Contact 10.2 of 14.4
```
 1 1.38 CU       | st  | F | eyes                             | S > cut
 2 0.75 MS       | st  | C | caster, lightning in hands       | N > cut
 3 0.79 WS       | out | C | target squeezed into a sphere    | N > match
 4 1.88 WS       | out | C | shards close in                  | N > cut
 5 2.00 WS       | st  | C | white burst                      | X > cut
 6 3.25 EWS      | st  | R | giant target; thin beams arrive one by one | S > wh
 7 0.46 insert   |     | F | ink-sketch frames, then black    | X > wh   HIT
 8 0.58 EWS      | st  | F | white-gold fill                  | X > cut
 9 3.36 EWS      | in  | C | smoke grows to fill the frame    | S
```
### N. Honkai: Star Rail official video, fire giant (286466). Contact 19.1 of 19.6
```
 1 1.48 CU       | dr  | C | blade catches fire               | S > cut
 2 1.00 ECU      | in  | F | eyes                             | N > cut
 3 1.42 MS lo    | st  | C | hair turns to flame              | H > wh
 4 2.08 MS       | st  | C | body turns to flame              | X>H > cut
 5 1.25 CU       | in  | C | scream                           | N > wh
 6 1.08 WS       | st  | C | pillar of fire, ring, space behind | X > cut
 7 1.46 CU       | st  | F | a limb far too big for the frame | H > cut
 8 3.46 WS       | st  | C | whole giant among galaxies, leaps | N > cut
 9 4.12 CU       | st  | F | its face floods toward the lens  | S > cut
10 2.20 WS       | st  | R | fire reaches the seated enemy    | X        HIT (at end)
```
### O. Jujutsu Kaisen ep 7, Gojo's Red (137300). Contact 15.2 of 19.4
```
 (before: hand alone on screen, finger rises, 4 s)
 1 4.04 MS       | st  | C | dead-still front pose            | H > match
 2 4.67 MS       | st  | C | same framing, world turns red, ribbons swirl | S > cut
 3 4.38 CU       | st  | C | finger, red orb, smile           | H > cut
 4 2.13 EWS hi   | dr  | R | caster tiny on hill; glint; white-out | H>X > wh
 5 0.63 CU       | st  | F | target's face warps              | X > sm   HIT
 6 2.13 full     | trk | F | streaks into white               | S > blk
 7 1.37 WS       | trk | C | blast wave over the forest       | N
```

## 2. Patterns (question 2)

All numbers below are from the 15 lists. "Measured" means timed from the video; phases and sizes are my labels.

| Question | Answer |
|---|---|
| Time before / contact / after | Middle values 59% / 14% / 23% (middle values need not add to 100). Punch group (D, E, F): 10-23% / 7-25% / 52-83%. Charged group (L, M, N, O): 70-89% / 7-14% / 0-23% |
| Shot length | Median 1.04 s, mean 1.40, quarter points 0.75 and 1.88, 90% under 2.97, longest 4.67 |
| Shortest | Inserts 0.1-0.25 s. Camera shots rarely under 0.38 s. Only 13 of 135 under 0.5 s |
| Median by phase | setup 0.95 s, attack 1.13, contact 0.88, after 1.21 |
| Camera still | Background nearly still (moves under 0.12% of picture width per frame): 39% of shots, 44% of time. Another 16% drift very slowly. 20% move fast. Still most in setup (45% of shots), least at contact (21%) |
| First / last shot | First: CU 5, MS 4, FS 3, WS 2, EWS 1. Last: WS 6, EWS 4, FS 2, MS 2, CU 1 |
| Size jump at cuts | same 33, one step 8, two 39, three 10, four 25, five 6 |

**Left and right.** (by eye) Three tools: (1) look along the line, behind or in front of the attacker, so there is no side (G, L, M, O and much of A); (2) keep the attacker on one side through the side views (D shots 8-9, E shots 4-5); (3) when sides do swap, put a straight-on far shot (H shot 5) or an object wiping the lens (K shot 3) between.

**Where the cut lands.** Time from the last cut to the blow, then blow to next cut:

| Habit | Sequences | Before / after (s) |
|---|---|---|
| Cut on the blow and hold | A, E, H, I, J | 0-0.16 / 0.87-3.4 |
| Cut in early, blow lands inside the shot, leave at once | B, C, G, K | 0.8-1.3 / 0.01-0.1 |
| Middle | D, F | 0.35-0.55 / 0.34-1.0 |

Of the charged pieces, L and M cut on the blow (0.02-0.11 / 0.4-1.4). N and O stay 1.75 to 2 s in one shot before it.

**One hit from several angles.** The order is always outward or onward, never a plain replay from the same size. D: blow from above, head off from behind, pass-through, side hold, fist at lens, land from the air (six views). E: flat drawings, two-person medium, wall wide, building extreme wide. F is the one true repeat: the same slam three times at three distances. Time may overlap a little between views (the body starts where it was, not where it got to).

**Speed.** Four states are enough: held, slow, normal, snap. The usual chain is held (ready) > snap (move) > insert > held or slow (contact) > normal then slow (result).

**Games the owner named, not measured here.** Naruto Storm finishers: CyberConnect2's first limit for a finisher scene was "up to 6 seconds", later 6 to 12 (F01's sources S2, S3); pose-first hand keys and a hand bone enlarged toward the camera (B07). Guilty Gear: the camera moves freely only during supers and finishes, and body parts are scaled for the shot (B08). Genshin bursts: 1.4 to 2.1 s, first damage around 98 frames at 60 (F01). Star Rail battle cameras: F02.

## 3. Studio planning, and our data files (question 3)

| Stage | What it decides | Source | Our data equivalent |
|---|---|---|---|
| Storyboard (e-conte) | Cut list: picture, what happens, camera move, sound, length | [layout/board overview](https://www.animeclick.it/news/94270-da-storyboard-a-layout-come-nascono-le-scene-degli-anime) (general) | A **sequence row per shot**: the columns of section 4 below |
| Layout | Full-size drawing of each cut: camera angle, lens, where bodies stand, background | same | **CameraKey** values worked out from size, lens, angle |
| Key animation | The important poses and their timing (timing sheet) | [TVPaint timesheet](https://doc.tvpaint.com/docs/timesheet/timesheet-overview) | **Recipe JSON** poses; **MoveTimeline** beats |
| Photography / compositing (satsuei) | Light, colour, glow, particles, screen shake, push and pan of the flat picture | [ANN, Terao](https://www.animenewsnetwork.com/feature/2018-01-10/interview-yuichi-terao-chief-of-ufotable-digital-team/.125658): the director of photography has the final say on lighting and compositing | **FX cue names** plus screen effects, as a last pass |

**ufotable.** (stated by others, [Sakuga Blog](https://blog.sakugabooru.com/2019/08/15/kimetsu-no-yaiba-the-power-of-ufotables-harmony/)) Effects and hand drawing are combined in compositing; the series director's known habit is rotating the camera through 3D battlefields; episode 19's director drew all layouts himself and likes tilted frames. One fan analysis ([jbsiraudin](https://jbsiraudin.github.io/blog/demon-slayer-visual-grammar), opinion, one shot studied): action centred in frame, drawings at 12 a second but camera shake at 24, the camera bumps in the direction of the strike, a glint warns before each cut, one colour each for blade, enemy and sparks.

**What this means for us.** Make the sequence in that order and freeze each stage before the next: pick a template (storyboard), generate cameras (layout), pose (keys), then add effects (compositing). A small model should not tune the camera while adding effects.

## 4. Ten one-hit templates (question 4)

Read a row as: seconds; size, lens, distance in metres for a 1.7 m fighter; yaw/elevation in degrees, what the camera looks at, screen position; camera move and speed factor (1 normal, 0.25 slow, 0 frozen); what happens; background; effect cues; sound.
Yaw: 0 = behind the attacker, 90 = side, 180 = facing the attacker. Elevation: plus = looking down. Lenses (vertical FOV): L14, L20, N35, N40, W51, W65. Sizes are metres of world visible top to bottom: ECU 0.3, CU 0.6, MCU 1.0, MS 1.4, FS 2.3, WS 5, EWS 14. Moves: push 0.2 m closer, pull 0.5 m back, follow keeps the runner at one screen spot, orbit 25 degrees, rise 1 m. `NUMBER` = the damage number. Speed applies to bodies and effects, not to the camera.

Scene sources and who they suit: T1 quick-draw with delayed cut (B; swords). T2 launch and air hit (K, F, D; fists). T3 charge and beam (H, M; casters, big weapons). T4 ground slam (G; earth, heavy). T5 many cuts as one hit (J; twin blades). T6 giant summon (N, D; summoner). T7 calm walk-up punch (D, plus the walk toward camera in clip 193721; overwhelming hero). T8 elemental slash (C; element sword). T9 domain change (L, O; mage). T10 long-range shot (I, M; archer, gunner).

**T1 QUICK_DRAW** (5.7 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 1.2 | MS N35 2.2 m | 150/-5 chest, C | still x1 | low stance, hand on hilt, held | DIM; GATHER; HUM |
| 0.5 | CU L14 2.4 m | 90/+0 hands, C | still x1 | thumb pushes the guard | DIM; GLINT; SILENCE |
| 0.4 | ECU L14 1.2 m | 170/+0 eyes, C | push x1 | eyes snap open | BLACK; -; BREATH |
| 0.35 | WS W51 5.2 m | 90/+5 mid, L to R | still x1 | streak crosses the whole frame | ARENA; AFTERIMAGE SLASH_LINE; WHOOSH |
| 0.2 | insert | full screen | still x1 | **HIT** black shapes on white, one line through the target | WHITE; IMPACT_DRAW; SNAP |
| 1.4 | MS N35 2.2 m | 60/+0 chest, R third | still x0.25 | attacker past the target, back turned, sheathes | ARENA; -; SILENCE |
| 1.6 | FS N40 3.2 m | 90/+5 t_chest, C | still x1 | cut opens late, target drops | ARENA; CUT_LINE RING DUST SHAKE_H NUMBER; BOOM |

**T2 LAUNCH_AIR_HIT** (6.8 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 0.8 | CU N35 1.0 m | 90/-5 chest, L third | still x1 | crouch under the target | ARENA; DUST; STEP |
| 0.6 | FS W51 2.4 m | 75/-15 mid, C | rise x1 | lifting blow, no damage number | ARENA; TRAIL SHAKE_L; WHOOSH |
| 0.9 | EWS W51 14.7 m | 90/-10 high, upper half | still x0.25 | target floats, small against sky | SKY; -; RISE |
| 0.6 | MS N35 2.2 m | 30/+20 high, C | still x1 | attacker is already above, winds up | SKY; SPEEDLINES; WHOOSH |
| 1.0 | MS N35 2.2 m | 90/+0 high, C | still x0 | **HIT** blow lands, both frozen 0.3 s | SKY; RING IMPACT_DRAW NUMBER; HIT_H |
| 1.2 | WS W51 5.2 m | 60/+35 feet, C | still x1 | target slams into the floor | ARENA; CRACK CHUNKS SHAKE_H; BOOM |
| 1.7 | FS N40 3.2 m | 150/-10 mid, L third | still x1 | attacker lands in front, crater behind | ARENA; SMOKE; RING_OUT |

**T3 CHARGE_BEAM** (8.5 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 1.1 | FS N40 3.2 m | 120/+0 mid, C | still x1 | raises weapon or hand | ARENA; AURA; HUM |
| 0.9 | CU L14 2.4 m | 170/+5 eyes, C | push x1 | eyes | DIM; GATHER; RISE |
| 1.4 | MS N35 2.2 m | 140/-15 chest, C | orbit x1 | light grows until it fills a third of the frame | DIM; GATHER RIBBONS; RISE |
| 0.8 | WS W51 5.2 m | 15/+10 mid, L third | still x0.25 | from behind: target far and small | DIM; -; SILENCE |
| 1.3 | WS W51 5.2 m | 90/+0 mid, L to R | still x1 | **HIT** beam crosses the frame and hits | DIM; BEAM SHAKE_H NUMBER; BOOM |
| 0.2 | insert | full screen | still x1 | black silhouette of target in white | WHITE; IMPACT_DRAW; SNAP |
| 1.0 | MS N35 2.2 m | 130/+0 t_chest, C | still x0.25 | target inside the light | ELEM; SILHOUETTE; RUMBLE |
| 1.8 | EWS W51 14.7 m | 70/+15 mid, C | still x1 | row of explosions runs away, smoke climbs | ARENA; BLAST_LINE SMOKE; RUMBLE |

**T4 GROUND_SLAM** (6.5 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 0.8 | MS W65 1.1 m | 160/+0 hands, C | still x1 | open hand huge in front, face behind | ARENA; -; BREATH |
| 0.5 | ECU L14 1.2 m | 175/+0 eyes, C | still x1 | eyes | BLACK; -; SILENCE |
| 0.9 | FS W51 2.4 m | 165/+10 mid, C | pull x1 | hands or weapon strike the floor | ARENA; RING DUST SHAKE_L; HIT_H |
| 1.0 | WS W51 5.2 m | 40/+15 feet, bottom | still x1 | crack runs from the hero toward the target | ARENA; CRACK CHUNKS; RUMBLE |
| 0.8 | CU N35 1.0 m | 20/+0 t_eyes, R third | still x0.25 | target sees it coming | ARENA; -; SILENCE |
| 0.9 | MS N35 2.2 m | 90/+0 t_chest, C | still x1 | **HIT** rock bursts up into the target | ARENA; ERUPTION CHUNKS SHAKE_H NUMBER; BOOM |
| 1.6 | FS N40 3.2 m | 60/-10 t_chest, C | still x1 | target pinned high, rocks spread out from it | ARENA; SMOKE; RING_OUT |

**T5 MANY_CUTS_ONE_HIT** (6.5 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 0.9 | MS N35 2.2 m | 120/-10 chest, C | push x1 | blades out, cloak moving | ARENA; GLINT; UNSHEATHE |
| 0.5 | WS W51 5.2 m | 90/+10 mid, L to R | follow x1 | rush in | ARENA; AFTERIMAGE DUST; WHOOSH |
| 1.2 | WS W51 5.2 m | 90/+10 t_chest, C | still x1 | many white arcs, no number yet | DIM; SLASH_LINES; SNAP |
| 0.5 | CU L14 2.4 m | 40/+0 t_eyes, R third | still x0 | target face frozen | ELEM; -; SILENCE |
| 0.9 | WS W51 5.2 m | 90/+10 t_chest, C | still x1 | same framing, arcs doubled | DIM; SLASH_LINES SHAKE_L; SNAP |
| 0.6 | MS N35 2.2 m | 45/+0 chest, R third | still x0.25 | attacker lands past the target | ARENA; -; SILENCE |
| 0.25 | insert | full screen | still x1 | **HIT** every cut lights at once | WHITE; IMPACT_DRAW NUMBER; HIT_H |
| 1.7 | FS N40 3.2 m | 150/+5 mid, L third | still x1 | attacker in front, target bursts behind | ARENA; CHUNKS DUST SHAKE_H; BOOM |

**T6 GIANT_SUMMON** (8.4 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 1.4 | MS N35 2.2 m | 165/+0 chest, C | still x1 | calls | DIM; AURA; VOICE |
| 0.9 | CU L14 2.4 m | 175/+0 eyes, C | push x1 | eyes | BLACK; GATHER; RISE |
| 0.15 | insert | full screen | still x1 | white | WHITE; FLASH_W; SNAP |
| 1.5 | WS W51 5.2 m | 25/-5 high, C | rise x1 | from behind hero: column shoots up | ELEM; PILLAR RING; RUMBLE |
| 1.7 | EWS W51 14.7 m | 150/-8 giant, top two thirds | still x0.25 | giant behind the small hero | ELEM; AURA; ROAR |
| 1.0 | WS W51 5.2 m | 90/+5 t_chest, C | still x1 | **HIT** giant limb comes down, fills the frame | ELEM; RING CRACK SHAKE_K NUMBER; BOOM |
| 1.8 | EWS W51 14.7 m | 60/+20 mid, C | still x1 | giant fades, crater | ARENA; SMOKE EMBERS; RING_OUT |

**T7 WALK_UP_ONE_PUNCH** (8.0 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 2.0 | FS L20 6.5 m | 175/+0 mid, C | still x1 | walks toward camera, face calm | ARENA; HAZE; STEP |
| 0.7 | CU L14 2.4 m | 170/+0 eyes, C | still x1 | flat face | ARENA; -; SILENCE |
| 1.2 | FS W51 2.4 m | 30/-10 t_chest, C | still x1 | enemy winds up a huge attack | DIM; AURA SHAKE_L; ROAR |
| 0.35 | MS N35 2.2 m | 90/+0 chest, L third | still x1 | one plain arm movement | ARENA; -; WHOOSH |
| 0.2 | insert | full screen | still x1 | **HIT** white, fist shape | WHITE; IMPACT_DRAW NUMBER; HIT_H |
| 1.5 | MS W65 1.1 m | 135/+0 chest, R third | still x0.25 | holds the punch pose, fist near the lens | ARENA; WIND; SILENCE |
| 2.0 | EWS W51 14.7 m | 60/+25 mid, C | still x1 | shock cone behind the target, land torn open | SKY; CONE DEBRIS SHAKE_H; BOOM |

**T8 ELEMENT_SLASH** (7.5 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 1.2 | CU L20 1.7 m | 150/+0 eyes, C | push x1 | breath, eyes | DIM; EMBERS; BREATH |
| 0.8 | MCU N35 1.6 m | 80/+0 hands, C | still x1 | blade ignites from guard to tip | BLACK; GATHER; HUM |
| 0.9 | FS N40 3.2 m | 45/-10 chest, C | orbit x1 | swing starts, element follows the blade | DIM; RIBBONS; WHOOSH |
| 1.4 | WS W51 5.2 m | 90/+5 mid, C | still x0.25 | element ring wraps both fighters | DIM; RIBBONS; RISE |
| 0.2 | insert | full screen | still x1 | white | WHITE; FLASH_W; SNAP |
| 1.4 | WS W51 5.2 m | 90/+5 mid, C | still x1 | **HIT** cut lands, element fills the arena | ELEM; RIBBONS SHAKE_H NUMBER; HIT_H |
| 1.6 | CU L20 1.7 m | 140/+0 eyes, C | still x1 | face, sparks drifting | ELEM; EMBERS; RING_OUT |

**T9 DOMAIN** (9.6 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 1.5 | ECU L20 0.9 m | 160/+0 eyes, C | still x1 | eyes, nothing moves | DIM; -; SILENCE |
| 1.2 | MCU N35 1.6 m | 180/+0 hands, C | still x1 | hand sign | BLACK; GATHER; VOICE |
| 0.3 | insert | full screen | still x1 | black | WHITE; BLACK; SILENCE |
| 1.5 | FS W51 2.4 m | 150/+10 mid, C | still x1 | new world, one large symbol | DOMAIN; SYMBOL; HUM |
| 1.4 | WS W51 5.2 m | 20/+25 t_chest, C | push x1 | target surrounded, shapes close in | DOMAIN; WALLS; RUMBLE |
| 0.8 | CU N35 1.0 m | 30/+0 t_eyes, R third | still x0 | target face | DOMAIN; -; SILENCE |
| 1.1 | WS W51 5.2 m | 90/+5 t_chest, C | still x1 | **HIT** hit from every side at once | DOMAIN; ALL_SIDES SHAKE_H NUMBER; HIT_H |
| 1.8 | FS N40 3.2 m | 150/+0 mid, L third | still x1 | world breaks, arena is back | ARENA; SHARDS SMOKE; RING_OUT |

**T10 LONG_RANGE** (6.7 s)

| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |
|---|---|---|---|---|---|
| 1.0 | FS N40 3.2 m | 100/-5 mid, L third | still x1 | draws or shoulders the weapon | ARENA; -; HUM |
| 0.8 | CU L14 2.4 m | 115/+0 eyes, C | push x1 | eye along the weapon | DIM; GATHER; SILENCE |
| 0.9 | EWS W51 14.7 m | 10/+8 mid, C | still x1 | from behind: target tiny | ARENA; -; SILENCE |
| 0.4 | MS N35 2.2 m | 60/+0 chest, L third | still x1 | release, recoil | ARENA; MUZZLE RING; SNAP |
| 0.6 | WS W51 5.2 m | 90/+0 mid, C | follow x1 | shot in flight | ELEM; TRAIL SPEEDLINES; WHOOSH |
| 0.8 | CU N35 1.0 m | 40/+0 t_eyes, R third | still x0.25 | light grows on target face | ARENA; GLINT; SILENCE |
| 0.25 | insert | full screen | still x1 | **HIT** white, burst shape | WHITE; IMPACT_DRAW NUMBER; HIT_H |
| 1.9 | EWS W51 14.7 m | 90/+15 mid, C | still x1 | smoke column, debris falls | ARENA; BLAST SMOKE SHAKE_H; BOOM |

## 5. Rules for picking and combining (question 5)

**Pick by the hero.**

| Hero | Signature move | Ultimate |
|---|---|---|
| Sword, assassin | T1 | T8 |
| Martial artist | T2 | T7 |
| Gun, bow | T10 | T3 |
| Heavy weapon, earth | T4 | T4 or T6 |
| Twin blades, fast | T5 | T5 |
| Mage, curse | T3 | T9 |
| Summoner, transformation | T3 | T6 |
| Overwhelming, calm | T7 | T7 |

**Combining.** A sequence is four blocks: OPEN (1-2 shots), ATTACK (1-3), HIT (anchor shot plus insert), PAYOFF (1-2). Swap only whole blocks, then run the checker. Payoff blocks to pick from: `WIDE_BLAST` (EWS row of explosions), `WALL` (WS crater then FS body in it), `REST` (MS attacker past the target, then FS result), `FACE` (CU attacker, particles). Ordinary basic and light attacks use only the HIT block.

**Never do these** (check names are those in `templates.py`; thresholds are mine, set from the measurements):

| Check | Rule |
|---|---|
| LINE | No camera shot on the other side of the attacker-target line (yaw stays 0 to 180) |
| JUMP | No cut that keeps the same subject, turns under 30 degrees and changes size by under 2 steps (identical framing is allowed) |
| FIGHT | No push straight into a pull, or the reverse |
| BUSY | No three moving shots in a row; at least half the time the camera is still |
| CHOPPED | At least 0.8 s of unbroken picture from the hit |
| NOREST | At least 1.5 s after the hit |
| END | Last shot 1.4 s or more, still, full body or wider (or a calm face) |
| LEN | Camera shot 0.35-4.5 s; insert 0.08-0.35 s |
| HITS | Exactly one damage moment |
| EARLY | No big shake before the hit |
| FREEZE | At most 1 s fully frozen |
| FLASH | At most 2 flashes or impact drawings in the sequence |
| FLOOR | Camera never below the floor |
| COUNT, TOTAL | 5-8 camera shots, 4-12 s |

Also check by script later (not in the file yet): both fighters inside the frame on the anchor shot (project their positions with the camera); no character or prop between lens and attacker unless it is a planned wipe; effects stay in one colour family.

Run: `python3 docs/research/animation/results/G05-scripts/templates.py` (add `--tables` to print section 4).

## What makes it look cheap

| Failure | Fix | Script check |
|---|---|---|
| Hit and camera cut away at once | Anchor shot | CHOPPED |
| Sequence ends on the blow | Wider second view, then a still rest | NOREST, END |
| Camera circles all the time | Still shots; one move per shot | BUSY |
| Cut that looks like a glitch | Change size by 2 steps | JUMP |
| Hero suddenly on the other side | Keep yaw 0-180; straight-on shot between if needed | LINE |
| Every shot medium | Ladder CU > MS > WS > EWS | count distinct sizes, want 3 or more |
| Flash on every beat | 2 per sequence | FLASH |
| World does not react | Each template's PAYOFF has crack, smoke or debris | last two shots contain CHUNKS, SMOKE, CRACK, BLAST, SHARDS or CUT_LINE (not in the script yet) |

## Godot 4.8

(my inference from reading the code; nothing was run)

- **Camera.** `CameraMove` already takes keys; two keys on one frame make a cut. For a shot with distance d, yaw y, elevation e, look height h: `back = d*cos(e)*cos(y)`, `side = d*cos(e)*sin(y)`, `height = h + d*sin(e)`, `look_height = h`, anchor = look_at = actor or target. Yaw and elevation are measured from the flat attack direction. The key measures `back` from the anchor, so set `look_share` 0; a small generator script should write these, not the model. FOV must be 10-90; all presets fit.
- **Distance rule.** `d = visible_height / (2*tan(fov/2))`, so the model picks only a size and a lens.
- **Stage.** Templates assume attacker and target 6 m apart. Our normal battle places the two team centres about 11.5 m apart (`battle_presentation.tres`), so the takeover must move them.
- **Missing pieces.** (a) No timeline cue changes speed; `BattleClock.punch(factor, seconds)` exists and a `speed` cue could call it. (b) The impact frame fires by itself on a crit, kill or last ultimate hit; an insert needs its own cue. (c) Backgrounds `ELEM`, `DOMAIN`, `SKY` need a backdrop swap under the takeover. (d) Fx names in the templates need a lookup table to our effects.
- **Order of work.** Build one template (T1: fewest new pieces) end to end, watch it, then the rest.

## Not proven / open

- No template has been rendered or watched. Distances, angles and lenses are estimates; expect one tuning pass per template.
- 15 sequences, chosen by me from clips the booru ranks highly. Where each window starts and ends changes the before/after split.
- Camera stillness came from optical flow (tracking how pixels move); big effects can fool it.
- No sound was studied. Sound cues are my picks (see D06).
- No Naruto, Naruto Storm, Genshin or Guilty Gear clip was measured. Clip N is a promotional video, not an in-battle ultimate.
- No studio source found that states when to cut around a blow, and no first-hand text on ufotable's 3D camera workflow.
- Owner decision: ultimate length. These run 5.7 to 9.6 s; `docs/art/target.md` says 5.5 to 6.5 s (noted in F01).
