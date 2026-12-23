# G01: the formula behind AI-made anime fight videos

Research date: 2026-12-23. Web pages were downloaded and read that day. 21 published AI videos were downloaded to a scratch folder and measured frame by frame. No Godot was run. Scripts and 16 copied prompts are in [`G01-scripts/`](G01-scripts/). This builds on F01 (ultimate beats), F02 (ultimate camera), F04 (screen effects), F06 (studying a video), A08 (impact) and B11 (anime drawing tricks).

## 1. Read this first

1. **The answer:** the good AI fights are not magic. Their authors write a **shot list with times**: one style block, then shots of about 1 to 2 seconds, each with one camera move and one action, every hit written as a chain (wind-up, contact, body gives way, force travels, surroundings react), effects ranked by hit strength, and a short "never" list. The same list works as game data.
2. **How sure:** sure about what the prompts say (copied) and about shot lengths, impact-frame length and stillness in the videos I measured. The model rankings are blog opinions. Every "parameters for Godot" number that is not measured is marked **[I]** (my inference).
3. **Try this first:** make the black-and-white impact frame 5 frames at 30 a second instead of 2 (`impact_frames` in `content/presentation/feedback.tres`; a data-only change), with a shockwave ring as colour returns.

**Words used.** A *prompt* is the text a video model is given. A *shot* is what the camera shows between two *cuts* (instant jumps to another view). *FOV* (field of view) is how wide the camera sees, here always top to bottom, as Godot uses it. An *impact frame* is a few pictures of pure black-and-white drawing at the moment of a big hit. *Hit-stop* is the short freeze at contact. A *hold* is a stretch where nothing moves. Frames are at **60 a second** unless a line says otherwise.

**Marks:** **measured** (I measured it), **stated** (the maker or author says so), **opinion** (blog or fan), **[I]** (my inference).

### Top 10 findings, ranked by how much they would improve our game

1. **Every hit needs a chain, not a pose.** Contact, the body giving way, force travelling through it, then the room reacting, with something still moving after the fist stops [S9]. **stated**
2. **Rank the effects by hit strength.** Normal hit: short speed lines and sparks. Combo: dense trails. Heavy: body deforms, short freeze, shockwave, damage. Final clash only: black-and-white impact frames, silence, scenery destroyed [S9]. "Use them on every hit and none of them stand out." **stated**
3. **Impact frames last 0.125 to 0.21 s** (3 to 5 pictures at 24 a second), solid two-tone shapes of the two bodies with spikes from the contact point, no scenery, black and white swapping each picture. Then colour returns with a ring that reaches full screen height in about 0.1 s. Ours last 0.067 s. **measured** (5 impacts in 3 videos)
4. **Damage escalates and stays.** Dust ring, then cracks, then something breaking open, then a structure caving in; debris keeps flying into the next shot [S12]. **stated**
5. **Action shots last 1.0 to 1.5 s, the calm ones 2.5 to 3 s** (measured medians of 8 videos). One author got slow motion and posing when shots were 3 s, and fixed it with 1 to 1.5 s shots [S12]. **measured + stated**
6. **Never write "slow motion" globally.** Keep the whole clip at real speed and name one or two slow moments of 0.5 to 1 s, always at the blade or fist meeting the body [S14, prompt 16]. **stated**
7. **One camera move per shot.** Both official guides that cover this say so [S1, S4]. **stated**
8. **The biggest blow lands 60 to 80% of the way through** (median 74% over 10 prompts), then 1.5 to 4 s of aftermath. F01 found about 85% in Star Rail. **measured** (prompt timings)
9. **Each fighter owns one effect colour**, and effects must never hide who hit whom [S9, prompts 3, 7]. **stated**
10. **A hold before the payoff reads strongly.** In the measured action videos the only long still moments (1.0 to 1.1 s) sat right before a result: the beat before a sword breaks. **measured**

## 2. Detail

### Q1. Which models, and what their official guides say

**Best models for anime action: no trustworthy ranking exists.** Recent blogs pick Kling 4.5 Preview (released 14 December 2026) for fights [S9, S10] and Seedance 2.5 as best overall [S16]. **opinion** For our purpose it does not matter: the shot language is the same across them.

**Official rules** (all **stated** by the maker):

