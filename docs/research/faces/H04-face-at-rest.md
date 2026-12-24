# H04: The face at rest and when hurt

Researched on 2026-12-24 against commit `f97733f`; the two newer commits, up to `8f004d86`, were checked for changes to the face code. Every outside source in section 7 was opened on 2026-12-24. **Every frame number is at 60 frames per second** (1 frame = 1/60 s).

**Marks.** **verified** = I read the original page, file or code, or measured it myself (then it says *measured*). Where I could read only a study's abstract (its published summary), the source list says so. **reported** = someone else says so. **guess** = my own judgement; test it. Codes such as S3, C1, M2 and P1 are listed in section 7.

## 1. Read this first

1. **The answer:** give the resting face **one blink clock and one slow lid event**, and add small brow and mouth events only for close-ups. That makes 2 to 5 small changes in 10 seconds; more than 6 is my nervous limit. When hit, show the squeezed face on the first frame, then **open the lids over about 30 frames, before the mouth and brows let go**. At low health, keep the lids a third of the way down all the time, and open the mouth only for 2 or 3 breaths now and then.
2. **How sure:** high on the lid recovery (it copies Star Rail's own hurt clip for Welt), on which weights can be seen on Alice's face, and on more blinking looking more nervous (a study). Medium to low on the waits, holds and personality numbers: they sit inside what real products use, but they are my choices. **Nothing here was run in Godot or judged by a person in motion.**
3. **Try first:** give Alice's `hurt` a recovery curve. The build script already accepts a `times` line, so it needs one line of data and no game code (section 5.1). Today that face is one frozen picture for 0.9 s.

## 2. Findings

### 2.1 Words used here

| Word | Plain meaning |
|---|---|
| **Blend shape** | A stored change of the face's surface, such as "mouth open", mixed in from 0 (off) to 1 (full) |
| **Weight** | How much of a blend shape is mixed in, 0 to 1 |
| **Rest face** | The look the face always returns to. It is not always all zeros: a cheerful person rests with a small smile |
| **Event** | One small change that comes and goes by itself: it rises (**onset**), stays (**hold**) and leaves (**fade**) |
| **Pool** | A group of events that share one clock, so only one of them plays at a time |
| **Shuffle bag** | A way to pick at random: put every event in a bag, draw until it is empty, then refill. Nothing repeats early |
| **Hit-stop** | A short freeze of both fighters at the moment of contact |
| **The fighter's own clock** | Time as the fighter's animation counts it. It stands still during a hit-stop |
| **Face height** | Chin to top of forehead, 0.20 m, as it appears in pixels on a 1080-line screen (same as D02) |
| **Startle** | The body's automatic jump at a sudden loud noise |

### 2.2 What real idle faces do

**Live2D's own characters keep the face nearly still.** Live2D is a Japanese company whose tool animates anime-style characters. It publishes sample characters with hand-made idle motions, and I read those files key by key (C2, M1). **verified** (measured):

| Sample | Loop | Blinks | Head | Brows and mouth |
|---|---|---|---|---|
| Haru (adult, friendly) | 10.0 s | 3 (close 8, shut 4, open 10 frames) | 4 to 7 moves in 10 s, middle length 56 to 86 frames | No brow move; mouth shape held at one constant smile |
| Mao | 5.57 s | 2 (4/4/6) | 2 to 4°, over 78 to 150 frames | None |
| Ren | 5.85 s | 2 (4/5/4) | up to 4.3° | None |
| Natori | 7.97 s | none keyed | nods 0 to 5°; a breath about every 240 frames | None |
| Hiyori (cheerful girl, 9 clips) | 1.6 to 8.6 s | 6/2/10 | moves in most clips | Brows 2 to 13 moves in 10 s, weight 0.12 to 0.67, 10 to 44 frames |

Three lessons:

- **Calm characters rest with only blinks, gaze and head.** Only the bubbly one also moves her brows.
- **A smile at rest is a constant, not an event.** Haru's never changes.
- **The face alone may hold still for 2 to 8 s, but head or face moves again within about 1.5 s.** Stillness of the *whole head* is what looks frozen. Body and head movement belong to A10; gaze belongs to H03.

**Ready-made systems use one clock per kind of movement** (**verified**, read in code):

| Project | Wait between blinks | Blink: close, shut, open | Other face events |
|---|---|---|---|
| Live2D Cubism framework (C1) | 0 to 7 s | 0.10, 0.05, 0.15 s | Breathing is a slow sine wave |
| UniVRM, for anime avatars (C3) | 0 to 5 s | 0.10, 0.06, 0.03 s | None |
| ChatVRM by pixiv (C4) | 5 s | shut 0.12 s | Waits for open eyes before it changes the emotion |
| TalkingHead (C5) | 1 to 4 s | | Mouth and brow events: weight 0 to 0.3, onset 0.1 to 0.5 s, hold up to 5 s, wait 0.1 to 5 s |

TalkingHead suits a character who is talking to you. On a silent fighter its short waits are too busy (section 2.4).

**Star Rail.** In the game's data, 43 of the 140 hero files I counted switch the automatic face *on* at the moment the hero enters `StandBy` (the waiting state) (C6, **verified**, counted). So waiting is when its automatic face runs. What that automatic face contains is not in the readable data: **not found**.

### 2.3 What can be seen at each face size

I drew Alice's real face mesh and textures with a small renderer of my own and counted changed pixels (M2, **verified**, measured; not Godot, so no toon shading or outline). "Seen" is my own line: at least 3 pixels change by a clearly visible colour step (a distance of 5 or more in the CIELAB colour scale).

**Smallest weight that is seen:**

| Shape | 15 px | 32 px | 41 px | 71 px | 150 px | 300 px |
|---|---|---|---|---|---|---|
| Blink (`Eye_WinkB_L/R`) | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 |
| `Eye_Tired` | 0.15 | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 |
| `Eye_Jito` | 0.2 | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 |
| `Eye_Lowereyelid` | never | 1 | 1 | 0.15 | 0.1 | 0.1 |
| `Brow_Up_L/R` | never | 0.4 | 0.1 | 0.1 | 0.1 | 0.1 |
| `Brow_Down_L/R` | never | 0.2 | 0.2 | 0.1 | 0.1 | 0.1 |
| `Brow_Trouble_L/R` | never | never | never | 0.7 | 0.15 | 0.1 |
| `Brow_Smily_L/R` | never | never | 0.3 | 0.2 | 0.1 | 0.1 |
| `Mouth_Smile01` | never | never | never | 0.5 | 0.15 | 0.1 |
| `Mouth_Doya01` | never | never | never | 0.7 | 0.2 | 0.1 |
| `Mouth_A01` (open) | 0.4 | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 |
| `Mouth_Open01` | never | never | 1 | 0.4 | 0.15 | 0.1 |

**So this is what is worth doing:**

| Face height | Where (D02) | Worth doing | Not worth doing |
|---|---|---|---|
| Under 32 px | Enemies, heroes on the enemy's turn | Blink, tired lids, squeezed hurt eyes, head turns | Everything else |
| 32 to 70 px | Fixed battle camera | The same, plus the lid pool | Rest smile, lower lid, brows, mouth breathing (2 to 10 pixels change) |
| 71 to 149 px | Contact push-in | Add lower lid and mouth breathing | Small smiles; troubled brows under 0.7 |
| 150 px and up | Close-ups, cut-ins | Everything, brows and smile corners included | |

Two warnings:

- **The brief's example weights do not show at battle size.** `Mouth_Smile01` 0.2 needs a face of 150 px. Its brow 0.15/0.12 starts to show near 41 px.
- **Alice's brows sit mostly behind her fringe**, and the game gives them the ordinary face material, not a see-through-hair trick (P3, **verified**, read). A brow event shows as a thin line at the outer ends, even in a close-up. H09 owns that fix; this repo's result 06 describes a way that works in 4.8 (P5).

**How far each lid shape really closes Alice's eyes** (share of the pupil still showing, M3, **verified**, measured). Use this to copy a look to a bone face:

| Weight | 0.1 | 0.2 | 0.3 | 0.4 | 0.5 | 0.7 | 1 |
|---|---|---|---|---|---|---|---|
| `Eye_Tired` | 94 % | 88 % | 81 % | 75 % | 69 % | 60 % | 53 % |
| `Eye_Jito` | 95 % | 90 % | 86 % | 81 % | 77 % | 68 % | 59 % |
| `Eye_WinkB_L/R` (blink) | 86 % | 71 % | 57 % | 49 % | 40 % | 18 % | 0 % |
| `Eye_WinkC_L/R` (squeeze) | 87 % | 73 % | 60 % | 47 % | 36 % | 16 % | 0 % |

In millimetres: `Eye_Tired` moves the lid 10.6 mm at weight 1 (P1), so 0.2 is about 2 mm and 0.4 about 4 mm.

`Eye_Ha` (wide eyes) stops showing more of the pupil at 0.5 (116 %); above that only more white shows. Today's `surprised` uses 1.5.

### 2.4 When movement starts to look nervous

- **More blinks look more nervous.** 88 students rated 20-second videos with 3 to 96 blinks a minute: the more blinks, the more nervous the person looked. Unfriendliness was lowest in the middle, so very few blinks also cost warmth (S1, **verified**).
- **It holds for avatars.** Chat partners whose avatar blinked 36 times a minute were judged less friendly than those at 9 or 18 (34 people, S2, **verified**, page read).
- **Japanese readers share the idea:** people *described* as blinking a lot were taken to be less calm and steady (110 people, a questionnaire, S3, **verified**, page read).
- **Really anxious people** blink more, with bigger and more *regular* blinks, while watching a film (S4, **verified**). So a steady beat looks tense too. Random waits matter.
- **A long blink means something.** Listeners' 0.6 s blinks changed how long people talked to them; 0.2 s blinks did not (S5, **verified**). So never make a random blink long. Use a slow blink on purpose only.

**I found no study that gives a limit for all small face changes together.** So I set one from the numbers above and tested it on 8 simulated hours for each row (M4, **verified** as arithmetic; the limit itself is a **guess**):

| Setting | Changes in 10 s: average / 95 % of the time at most / most | Longest still face: middle / longest |
|---|---|---|
| Today: blink only | 2.7 / 4 / 5 | 3.5 s / 5.0 s |
| The brief's example (blink, brow every 4 to 9 s, smile every 6 to 14 s) | 4.9 / 6 / 8 | 1.0 s / 5.0 s |
| TalkingHead-like waits (0.1 to 5 s) | 6.9 / 9 / 12, and over 6 in 65 % of all windows | 0.8 s / 3.9 s |
| **This report, battle (blink and lid pool)** | **3.4 / 4 / 6** | 2.2 s / 5.0 s |
| **This report, close-up (blink, lid and small pools)** | **4.0 / 5 / 7** | 1.6 s / 5.0 s |

**The working limit: 6 changes in any 10 seconds, blinks included.** The close-up set goes past it once in about 10,000 windows, so let the script delay an event that would be the seventh. The smallest weight worth keying is the table in 2.3; under 0.1, nothing shows at any size up to 300 px.

### 2.5 Watching, waiting, and a loud blast

**Watching someone act.** People blink about a third less while they follow a story (16.6 a minute against 24.2 at rest). They blink together at natural breaks, such as the end of an action, and the first blinks come about 0.4 to 0.6 s after a cut (S6, **verified**). Harder attention tasks also mean fewer blinks (S7, **verified**). So a watcher:

1. blinks less (wait 3 to 7 s, not 2 to 5);
2. does not blink from the attacker's wind-up to the last hit;
3. blinks once, 24 to 36 frames after the last hit. That one blink says "I saw it". Shift each watcher by a few frames (**guess**), or a team of four blinks like one machine.

**Waiting for the player's choice.** This is the plain rest face with all its pools: Star Rail also turns its automatic face on when a hero enters the waiting state (C6). After 10 to 25 s, let the body's own idle break (A10) carry a bigger face. That belongs to H05.

**A loud blast.** The startle has a fixed order. The eyes shut first, about 30 ms after the sound (frame 2). The jaw and neck follow at about 55 to 75 ms (frames 3 to 5) (S8, **verified**). It is a hard eye closure with raised shoulders, and only after it comes a *personal* reaction such as amusement, fear or anger. Knowing when the noise comes makes it weaker (S9, **verified**). So: the same flinch for everybody, then a reaction that shows who they are, and no flinch for the one who caused the blast.

### 2.6 Being hit

**Star Rail's own hurt clip gives the recovery.** In Welt's hurt clip the lids are fully squeezed for frames 0 to 4, half open by frame 20 and three quarters open by frame 28. Brows and mouth hold unchanged to the end (measured in D02, P1; the shares below are worked out from its millimetres):

| Clip frame | 0 to 4 | 8 | 12 | 16 | 20 | 24 | 28 | 32 on |
|---|---|---|---|---|---|---|---|---|
| Lids, share of the full squeeze | 100 % | 90 % | 76 % | 62 % | 49 % | 35 % | 25 % | 21 % |

So **the eyes recover first, the mouth and brows last**. That is the opposite of a crossfade, where everything leaves together.

**What pain looks like.** The core signs are lowered brows, tightened or shut eyes, and a raised upper lip (S10, **verified**). Narrowed eyes are the most common one (S11, **verified**). When people fake pain, it lasts longer and its parts go less well together (S12, **verified**). So hit all parts on the same frame, and do not hold the peak too long.

**Alice's `hurt` today does not match this in two places** (P2, **verified**, read): it uses `Brow_Trouble` (worried, inner ends up) where pain lowers the brows, and one eye stays mostly open (0.35). A one-eyed wince is a normal anime choice and suits a light hit. For a heavy hit, shut both. In my pixel test, lowered brows with clenched teeth (`Brow_Angry` 1, `Mouth_Angry03` 1) changed the most pixels of the six hurt versions I drew: 79 against 67 for today's at 32 px, 341 against 284 at 71 px (M2).

**Can a hurt face be told from a blink when it is small?** Yes in the pictures: 65 pixels differ at 32 px (M2). Time separates them too: a blink is over in 12 frames.

**A still body makes the pain weaker.** In two experiments a virtual character's pain face was rated more intense, or touched people more, when the body kept swaying gently than when it stood frozen (S13, **verified**). Never freeze the body under a hurt face after the hit-stop.

**Knocked down.** No study or developer source with frame numbers was found, so the keys in 5.3 are a **guess** built from the parts above.

### 2.7 Low health

- **Tired lids are the sign that works.** Tired or sick people are seen with hanging eyelids, drooping mouth corners and paler skin (S14, S15, **verified**). `Eye_Tired` 0.4 leaves 75 % of the pupil showing and changes 40 to 50 pixels even on a 32 px face (M2, M3).
- **Mouth breathing means hard work, not sadness.** Most people switch from nose to nose-and-mouth breathing during exercise, at about 35 litres of air a minute (S16, **verified**). Breathing *rate* follows effort closely (S17), and under extreme strain it rises more than depth does (S18, **verified**). So a hurt fighter breathes **faster**, not hugely deeper.
- **It is almost invisible in the battle view:** from in-breath to out-breath only 4 pixels change at 32 px and 27 at 71 px (M2).
- **Do not run it all the time.** An endlessly pumping mouth is the kind of repeated beat that section 2.4 warns about. Play 2 or 3 breaths after the fighter acts or is hit, then close the mouth (**guess**).
- Naughty Dog gave The Last of Us Part II six levels of breathing, with open-mouth and closed-mouth versions, layered on the face (reported in D02, P1). It shows that breathing can be its own layer.
- **No low-health face was found in Star Rail's hero files** (C6): the only "LowHP" entries belong to two machines from another mode.
- The game has no low-health state for the body or face today (P4, a search of the code, **verified**). It needs one signal: health below 30 % (**guess**).

### 2.8 Personality at rest

| Personality | What the sources support | What I recommend (weights are guesses) |
|---|---|---|
| **Cheerful** | Live2D's friendly Haru rests on a constant smile; bubbly Hiyori adds brow moves (M1) | Constant small smile, slightly raised lower lids, all pools on |
| **Calm** | Live2D's calm idles move no brow and no mouth (M1) | Lids a touch lower, longer waits, no small pool |
| **Proud** | A head tilted slightly down with a level gaze looks more dominant (S19, 1,517 people) | Head 4° down, eyes level (needs H03's eye control), small smirk, flat lids, the fewest blinks |
| **Shy** | Shy children look away, often with a small smile (S20 infants, S21 children; no adult study was read) | Glances away and down every 10 to 20 s, small smile. **Not** more blinks: that reads as nervous |

At 32 to 41 px the cheerful rest face changes only 2 to 5 pixels (M2). In the battle view, personality must come from posture, head angle and how often things happen. The rest face pays off from 71 px, and best from 150 px.

### 2.9 How to stop it repeating

- **Several clocks with different waits** hide the loop better than one long clip: the whole face repeats only when all clocks line up.
- **Four variants in a shuffle bag are enough for about a minute.** With small events every 8 to 18 s, the same one comes back after 63 s (middle value), and in 95 of 100 cases not before 33 s. Three variants give 47 s, six give 95 s. A plain random pick from four plays the same one twice running 25 % of the time; the bag never does (M4, **verified** as arithmetic). That a minute is long enough is a **guess**; no study was found.
- **Randomise four things each time:** which event, the wait, the weight and the hold. Leave onset and fade fixed.
- **Give each fighter its own random start**, or everyone blinks on frame one.

## 3. Rules table

Shape names are Alice's. For a bone face, use the "pupil still showing" table in 2.3 to find the same lid position. `_L/R` means both sides. "Script" checks marked ★ are in `check_rest.py` (M5).

| # | Rule (an instruction) | Numbers (60 fps) | Which moments | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Keep the random blink; add the blink's lid shapes on top of the rest face and lower the rest face's other eye shapes by the same share, so nothing jumps | Wait 2 to 5 s; close 4, shut 2, open 6 frames; other eye shapes × (1 − blink) | Idle | Script: in no frame does an eye shape change by more than 0.3, blink shapes aside | P2, C1, C3 | timing verified; mixing guess |
| 2 | Add one lid pool | Wait 7 to 16 s; onset 16, hold 60 to 150, fade 24 frames; `Eye_Tired` 0.15 to 0.25, or `Eye_Jito` 0.1 to 0.2, or `Eye_Lowereyelid` 0.3 to 0.5 | Idle and waiting for the player's choice, face 32 px or taller | Script ★ | C5 for the size of times, M2, M4 | guess |
| 3 | Add one small pool for brows and mouth corners | Wait 8 to 18 s; onset 24, hold 60 to 150, fade 40 frames; brows 0.1 to 0.3, `Mouth_Smile01` or `Mouth_Doya01` 0.2 to 0.3 | Idle close-ups, face 150 px or taller; never for calm or shy characters | Script ★ | M1, M2, C5 | guess |
| 4 | Never play more than 6 changes in any 10 s, blinks included | 6 per 600 frames; at least 120 frames between the starts of two events that are not blinks; delay an event that would be the seventh | All idle and watching | Script ★ | S1, S2, M4 | limit guess |
| 5 | Do not key a weight that cannot be seen | See the table in 2.3; never under 0.1 | All events | Script ★ | M2 | verified (measured) |
| 6 | Keep still at rest: open mouth, wide eyes, hostile eyes, big smile | `Mouth_A01`, `Mouth_Open01`, `Mouth_Fury01`, `Mouth_Smile02`, `Eye_Ha`, `Eye_Hostility` stay at 0 | Idle and watching. The low-health breath, a reaction and speech are the only things that may move them | Script ★ | M1 | guess |
| 7 | Put personality in a constant rest face, not in more movement | See 5.4 | Idle | Eye: a still picture must already show who it is, at 150 px | M1, S19, S20 | guess |
| 8 | Stop all pools when a cue or a reaction takes the face, and start them again late | Fade out over 5 frames; first event at least 30 frames after the cue ends | Every cue, hit, attack | Script: no event overlaps a held cue | P1, P2 | guess |
| 9 | Pick events from a shuffle bag, never the same one twice running | 3 lid events, 4 small events | Idle | Script: read the log of names | M4 | verified as arithmetic |
| 10 | Give each fighter its own random start | First blink after 0 to 5 s, first event after 0 to 16 s | Battle start, after a wave | Eye: no two fighters blink together in the first 5 s | C3, A10 | guess |
| 11 | A watcher blinks less, and not during the action | Wait 3 to 7 s; no blink from the wind-up to the last hit | Allies and enemies who watch | Script: no blink starts between those two cues | S6, S7 | direction verified; numbers guess |
| 12 | A watcher blinks once after the action | 24 to 36 frames after the last hit; 4 to 12 frames apart between watchers | End of each attack | Script | S6 | delay verified for cuts in a film; use here guess |
| 13 | Never make a random blink long | Random blink 12 frames; slow blink (16 frames) only by cue, or 1 in 4 at low health | All | Script: blink length | S5 | verified that 0.6 s reads as a signal |
| 14 | Loud blast: same flinch for all, then a personal reaction | Eyes shut by frame 2, held to 5, open by 11; mouth and brows 2 to 4, gone by 14; personal face from 8, full by 16 | Ultimate or heavy blast near the character; not for the one who fires it | Script ★, eye | S8, S9 | order verified; the rest guess |
| 15 | Hurt: put the whole squeezed face on in one frame, **before** the hit-stop begins | Frame 0, no fade | Every hit | Script: at contact + 1 the lids are at 1 | P1, P2 | verified that the face skips the freeze today |
| 16 | Hurt: open the lids first | On the fighter's own clock: 1 to frame 4, then 0.9, 0.76, 0.62, 0.49, 0.35, 0.25, 0.21 at frames 8, 12, 16, 20, 24, 28, 32; 0 at 44 | Light hit | Script ★ against Welt's clip | P1 | verified up to frame 32; the end is a guess |
| 17 | Hurt: let the mouth go second and the brows last | Light: mouth holds to 28 and is gone at 44, brows gone at 54. Heavy: 54 and 72, brows 90 | All hits | Script ★, eye | P1 | order: lids first verified; mouth before brows guess |
| 18 | Heavy hit: both eyes shut, mouth open wide first, then teeth | `Mouth_Fury01` 0.5 for 6 frames, then `Mouth_Angry03` 1 at 14, 0.7 from 24 | Heavy, ultimate | Eye at 71 px | S10, S11, M2 | guess |
| 19 | Lower the brows at the hit, turn them to worried as the eyes open | `Brow_Angry` 1 → 0 while `Brow_Trouble` 0 → 0.4 (light) or 0.8 (heavy) | Hits | Eye: angry brows over open eyes must not last more than about 15 frames | S10 | lowered brows verified; the change guess |
| 20 | A new hit restarts the face from frame 0 | No fade | Several hits in a row | Script | P2 | guess |
| 21 | Keep the body swaying under a hurt face once the hit-stop ends | The A10 idle or the hit clip, never a frozen pose | After every hit | Eye | S13 | verified |
| 22 | Knocked down: second squeeze on landing, then softly shut; eyes open before the head lifts | Landing: 0.6 mouth for 6 frames; soft by 22. Get up: start 10 frames before the head moves | Knockdown, get up | Script ★, eye | none found | guess |
| 23 | Low health: tired lids all the time, worried brows in close-ups | `Eye_Tired` 0.4, `Brow_Trouble_L/R` 0.5 | Health under 30 %, idle and watching | Script: the baseline is back 30 frames after any cue | S14, S15, M2 | look verified; numbers guess |
| 24 | Low health: breathe through the mouth in short bursts, on the chest's clock | `Mouth_A01` 0.1 to 0.3; 2 or 3 breaths; then shut for 15 to 25 s | After acting or being hit; face 71 px or taller | Script: bursts never touch; the mouth is widest within 5 frames of the chest's turn | S16, S17, S18, M2 | meaning verified; numbers guess |
| 25 | Speech owns the mouth; then reactions; then breath; then pools | Only the top one moves the mouth | Always | Script: at most one writer for each `Mouth_` shape in a frame | P2 (the mouth now follows voice lines) | guess |
| 26 | Shy looks away; it does not twitch | Head 8 to 12° aside, 4 to 6° down, every 10 to 20 s, hold 60 to 120 frames; blink stays 2 to 5 s | Shy characters at rest | Eye | S20, S21 | direction verified; numbers guess |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Face looks frozen between blinks | No event but the blink; still for up to 5 s | Add the lid pool (rule 2). Check that the head and chest move too: they matter more in the battle view |
| Face looks nervous or twitchy | Waits under 5 s, several clocks firing together, or onset under 10 frames | Count changes in 10 s (rule 4); lengthen waits first, then onsets |
| Whole team blinks together | Same start time or the same random seed | Rule 10 |
| Character looks sleepy | Random blinks too slow, or `Eye_Tired` over 0.3 without low health | Rules 13 and 2 |
| Character looks cold or like a doll | Blink wait too long, neutral mouth at 0 | Blink 2 to 5 s; constant small smile (rule 7) |
| The idle layer was added and nothing changed on screen | Weights under the visible limit for that face size, or brows hidden by the fringe | Table in 2.3; judge it at 150 px or more first |
| Lower lids drop for a moment in every blink | The blink sets other eye shapes to 0 at once | Rule 1 |
| Hurt face comes late | The face does not move during the hit-stop | Rule 15 |
| Hurt face looks like a mask that switches off | One picture held, then everything fades together | Rules 16 and 17 |
| Hurt looks angry | Lowered brows stay after the eyes open | Rule 19 |
| Hurt looks like a blink | Mouth and brows unchanged, or the lids open within 12 frames | Rules 16 and 18 |
| Hurt feels fake | Peak held too long, or the body stands frozen | Rules 16 and 21 |
| Low health looks like chewing or gasping without end | Breath never stops | Rule 24: 2 or 3 breaths, then a pause |
| Mouth fights the voice line | Two layers write the same mouth shape | Rule 25 |
| A dark or empty eye hole on a shut eye, or skin over an open eye | The model covers the eye hole only while `eye_shut_l/r` is 0.95 or more, and that value does not match the lids | Set `eye_shut_l/r` to 1 only on frames where the closing lid shape is 0.95 or more, and to 0 on all others |

## 5. Worked examples

I drew every key below on Alice's face with my own renderer and looked at the pictures (M5). They read as planned there. Not run in Godot.

### 5.1 The first thing to try: one line of data

The build script `tools/anim/face_shapes.gd` accepts `times` (seconds and amount) on any expression, not only on the blink (P2, **verified**, read). One curve then drives all parts of that expression. Add this line to `hurt` in `pipeline/alice/face_shapes.json` and rebuild with `tools/anim/face_shapes.sh`:

```text
"times": [[0, 1], [0.067, 1], [0.133, 0.9], [0.2, 0.76], [0.267, 0.62], [0.333, 0.49], [0.4, 0.35], [0.467, 0.25], [0.533, 0.21], [0.9, 0]]
```

What it gives: Welt's recovery, ending exactly when the 0.9 s hold ends. What it does not give: lids before mouth before brows, because one curve moves them all. For that, the script needs `times` for each shape, as in 5.2. The late start (rule 15) is a separate fix, described in D02.

### 5.2 Light hit and heavy hit

Frames are on the fighter's own clock. On screen, add the hit-stop to every frame after 0: 6 frames for a light hit, 12 for a heavy one (P1).

**Light hit** (54 frames):

| Frame | Lids (`Eye_WinkC_L/R`) | Mouth (`Mouth_Angry03`) | Brows |
|---|---|---|---|
| 0 | 1, whole face in one frame | 1 | `Brow_Angry` 1 |
| 4 | 1 | 1 (starts down at 6) | 1 |
| 12 | 0.76 | 0.77 | 1 |
| 20 | 0.49 | 0.7 | 1, starts to change |
| 28 | 0.25 | 0.7, starts to close | about half angry, a little worried |
| 34 | 0.17 | 0.44 | `Brow_Trouble` 0.4 |
| 44 | 0 | 0 | 0.29 |
| 54 | 0 | 0 | 0, back to rest. Pools may start 30 frames later |

For a playful one-eyed wince, keep `Eye_WinkC_L` at 0.35 of these values.

**Heavy hit** (90 frames):

| Frame | Lids | Mouth | Brows |
|---|---|---|---|
| 0 | 1 | open: `Mouth_Fury01` 0.5 | `Brow_Angry` 1 |
| 6 | 1 | starts to close into teeth | 1 |
| 14 | 0.85 | teeth: `Mouth_Angry03` 1 | 1 |
| 24 | 0.62 | 0.7 | starts to change |
| 40 | 0.28 | 0.7 | `Brow_Trouble` 0.8 |
| 60 | 0.21, a last tightness | 0.47, closing since 54 | 0.8 |
| 78 | 0 | 0 since 72 | 0.37 |
| 90 | 0 | 0 | 0 |

With the 12 frozen frames this is 102 frames, or 1.7 s. Today's hold is 0.9 s, so a heavy hurt needs its own longer hold.

### 5.3 Knocked down

| Moment | Frame | Face |
|---|---|---|
| Contact | 0 | Same as the heavy hit, frame 0. Keep the lids at 1 through the whole fall |
| Back hits the ground | L | Second accent: lids 1, `Mouth_A01` 0.6, `Brow_Trouble` 1, in one frame |
| Pain passes | L+10 to L+22 | Squeeze (`Eye_WinkC`) turns into softly shut (`Eye_WinkB`); mouth 0.15 |
| Lying | L+30 on | Eyes shut, brows 0.6, no random blink, no pools. The chest keeps breathing |
| Before getting up | G−10 to G+4 | Eyes open to `Eye_Tired` 0.5. G is the frame the head starts to lift |
| Pushing up | G+8 to G+35 | Teeth: `Mouth_Angry03` 0.5 |
| Standing | G+50 to G+80 | Lids, brows and mouth back to rest, or to the low-health face |

### 5.4 Rest faces (all weights are guesses; M2 shows from which size they are seen)

| | Cheerful (use for Alice) | Calm | Proud | Shy |
|---|---|---|---|---|
| Mouth | `Mouth_Smile01` 0.45 | 0 | `Mouth_Doya01` 0.4 | `Mouth_Smile01` 0.2 |
| Lids | `Eye_Lowereyelid` 0.2 | `Eye_Tired` 0.1 | `Eye_Jito` 0.2 | `Eye_Tired` 0.15 |
| Brows | `Brow_Smily_L/R` 0.3 | 0 | `Brow_Down_L/R` 0.2 | `Brow_Shy_L/R` 0.5 |
| Head | level | level | 4° down, eyes level | 3° down, glances away |
| Blink wait | 2 to 5 s | 2.5 to 6 s | 3 to 7 s | 2 to 5 s |
| Lid pool wait | 7 to 16 s | 10 to 20 s | 10 to 20 s | 8 to 18 s |
| Small pool wait | 8 to 18 s | off | 14 to 28 s | off |
| Changes in 10 s, average / most (M5) | 4.0 / 7 | 2.8 / 5 | 2.9 / 5 | 3.3 / 6, plus the glances |

### 5.5 The example as data

I changed the brief's shape in five ways:

- **Ranges for weight and hold**, so the same event never looks the same twice.
- **Pools**, so two small events cannot fire together.
- **`min_face_px`**, so nobody spends time on what cannot be seen.
- **Keys for each shape in the reactions**, so lids, mouth and brows can leave at different times.
- **`rest` for each personality and state**, because a constant is not an event.

A name without `_L` or `_R` in a reaction means both sides. `hold` and frames are in frames; waits are in seconds.

```json
{ "format": "face_at_rest/1", "fps": 60,
  "limits": { "max_changes_per_10_s": 6, "min_gap_frames": 120, "fade_out_when_a_cue_starts_frames": 5, "wait_after_a_cue_frames": 30 },
  "keep_still": ["Mouth_A01", "Mouth_Open01", "Mouth_Fury01", "Mouth_Smile02", "Eye_Ha", "Eye_Hostility"],
  "blink": { "every_s": [2, 5], "keys": [[0, 0], [4, 1], [6, 1], [12, 0]], "shapes": { "Eye_WinkB_L": 1, "Eye_WinkB_R": 1 }, "mix": "other_eye_shapes = rest * (1 - blink)" },
  "pools": {
    "lid": { "every_s": [7, 16], "pick": "shuffle_bag", "min_face_px": 32, "events": [
      { "name": "lids_soften", "shapes": { "Eye_Tired": [0.15, 0.25] }, "onset": 16, "hold": [60, 150], "fade": 24 },
      { "name": "lower_lid_warm", "shapes": { "Eye_Lowereyelid": [0.3, 0.5] }, "onset": 16, "hold": [60, 150], "fade": 24, "min_face_px": 71 },
      { "name": "lids_narrow", "shapes": { "Eye_Jito": [0.1, 0.2] }, "onset": 16, "hold": [60, 150], "fade": 24 } ] },
    "small": { "every_s": [8, 18], "pick": "shuffle_bag", "min_face_px": 150, "events": [
      { "name": "one_brow_up", "shapes": { "Brow_Up_L": [0.2, 0.3], "Brow_Up_R": [0.05, 0.05] }, "onset": 24, "hold": [60, 150], "fade": 40 },
      { "name": "both_brows_up", "shapes": { "Brow_Up_L": [0.1, 0.2], "Brow_Up_R": [0.1, 0.2] }, "onset": 24, "hold": [60, 150], "fade": 40 },
      { "name": "smile_drift", "shapes": { "Mouth_Smile01": [0.2, 0.3] }, "onset": 24, "hold": [60, 150], "fade": 40 },
      { "name": "smirk_drift", "shapes": { "Mouth_Doya01": [0.2, 0.3] }, "onset": 24, "hold": [60, 150], "fade": 40 } ] } },
  "personality": {
    "cheerful": { "rest": { "Mouth_Smile01": 0.45, "Eye_Lowereyelid": 0.2, "Brow_Smily_L": 0.3, "Brow_Smily_R": 0.3 }, "blink_every_s": [2, 5], "lid_every_s": [7, 16], "small_every_s": [8, 18], "head_pitch_deg": 0 },
    "calm": { "rest": { "Eye_Tired": 0.1 }, "blink_every_s": [2.5, 6], "lid_every_s": [10, 20], "small_every_s": null, "head_pitch_deg": 0 },
    "proud": { "rest": { "Mouth_Doya01": 0.4, "Eye_Jito": 0.2, "Brow_Down_L": 0.2, "Brow_Down_R": 0.2 }, "blink_every_s": [3, 7], "lid_every_s": [10, 20], "small_every_s": [14, 28], "head_pitch_deg": -4 },
    "shy": { "rest": { "Eye_Tired": 0.15, "Brow_Shy_L": 0.5, "Brow_Shy_R": 0.5, "Mouth_Smile01": 0.2 }, "blink_every_s": [2, 5], "lid_every_s": [8, 18], "small_every_s": null, "head_pitch_deg": -3,
      "look_away": { "every_s": [10, 20], "yaw_deg": [8, 12], "pitch_deg": [-6, -4], "onset": 30, "hold": [60, 120], "fade": 40 } } },
  "states": {
    "watching": { "blink_every_s": [3, 7], "no_blink_from": "wind_up", "no_blink_to": "last_hit", "blink_after_last_hit_frames": [24, 36], "stagger_between_watchers_frames": [4, 12], "pools_off": ["small"] },
    "low_health": { "below": 0.3, "rest": { "Eye_Tired": 0.4, "Brow_Trouble_L": 0.5, "Brow_Trouble_R": 0.5 }, "blink_every_s": [2.5, 6], "slow_blink_1_in": 4, "pools_off": ["lid", "small"],
      "mouth_breath": { "shape": "Mouth_A01", "low": 0.1, "high": 0.3, "breaths": [2, 3], "frames_per_breath": [70, 90], "every_s": [15, 25], "also_after": ["own_action", "hit"], "onset": 12, "fade": 30, "min_face_px": 71 } } },
  "reactions": {
    "hit_light": { "keys": {
      "Eye_WinkC": [[0, 1], [4, 1], [8, 0.9], [12, 0.76], [16, 0.62], [20, 0.49], [24, 0.35], [28, 0.25], [32, 0.21], [44, 0]],
      "Mouth_Angry03": [[0, 1], [6, 1], [14, 0.7], [28, 0.7], [44, 0]],
      "Brow_Angry": [[0, 1], [20, 1], [34, 0]],
      "Brow_Trouble": [[0, 0], [20, 0], [34, 0.4], [40, 0.4], [54, 0]] } },
    "hit_heavy": { "keys": {
      "Eye_WinkC": [[0, 1], [8, 1], [12, 0.9], [18, 0.76], [24, 0.62], [30, 0.49], [36, 0.35], [42, 0.25], [60, 0.21], [78, 0]],
      "Mouth_Fury01": [[0, 0.5], [6, 0.5], [14, 0]],
      "Mouth_Angry03": [[0, 0], [6, 0], [14, 1], [24, 0.7], [54, 0.7], [72, 0]],
      "Brow_Angry": [[0, 1], [24, 1], [40, 0]],
      "Brow_Trouble": [[0, 0], [24, 0], [40, 0.8], [64, 0.8], [90, 0]] } },
    "land": { "keys": {
      "Eye_WinkC": [[0, 1], [10, 1], [22, 0]],
      "Eye_WinkB": [[0, 0], [10, 0], [22, 1]],
      "Mouth_A01": [[0, 0.6], [6, 0.6], [22, 0.15]],
      "Brow_Trouble": [[0, 1], [10, 1], [30, 0.6]] }, "then": "hold_last" },
    "get_up": { "start": "10 frames before the head lifts", "keys": {
      "Eye_WinkB": [[0, 1], [14, 0]],
      "Eye_Tired": [[0, 0], [14, 0.5], [60, 0.5], [90, 0]],
      "Mouth_A01": [[0, 0.15], [10, 0]],
      "Mouth_Angry03": [[0, 0], [10, 0], [18, 0.5], [45, 0.5], [60, 0]],
      "Brow_Trouble": [[0, 0.6], [60, 0.6], [90, 0]] } },
    "loud_blast": { "keys": {
      "Eye_WinkB": [[0, 0], [2, 1], [5, 1], [11, 0]],
      "Mouth_Angry03": [[0, 0], [2, 0], [4, 0.5], [8, 0.5], [14, 0]],
      "Brow_Trouble": [[0, 0], [2, 0], [4, 0.6], [8, 0.6], [14, 0]],
      "Brow_Up": [[0, 0], [8, 0], [16, 0.7], [50, 0.7], [74, 0]],
      "Eye_Ha": [[0, 0], [10, 0], [16, 0.4], [40, 0.4], [56, 0]],
      "Mouth_A01": [[0, 0], [12, 0], [18, 0.3], [44, 0.3], [60, 0]] } } } }
```

How the parts add up, in this order, for each frame: rest face of the personality (or of low health) + the pool events, all × 0 while a cue or reaction holds the face; then the cue or reaction; then the blink; then speech, which owns the mouth. Limit every weight to 0 to 1. Set `eye_shut_l/r` to 1 only while `Eye_WinkA`, `B` or `C` on that side is 0.95 or more, otherwise to 0.

### 5.6 Random-event table

| Event | Weight range | Wait range | Onset | Hold | Fade | From face size | Mark |
|---|---|---|---|---|---|---|---|
| Blink | 1 | 2 to 5 s (calm 2.5 to 6, proud and watching 3 to 7) | 4 | 2 | 6 | all | timing verified (today's own data) |
| Lids soften (`Eye_Tired`) | 0.15 to 0.25 | lid pool, 7 to 16 s | 16 | 60 to 150 | 24 | 32 px | guess |
| Lids narrow (`Eye_Jito`) | 0.1 to 0.2 | lid pool | 16 | 60 to 150 | 24 | 32 px | guess |
| Lower lids warm (`Eye_Lowereyelid`) | 0.3 to 0.5 | lid pool | 16 | 60 to 150 | 24 | 71 px | guess |
| One brow up (`Brow_Up_L`, right 0.05) | 0.2 to 0.3 | small pool, 8 to 18 s | 24 | 60 to 150 | 40 | 150 px | guess |
| Both brows up (`Brow_Up_L/R`) | 0.1 to 0.2 | small pool | 24 | 60 to 150 | 40 | 150 px | guess |
| Smile drifts in (`Mouth_Smile01`) | 0.2 to 0.3 on top of the rest face | small pool | 24 | 60 to 150 | 40 | 150 px | guess |
| Smirk drifts in (`Mouth_Doya01`) | 0.2 to 0.3 | small pool | 24 | 60 to 150 | 40 | 150 px | guess |
| Shy glance away (head) | 8 to 12° aside, 4 to 6° down | 10 to 20 s | 30 | 60 to 120 | 40 | all | guess |
| Low-health breaths (`Mouth_A01`) | 0.1 to 0.3 | 15 to 25 s, and after acting or a hit | 12 | 2 to 3 breaths of 70 to 90 frames | 30 | 71 px | guess |
| Watcher's blink after the action | 1 | 24 to 36 frames after the last hit | 4 | 2 | 6 | all | delay verified, use guess |

Onset, hold and fade are in frames. The breath length must match the body clip's chest. Star Rail's calm battle breath is already 100 to 140 frames (A10, P1), so use 70 to 90 only if the body clip breathes that fast.

## 6. What is unknown or disputed

- **Not tested in Godot, and not seen in motion.** My renderer has no toon shading, outline or bloom. The pixel numbers will shift a little in the game.
- **The limit of 6 changes in 10 s is mine.** Studies cover blinking only. To settle it: film Alice at 150 px with 3, 6 and 9 changes in 10 s, and ask three people which one looks nervous.
- **Blink rate and mood disagree between studies.** The avatar study's makers used 16 a minute for neutral, 3 for happy and 24 for sad, and blinking did not raise its donations (S22). The 2001 study found that very few blinks also look less friendly on a real face (S1). I kept 2 to 5 s for everybody but the calm and the proud.
- **Which way the mouth opens in heavy breathing** (wider on the way in or out) was not found. I left it to the eye.
- **Order of mouth and brows after a hit:** Welt's clip holds both to its end, so it does not say which leaves first.
- **What Star Rail's automatic face does while waiting** is in a file that is not readable as text. Not found.
- **Not opened:** Capcom's CEDEC 2026 talk on the faces of *Pragmata* and Square Enix's CEDEC 2017 talk on face rigs (the slides need a login; C7), and a 2008 Japanese paper on the blink rate of drawn characters (closed). They are the best next leads.
- **Search limits:** general web search was switched off here. I searched PubMed, OpenAlex, J-STAGE, CEDEC's library and GitHub directly, in English, Japanese and Chinese. The Chinese searches gave nothing useful.
- **Bone faces (Welt and others)** were not drawn. Use the closing percentages, not Alice's weights.
- **New code since the brief:** the mouth now follows voice lines (`Mouth_A01` up to 0.7, the expression's mouth at 30 %). Rule 25 is written for that, but I only read the code.

## 7. Sources

All opened on 2026-12-24. "Abstract" means only the published summary was read.

**Studies**

| Code | Source |
|---|---|
| S1 | Omori and Miyata 2001, blink rate and impressions. Abstract. [doi.org/10.2224/sbp.2001.29.2.159](https://doi.org/10.2224/sbp.2001.29.2.159) |
| S2 | Omori 2006, アバターの瞬目がチャット相手に対する印象に与える影響 (how an avatar's blinks change the impression of a chat partner). [J-STAGE](https://www.jstage.jst.go.jp/article/pacjpa/70/0/70_2EV039/_article/-char/ja/) |
| S3 | Kosone (小孫康平) 2008, 職業別における瞬目の多少が人物の印象に及ぼす影響 (blinking and impressions by profession). [J-STAGE PDF](https://www.jstage.jst.go.jp/article/pacjpa/72/0/72_1AM159/_pdf) |
| S4 | Tomashin and others 2025, blinks and anxiety, 50 women. [PMC12694841](https://pmc.ncbi.nlm.nih.gov/articles/PMC12694841/) |
| S5 | Hömke, Holler and Levinson 2018, long and short listener blinks on an avatar. [PMC6291193](https://pmc.ncbi.nlm.nih.gov/articles/PMC6291193/) |
| S6 | Nakano and others 2009, blinks while watching a story. [PMC2817301](https://pmc.ncbi.nlm.nih.gov/articles/PMC2817301/) |
| S7 | Maffei and Angrilli 2018, blinks fall with attention. Abstract. [PubMed 29133149](https://pubmed.ncbi.nlm.nih.gov/29133149/) |
| S8 | Bisdorff and others 1994, order of the startle. Abstract. [PubMed 7529689](https://pubmed.ncbi.nlm.nih.gov/7529689/) |
| S9 | Levenson, Ekman and Ricard 2012, startle and the reaction after it. [PMC3742737](https://pmc.ncbi.nlm.nih.gov/articles/PMC3742737/) |
| S10 | Prkachin and Solomon 2008, the core signs of pain. Abstract. [PubMed 18502049](https://pubmed.ncbi.nlm.nih.gov/18502049/) |
| S11 | Kunz and Priebe group 2015, order and frequency of pain signs. Abstract. [PubMed 26671119](https://pubmed.ncbi.nlm.nih.gov/26671119/) |
| S12 | Hill and Craig 2002, real and faked pain. Abstract. [PubMed 12098625](https://pubmed.ncbi.nlm.nih.gov/12098625/) |
| S13 | Treal and others 2021, body sway under a pain face. Abstract. [PMC8203793](https://pmc.ncbi.nlm.nih.gov/articles/PMC8203793/). A 2023 follow-up with 20 people agrees: [PMC10407205](https://pmc.ncbi.nlm.nih.gov/articles/PMC10407205/) |
| S14 | Sundelin and others 2013, what tiredness looks like. [PMC3738045](https://pmc.ncbi.nlm.nih.gov/articles/PMC3738045/) |
| S15 | Axelsson and others 2018, what sickness looks like. [PMC5784201](https://pmc.ncbi.nlm.nih.gov/articles/PMC5784201/) |
| S16 | Niinimaa and others 1980, when people start to breathe through the mouth. Abstract. [PubMed 7444224](https://pubmed.ncbi.nlm.nih.gov/7444224/) |
| S17 | Nicolò and others 2017, breathing rate and effort. Abstract. [PubMed 28560751](https://pubmed.ncbi.nlm.nih.gov/28560751/) |
| S18 | Tipton and others 2017, breathing under extreme stress. [PMC5577533](https://pmc.ncbi.nlm.nih.gov/articles/PMC5577533/) |
| S19 | Witkower and Tracy 2019, a head tilted down looks dominant. Abstract. [PubMed 31009583](https://pubmed.ncbi.nlm.nih.gov/31009583/) |
| S20 | Colonnesi and others 2024, positive shyness (looking away while smiling), in infants. Abstract. [PubMed 39030871](https://pubmed.ncbi.nlm.nih.gov/39030871/) |
| S21 | Kong and others 2024, shy behaviour in children. [PMC11673536](https://pmc.ncbi.nlm.nih.gov/articles/PMC11673536/) |
| S22 | Takagi and Terada 2021, a Live2D character's face and blinks. [PMC8080783](https://pmc.ncbi.nlm.nih.gov/articles/PMC8080783/) |

**Code and game data**

| Code | Source |
|---|---|
| C1 | Live2D Cubism framework, commit `3479724`: [CubismEyeBlink.cpp](https://github.com/Live2D/CubismNativeFramework/blob/34797240210b2ad77a17c7ab43aa6fb83be88a95/src/Effect/CubismEyeBlink.cpp), [CubismBreath.cpp](https://github.com/Live2D/CubismNativeFramework/blob/34797240210b2ad77a17c7ab43aa6fb83be88a95/src/Effect/CubismBreath.cpp) |
| C2 | Live2D's sample characters, commit `b7d5a30`: [Samples/Resources](https://github.com/Live2D/CubismWebSamples/tree/b7d5a30d92e545d06fa85fc3732fd7b3ac06be84/Samples/Resources) |
| C3 | UniVRM, `Blinker.cs`, commit `0c9d335`: [repository](https://github.com/vrm-c/UniVRM/tree/0c9d3359e661af860938ec250eec79a0ac92df46) |
| C4 | ChatVRM by pixiv, commit `b542aa0`: [repository](https://github.com/pixiv/ChatVRM/tree/b542aa00e19dccf9fc48ba340cf7eee011d2329a) |
| C5 | TalkingHead, commit `7dfb8c0`: [talkinghead.mjs, line 418](https://github.com/met4citizen/TalkingHead/blob/7dfb8c08d76ade04d399c9f93347d606cfa426f1/modules/talkinghead.mjs#L418) |
| C6 | Star Rail 4.8 game data as published by fans, commit `dde48a7`: [TurnBasedGameData](https://github.com/DimbreathBot/TurnBasedGameData/tree/dde48a7383175f4f12782d145f57c3054d3a5c93) |
| C7 | CEDEC library page of the *Pragmata* talk (page read, slides not): [CEDiL 3289](https://cedil.cesa.or.jp/cedil_sessions/view/3289) |

**This project**

| Code | What was read |
|---|---|
| P1 | `docs/research/animation/results/D02-faces-and-eyes.md` (Welt's clips, face sizes, hit-stop) and `A10-idle-and-life.md` (body, breath) |
| P2 | `game/battle/face_player.gd`, `content/presentation/face_expressions.tres`, `pipeline/alice/face_shapes.json`, `tools/anim/face_shapes.gd` |
| P3 | Alice's model scene and the materials of its Brow and Bang meshes |
| P4 | A search of all `.gd` and `.tres` files for low-health states |
| P5 | `docs/research/results/06-toon-shader-and-hsr-look.md` |

**Measurements** (scripts are in `H04-scripts/` next to this file, outputs in `H04-scripts/out/`; `reactions.png` and `states.png` there show the faces)

| Code | What | Script |
|---|---|---|
| M1 | Live2D's sample idle motions (C2), key by key | `live2d_idle.py`, `live2d_sync.py` |
| M2 | Pixels that change on Alice's face by shape, weight, look and size | `measure_visibility.py`, `states.py`, `facerender.py` |
| M3 | Share of the pupil still showing for each lid shape | `lid_scale.py` |
| M4 | 8 hours of random timing for each setting; how soon a variant returns | `idle_sim.py` |
| M5 | Checks the JSON in this report: names, visible weights, still shapes, change limit, key order, Welt's curve; draws the reactions | `check_rest.py` |
