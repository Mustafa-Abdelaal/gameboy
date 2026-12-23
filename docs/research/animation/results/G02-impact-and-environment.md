# G02: layered impact, and surroundings that react to power

Research date: 2026-12-23. Made from frame-by-frame study of official footage (publisher game trailers on Steam, official episode previews on Apple's iTunes search service). No Godot was run. Scripts are in [`G02-scripts/`](G02-scripts/). Videos were studied in a scratch folder and deleted; only numbers and descriptions are kept.

**Frame numbers are at 60 frames a second unless a line says otherwise.** 1 frame = 1/60 s. `C` = the contact frame (the first frame the blow shows as landed). `C+4` = 4 frames later. **H** = one character's height on screen. **% of screen** means share of the picture's height.

Marks: **measured** (I counted it on frames), **stated** (the maker or a source says so), **opinion**, **inference** (my judgement; test before trusting).

## Read this first

- **Big hits are not "one effect, louder". They add new kinds of layer.** A normal hit is a spark and a short freeze with no camera shake. A slam adds a broken ground ring, thrown rocks, flat dust shapes and a vertical shake. A finisher adds screen-wide colour and white-out.
- **What most likely reads as janky in ours:** effects that fade in softly and fade out softly. In the games, the effect is full size on its first frame, keeps changing shape while the bodies are frozen, then breaks into pieces.
- **Trust:** good for game footage (about 20 hits), thin for anime (3 short clips), nothing for Genshin or Star Rail footage.

## Words

| Word | Meaning |
|---|---|
| Hit-stop (freeze) | Both fighters stop for a few frames at contact |
| Impact frame | 1 to 3 frames where the picture turns into flat black, white or colour ink |
| Smear | A stretched or drawn streak that stands for a fast movement |
| Shockwave ring | A thin circle or ball shell that grows outward from the hit |
| Debris | Thrown bits: rocks, chips, splinters |
| Card | A flat picture placed in the 3D scene |
| Screen shake | The whole picture jumps. Here given as % of screen height |
| Trauma | The game's one shake number from 0 to 1; shake size is trauma squared |
| Aura | Glow or flame around a character |

## Top 10 findings (ranked by how much they would improve our game)

1. **Effects keep moving while bodies are frozen.** In Guilty Gear Strive's freeze the picture still changes every frame (mean change 20 to 40 on a 0-255 scale) while the poses stay put: the star burst reshapes, lightning redraws, streak lines travel. **measured**
2. **The hit effect pops in at full size in one frame.** Strive's burst goes from nothing to about half the screen between two frames. No fade-in, no grow-from-zero. **measured**
3. **It ends by breaking up, not by fading.** The burst holds about 16 frames, breaks into shards over 4, then thin lines and embers drift for about 12. **measured**
4. **Dust is flat, hard-edged, one-colour shapes**, not soft round smoke. Seen in Naruto Storm Connections and both Demon Slayer games. **measured** (what is on screen)
5. **Normal hits have no camera shake.** Strive's ordinary sword hit moved the picture 0.3 % (nothing). A rock slam moved it 4 % peak to peak, vertically, 15 to 20 times a second, dying over 24 frames. **measured**
6. **The one clear crater was a ring of 10 to 14 rock slabs tipped outward**, fully up within 6 to 12 frames, plus about 15 small rocks in the air for over 0.6 s. It stays on the ground afterwards. **measured**
7. **Aftermath is long.** Impact lasts about 0.3 s; dust and rocks live 0.8 to 1.7 s. Short-lived dust is a tell. **measured**
8. **Power-ups are built from hair, ground and background**: hair and cloth blown huge, a ring on the floor, lightning crawling outward, background darkened, then white. **measured**
9. **A warning beat comes before the biggest hits**: a dark red aura for 7 or more frames, or a held close-up for about 0.2 s, then a colour tint building for 4 frames. **measured**
10. **Anime sells hits with drawing and cutting more than shake**: drawings change every 2 to 3 film frames, then white bars, lightning, a white-out and a dust cloud. **measured** on 3 clips only

---

## 1. Hit-by-hit: what happens around contact

### 1.1 Sources

| Code | Footage | Frames/s | Link |
|---|---|---|---|
| GG | Guilty Gear Strive, Ragna and Unika trailers | 60 | https://store.steampowered.com/app/1384160 |
| NS | Naruto x Boruto Storm Connections, Isshiki and Kawaki trailers | 60 | https://store.steampowered.com/app/2171332 |
| NS4 | Naruto Storm 4, E3 gameplay trailer | 30 | https://store.steampowered.com/app/349040 |
| DS1 | Demon Slayer Hinokami Chronicles, latest trailer | 30 | https://store.steampowered.com/app/1490890 |
| DS2 | Demon Slayer Hinokami Chronicles 2, launch trailer | 60 | https://store.steampowered.com/app/2928600 |
| JJK | Jujutsu Kaisen Cursed Clash, launch (60) and Shibuya (30) trailers | 60/30 | https://store.steampowered.com/app/1877020 |
| AOT | Attack on Titan episode preview "Assault" (anime) | 24 | Apple iTunes search, `itunes.apple.com/search` |
| JJKa | Jujutsu Kaisen episode preview "Gate, Open" (anime) | 24 | same |

Trailers are edited: a trailer editor may cut into a freeze or speed a shot up. Contact frames are my eye call, good to about 1 or 2 frames.

### 1.2 Five hits in full (one per level of section 2)

**A. Normal hit: GG, Unika's sword sweep** (C = video frame 3454, 60 frames/s). All **measured**.

| Frame | Time | What is on screen |
|---|---|---|
| C-1 | -0.02 s | Pose just before; blade ring already drawn around the attacker |
| C | 0 | White-blue spark at full size (about 25 % of screen) plus thin streak lines; bodies freeze |
| C+1..C+5 | to 0.08 s | Spark holds, changing shape about every 2 frames |
| C+6..C+11 | to 0.18 s | Spark shrinks to nothing; bodies still frozen |
| C+12..C+13 | 0.22 s | Blade ring gone, play resumes |
| all | | Camera 0.3 % (none). No dim, flash, dust or ring |

**B. Heavy hit: GG, Ragna's counter** (C = 3529, 60 frames/s). All **measured**.

| Frame | Time | What is on screen |
|---|---|---|
| C-7..C-1 | -0.12 s | Dark red aura swells around the attacker (warning beat) |
| C | 0 | Pink-white star burst, about 50 % of screen, full size at once |
| C+1..C+3 | to 0.05 s | Long streak lines and a red slash band cross the whole width; lightning appears |
| C+4..C+16 | to 0.27 s | **Freeze.** Poses and camera still. Star, lightning and lines keep redrawing |
| C+17..C+20 | to 0.33 s | Star splits into shards; a thin ring shows |
| C+21 | 0.35 s | Victim launches; camera follows (picture moves 1.4 % rising to 5.5 % over 4 frames) |
| C+22..C+32 | to 0.53 s | Thin pink lines and glowing embers drift and die |

**C. Heavy sword hit: GG, Ragna's down slash** (C = 3583). **measured**: C-4..C-1 a smear arc goes dark red to pink (anticipation lives in the smear). C: a white crescent about 60 % of screen appears. C to C+17: freeze (0.28 s), the crescent holds, red radial streaks flicker, a small ring pops at C+2..C+4. The background is **not** dimmed. Camera creeps 2.8 % over the freeze with no jitter. C+18..C+21: crescent breaks. C+22..C+27: grey rock lumps under the feet, two small yellow sparks, red flecks.

**D. Ground slam: NS, dive onto the enemy** (C = 1460, 60 frames/s). All **measured**.

| Frame | Time | What is on screen |
|---|---|---|
| C-6..C-1 | -0.1 s | White speed streaks trail the falling body |
| C | 0 | White spark burst at the meeting point |
| C+4..C+6 | 0.1 s | Ground breaks: slabs rise in a ring; flat brown dust shapes shoot up behind |
| C+12 | 0.2 s | Ring complete: about 12 slabs tipped outward, ring about 3 to 4 H wide |
| C+16..C+18 | 0.3 s | Flat dust shapes and spark gone |
| C+16..C+58 | to 1.0 s | About 15 cube rocks and fine grit still in the air; slabs stay |
| C+70 | 1.17 s | Next hit begins |

**E. Finisher-size blast: NS4, ball of energy lands** (C = video frame 679, **30 frames/s**). All **measured**: C-21..C-7 radial zoom blur and a charging orb. C: white column. C+1..C+4: grows to a dome, 80 % of screen; camera pulls (4.9 %). C+5..C+9: whole picture near white. C+9..C+18: dome edge shows again with a dark ring of rubble at its base. So: 0.13 s grow, 0.17 s white, 0.3 s+ fade out.

### 1.3 The other hits studied

All **measured**. "Freeze" is how long the poses stay still.

| # | Footage and video frame | Before contact | At contact | Freeze | Camera | Ground and air | After |
|---|---|---|---|---|---|---|---|
| 1 | DS1 840, flying kick (30) | Held close-up 6 film frames (0.2 s), then red tint 4 (0.13 s) | White-red flash, then 4 film frames of black ink blots and white focus lines | about 0.13 s | Cut to wider | None | Red crescent 0.2 s, victim flies back, petals |
| 2 | DS1 1126, dive slam (30) | Jump 11, spiral white smear 3 | Small flat puff, then white spikes 4 (0.13 s) | none | Fixed, then drifts after | Dirt column up in 6 to 8 (0.2 s), about 40 % of screen; 20 to 30 dark chips | Column stands 0.7 s+ |
| 3 | DS1 1143, follow-up claw (30) | 0 | 3 curved claw streaks, orange spark lines | none | ±0.3 to 0.8 %, flips each frame | Chips keep flying | 0.3 s |
| 4 | DS2 1978, blade on serpent (60) | Puff at feet | Gold-white star, long cross lines to 70 % of screen | about 0.1 s | Follows | Orange sparks | Teal arcs; 0.4 s total |
| 5 | DS2 4019, sword clash indoors (60) | Purple trail on jumper | One gold line 70 % of width, star at centre | about 0.13 s | Kick 3.6 % up over 4 frames, then tremble ±0.8 % | Wood splinters | Line thins and goes over 13 frames |
| 6 | DS2 4188, rock slam (60) | White wind ring 6 | Orange burst 20 % of screen | none | See 1.4 | Rocks thrown across the top third; dust | Rocks and dust 0.4 s+ |
| 7 | JJK 1439, punch in tunnel (60) | Charge glow | Grey fan burst, then white spikes, water spray | about 0.3 s slowed | Still | Spray | Sphere shell at C+18, grows to 60 % |
| 8 | JJK 1511, kick (60) | Body outlined in gold | White spikes and black ink specks | about 0.3 s slowed | Still | Specks | Spikes re-shape every 3 to 6 frames |
| 9 | JJK 4014, double blow in river (60) | Splash at feet | White spikes, full-width white line, gold ring | 16 frames (0.27 s) | Short kick | Water spray; rings grow over 15 frames to 80 % of screen | Water and cyan glow 0.3 s |
| 10 | JJK 1273 and 1289, glass guard (30) | White sparks on a glass pane | Pane holds 0.5 s, then black ink burst | pane held | One frame 3.3 % sideways, back next frame | Glass shards | Shards 0.4 s |
| 11 | NS 1298, spike rain (60) | Falling spikes | White dome shells, one per landing, each about a third of screen, grow in 6 to 8 frames | none | Following | Brown dust bank with dark chips | Dust stays 0.5 s+ |
| 12 | NS 1344, melee combo blow (60) | 0 | White star 8 frames | very short | No shake (slow drift only) | Vertical dust streaks | Next blow 18 frames later |
| 13 | NS 1728, pillar slam (60) | Red pillars fall | Dust bank rises to 40 % of screen | none | Still | One boulder, wind arcs | Bank thins over 50 frames (0.8 s) |
| 14 | NS 1974, spikes erupt (60) | Wind-up leap | Pale dome, then spikes from floor | about 0.4 s | Kick about 3 %, damped over 22 frames | Flat dust skirt, white wind ribbons | Ribbons 0.5 s, spikes stay |
| 15 | NS 2170, pillars crash (60) | Sky darkens 16 frames | Pillars land, flat white ring grows past screen edges in 16 frames | none | Low angle | Dust fills the screen and is used as a 1.7 s wipe to the next shot | Settles |
| 16 | NS4 1360, ground bursts (30) | 0 | Cyan-white radial burst 8 film frames (0.27 s) | none | Jolts 4 to 11 % (rough reading) | 30+ rock chunks from 0.3 H to 1.5 H, brown flat dust | 2.5 s before clear |
| 17 | AOT, transformation (anime, 24) | Cut to a huge eye | White bars grow from the body for 18 film frames (0.75 s), yellow lightning on and off every 1 to 2 | none | Frame nearly still | White-out 2 film frames, dust cloud rises from the bottom, 5 to 10 slow tumbling rocks | 0.7 s+ |
| 18 | JJKa 335, stomp (anime, 24) | Held face 9 film frames | Boot enters in 2 film frames | held drawings | Fixed, then cuts | None | No flash, no shake |
| 19 | JJKa 506, stabbing (anime, 24) | Hands pull | Purple splatter appears in 1 film frame | splatter stays | Cut to extreme close-up at C+16 | Splatter | Drawings change every 2 to 3 |

**Anime against games (measured, small sample):** on the JJK clip a new drawing appears every 2 to 3 film frames (8 to 12 a second). The games redraw effects every 1 to 2 frames at 60.

### 1.4 Camera shake, measured

Method: track fixed background patches against the first frame (`G02-scripts/patch.py`).

| Hit | Shape | Size (% of screen) | Speed | Length |
|---|---|---|---|---|
| Normal sword hit (GG) | none | 0.3 | | |
| Claw follow-up (DS1) | left-right flip each film frame | ±0.3 to 0.8 | 15 a second | 8 film frames |
| Glass guard (JJK) | single kick | 3.3 once | | 1 film frame |
| Indoor clash (DS2) | kick up, then tremble while it stays offset | kick 3.6, tremble ±0.8 | about 12 to 15 a second | until the cut (25 frames) |
| Heavy slash (GG) | slow creep during freeze, no shake | 2.8 total | | 16 frames |
| Rock slam (DS2) | **vertical only**, dying | peak to peak 4 to 5, then 2, then 0.6 | 15 to 20 a second (period 3 to 4 frames) | 24 frames |
| Ground eruption (NS) | side to side and vertical, dying | about 3, up to 7 on single frames | 5 to 8 a second | 22 frames |
| Blast (NS4) | camera pull, no jitter | 4.9 | | 4 film frames |

The rock slam, frame by frame from C (vertical offset, %; this is a ready-made curve): `-1.7, -3.3, -1.7, -1.0, -3.9, -4.2, -1.2, -1.2, -3.9, -2.9, +0.1, -1.1, -3.2, -1.2, +1.0, -1.1, -2.4, 0.0, +1.0, -1.0, -1.1, +0.6, +0.6, -0.6`. **measured**

---

## 2. The five-level impact ladder

Numbers are my picks, anchored on section 1. **inference**, with the measured anchor named. Start times are from C.

| Layer | L1 Tap | L2 Solid | L3 Heavy | L4 Slam (wall or ground) | L5 Finisher |
|---|---|---|---|---|---|
| Warning before | none | none | aura or tint, C-8 | falling smear, C-6 | aura + dim + held pose, C-20 |
| Hit spark, % of screen | 12 | 28 | 50 | 30 | 70 |
| Spark life, frames | 8 | 12 | 20 + 12 embers | 16 | 30 + 20 |
| Freeze, frames | 4 | 12 | 16 | 8 | 18, then slow motion |
| Streak lines | none | 4 to 6 short | 12+, full width | 6 upward | full screen |
| Impact frame | none | none | 2 (crit or kill only) | none | 4 |
| White flash | none | none | victim only | none | screen, C+5 to C+14 |
| Ring | none | none | thin ring at impact, C+2, 10 frames | floor ring, C+2, 14 frames | 2 to 3 rings, grow 15 frames to 80 % |
| Ground | nothing | small puff at feet | puff + 4 to 6 chips | slab ring + dust + 15 rocks | crater + 30 rocks + dust bank |
| Dust life | | 20 frames | 36 frames | 60 frames | 100 frames |
| Camera shake | 0 | 0.5 %, 8 frames | 2 %, 18 frames, mostly along the blow | 4 %, 24 frames, **vertical**, 16 a second | 5 % vertical 30 frames + one extra jolt |
| Background dim | none | none | none, or 0.7 | none | 0.3 |
| Screen colour | none | none | none | none | tint or colour flood |

**What each level must NOT have, so the next one feels bigger:**

- **L1:** no shake, ring, streaks, dust, or screen effect.
- **L2:** no screen flash, impact frame, ring, rocks, or dim.
- **L3:** no crater or big rocks, no screen-wide white, no slow motion.
- **L4:** no white-out, screen colour or impact frame. The ground is the star; keep the sky readable. Keep the freeze short, because rocks and dust need to move.
- **L5:** no second L5 in the same turn. Only the last blow of an ultimate, or a kill.

**Order inside one hit (all levels):** frame 0 spark + freeze + shake start; frame 2 to 4 ring; frame 4 to 6 ground breaks and dust; freeze end: spark shatters, victim moves; then rocks fall and dust thins.

---

## 3. Surfaces

| Surface | What was seen | Numbers to use (**inference** unless marked) | Mark |
|---|---|---|---|
| Crater | Ring of slabs tipped outward, up in 4 to 12 frames, stays | 12 slabs; ring width 3 H; slab 0.3 to 0.8 H; tilt 25 to 55° outward; rise from floor level over 6 frames with a small overshoot | shape **measured** (NS 1466) |
| Cracks (flat lines) | Not clearly seen in any clip; the footage used slabs, or a floor already cracked | 6 to 9 jagged lines from the hit point, 1.5 to 2.5 H long, draw outward over 4 frames starting C+2, stay 90 frames, fade 20 | **inference** |
| Thrown rocks | Three sizes mixed; go up and out; still airborne after 0.6 to 1 s | big 3 (0.4 H), medium 6 (0.2 H), small 12 (0.08 H); launch 45 to 80° from the floor; speed 4 to 7 m/s; gravity 9.8 m/s²; random spin | counts and hang time **measured**; speed and gravity **inference** |
| Fine grit | Black dots spraying with the rocks | 40 dots, 2 to 5 pixels at 1080p, life 40 frames | **inference** |
| Dust column | Narrow tall flat shape, full height in 0.2 s | 2 H tall, 1 H wide; grow 12 frames; hold 30; thin away 20 | **measured** (DS1) |
| Dust ring or skirt | Low flat shape around the feet | radius 0.3 H to 2 H over 18 frames, height 0.4 H | **inference** |
| Dust puff | Small shape at feet on a normal blow | 0.4 H, 20 frames | **inference** |
| Dust bank | Large, lower 40 % of screen, thins over 0.8 s | for L5 only | **measured** (NS) |
| Dust trail | Streaks behind a flying or sliding body | spawn every 3 frames along the path, life 24 | **inference** |
| Wall cave-in | Not seen | dent: 8 slabs in a circle 2 H wide, pushed 0.2 H back; 8 cracks; dust out of the wall; the body sticks 12 frames, then slides | **inference** |
| Water | Spray sheet at contact, droplets, rings; splash at the dash feet | spray 1 H, 30 droplets, 2 rings growing to 3 H over 20 frames | rings and spray **measured** (JJK); sizes **inference** |
| Grass | Not seen reacting | push grass away within 2 H for 20 frames, spring back with 2 small swings | **inference** |

---

## 4. Showing a character's power through the surroundings

Cost in a game engine: **low** = one mesh, shader value or small particle set; **mid** = several particle systems or a full-screen pass; **high** = needs art or a physics-like setup.

| # | Display | Timing | Suits | Cost | Seen? |
|---|---|---|---|---|---|
| 1 | Ring of light on the floor under the feet | start C-40, hold to release | lightning, magic, calm masters | low | **measured** GG Unika |
| 2 | Lightning crawling outward along the floor | grows over 20 frames, redraw every 2 | lightning, rage | mid | **measured** GG Unika |
| 3 | Hair and cloth blown up and huge | holds 40 to 60 frames | any "power awakening" | mid (bone push or swap mesh) | **measured** GG Unika |
| 4 | Whole background darkens | fade 12 frames before the release | dark, assassin, sword draw | low | **measured** GG |
| 5 | White-out that hides the next cut | 6 frames tint, 10 frames white | light, lightning | low | **measured** GG, NS4 |
| 6 | Screen flooded with the character's colour | 8 frames, then cut to face | berserk, blood, curse | low | **measured** GG Ragna |
| 7 | Background replaced by a void with lines or swirls | holds the whole attack | cursed or god-like power | mid | **measured** GG, JJK |
| 8 | Dark aura swelling behind the attacker | C-8 to C-1 | dark, demon | low | **measured** GG |
| 9 | Flame-shaped aura around the body | whole charge | fire, hot-headed | mid | **measured** NS, DS2 |
| 10 | Embers or petals drifting upward | from charge, outlive the hit by 1 s | fire, elegant | low | **measured** DS1, GG |
| 11 | Ribbons of wind circling the body | 2 turns in 40 frames | wind, speed, martial artist | low | **measured** NS, DS2 |
| 12 | Big boulders floating and slowly turning | rise over 40 frames | psychic, gravity | mid | **measured** (One Punch Man game movie, seen only in an overview) |
| 13 | Ball shell of force expanding | 10 to 20 frames | any burst | low | **measured** GG, NS, JJK |
| 14 | Lumps of floor breaking up under the feet | at the plant of the foot | heavy, strong | mid | **measured** GG |
| 15 | Pillar of energy from the sky | 4 frames in, 20 hold | holy, judgement | low | **measured** NS |
| 16 | Sky or light turns a new colour and darkens | 16 frames before the blow | world-scale power | mid | **measured** NS |
| 17 | Glint on the blade | 6 frames, C-20 | precise swordsman | low | **stated** (blog on Demon Slayer [S1]) |
| 18 | Coloured light on the character from their own effect | follows the effect | all | low | **stated** [S1] |
| 19 | Water rings or ripples spreading from the feet | every 20 frames | water, calm | low | **inference** |
| 20 | Pebbles lifting and hovering at ankle height | rise 30 frames, drop on the hit | gravity, rage | low | **inference** |
| 21 | Heat shimmer (bent air) above the body | whole charge | fire, engine-like | mid | **inference** |
| 22 | Ground pressing into a shallow dish around the feet | 8 frames at the burst | overwhelming weight | mid | **inference** |
| 23 | Enemies lean or slide back | 0.1 to 0.3 m over 20 frames at the burst | dominance | low | **inference** |
| 24 | Dust pushed outward in one ring at the burst | 18 frames | any | low | **inference** |
| 25 | Music dips and ambient sound drops | 20 frames before the blow | cold, deadly | low | **inference** |
| 26 | Frost or ice spikes spreading on the floor | 24 frames | ice | mid | **inference** |

---

## 5. Speed changes and sound

**Seen on screen (measured):**

- **Warning hold:** a close-up held about 0.2 s (DS1), or a charge aura 0.12 s (GG).
- **Snap:** no in-between into contact. The effect is complete on frame C.
- **Freeze:** 12 to 13 frames on a normal Strive hit, 16 to 17 on heavy. Cinematic games hold poses about 16 frames while rings grow.
- **Release:** the effect shatters over 4 frames, then the victim moves, and only then does the camera follow.
- **No freeze on slams** in Demon Slayer and Storm: rocks and dust carry the weight.
- **Slow motion:** not clearly measurable from trailers. Our earlier F04 report read Star Rail's data: enemies play at 0.2 speed for about 1 s after an ultimate's last hit ([F04](F04-screen-effects.md)).

**Compared with what we have:** Strive's published hitstop is 11 to 15 frames by attack level **stated** [S2, search summary; the wiki blocked a direct fetch]. Ours is light 6, heavy 12, critical 16, kill 20. They are in range.

**Sound (inference; no sound director source found):** drop music and ambience to 30 % for the 6 frames before an L5 blow; start the impact sound on frame C with no silent lead-in; give the freeze a low tail; delay the rubble sound by 6 to 10 frames so it reads as a second event. Cue timing details are in [D06](D06-sound-and-voice-sync.md).

---

## 6. Still-camera turn-based game, or ultimate only?

| Works in an ordinary turn (camera mostly still) | Keep for ultimates (and some kills) |
|---|---|
| Spark that pops in and shatters | White-out and screen colour flood |
| Freeze with live effects | Replaced background or void |
| Smear arcs, streak lines | Held face close-up, cut-ins |
| Small ring, puff, chips | Dust used as a wipe between shots |
| Vertical slam shake up to 4 % | Camera pull, zoom, orbit |
| Slab crater + rocks (heavy move of a "ground" character) | Floating boulders, sky change |
| Aura, floor ring, embers, hair blow | Impact frames of 4+ and slow motion |

Most of the slam evidence comes from fixed or gently following fight cameras (DS1, NS), so it should carry over well. **inference**

---

## 7. Presets a small model can copy

**Rule for choosing (pick the first line that fits):**

1. Last blow of an ultimate, or a boss kill → `IMPACT_L5_FINISH`
2. The move drives a body into the floor or a wall → `IMPACT_L4_SLAM`
3. Heavy attack, skill, or a critical hit → `IMPACT_L3_HEAVY`
4. Basic attack with a weapon or a committed punch or kick → `IMPACT_L2_SOLID`
5. Jab, one of several quick blows, damage tick → `IMPACT_L1_TAP`

Times in frames at 60 from C. Sizes in H (character height). Trauma values assume the game's `camera_rig.tres` (3° max, drain 1.5 a second) and field of view 34°, where 1 % of screen is about 0.35° of camera tilt. Spark sizes in H assume a character about a quarter of the screen high, which matches the ladder's percentages. **inference** (calculated, not watched)

```
IMPACT_L1_TAP
  freeze 4 | spark size 0.5H start 0 life 8 | victim_flash 0-3
  trauma 0 | ring none | dust none | dim none

IMPACT_L2_SOLID
  freeze 12 | spark 1.1H start 0 life 12 (reshape every 2) | streaks 5 short start 0 life 8
  trauma 0.25 (about 0.5 %) | dust PUFF start 2 | ring none | dim none

IMPACT_L3_HEAVY
  pre aura start -8 end 0
  freeze 16 | spark 2H start 0 life 20 then shatter 4 | streaks 14 full-width start 1 life 16
  ring impact-facing 0.5H->2.5H start 2 life 10 | embers 20 start 16 life 14
  impact_frame 2 (only crit or kill) | trauma 0.48 (about 2 %) | dust PUFF + 6 chips start 4 | dim 1.0

IMPACT_L4_SLAM
  pre fall_smear start -6
  freeze 8 | spark 1.2H start 0 life 16
  floor_ring 0.5H->3H start 2 life 14 | slabs 12, ring width 3H, rise start 4 over 6, stay 120, sink 30
  rocks big 3 / medium 6 / small 12, start 4, speed 4-7, angle 45-80, gravity 9.8, life 60
  grit 40 start 4 life 40 | dust COLUMN start 4 (12 grow, 30 hold, 20 thin) + SKIRT start 4 life 30
  shake vertical 4 %, 16 a second, 24 frames (trauma 0.70) | dim none | impact_frame none

IMPACT_L5_FINISH
  pre aura + dim 0.3 (fade 12) start -20 | music duck start -6
  impact_frame 4 start 0 | freeze 18 | spark 3H start 0 life 30
  rings 3 (start 2, 6, 10) 0.5H -> 80 % of screen over 15 | white_screen start 5 end 14 (flash limiter on)
  crater as L4 with slabs 16 | rocks 30 | dust BANK start 8 life 100
  shake 5 % vertical 30 frames (trauma 0.80), one extra jolt 3 % sideways at C+18
  enemy_slowmo 0.2 for 1.0 s after the freeze | dim back over 60
```

**Dust presets.** All use flat hard-edged shapes in two tones of the floor colour, never soft circles.

```
PUFF    3 shapes, 0.4H, grow 4, hold 6, break up 10
COLUMN  5 shapes stacked, 2H tall x 1H wide, grow 12, hold 30, break up 20
SKIRT   8 shapes in a circle, radius 0.3H->2H over 18, height 0.4H, break up 12
BANK    14 shapes, lower 40 % of screen, grow 20, hold 40, thin 40
```

**Power presets** (charge before a heavy or ultimate; pick one by element; numbers **inference**, ingredients from section 4).

| Name | Layers (display numbers) | Start to end | Use for |
|---|---|---|---|
| `POWER_LIGHTNING` | 1, 2, 3, 4 (dim 0.5), 5 at release | -40 to 0 | electric, fast |
| `POWER_FIRE` | 9, 10, 18, 21 | -36 to +60 | fire |
| `POWER_DARK` | 8, 6, 16, 23 | -30 to 0 | curse, demon, berserk |
| `POWER_WIND` | 11, 24, 3 | -24 to +20 | wind, martial artist |
| `POWER_EARTH` | 14, 20, 22, 24 | -30 to 0 | heavy strength |
| `POWER_GRAVITY` | 12, 20, 13 | -40 to +30 | psychic |
| `POWER_BLADE` | 17, 4 (dim 0.6), 25 | -20 to 0 | calm swordsman |
| `POWER_HOLY` | 1, 15, 5 | -30 to +10 | light |

---

## 8. What makes it look cheap

| Failure | Fix | Script check |
|---|---|---|
| Effect fades or grows in slowly | Full size (at least 70 %) on its first frame | First key of the effect: scale >= 0.7, alpha 1 |
| Effect only fades out | Break into shards or eat away with a noise cut-off; thin lines last | Has a dissolve or shard stage |
| Effect stands still during the freeze | Effects run on their own clock; only bodies freeze | Capture two freeze frames; pixels around the hit must differ |
| Soft round smoke puffs | Flat hard-edged shapes, 2 tones | Dust material uses a shape texture with a hard alpha edge |
| Every hit shakes the same | Use the level table | Trauma per tier strictly rising; L1 = 0 |
| Shake is a slow sway | 15 to 20 a second for slams | Frequency >= 15 |
| Dust gone in under half a second | L3+ dust lives 36+ frames | Check lifetimes per level |
| All rocks same size, speed, spin | 3 sizes, random speed and spin | Rock system has size and speed ranges |
| Rocks or slabs vanish in one frame | Sink or shrink over 30 frames | Has an exit stage |
| Crater pops with no cause | Start 4 frames after contact, under the body | Start offset 2 to 6 |
| Ground effect floats or clips | Place on the floor height under the victim | Effect y = floor y |
| Ring is a thick flat disc | Thin line, thinning as it grows | Width falls over life |
| All layers start on one frame | Stagger 0, 2, 4, then freeze end | At least 3 distinct start times at L3+ |
| Too many flashes | One big flash in 20+ frames (`flash_limiter.gd`) | Already built |
| Big effects on small hits | Levels' "must not have" list | Lint the move's layer list against its level |

---

## 9. In Godot 4.8 (all **inference**, nothing run)

- **Shake:** keep the trauma system in `camera_director.gd`. Current `feedback.tres` trauma (0.2 light, 0.45 heavy, 0.6 critical, 0.75 kill) works out to about 0.35, 1.7, 3.1 and 4.9 % of screen. Heavy and up are already close to the measured games. Try: light 0 to 0.2, and `trauma_frequency` 16 instead of 12. For slams, add a vertical-only mode (pitch only, no yaw or roll), or play the 24-value curve from 1.4 through the camera's `v_offset` (offset in metres = percent / 100 x 2 x distance x tan(17°); about 0.077 m per 1 % at 12.6 m).
- **Live effects in a freeze:** check that hit-stop stops only the fighters' clips and tweens, and that effects are not tied to them. Do not use `Engine.time_scale` for hit-stop.
- **Spark:** a few billboard quads with 2 or 3 drawn or generated star shapes swapped every 2 frames; a shader with a noise cut-off (`discard` below a rising threshold) for the break-up.
- **Ring:** a flat quad or torus with an unshaded additive shader; tween scale and thickness.
- **Slabs:** one reusable scene of 12 to 16 low-poly rock meshes in a circle; tween each from below the floor with `TRANS_BACK`; random yaw and tilt per use.
- **Rocks:** `GPUParticles3D` with a rock mesh, `gravity (0,-9.8,0)`, `initial_velocity` 4 to 7, `scale_min/max`, random angular velocity. No physics bodies.
- **Dust:** billboard quads with hard-edged alpha textures and alpha scissor, scaled and dissolved by one shader.
- **Hair and cloth blow:** push the spring bones with a temporary wind force (see [D01](D01-hair-and-cloth-motion.md)).
- **Warm up** every new shader at battle load (`effects_player.warm_up` already does this for hits).
- Impact frame, dim, speed lines and radial blur: see [F04](F04-screen-effects.md) and [result 10](../../results/10-impact-frames-hit-stop-and-game-feel.md). Not repeated here.

---

## 10. Not proven, open, and what was not reached

- **Sakugabooru was not used.** Its `robots.txt` (and its blog's) bans Anthropic's crawlers by name. I fetched that file and one three-item test listing in the same command, saw the ban, and stopped. The owner can browse it by hand (tags `impact_frames`, `debris`, `smears`).
- **Anime coverage is thin.** Official free previews are 30 to 75 s and often talking scenes. Only Attack on Titan and Jujutsu Kaisen had usable hits. Demon Slayer's and Vinland Saga's previews had no fight. No preview existed for Fullmetal Alchemist: Brotherhood or One Punch Man fights (the One Punch Man footage used is a game's opening movie).
- **No Genshin or Star Rail footage** (not on Steam). The Honkai Impact 3rd trailer was only skimmed: its screen is covered in buttons and effects. Star Rail's numbers are in B01 and F04.
- **No maker statements on layering** were found for CyberConnect2, ufotable or Arc System Works beyond art-style talks.
- **Not seen:** flat ground cracks spreading, wall cave-ins, grass, heat shimmer. Those numbers are inference.
- **Rock speed and gravity** were not tracked rock by rock.
- **Shake readings** under heavy effects are rough (few background patches survive); the rows in 1.4 with clean backgrounds are GG, DS2 rock slam and DS2 indoor clash.
- **None of the presets has been built or watched in our game.**
- Better anime evidence needs the owner to drop clips of favourite scenes into `inbox/`.

## Sources

- [S1] J-B. Siraudin, "Demon Slayer visual grammar" (amateur analysis, says so itself): https://jbsiraudin.github.io/blog/demon-slayer-visual-grammar . **opinion**: action drawn at 12 frames a second with a 24-a-second camera shake; the camera bumps along the strike; blade glint before each hit; colour per character.
- [S2] Dustloop wiki, Guilty Gear Strive attack attributes: https://dustloop.com/w/GGST/Attack_Attributes (read only as a search result summary).
- Game footage: the Steam store pages in 1.1. Anime previews: Apple iTunes search API.
- Earlier project reports used: [result 10](../../results/10-impact-frames-hit-stop-and-game-feel.md), [A08](A08-impact-and-weight.md), [F04](F04-screen-effects.md), [F06](F06-studying-reference-video.md), [B06](B06-punishing-gray-raven.md) (that game's data: camera kick 9 to 12 frames on basics, turn only, at most 2°).