| Maker | What it says |
|---|---|
| ByteDance, Seedance 2.0 [S1] | Formula: subject + action detail + scene + light and colour + camera + style + quality + limits. Write "Shot 1 / Shot 2", each as camera, action, place, sound. One camera move per shot. Exact times are unstable in 2.0. Name body parts and give range, speed, force. It *prefers* slow, gentle movement and warns against sprints and big jumps |
| ByteDance, Seedance 2.5 [S2] | Whole-second time ranges with no gaps. Too much in one range makes extra cuts or lost actions. No timestamps for fast repeated actions. Describe fights in general ("both sides in close combat") and detail only a few memorable actions. Storyboards of 15 panels or fewer, line art |
| OpenAI, Sora 2 [S3] | Each shot block: one camera setup, one action, one lighting recipe. Write actions in countable beats ("takes four steps, pauses"). Two 4 s clips beat one 8 s clip |
| Alibaba, Wan [S4] | Shot number + time range + content. Motion words carry size and speed. "fixed camera" keeps it still |
| Google, Veo 3.1 [S5, S6] | Camera and composition first. Timestamp prompting, such as `[00:00-00:02] Medium shot...` |
| Kuaishou, Kling 4.5 [S7] | 3 to 45 s. Write shots in order and mark the cuts. Follows cause and effect. A film studio measured 8 of 8 cuts within one frame of the written time [S13] |

#### The controlled vocabulary, and what each word looks like

Shot sizes and angles (words from [S2, S6, S8]). The distance and FOV are **[I]**, computed so the stated frame height fits (1.7 m hero): distance = half the height ÷ tan(FOV ÷ 2).

| Word | On screen | Frame height | FOV | Distance |
|---|---|---|---|---|
| extreme close-up | eyes or a fist fill the picture | 0.2 m | 13 | 0.9 m |
| close-up | head and shoulders | 0.5 m | 15 | 1.9 m |
| medium close-up | chest up | 0.8 m | 25 | 1.8 m |
| medium | waist up | 1.1 m | 35 | 1.7 m |
| full shot | head to toe | 2.1 m | 45 | 2.5 m |
| wide | fighter small, room visible | 4.5 m | 51 | 4.7 m |
| extreme wide | fighter tiny, scale of the power | 12 m | 51 | 13 m |
| low angle | camera near the floor, looking up; power | | | height 0.3 m |
| high angle / bird's eye | looking down; weak, or showing a crater | | | 35° to 90° down |
| Dutch angle | tilted horizon; unease, speed | | | roll 10° to 15° |
| over-the-shoulder | other fighter's back in the foreground | | | |

Camera moves (words from [S2, S4, S6, S8, S15]):

| Word | On screen |
|---|---|
| static / fixed / locked off | Picture does not move; all motion is the fighter's. Used for dodges and dead-pan beats |
| push in / pull out (dolly) | Camera moves closer (tension) or away (reveal) |
| crash zoom | Very fast jump from wide to close, lands on a face or fist |
| pan / tilt | Camera turns left-right or up-down from one spot |
| whip pan | So fast the picture smears, stops on a new subject |
| truck / tracking / follow | Camera travels alongside, scenery streams past |
| orbit / arc | Camera circles the fighter; the background spins |
| crane / pedestal | Camera rises or drops |
| handheld / slight shake / heavy shake | Small tremor (tension) or hard jolt (impact) |
| dolly zoom | Fighter stays the same size while the background stretches |
| rack focus | Sharpness moves from the front object to the back one |
| bullet time | Action nearly frozen, camera still moving |
| speed ramp | One shot changes from real speed to slow or back |

Speed, impact, lighting and effect words:

| Word | On screen |
|---|---|
| real time | Normal speed. The safe default |
| slow motion / snap back | One named beat slowed, then instantly full speed |
| freeze / hold | Picture stops on a pose |
| on ones / on twos | A new drawing every frame / every second frame (only partly obeyed by models) |
| smear frame | One stretched, smeared body pose during the fastest part |
| afterimage | 2 or 3 faded copies trailing the body |
| speed lines / focus lines | Streaks along the travel direction / spikes converging on the hit |
| impact frame / impact flash | Black-and-white drawing / screen goes white for a few pictures |
| shockwave ring / dome | Circle or half-sphere of air racing out from contact |
| crater / cracks / debris | Floor breaks in a ring, chunks and dust fly |
| aura | Glow around the body, pulsing about every 0.3 s [prompt 1] |
| rim light / backlight | Bright outline round the body / body as a dark shape against light |
| lit pocket [S12] | The one brightest spot is the thing to look at |
| hard light / volumetric light (god rays) | Sharp shadows / visible light beams in dust |

