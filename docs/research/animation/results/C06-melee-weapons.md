# C06: moving with melee weapons (sword, greatsword, dagger, spear, staff and bare fists)

Research date: 2026-12-23. Every web page in the source list was opened on that date. Both tests (T1, T2) were run on that date on the clips and tools in this repository. Scripts and outputs: `results/C06-scripts/`.

## 1. Read this first

1. **The answer:** each weapon changes four things: where the two hands go, how wide the feet are, how far the blade turns in the strike, and what happens after the hit. It does **not** change how long the fast part of the strike lasts: in the game's own Star Rail clips every weapon, from a 1.91 m greatsword to bare fists, swings in 3 to 8 frames. Weight is shown with a wider stance, a bigger arc and a longer hold after the hit, not with a slow swing.
2. **How sure:** high for grips and the order of body movement (martial arts teachers and manuals say so), and high for the numbers measured on our own clips. Low for dagger, spear and staff timing: no studio published frame counts, and our cast has no dagger, spear or staff clip from Star Rail to measure. Those numbers are marked **guess**.
3. **Try this first:** for any two-handed weapon, place the left fist 0.10 m behind the right fist along the blade at every key, and add a key every 45 degrees of blade turn (rules W1 and W2). The ready recipe in section 5 does this and passes our recipe check.

**How to read the marks**

- **verified**: I read the original source, or measured it myself in test T1 or T2.
- **reported**: someone else says so (an encyclopedia, a paper quoted by another paper, a fan summary).
- **guess**: my judgement. Try it before trusting it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. All counts here are at 60 frames a second, so 1 frame is 1/60 of a second. |
| Clip | One saved movement, such as one attack. |
| Key, key pose | A pose set at one moment. The computer fills the frames between keys. |
| Recipe | This project's small JSON file of key poses that the builder turns into a clip (`docs/pipeline/authoring-animations.md`). |
| Grip | Where and how the hands hold the weapon. |
| Lead hand, rear hand | On a weapon held in two hands, the lead hand is the one nearer the blade or point; the rear hand is nearer the end (the pommel on a sword, the butt on a spear). |
| Pommel | The knob at the very end of a sword's handle. |
| Ricasso | A blunt part of the blade just above the handle on big two-handed swords, where a hand can hold. |
| Forward grip, reverse grip | Forward: the blade comes out of the thumb side of the fist. Reverse ("ice pick"): the blade comes out of the little finger side. |
| Stance | How the feet are placed. **Stance width** here is the distance between the two feet on the ground, divided by the character's height, so tall and short characters compare. |
| Hip drop | How far the hips sink from standing height, also divided by height. |
| Fast part | The frames where the striking hand moves faster than a quarter of its top speed. The lint script calls it the "burst". |
| Arc | The path the blade tip draws. **Blade turn** is how many degrees the blade's direction changes during the fast part. |
| Follow-through | What the body and weapon do just after the hit. |
| Recovery | Getting from the end of the attack back to the idle pose. |
| Wind-up | The pull back before the strike (also called anticipation). |
| Draw, sheathe | Taking the sword out of its scabbard (the case at the hip), and putting it back. Japanese sword arts name the steps: **nukitsuke** (the draw and first cut), **chiburi** (a flick that "shakes off blood"), **nōtō** (putting the blade back). |
| Zanshin | Japanese for the watchful pause after a strike, still ready. Shown as a held pose. |
| IK (inverse kinematics) | Saying where the hand should be and letting the computer bend the elbow and shoulder to get it there. Our recipes do this with `R_HandPos` and `L_HandPos`. |

### 2.2 What our recipes can already do with weapons

The brief says recipes can only rotate bones. The tools have grown since, and I read the code and docs to check (**verified**, `docs/pipeline/authoring-animations.md`, `tools/anim/hand_ik.gd`, `tools/anim/lint_recipe.py`):