A research model trained for anime splits its control words into four groups: style, motion, camera and effects, with 80+ named effects, each with look, place, entry and exit [S17]. That is the same shape a game preset file needs. **stated**

### Q2. Sixteen published prompts, broken down

Complete copies with sources are in `G01-scripts/prompts/`, numbered as here. "s/shot" is the written shot length. Prompts 1 and 4 to 7 are from prompt galleries, so I cannot say their videos turned out well.

| # | What, length | Shots, s/shot | Camera | Body | Effects and surroundings | Speed and impact |
|---|---|---|---|---|---|---|
| 1 | Shonen climax, 8 s [S18] | 3 (2/3/3) | eye close-up, pull back, wide | holds; coil 0.2 s, launch 0.3 s | aura rings, dust, sparks | hold, smear, white flash 0.3 s with cross star, 1.7 s reaction |
| 2 | Summoning ultimate, 10 s [S19] | 14 (0.5 to 1.4; median 0.65) | eyes, hands, low angle, ground level, whip pan, side wide | hand gestures, slow walk forward | magic circles; parts of beasts rise, then land with ground shock | **no rushing**: slow appearance, then fast change; ends on a long walking wide |
| 3 | Floating blades, 8 s [S19] | 5 (about 1.6) | low through blades, over shoulder, 60° arc round contact, low push | attacker only advances, defender only retreats, knees sink | sparks, ground spray, two colours in an X | cut at the instant the guard starts to break |
| 4 | Nunchaku finisher, 15 s [S19] | 2 s hook, 10 s of cuts every 0.5 s, 3 s finisher | new angle every cut | never repeats a move | trails, chain glints | finisher in slow motion, one-frame freeze |
| 5 | Water vs thunder, 15 s [S20] | 3 (5 s) | charge, charge, clash | breath, low stance, clash | water dragon, lightning trail, trees snapped, mud hits lens | white-out |
| 6 | Room fight, 15 s (live action) [S20] | 10 (1.5 s) | medium, handheld, one close-up | one exchange per shot, result shown | paper, dust, dented machine | "no slow motion"; shake at impact only if who hit whom stays clear; ends on a face |
| 7 | Street battle, 15 s [S21] | 5 beats (3 s) | orbit, ground slide, rise, fly-through | trade, pressure, counter, grab, clash, one knee | shockwave per hit, dented taxi, swaying signs, cracks | "effects should not completely cover the actions" |
| 8 | Sword vs fists, 30 s [S22] | 7 (4 to 5 s) | size and angle change every cut; camera moves in 4 of 7 | breathing, lunge, lean, guard | sparks, cracked paving, petals | ends with sound dropping and both still |
| 9 | Charge and clash, 30 s [S22] | 6 (4 to 6 s) | **camera held still during both charge shots** "so the release feels faster" | sheath, draw stance | auras in two colours, paving shatters | slow motion at the crossing only, white flash, back to back |
| 10 | Poem battle, 4×15 s [S23] | 5 per 15 s (1.5 to 3.5) | extreme wide, crash zoom to face, low angle | one huge gesture per turn | scale grows: rivers, city, sky | ink impact frame then ring shockwave from that exact point |
| 11 | Rooftop fists, 20 s [S12] | 13 (1 to 1.5; last 3) | low track, orbit, crash zoom, whip, side view | every shot starts mid-strike | tiles, crater, water tank, street, escalating | no slow motion; 2-frame impact frames |
| 12 | Forest duel, 20 s [S12] | 8 (2 to 3) | eye close-up, side track, 360° orbit, dolly zoom | run, clash, fall, pass | bark, leaves, speed-line background | silence, one beat, then the sword breaks |
| 13 | Door and fight, 45 s [S24] | 26 (about 1.7) | mostly locked off, one half orbit | slow shots 1 to 13, then fight | dust, wall bursts | "a hold, then a burst, then a hold"; every hit held a few frames, jolt, sound after a short quiet |
| 14 | One-punch gag, 45 s [S24] | 20 (1.5 to 4) | calm: locked off; fight: wide lens, low, whip | bored stillness against frantic enemy | crater, sliced shop fronts | 3 named slow beats; a kick slows at 20.2 s, snaps back at 20.9 s |
| 15 | Teleport duel [S25] | 7 (no times) | one line between two landmarks never crossed | attack, vanish, counter | rain bends to the next exit, ground splits | hard jolt on collisions |
| 16 | Rider vs demon, 30 s [S14] | 17 (under 2) | handheld, lags behind the subject; same side always | each cut has load, sweep, pass through, follow-through | ash near the lens, sparks | real time except 17.2 to 17.7 s and 24.6 to 25.6 s |

#### The shared pattern

Shot counts by clip length (**[I]** from the table and the measured videos; I found no published 5 s fight prompt):

| Clip | Shots | Order and length in seconds |
|---|---|---|
| 5 s (one hit) | 2 to 3 | wind-up 1.5 → strike 0.5 → result 2.0 |
| 8 s | 4 | detail 1.2 → pose 2.0 → strike 1.5 → impact and aftermath 3.3 |
| 10 s | 5 to 6 | detail 1.0 → stance 1.5 → power 2.0 → launch 1.0 → hit 1.5 → aftermath 3.0 |
| 15 s | 8 to 10 | hook 1.0 → 5 or 6 exchanges of 1.5 → big hit 2.0 → aftermath 2.5 |

Every one follows: **show who and where → build → release → show the damage → rest**. Sizes alternate (close, wide, close). The rest is the shot authors most often get wrong: longer than 2.5 s and the model drifts wide and the energy dies [S12].

#### What the output videos really did (measured, `measure.py`)

| Video (Kling 4.5, 20 s, from [S12]) | Shots written → found | Median s | Still moments ≥0.25 s |
|---|---|---|---|
| Rooftop fight | 13 → 19 | 1.0 | none |
| Forest duel | 8 → 11 | 2.0 | one (1.1 s, before the sword breaks) |
| Street race | 13 → 18 | 1.0 | two |
| Drift race | 14 → 15 | 1.5 | none |
| Streetball | 8 → 6 | 2.5 | none |
| Snow meeting (calm) | 7 → 7 | 3.0 | seven |
| Sparklers (calm) | 6 → 6 | 3.0 | six |

The finder counts an impact frame as a cut at times, so "found" can be higher than written.

**Impact frames in detail** (24 pictures a second): rooftop opening 5 pictures, rooftop final clash 3, forest duel 3 and 3, a 6 s sword clash [S11] 5. Black and white swap on nearly every picture; the sword clash keeps one blue accent. A dome shockwave grew for 7 pictures (0.29 s), whited out, then cut. After the rooftop clash the picture jumped up and down by 1.1 to 1.7% of screen height, reversing every picture for 5 pictures (0.2 s); that is one shake from one video.

### Q3. How creators storyboard first, and what carries over

| Their step | What it is | In our engine |
|---|---|---|
| Character and set sheets [S10, S1] | One picture per thing, front/side/face; 4 or 5 references, not the maximum | We already have the models. Nothing to do |
| Style block once [S9, S10] | Line, shading, colour and "never" rules at the top, repeated word for word | One shared preset file per character: effect colour, light, shake level |
| Line-art storyboard, up to 15 panels [S2] | Stick figures, one per shot | A contact sheet: one captured still per shot, checked before any polish |
| Keyframes, or first and last frame [S2, S7] | The exact opening and ending pictures; the model fills between | Author the contact pose and the end pose first, then the path |
| Gray-box video ("clay render") [S2, S26] | A rough 3D video with plain mannequins fixes camera and timing, then the model paints it. Alibaba says to build it with a language model and Blender | **Exactly our case.** Block the move with timing and camera only, review it, then add effects |
| Draft then final [S9] | Cheap low-resolution test of the first two shots before paying for the whole | Capture small stills first; add effects only when poses and shots pass |
| Read shots in pairs [S9] | Last line of each shot against the first of the next: position, direction, damage carried over | A script check on the shot list |
| Ask a big model to write the shot list [S24] | The creator dictates the idea, Claude writes the long prompt, he reads it before generating | Our split: a strong model writes the preset, Haiku fills the fields |

### Q4. What these videos do that game ultimates don't

Cost is **[I]** for Godot with our toon look. F01 and F02 show Star Rail already does the camera grammar; the gap is mostly the world reacting.