- `R_HandPos` and `L_HandPos` put a fist at a spot near the body (`chest`, `front`, `head`, `hip_l`, `hip_r`, `over_r_shoulder`, `over_l_shoulder`, `low_front`) plus an offset in metres. The builder works out the elbow.
- `R_Blade` and `L_Blade` say which way the held weapon points; the builder turns the wrist (at most 70 degrees).
- Keys can carry an ease (`in`, `out`, `inout`, `snap`, `over`, `hold`, `linear`).
- A `weapons` block moves a weapon between places (`hip`, `right_hand`, `left_hand`, `none`) and can slide a sword part way out of its scabbard at the hip. A place change is instant, and is invisible if the blade direction at that key equals the direction stored for that place in the character's `weapons.json`.
- The lint script does **not** check strike speed, wind-up or holds for an arm placed with `HandPos` ("look at the strip"). That is why I wrote test T2 (section 2.9).

There is no channel that keeps the second hand on the weapon by itself. The weapon hangs from one hand; the other hand must be placed on it at every key. Godot 4 has a `TwoBoneIK3D` node that could pin the second hand in code (**verified** that the class exists, Godot docs, S17), but nothing in our battle scene uses it yet.

### 2.3 Test T1: how the game's own clips move each weapon

I measured every marked hit in the basic attack (`Ani_Skill01`), skill (`Ani_Skill02`) and field attack (`Ani_MazeAttack01`) of the five Star Rail characters in the repository that cover different weapons. Hit frames come from `content/clip_marks/`. Blade tips come from each weapon model and its grip in the character's skin. All **verified** (T1, `t1_weapon_clips.json`).

| Character, weapon | Idle stance width | Stance width at the hit | Hip drop at the hit | Gap between fists in the strike | Fast part | Blade turn in the fast part | Top tip speed |
|---|---|---|---|---|---|---|---|
| Saber, long sword | 0.34 | 0.70 to 0.81 | 0.12 to 0.29 | **0.07 to 0.14 m** (both hands on) | 4 to 8 f | 101 to 140° (skill hit 10°) | 95 to 98 m/s (skill hit 17) |
| Phainon, 1.91 m greatsword | 0.31 | 0.82 to 0.88 (0.26 to 0.29 when he stands for a skill hit) | 0.14 to 0.17 | **0.78 to 1.04 m** (one hand on) | 2 to 5 f (one slow skill hit 12 f) | 129 to 165° | 111 to 133 m/s |
| Welt, cane | 0.08 | 0.11 to 0.15 | 0.00 | 0.69 to 0.90 m (one hand) | 3 to 4 f (skill strokes 11 to 30 f) | 42 to 66° | 25 to 71 m/s |
| Archer, two short swords (no blade model, hands only) | 0.29 | 0.43 to 0.72 | 0.01 to 0.18 | 0.53 to 1.08 m (one blade each hand) | 3 to 6 f | not measured | hand 4 to 35 m/s |
| Mydei, bare fists | 0.36 | 0.64 to 0.94 (0.14 on a standing finisher) | 0.04 to 0.39 | 0.91 to 1.03 m | 3 to 8 f | none | hand 11 to 40 m/s |

Ranges cover the basic and field attacks; skill hits are added in brackets where they differ. Speeds are measured against the hips, at 60 frames a second, so a big swing done in 3 frames gives very high numbers.

What this shows:

- **The fast part is short for every weapon:** 2 to 8 frames in every basic and field attack. The greatsword is not slower than the sword; it is, if anything, faster at the tip, because its blade is longer and turns further. This matches A08 and B05, which found that heavy moves keep the short strike and spend extra time after the hit.
- **Phainon swings his greatsword with one hand.** His fists are 0.8 to 1.0 m apart in every strike. Star Rail shows the weight with a very wide stance (0.82 to 0.88 of his height) and a huge arc (up to 165 degrees), not with two hands. A real two-handed sword is held with both hands close together (section 2.4), so this is a stylised anime choice.
- **Saber uses both hands on her sword** for every hit: fists 7 to 14 cm apart, with a deep lunge (hips 12 to 29% of her height lower).
- **Welt's cane is a gentleman's weapon:** feet almost together (0.08 to 0.15 of his height), no hip drop at all, small turns of the cane (42 to 66 degrees). Small, upright motion reads as calm and in control.
- **Idle grips:** Phainon's greatsword hangs point down from one hand with the tip 4 cm off the floor (hand 1.39 m up on a 1.62 m body). Welt's cane tip sits 0.53 m above the floor, so it is carried, not leaned on (this may come from the grip numbers, which were a first guess, `docs/pipeline/welt-journey.md`).
- **Recovery is long in the source clips:** hands keep moving 67 to 115 frames after the last hit in most basic attacks, because the clip walks the character home. Our battle trims this differently, so only the first part (the follow-through and hold) matters for a recipe.
- Mydei's basic attack fists barely move (1.3 m/s) at the marked hit, so that blow is not a punch. Treat his numbers as a fist fighter's stance and body, not punch speed.