| They do | Cost in real time | How |
|---|---|---|
| Surroundings react to power (wind, dust ring, lifting pebbles, lamp flicker) | cheap | wind force on cloth and hair, particle ring, small meshes, light energy curve |
| Damage escalates and stays for the whole move | cheap | decals (pictures painted on the floor) and 6 to 20 flying chunks |
| Effects keep arriving after the hit | free | layers at +0, +6, +12, +30 frames |
| Multi-drawing impact frame | cheap | we have `ImpactFrame`; add a second and third drawing |
| Scenery replaced by speed lines during a clash | cheap | full-screen shader behind the fighters |
| Debris and water frozen while the camera circles | cheap | time scale 0.05 and an orbit |
| Things passing close to the lens | cheap | a few particles spawned near the camera |
| Silence just before the hit | free | cut all sound for 6 to 12 frames |
| Stretched smear limbs | medium | see B11 |
| Whole buildings falling, real water creatures, crowds | expensive | skip, or fake with one flat card |

### Q5. The criticism: our "don't" list

- "It feels weightless", a falling tree "looks like cardboard", "the hand-to-hand stuff is just way too flat", "like a turn-based battle", "everything moves smoothly at the same speed" (Japanese fans on an AI anime fight, December 2026 [S27]). **opinion**
- Fighters take turns, hits have no weight, the camera only follows them [S9]. **opinion**
- "Whatever move they use, same blow-away and no damage"; many clips felt identical within days [S28]. **opinion**
- Action filled with slow motion and posing; endings pull back and lose energy [S12]. **stated**
- Camera drift (framing slides with no reason) and "rubber" moves that change direction without weight [S29]. **opinion**
- Too much glow to see who hit whom [S9]. **stated**

**About "a camera that never rests":** I found no expert who criticises it. Fast-action prompts *ask* for it ("the camera never stops moving" [S12]), and the measured action videos almost never hold still. That suits a 20 s brawl. Our moves are one hit each, so follow Star Rail instead: close-ups barely move and the contact is held (F01, F02). **[I]**

## 3. Presets a small model can copy

Every number is **[I]** unless marked. Tiers match `content/presentation/feedback.tres`, which counts at **30 a second**; hit-stop there is light 3, heavy 6, crit 8, kill 10, which is 6/12/16/20 at 60.

### 3.1 Impact ladder: pick one level per hit

| Layer (frame offset from contact, at 60) | L1 light | L2 heavy | L3 finisher or kill | L4 ultimate's last hit |
|---|---|---|---|---|
| Hit-stop | 6 | 12 | 20 | 16 (current tiers) |
| Impact frame, value in the file (30 a second) | none | none | 5 (**measured** range 4 to 6) | 6 |
| Sparks | +0, 8 pieces | +0, 16 | +0, 30 | +0, 40 |
| Ring shockwave: final width / grow time | none | 2 m / 6 | 4 m / 8 | 8 m / 10 |
| Dust ring on floor | none | +4 | +4 | +4 |
| Floor crack decal | none | 1.5 m, only for downward or wall hits | 3 m | 5 m |
| Flying chunks | none | 6 | 12 | 20 |
| Camera shake | light trauma | heavy trauma | kill trauma | ultimate trauma |
| Screen effect | none | radial blur 9 frames | blur 9 + speed lines 9 | blur 30 + colour split + slowed target (F04) |
| Delayed reaction (cloth, hair, a prop) | none | +12 | +12 and +24 | +12, +24, +40 |

When to use: L1 basic attack; L2 skill or heavy; L3 the blow that defeats a normal enemy or a crit; L4 only the ultimate's final blow. **Never use L3 or L4 on a plain basic.**

### 3.2 `ONE_HIT` (a move with one hit, about 1.5 s, no cuts)

| Frames | Body | Camera | Effects |
|---|---|---|---|
| 0-24 | wind-up to the lowest, most coiled pose; hold 6 | still | effect colour gathers on the weapon |
| 24-32 | launch and strike, fastest 1 to 6 frames before contact | follow only as much as keeps both in frame | trail, 2 afterimages, speed lines |
| 32 | contact pose | push toward target 0.2 m | ladder level; sound after 4 frames of quiet |
| freeze | both still; target already in hurt pose (A08) | shake | impact frame and ring |
| +0 to +18 | arm carries on, then settles | ease back | dust, chunks, delayed reaction |
| +18 to +42 | held finishing pose | still | sparks and smoke drifting; then return |

### 3.3 `IMPACT_DRAWING` (the impact frame)