### 2.4 Swords (one hand or two)

- **Two-handed grip, Japanese style:** left hand at the very end of the handle, right hand just under the guard, "with a fist's distance between them" (**verified**, kendo club guide S1). That gap is about 0.10 m, and Saber's measured 0.07 to 0.14 m agrees (**verified**, T1).
- **Two-handed grip, European longsword:** "the hands are typically held close together on the handle", lead hand just below the crossguard, rear hand on or just above the pommel; "the lead hand acts as a moving fulcrum and the rear hand draws the pommel to impart force" (**verified** that the Academy of Historical Fencing page says this, S2; it reads Joachim Meyer's 1570 book, so **reported** for Meyer).
- **Grip strength:** in kendo the little and ring fingers of the left hand are always firm, the right hand is light "as if you were holding a raw egg", and the grip tightens only at the moment of the hit, then relaxes again (**verified**, S3). Meyer's page says the same: firm last three fingers, pressure "supple until impact" (**verified**, S2). For a recipe: fingers slightly open while moving, fully closed on the hit frame (rule W6; the curl numbers are a **guess**).
- **Katanas are light:** "Katanas aren't heavy — roughly two to three pounds", which is why quick slashes are central; "Quick attacks happen quick"; and when physics and responsiveness disagree, Sucker Punch chose responsiveness (**verified**, Chris Zimmerman, Sucker Punch, S4).
- **Show the blade:** God of War Ragnarök animator Avery Adams turns a blade so more of its shape faces the camera during a swing ("adding English"); a blade fully sideways may look odd in a still, but in play it reads better (**verified**, S5). With a fixed battle camera this means rolling the blade so its flat, not its edge, faces the camera during the fast part (rule W12).

### 2.5 Greatswords

- **Real ones:** held at the end of the grip for the most reach and power; a fighter moved one hand up onto the ricasso to shorten the grip for close fighting and thrusts (**reported**, Wikipedia, S6).
- **Feeling heavy in a game:** Dead Cells' creative director made a weapon feel "like a big, heavy weapon" by adding "an extra frame or two so that it lasts 0.2 of a second longer" (**verified**, producer Steve Filby, S7). 0.2 s is 12 frames. The quote does not say where in the move the time went.
- Monster Hunter's team made a new super-heavy weapon by giving its basic attacks "actions that make use of its weight" (**verified**, Capcom producers, S8). No frames given.
- **In Star Rail** (our art target), weight comes from the wide stance and big arc, with a normal-speed swing (T1 above). So for us: keep the fast part at 3 to 6 frames, widen the feet, make the arc 130 degrees or more, and add the extra 12 frames after the hit as a held follow-through (rules W7 to W10).

### 2.6 Daggers

- Forward grip: the tip comes out of the thumb side; good reach with a locked wrist, suits slashing and chopping, thrusts possible. Reverse grip: the tip comes out of the little finger side; suits strong downward stabs, upward and sideways slashes and hooking; reach is short and needs leaning or a hip and chest turn (**verified**, Personal Defense Network, S9).
- Nobody I found gives dagger frame counts, and our cast has no Star Rail dagger user to measure. A dagger should move like the fists (short, fast, close) with the blade adding a small arc, so use the fist numbers for stance and the short end of the fast-part range (**guess**).

### 2.7 Spears

From the Academie Duello spear lessons (**verified**, S10):

- In a long thrust you "push the spear through your lead hand with your base hand, until your hands meet".
- "Make sure your spear extends before your body, and your feet move last."
- A standing thrust moves only the arms: "without moving your feet, extend the spear forward, allowing the body to follow".
- Recovery runs in reverse: "stepping back first, then pulling the spear back to meet your lead hand again", keeping the point high to protect the head.

For a recipe this means the weapon stays in the rear hand and the front fist stays on the shaft line while the gap between the fists closes (rule W13). No source gives frame counts; the order is what matters.

### 2.8 Staffs and canes

- The Japanese long staff (bō) is about 1.82 m and "typically gripped in thirds, with one palm facing the opposite direction of the other palm"; "the power is generated by the back hand pulling the staff, while the front hand is used for guidance" (**reported**, Wikipedia, S11). A third of 1.82 m is about 0.6 m between the fists.
- A cane in one hand (Welt) moves like a light sword with almost no lunge (T1 above).

### 2.9 Fists

- Strong punches build from the ground up: the cross "starts with the production of ground reaction forces, rear leg drive", then weight shift, then hip and chest turn, then the arm (**reported**, a 2025 paper quoting Lenetsky 2020, S12). This "proximal-to-distal" order (from the middle of the body outward) is the same chain used for weapons.
- Fist speeds at impact: elite boxers' hooks about 11.2 m/s and uppercuts about 10.2 m/s (**verified**, S13); a rear straight's top fist speed 6.97 m/s (**reported**, Stanley 2018, quoted in S12). No paper I opened gave the time from start to impact in milliseconds.
- Mydei's stance widens to 0.64 to 0.94 of his height and his hips drop up to 0.39 of his height on big hits (T1). That is a bigger drop than any weapon user measured: without a weapon, the body has to carry all the weight.

### 2.10 Drawing and sheathing

- In iai sword arts the order is draw and cut, then chiburi, then nōtō. One master wrote that "the period between chiburi and noto is very important ... a manifestation of zanshin"; some schools skip chiburi and instead hold the sword pointing forward before sheathing (**verified** that the kenshi247 article says this, S14; the masters' words are **reported**).
- In our first look at Star Rail sword clips, Acheron's re-sheath takes about 45 frames (0.75 s), and the final shut of a half-open sword about 15 frames (**verified**, `first-pass/sword-clips.md`). March 7th's swords simply vanish, with no sheathing at all.
- B04 found Zenless Zone Zero ends skills and heavies on a short ending move like a sheathe, inside about 50 frames (**verified**, `results/B04-zenless-zone-zero.md`).
- Our tool: the worked example in `authoring-animations.md` draws Gintoki's wooden sword from the left hip with the fist reaching the grip at 0.35 s and the sword moving to the hand at 0.6 s, slide-out up to 0.07 m (**verified**, read the doc).

### 2.11 Test T2: keeping both hands on in a recipe

Our recipe builder places each fist on its own. If the left fist is put 0.10 m behind the right fist along the blade at two keys, the frames between those keys are filled separately for each fist, so the fists drift together when the blade turns a lot. In a straight-line model of the hand keys (**verified**, T2):

- 120 degrees of blade turn between two keys: the gap shrinks from 0.10 m to 0.048 m in the middle, so the left hand slides off the handle.
- A key every 45 degrees or less: the gap stays between 0.094 and 0.100 m.

The real builder curves the hand paths, so the exact in-between gap must be checked in Godot (not available in this session); the rule of a key every 45 degrees is a safe start (**guess** for the curved paths).

## 3. Rules table

| # | Rule (an instruction) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| W1 | On a two-handed sword, katana or greatsword hit, put the left fist behind the right fist along the blade at **every** key: `L = R − 0.10 × blade direction`. Right hand under the guard, left at the end. | gap 0.08 to 0.12 m | two-handed attacks, guards | `check_twohand.py` prints the gap per frame; eye on the strip | S1, T1 Saber 0.07 to 0.14 m | verified |
| W2 | While both hands hold the weapon, add a key at least every 45 degrees of blade turn. | ≤ 45° between keys | two-handed swings, spins, guards changing height | `check_twohand.py`: gap must stay 0.09 m or more | T2 | verified (straight-line model) |
| W3 | Pick the grip by weapon: sword one or two hands; katana two hands for heavy cuts; greatsword one hand for fast swings in the Star Rail style, two hands for the heavy or finisher; dagger one hand; spear and staff two hands far apart; cane one hand. | see W1, W13, W15 | every move | eye | T1, S1, S6, S9, S10, S11 | verified for the measured cast, guess for the choice per move |
| W4 | Keep the fast part of every melee strike short, whatever the weapon. Do not slow the swing to show weight. | 3 to 8 frames (greatsword 2 to 5 in Star Rail) | basic, skill, heavy | lint burst check (arms by angle); `check_twohand.py` for hand-placed arms | T1, A08, B05, S4 | verified |
| W5 | Start the hit from the legs and hips: hips and chest turn first, the hand last. | chest leads the arm by 1 to 3 frames | punches, cuts, thrusts | eye on the strip; key times in the recipe | S12 (fists), S10 (spear order) | reported; frame offset guess |
| W6 | Close the fingers fully on the hit frame and open them a little while moving. | curl 0.8 moving, 1.0 from the hit frame for about 6 frames | every weapon hit | read the recipe | S2, S3 | verified for the idea; curl numbers guess |
| W7 | Widen the feet at the hit to match the weapon. | stance width / height: cane 0.11 to 0.15; twin blades 0.43 to 0.72; sword 0.70 to 0.81; greatsword 0.82 to 0.88; fists 0.64 to 0.94. Idle 0.29 to 0.36 (cane 0.08) | attacks | `measure.py` on a built clip, or the foot keys in the recipe | T1 | verified |
| W8 | Sink the hips at the hit for heavy weapons and fists; keep them level for a cane. | hip drop / height: cane 0; sword 0.12 to 0.29; greatsword 0.14 to 0.17; fists up to 0.39 | attacks | `measure.py`; `Hips_pos` y in the recipe | T1 | verified |
| W9 | Make the blade arc bigger for heavier weapons. | blade turn in the fast part: cane 42 to 66°; sword 101 to 140°; greatsword 129 to 165° | cuts and swings | `check_twohand.py` (sum of blade turn over the fast frames) | T1 | verified |
| W10 | Show weight after the hit, not before it: add the extra time as a held follow-through. | about 12 frames (0.2 s) more than a light weapon's hold | heavy, greatsword, finishers | count frames between the hit key and the next moving key | S7, B05 | verified (S7 gives 0.2 s, not where it goes; placing it after the hit is B05's finding) |
| W11 | Hold a greatsword at rest point down from one hand, tip just off the floor. | tip 0 to 0.05 m above the floor, hand at about 0.86 of height | idle, victory | eye; `measure.py` idle line | T1 Phainon | verified |
| W12 | Roll the blade so its flat, not its edge, faces the battle camera during the fast part. | no number | sword, greatsword, dagger cuts | eye on the strip from the battle camera | S5 | verified (tip from Avery Adams) |
| W13 | Spear thrust: keep the spear in the rear hand, keep the front fist on the shaft line, and close the gap between the fists as the spear goes forward. Spear first, then body, feet last. Recover in reverse: step back, then pull the spear back, point kept high. | gap from about 0.6 m to about 0.1 m (guess); body 2 to 4 frames after the spear, feet 2 to 4 frames after the body (guess) | spear attacks | key times; front fist offset = rear fist + gap × blade direction | S10 | verified for the order; numbers guess |
| W14 | For a close or thrusting greatsword move, slide the second hand up onto the blade just above the handle. | no number | greatsword thrusts, heavy finishers at close range | eye | S6 | reported |
| W15 | Staff: fists about a third of the staff apart, palms facing opposite ways; the back hand pulls, the front hand steers. | about 0.6 m on a 1.8 m staff | staff swings and thrusts | `check_twohand.py` gap | S11 | reported |
| W16 | Dagger forward grip (tip on the thumb side) for reaching thrusts and slashes; reverse grip (tip on the little-finger side) for downward stabs, sideways slashes and hooks, with a lean or chest turn to reach. | no number | dagger attacks | eye: blade direction against the fist | S9 | verified |
| W17 | Dagger timing: use the fist numbers for stance and the short end of the fast part. | fast part 3 to 4 frames, stance 0.4 to 0.6 of height | dagger attacks | lint | none | guess |
| W18 | Cane: stay upright, feet near together, small turns of the cane, no lunge. | stance 0.11 to 0.15; hip drop 0; turn 42 to 66° | cane and walking-stick attacks | `measure.py` | T1 Welt | verified |
| W19 | Fists: drop the hips more than with any weapon on big hits, and twist the chest hard. | hip drop up to 0.39 of height; chest turned up to 88° from the hips | punches, finishers | `measure.py` | T1 Mydei | verified |
| W20 | Drawing a sheathed sword: hand to the hilt at the hip (`hip_l`), slide the blade out a little, then switch the sword to the hand on the frame where `R_Blade` equals the hip direction in `weapons.json`. | fist on the grip about 15 frames before the switch in the tool's example; slide up to 0.07 m | draws, quick-draw attacks | build warnings; eye for a jump at the switch | authoring-animations.md example A | verified for the tool; frame gap from the example |
| W21 | Sheathing: flick (chiburi), hold still a moment (zanshin), then put the blade back slowly, with the last shut quicker. | whole re-sheath about 45 frames; last shut about 15 frames; ending move inside about 50 frames | skill and heavy endings, victory | count frames | S14, first-pass Acheron, B04 | verified for the order and Acheron; frame counts are Star Rail only |
| W22 | Never let a sword vanish from the hand. Put it back at the hip or keep it in hand. | none | endings | eye | first-pass (March 7th vanishes) | guess (a style choice) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The left hand floats off a two-handed hilt during the swing | Too few keys while the blade turns a lot; each fist is filled in separately | W2: a key every 45 degrees; recheck with `check_twohand.py` |
| The left hand grips air at a key | Left fist not placed along the blade from the right fist | W1: `L = R − 0.10 × blade direction` |
| The greatsword looks like a toy | Stance too narrow, arc too small, or no hold after the hit | W7, W9, W10: feet 0.82+ of height, arc 130°+, 12 more held frames after the hit |
| The greatsword looks like it is in slow motion | Swing slowed down to show weight | W4: fast part 3 to 6 frames, put the weight time after the hit |
| The cane user looks like a brawler | Lunge and hip drop copied from a sword move | W18: upright, feet together, small turns |
| Punches look weak | Arm moves alone; hips and chest stay square | W5, W19: turn hips and chest first, drop the hips |
| A spear thrust looks like a punch holding a stick | Both fists keep the same gap; body moves before the spear | W13: close the gap, spear first, feet last |
| The blade is a thin line in the battle view | Edge faces the camera | W12: roll the flat toward the camera |
| The sword jumps when it leaves the hip | Blade direction at the switch key is not the hip direction | W20: copy the `tip` of the hip place into `R_Blade` at that key |
| The sword disappears at the end of the move | No sheathe in the clip (Star Rail does this for March 7th) | W21, W22: add a short sheathe or keep it in hand |
| Wrist warning "clamped" in the build | Blade asked to point along the forearm | Move the fist instead (the builder's own advice: a fist pointing forward holds a blade sideways or up easily) |
| Dagger stab cannot reach the target | Reverse grip with a stiff body | W16: lean in or turn the chest |

## 5. Worked example: a two-handed sword basic attack

`results/C06-scripts/C06_TwoHandCut.json`, made by `mk_recipe.py`. A downward cut held in two hands, in the style of Saber's attacks and a kendo head cut. Length 1.2 s (72 frames). Right fist offsets are from the `chest` spot in metres (x = character's left, y = up, z = forward). The blade angle is in the body's side view: 0 = straight forward, 90 = straight up, 180 = straight back. The left fist is always 0.10 m behind the right fist along the blade (W1), and there is a key every 45 degrees or less of blade turn (W2).

| Frame | What happens | Right fist (x, y, z) | Blade angle | Body |
|---|---|---|---|---|
| 0 | standing (base pose) | builder's base | | relaxed stance |
| 9 | guard: sword ahead, tip at throat height | −0.02, −0.12, 0.30 | 60° | hips down 0.04, right foot 0.08 forward, left foot 0.18 back |
| 12 | guard held | same | 60° | |
| 16 | lifting | −0.02, 0.10, 0.26 | 100° | |
| 19 | lifting | −0.02, 0.28, 0.18 | 135° | |
| 22 | wind-up: fists over the forehead, blade back over the head | −0.02, 0.38, 0.12 | 156° | spine leans back 10°, hips 0.08 back |
| 26 | small hold at the top | −0.02, 0.40, 0.10 | 158° | |
| 27 | the cut starts (ease "in") | −0.02, 0.36, 0.22 | 118° | right foot lifts and steps forward from frame 26 |
| 28 | blade passes straight up | −0.02, 0.26, 0.33 | 76° | |
| 29 | | −0.02, 0.08, 0.41 | 34° | |
| 30 | **hit**: arms out, blade just below level at the target | −0.02, −0.08, 0.45 | −9° | right foot lands 0.30 forward, hips down 0.12 and 0.18 forward, spine leans in 10° |
| 34 | follow-through: tip drops below the hands | −0.02, −0.20, 0.38 | −27° | hips down 0.14 |
| 34 to 51 | held finish (zanshin) | same | −27° | |
| 51 to 72 | back to standing | builder eases home | | |

Checks run (**verified**):

- `tools/anim/lint_recipe.py C06_TwoHandCut.json --moment basic`: 0 FAIL, 0 WARN, with the note that hand-placed arms are not speed-checked.
- `check_twohand.py` (T2): fast part frames 27 to 30 (4 frames, inside W4), top hand speed 12.2 m/s at frame 29, blade turning 34 to 44 degrees a frame (Saber's basic and field attacks turn 101 to 140 degrees over 4 to 8 frames), gap between fists 0.094 to 0.100 m the whole time, hold after the hit 17 frames (the lint script's measured median for basic attacks is 19).

Not done: the clip has not been built or watched in Godot, because Godot was not available in this session. Watch for the left hand sliding on the curved paths, and for the blade passing through the head between frames 22 and 28.

**A spear thrust plan (not built, numbers are guesses from W13):** weapon in the right (rear) hand. Frame 0 to 10: guard, fists 0.6 m apart on the shaft, point at chest height. Frame 10 to 16: small pull back (wind-up), rear fist 0.1 m back. Frames 16 to 20: rear fist drives forward to 0.1 m behind the front fist, which stays on the shaft line; spear reaches full length on frame 20 (hit). Frames 18 to 22: hips and chest lean in. Frames 20 to 24: front foot steps forward. Frames 24 to 40: hold. Then step back first, then pull the spear back to the 0.6 m gap, point kept up.

## 6. What is unknown or disputed

- **No studio published per-weapon frame counts** for Star Rail, Genshin or the other anime games. The Genshin fan wiki KQM gives per-character frame counts on each character page and in a spreadsheet, and lists hitlag (the short freeze on a hit) by weapon, for example claymore final charged hit 0.15 s against 0.03 s for sword hits (**reported**, S15). I did not open the per-character sheets, so I have no Genshin swing lengths per weapon.
- **Dagger, spear and staff timing** are guesses. Our cast has no Star Rail dagger, spear or long-staff user. Raiden Shogun (Genshin, polearm) has stock clips in the repository that were not measured here; measuring them with `measure.py` is the cheapest next step for spears.
- **One-handed or two-handed greatsword is disputed:** real two-handed swords are held with both hands close together (S2, S6), but Star Rail swings Phainon's 1.91 m blade one-handed. For our golden battle, which copies Star Rail, the one-handed style matches the art target; for a heavy finisher both hands look heavier (W3, **guess**).
- **How the real builder fills the frames between hand keys** was not tested; T2 uses straight lines.
- **Welt's idle cane height** (tip 0.53 m off the floor) may come from the first-guess grip numbers rather than the animation.
- **Punch duration in milliseconds** was not found in the papers I could open (one paper page was blocked by a bot check, S16).
- The **chest-leads-the-arm offset** of 1 to 3 frames (W5) is a guess; sources give only the order.
- The lint script cannot yet check strike speed for hand-placed arms. Adding `check_twohand.py`'s speed and gap checks to `lint_recipe.py` would close that gap (a code follow-up).

## 7. Sources

Own tests and files (all opened or run 2026-12-23):

- T1: `results/C06-scripts/measure.py`, output `t1_weapon_clips.json`, on the clips in `assets/characters/{saber,phainon,welt,archer,mydei}/` with hit marks from `content/clip_marks/`.
- T2: `results/C06-scripts/check_twohand.py`, output `t2_twohand.out`.
- `docs/pipeline/authoring-animations.md`, `tools/anim/hand_ik.gd`, `tools/anim/lint_recipe.py`, `docs/pipeline/welt-journey.md`, `docs/pipeline/hsr-rebuild-report.md`, `docs/research/animation/first-pass/sword-clips.md`, results A03, A08, B04, B05.

Web:

- S1. Kendo club, "Parts of a Shinai and How to Hold It". https://main--kendoclub.netlify.app/resources/parts-of-a-shinai-and-how-to-hold-it
- S2. Academy of Historical Fencing, "Gripping the sword" (reading Joachim Meyer, 1570). https://swordfight.uk/gripping-the-sword/
- S3. Kendo Guide, "Tenouchi". https://www.kendo-guide.com/terminology_tenouchi.html
- S4. Chris Zimmerman (Sucker Punch), "Ghost of Tsushima: Mastering the katana", PlayStation Blog. https://blog.playstation.com/?p=332432
- S5. 80.lv, tips on weapon attack animation from Avery Adams (God of War Ragnarök, Insomniac). https://80.lv/articles/tips-on-weapon-attack-animation-from-god-of-war-animator
- S6. Wikipedia, "Ricasso". https://en.wikipedia.org/wiki/Ricasso
- S7. Game Developer, "Designing each of the 50 weapons in Dead Cells to feel distinctive". https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive
- S8. Famitsu, Monster Hunter Frontier Z ZZ producers' interview (2018). https://www.famitsu.com/news/201809/25164601.html
- S9. Personal Defense Network, "Conventional and unconventional knife grips". https://www.personaldefensenetwork.com/article/conventional-and-unconventional-knife-grips/
- S10. Academie Duello, "Attacks of the Spear". https://academieduello.com/blog/attacks-of-the-spear
- S11. Wikipedia, "Bō". https://en.wikipedia.org/wiki/B%C5%8D
- S12. Frontiers in Physiology (2025), punching paper (introduction quoting Lenetsky 2020 and Stanley 2018). https://www.frontiersin.org/journals/physiology/articles/10.3389/fphys.2025.1607933/pdf
- S13. Punch force and velocity in elite and junior boxers, PMC. https://pmc.ncbi.nlm.nih.gov/articles/PMC7739747
- S14. kenshi247, "The myth of chiburi" (guest post by Richard Stonell). https://kenshi247.net/blog/2011/09/05/the-myth-of-chiburi/
- S15. Keqing Mains library, "Frames". https://library.keqingmains.com/combat-mechanics/frames
- S16. Piorkowski et al. 2011, punch kinematics (blocked by a bot check, not read). https://clok.uclan.ac.uk/3757/1/piorkowski-et-al-2011-punch-kinematics.pdf
- S17. Godot docs, `TwoBoneIK3D`. https://docs.godotengine.org/en/latest/classes/class_twoboneik3d.html

Also opened, with nothing usable for this topic: Gamereactor's For Honor interview (https://www.gamereactor.eu/for-honor-we-want-you-to-feel-the-weapon-in-your-hand/), PC Gamer and Kotaku on Monster Hunter animation (https://www.pcgamer.com/monster-hunters-greatsword-has-the-best-videogame-animation-since-chris-redfield-punched-a-boulder, https://kotaku.com/monster-hunters-animations-make-you-a-better-player-1822776242), Wikipedia "Chiburi" and "Bōjutsu", and the Esoteric Software blog on two-handed weapons in Spine (https://eu.esotericsoftware.com/blog/Holding-a-two-handed-weapon), which describes the same "both hands follow targets on the weapon" set-up as W1 for 2D rigs.