- Length: 5 at 30 a second (10 at 60). Show only the two bodies as flat ink and spikes from the contact point; hide scenery and interface.
- Drawing A: black bodies on white, spikes from 25% of screen height outward. Drawing B: same poses, spikes replaced by broken speckle. Swap at the halfway frame.
- Keep **white paper in both drawings**. Swapping black and white each picture, as the videos do, is a flashing hazard; F04 and our `FlashLimiter` limit flashes.
- Colour returns with the shockwave ring already half grown.

### 3.4 Camera shots for ultimates: pick by name

| Shot | FOV | Camera | Move | Use |
|---|---|---|---|---|
| `EYES` | 13 | 0.9 m, eye height, front | still, or 10% push | opening |
| `HANDS` | 15 | 1.2 m from the hand | still | power gathering |
| `LOW_REVEAL` | 51 | 2.5 m, height 0.3 m, looking up 20° | pull out 2 m, ease out | stance |
| `ORBIT` | 45 | 2.5 m | 60° arc, one direction | charge or frozen clash |
| `SIDE_STRIKE` | 45 | 3 m, 90° to the line, height 1 m | tracking | the launch and hit |
| `CRASH_IN` | 51 → 15 | on the face | zoom over 10 frames, then still | the moment of decision |
| `WIDE_PAYOFF` | 51 | 6 m, high 30° | still, then shake | damage and shockwave |
| `AFTER` | 35 | 2 m, three-quarter | still | aftermath, finishing pose |

### 3.5 Three ultimate timelines (frames at 60)

| Beat | `ULT_6` (4 shots) | `ULT_8` (5 shots) | `ULT_11` (7 shots) |
|---|---|---|---|
| Open | `EYES` 0-70 | `EYES` 0-70 | `EYES` 0-70 |
| Power | none | `HANDS` 70-130 | `HANDS` 70-130; `ORBIT` 130-240 |
| Stance | `LOW_REVEAL` 70-160 | `LOW_REVEAL` 130-240 | `LOW_REVEAL` 240-330 |
| Decision | none | none | `CRASH_IN` 330-390 |
| Strike | `SIDE_STRIKE` 160-270 | `SIDE_STRIKE` 240-360 (contact 330) | `SIDE_STRIKE` 390-480 (contact 460) |
| Payoff | `WIDE_PAYOFF` 270-360 | `AFTER` 360-480 | `WIDE_PAYOFF` 480-570; `AFTER` 570-660 |
| Big hit at | 250 (69%) | 330 (69%) | 460 (70%) |

Rules for all three: at most one slow moment (speed 0.2 for 36 to 60 frames, at contact); camera still while the hero charges in one of the shots; one effect colour; silence for 8 frames before the big hit.

### 3.6 World reaction: pick one by the hero's power

| Name | Charge | On hit | After |
|---|---|---|---|
| `WIND` (blade, physical) | hair and cloth push away, dust ring creeping out | ring shockwave, floor scratches along the cut | leaves or paper settling |
| `EARTH` (heavy, hammer) | pebbles lift, cracks spread from feet | crater, chunks, camera drop | dust column thinning |
| `STORM` (lightning) | arcs on floor, lamps flicker | white flash, burn marks | small arcs for 60 frames |
| `FIRE` | heat shimmer, embers rise | dome, scorch decal | smoke, embers falling |
| `VOID` (gravity, magic) | light drains, objects tilt toward the hero | pull in 12 frames, then burst | slow floating debris falls |

### 3.7 Shot-list row: what the small model fills in

`start, end, shot (3.4), body action, hit level (3.1 or none), world (3.6), speed (1.0 or 0.2), sound`. Every field is a pick from a list; no free camera numbers.

## 4. What makes it look cheap

| Failure | Fix | Script check |
|---|---|---|
| Target stands still while attacked | target always in a brace, flinch or hurt pose | target clip changes within 4 frames of contact |
| Nothing moves after the fist stops | add the delayed layers | at least one layer starts later than contact +6 |
| Same effects on every hit | use the ladder | L3/L4 only on finisher or ultimate |
| Impact frame on every hit | L3 and L4 only | count per battle turn ≤1 |
| Everything at one speed | wind-up, fast strike, freeze, hold | strike frames under a third of wind-up frames |
| Long slow filler | real speed by default | slow time ≤60 frames per ultimate |
| Two camera moves in one shot | one move | each shot row has one move name |
| Shot too short or too long | 30 to 200 frames (F02); action 60 to 90 | lengths in range |
| Ends wide and dies | last shot `AFTER`, ≤120 frames | last shot name and length |
| Fighters swap sides | camera stays on one side of the hero-target line | `side` never changes sign across cuts (F02) |
| Glow hides the hit | contact point visible; one bright spot | still at contact: attacker and target outlines visible |
| Damage vanishes between shots | decals live until the move ends | decal lifetime ≥ move end |
| Floating debris and cardboard scenery | chunks fall with gravity, start fast, bounce once | particle gravity not zero |

## 5. How to do it in Godot 4.8

What exists (read in the code): `CameraKey` has `frame`, `back`, `side`, `height`, `look_height`, `fov` (10 to 90), `roll_degrees`, `path` (line or orbit), `ease`, `from_head`. `ImpactFrame` draws ink on white with radial lines, length `impact_frames` (1 to 6, at 30 a second). `SceneFx` plays glow, ring, slash, column and spark layers.

- **Impact length:** set `impact_frames = 5`. Data only. It is one number for all tiers today; per-tier length needs code.
- **Second drawing:** add a second set of line numbers and switch at half time in `impact_frame.gd`.
- **Ring, dust, chunks:** `SceneFx` rings already exist. Chunks: `GPUParticles3D` with a small rock mesh. Cracks: a `Decal` node.
- **Delayed layers:** a start frame per layer in the effect data.
- **Crash zoom:** two camera keys 10 frames apart with only `fov` changed, `ease` = EXPO_OUT.
- **Shot presets:** store the section 3.4 table as data and let the move name a shot, so no model types camera numbers.
- **Gray-box first:** play the move with effects off, capture one still per shot with `tools/screenshot.sh`, check, then turn effects on.

## 6. Not proven / open

- No controlled comparison of video models exists. Guides conflict on timestamps: unstable in Seedance 2.0, supported in 2.5.
- No animator or effects artist wrote a detailed critique that I could find. The "don't" list rests on fans, creators and blogs.
- Videos were measured from web copies (mostly 480p drafts) without sound. The shake number comes from one clash.
- Not read: Runway's camera-terms page (refused automated access) and the creator posts on X that hold some original prompts. Prompt 16's page prints only 3 of its 17 shots.
- Presets and Godot numbers marked [I] have not been watched in the game.
- Whether AI-video pacing suits a turn-based game repeated every turn is untested; F01's short repeat version still applies.

## 7. Translation table: prompt phrase → scene parameters

Distances in metres, FOV in degrees, time at 60 frames a second. **M** = measured here or in F02/F04; the rest is **[I]**.

| Phrase | Distance, angle, FOV | Move | Frames | Speed | Effect layers |
|---|---|---|---|---|---|
| "extreme close-up on the eyes" | 0.9, front, 13 | still | 60 | 1.0 | eye glint |
| "low angle, hero reveal" | 2.5, height 0.3, up 20°, 51 | pull out 2 m, ease out | 90 | 1.0 | rim light, dust |
| "crash zoom to his face" | fixed, 51 → 15 | zoom | 10 + 50 hold | 1.0 | speed lines |
| "whip pan to the enemy" | any, 45 | turn 80° (M) | 4 | 1.0 | motion smear |
| "camera orbits the clash" | 2.5, 45 | orbit 60° to 180° | 60-90 | 0.05 to 1.0 | frozen debris |
| "side tracking at full speed" | 3, side, height 1, 45 | follow | 60-90 | 1.0 | foreground particles |
| "explodes forward" | strike | follow lags 6 | 8-12 | 1.0 | dust kick, afterimages, smear |
| "impact frame" | same | still | 10 (M: 8-13) | frozen | ink bodies, spikes |
| "shockwave at contact" | same | shake | ring 6-10 (M about 6) | 1.0 | ring, dust ring |
| "camera shakes on impact" | same | ±1.5% of screen height, reversing (M: 1.1-1.7) | 12 (M) | 1.0 | none |
| "slams into the wall, plaster cracks in a ring" | 3, 45 | locked, jolt | 30 | 1.0 | crack decal, chunks, dust |
| "shockwave dome" | wide, 6, 51 | still | 17 (M) then 4 white | 1.0 | dome mesh, fade to white |
| "slow motion at the hit" | keep | keep | 36-60 (M: prompts 0.5-1 s) | 0.2 (M: Star Rail) | dim 0.3 |
| "snaps back to full speed" | keep | keep | 1 | 1.0 | sound returns |
| "a beat of silence" | keep | still | 30-60 (M about 60) | 1.0 | sound off, falling dust |
| "aura rises" | 1.9, 15 to 25 | slow push | 90-150 | 1.0 | glow pulse every 18 frames, pebbles |
| "aftermath, both still" | 2 to 4, 35 | still | 60-120 | 1.0 | smoke, embers |

## Sources

- S1 [Seedance 2.0 prompt guide, BytePlus, updated 2026-12-21](https://ai.byteplus.com/ark/region:ap-southeast-1/docs/seedance-2-0-prompt-guide)
- S2 [Seedance 2.5 prompt guide, BytePlus](https://ai.byteplus.com/ark/region:ap-southeast-1/docs/seedance-2-5-prompt-guide)
- S3 [Sora 2 prompting guide, OpenAI](https://developers.openai.com/cookbook/examples/sora/sora2_prompting_guide)
- S4 [Wan video prompt guide, Alibaba](https://www.alibabacloud.com/help/en/model-studio/text-to-video-prompt)
- S5 [Veo 3.1 prompting guide, Google Cloud](https://cloud.google.com/blog/products/ai-machine-learning/ultimate-prompting-guide-for-veo-3-1)
- S6 [Veo prompt guide, Vertex AI](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/video/video-gen-prompt-guide)
- S7 [Kling 4.5 Preview](https://kling.ai/feature/kling-4-5-preview)
- S8 [MiniMax Hailuo API: 15 camera commands](https://platform.minimax.io/docs/api-reference/video-generation-t2v)
- S9 [VidGuy: anime fight scenes (vendor blog)](https://www.vidguy.ai/blog/how-to-make-ai-anime-fight-scenes)
- S10 [Ayden Studio: Kling 4.5 fight test (affiliate blog)](https://aydenstudio.fr/en/make-cartoons-with-ai/anime-fight-video-ai/)
- S11 [VidGuy sword-clash test video](https://media.vidguy.ai/blog/2026-12/how-to-make-ai-anime-with-kling-4-5/sakuga-clash.mp4)
- S12 [Higgsfield community: 8 Kling 4.5 tests with every prompt](https://higgsfield.ai/@dyyhoangaiker/blogs/is-kling-4-5-the-best-model-for-anime-8-text-to-video-tests-with-every-prompt)
- S13 [Flavatars: Kling 4.5 film test](https://www.flavatars.com/blog/kling-4-5-review/)
- S14 [Higgsfield: Seedance 2.5 guide](https://higgsfield.ai/blog/seedance-2-5-prompting-guide)
- S15 [aelia: bad camera motion](https://aeliavision.com/bad-camera-motion-guide/)
- S16 [ScreenWeaver: models for anime (vendor blog)](https://www.screenweaver.ai/blog/best-ai-video-model-anime)
- S17 [AniMatrix paper, arXiv 2605.03652](https://arxiv.org/html/2605.03652)
- S18 [Anime action skill file](https://github.com/beshuaxian/higgsfield-seedance2-jineng/blob/main/skills/08-anime-action/SKILL.md)
- S19 [awesome-seedance-2.0-prompts](https://github.com/xianyu110/awesome-seedance-2.0-prompts)
- S20 [awesome-seedance-2-prompts](https://github.com/YouMind-OpenLab/awesome-seedance-2-prompts)
- S21 [Orisu: street battle prompt](https://orisu.ai/prompts/cyberpunk-anime-street-fight)
- S22 [note.com: action anime with Seedance 2.5](https://note.com/takaweekendprog/n/nfe59410129c3?hl=en)
- S23 [Atlas Cloud: Li Bai vs Du Fu](https://www.atlascloud.ai/blog/tips/seedance-2.5-anime)
- S24 [Dan Kieft: Kling 4.5 prompts](https://kling-4-5-ai-animation.vercel.app/)
- S25 [mkanime: duel prompt](https://mkanime.ai/video-prompts/anime-2d-2086471938650624231)
- S26 [HappyWan prompt guide, Alibaba](https://www.alibabacloud.com/help/en/model-studio/happywan-video-generation-prompt-guide)
- S27 [Anime Art Magazine: fans on an AI Jujutsu Kaisen fight](https://animeartmagazine.com/jujutsu-kaisen-ai-gojo-vs-sukuna-japanese-fans-react/)
- S28 [yaraon-blog: "one-pattern" AI battles](https://yaraon-blog.com/archives/310398)
- S29 is [S15].
