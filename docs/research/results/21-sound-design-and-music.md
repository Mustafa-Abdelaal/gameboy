# 21 · Sound design and music: a finished-feeling battle soundscape, cheaply, in Godot

> **Read this first**
> **Answer:** the sound *system* is mostly built already (layers, variants, pitch and volume spread, cooldowns, a UI bus, ducking, two CC0 music loops). What makes the battle sound unfinished is the **mix**: I measured every sound, and the battle music sits louder than a light hit, a crit is no louder than a heavy hit, the boss-break stack clips at +4.8 dBTP, nothing guards the output, ducking is an instant jump, and 2x speed pitches the music up. Fix the mix first, then add bar-synced music states with `AudioStreamInteractive`.
> **Confidence:** high on the Godot 4.8 facts and the measurements (read in the 4.8 source and tested in a scratch Godot 4.8 project); medium on the loudness target and the per-tier layer numbers, which are my judgement built on the sources below.
> **Next step (one evening, 2–3 h):** a "mix pass" in `audio_hub.gd` and `audio.tres`: hard limiter on Master, music 6 dB down, tier ladder (light < heavy < crit < kill), tweened duck, music pitch held steady under `BattleClock` speed (recipe in section 8).

Research for brief [`21-sound-design-and-music.md`](../21-sound-design-and-music.md). Written 2026-12-14 against repo `main` at `5069d6d`. Engine: Godot **4.8-stable** (`6b1d9928d`), GDScript. It builds on results [03](03-extract-audio-and-voice.md), [10](10-impact-frames-hit-stop-and-game-feel.md) and [12](12-ultimate-cinematics.md), and says where I disagree (section 9).

Nothing in the game, its content or its tools was changed. All tests ran in a scratch Godot 4.8 project and scratch Python scripts outside the repo, on a cloud Linux machine, with the dummy audio driver and `AudioEffectRecord` on Master to capture the mix. Every sound in the engine tests is a sine tone I synthesized. The loudness measurements read the repo's own sound files in place; no audio file, downloaded or generated, was added to the repo. The scripts in the appendices are my own code.

Marks used on every claim, with a source number [S#] from the list at the end. All sources were read on **2026-12-14** unless the list says otherwise.

- **verified**: I read it in the primary source (the repo, the Godot 4.8 source or class reference, a standard, a licence page, a vendor's own page), or I measured or ran it myself on 2026-12-14.
- **reported**: a secondary source says so (news, a blog, a store page), or I saw only a talk's abstract, not the talk.
- **guess**: my own judgement, with the reason.

## 0. What is already solved, and where the brief is wrong

| Brief's assumption | Status | Detail |
|---|---|---|
| "How many layers, pitch variation" still to design | **mostly solved** | `AudioEntry` already has `variants`, `layers`, `pitch_random`, `volume_random_db`, `cooldown`, `bus` and `duck_seconds`; `audio.tres` has 59 entries; heavy and crit hits already stack an impact plus a body layer (commit `fc9472f`) [S1][S2][S3]. Result 03 said the same [S6]. **verified** |
| Ducking with effects needed | **solved, but crude** | `duck_db = -10` is applied by `apply_volumes()` as an instant bus jump, and the release (`duck_release 0.6`) is a second jump, not a fade (`audio_hub.gd:98-108`, `:132`) [S1]. Result 12 found the same [S8]. **verified** |
| Need music | **solved for one state** | Two CC0 loops are wired: `battle_fight_looped.ogg` (battle) and `menu_grasslands.ogg` (menus), crossfaded over 1.5 s [S1][S3][S5]. There is no boss, victory, defeat or ultimate music state. **verified** |
| UI sounds | **solved** | Hover, click, back, confirm and error on a UI bus, wired to every button automatically [S1][S3]. **verified** |
| Voice | **not started** | No voice bus, no voice lines. The 36 Welt files are SFX, "not for distribution" [S5][S6]. **verified** |
| Sound and hit-stop sync | **solved in code** | The hit sound fires on the contact cue and is not frozen by hit-stop, which freezes only the two bodies (`battle.gd _sfx_hit`, `_hit_stop`; `cue_player.gd` `sfx` cue) [S4][S7]. **verified** |

What the brief did not know, and what this report adds: the **levels** are the weak part (section 5, measured), Godot 4.8 has **bar-synced music switching** that fits turns well but only works with OGG/MP3 files that carry a BPM (section 4, tested), and a sidechain compressor is the wrong ducking tool here (section 2.3, tested).

Three small problems I found in passing (all **verified** in code or by measurement):

- `_free_player()` returns `_pool[0]` when all 12 players are busy, but its comment says "cut the oldest slot". Slot 0 is not the oldest; it is always the same slot [S1].
- `volume_db = entry.volume_db - randf() * volume_random_db` only ever lowers a sound, so the average is half the spread below the set level [S1]. `AudioStreamRandomizer.random_volume_offset_db` spreads both ways (measured: −6.3 to −9.9 dB around −8 dB, section 10) [S10].
- `docs/assets.md` credits `battle_fight_looped.ogg` to "looneybits, CC0". The OpenGameArt page I read names the composer as **Ville Nousiainen** (credit optional, link to soundcloud.com/mutkanto), the uploader's site as xcvgsystems.com, and leaves its "License(s)" field blank; it sits in the "CC0 Music" and "Public Domain Music" collections [S5][S40]. **reported** (stored copy of the page; the licence needs a check by eye before the repo goes public).

## Words used here

- **Layer**: one of several sounds played together to make one event (whoosh + impact + body + tail).
- **Transient**: the first few milliseconds of a sound, the "crack".
- **Body**: the low, thick part after the transient. **Tail**: the ring-out after that.
- **dBFS**: level relative to the loudest sample a file can hold (0 dBFS). **Sample peak**: the highest sample.
- **True peak (dBTP)**: the peak after reconstructing the wave between samples, which can be higher than the sample peak; it predicts clipping on playback [S24].
- **LUFS** (also LKFS): loudness as people hear it, measured with the ITU-R BS.1770 method; **integrated** is over the whole piece, **momentary** over 400 ms windows [S24]. **LU**: a difference in LUFS.
- **Headroom**: the gap between the loudest moment and 0 dBFS.
- **Ducking**: turning one thing (music) down while another (an ultimate, a voice line) plays.
- **Sidechain compressor**: a compressor on bus A that listens to bus B to decide how much to turn A down.
- **Limiter**: a compressor that never lets the signal pass a ceiling.
- **Bus**: a channel in Godot's mixer (Master, Music, SFX, UI).
- **Stinger**: a short musical phrase played once (victory jingle).
- **Vertical layering**: music stems played in sync, faded in or out to change intensity. **Horizontal re-sequencing**: jumping between sections or tracks at musical boundaries [S33].
- **BPM / bar**: beats per minute; a bar here is 4 beats.

## 1. Layering recipe for a punchy hit

### 1.1 What the sources say

- **Murch's "Law of Two-and-a-Half"** (Walter Murch, film sound): people can follow about two and a half layers of the *same kind* of sound before it turns into mush; you can stack up to about five if they are spread across the range from "encoded" (speech, clear) to "embodied" (music, rumble), and five is about the most a mix tolerates at once. He also says density should rise and fall like loudness does [S26]. **verified** (his essay; film, not games).
- **Overwatch** (Blizzard, Wwise Tour 2016): the mix is built so the player "always hears what is important", by giving each sound an importance and letting the important ones through while others get quieter [S27]. **reported** (Audiokinetic's write-up of the talk).
- Talks that cover battle sound choreography exist, but I could read only their abstracts: Khris Brown, "Audio Bootcamp XVI: Fighting Legos: Audio Choreography for Battle Design" (GDC 2017) [S28] and Mike Niederquell, "The Sound Design for God of War" (GDC 2019) [S29]. **reported**. I found **no primary source that gives layer counts or millisecond durations per hit**, so the numbers in 1.3 are my judgement.
- **Sync tolerance**: ITU-R BT.1359-1 says people notice sound that is **more than 45 ms early or more than 125 ms late** against the picture; it becomes unacceptable at about 90 ms early or 185 ms late [S25]. At the game's 30 fps one frame is 33 ms, so a hit sound that is one frame early or up to three frames late is still below the threshold. **verified** (broadcast standard; games are stricter in feel, so aim for the same frame).
- The repo's own checklist already states the recipe: "whoosh on the swing, impact on contact, a body layer, a short tail. Vary pitch slightly per hit" [S9]. **verified**

### 1.2 What the repo has, measured

I measured the max momentary loudness of each entry as the game plays it (file loudness + entry `volume_db` + bus offset, mono counted +3 dB because Godot plays it on both speakers) and summed each event's layers the way `AudioHub` does (all at t = 0) [S1][S3]. **verified** (scratch script, Appendix A):

| Event key | Layers played | Max momentary, LUFS | True peak, dBTP | Against battle music (LU) |
|---|---|---|---|---|
| `hit_light` | 1 | −19.0 | −6.0 | **−6.3** (quieter than the music) |
| `slash` (swoosh) | 1 | −18.9 | −6.9 | −6.2 |
| `hit_heavy` | 2 | −12.1 | −2.1 | +0.6 |
| `hit_crit` | 3 | −12.7 | −0.8 | **−0.0** (no louder than heavy) |
| `ultimate_blast` | 3 | −7.9 | −0.6 | +4.8 |
| `boss_break` | 3 | −9.1 | **+4.8** (clips) | +3.5 |
| `ui_click` | 1 | −32.9 (before UI bus −4) | −7.3 | −20.2 |
| `turn_start` | 1 | −29.5 | −12.9 | −16.9 |
| battle music | loop | −12.7 (integrated −18.1) | −9.3 | 0 |

What this means: the light hit and the slash whoosh are **buried under the music**, the crit does not step up from the heavy hit, `boss_break` drives the output past full scale (Godot mixes in floating point, so it clips at the sound card; with a limiter it would not), and the "your turn" tick is 17 LU under the music, so the polish checklist's "your turn sound" is there but hard to hear. **verified** (measurement); the judgement "buried" is a **guess** based on the 6 LU gap.

### 1.3 Recipe per tier (starting numbers, to tune in `--rehearse=welt`)

Tier names and hit-stop frames are result 10's (light 3, heavy 6, crit 8, kill 10, ultimate 8/12 frames at 30 fps) [S7].

| Tier | Layers (max) | What each layer is | Length | Level vs light | Pitch spread | Stereo |
|---|---|---|---|---|---|---|
| light | 2 | whoosh (starts ~2 frames before contact) + impact transient | impact 80–150 ms | 0 dB (reference, ≥ music − 0 LU) | ±1 semitone (≈ ±6 %, what `pitch_random 0.06` already gives) | at the target |
| heavy | 3 | whoosh + impact + body (low thump) | body 200–400 ms | +3 dB | ±0.7 st | at the target |
| crit | 3–4 | heavy + a bright "crack" sweetener (metal, glass) | crack ≤ 100 ms | +5 dB | ±0.5 st | at the target, sweetener centred |
| kill | 4 | crit + tail (ring-out or debris) | tail 0.5–1.2 s | +6 dB | ±0.5 st | at the target |
| ultimate | ≤ 5, spread low→high (Murch) | cast swell, impact, body, sweetener, tail; music ducked | per move | +6 dB, music −8 to −12 dB | none on the hero's signature layer | centred |

All of the table is **guess**, built on Murch's limit of about five spread layers [S26], the checklist's whoosh/impact/body/tail order [S9], the measured gaps in 1.2, and the 1 semitone spread I measured as natural-sounding but not pitch-wobbly in the randomizer test (section 10). Two rules matter more than the exact numbers:

1. **One impact per contact.** A multi-hit move should not fire a full heavy stack on every hit; use the light stack for the early hits and the tier stack on the last (result 10 says the same) [S7]. **guess**
2. **Sound on the contact frame, never after hit-stop.** The code already does this [S4]; keep it when the timeline gets new cues. ITU tolerance says one frame early is fine, so if a cue fires a frame before the visual flash nobody will notice [S25]. **verified** (tolerance) / **guess** (that games behave the same).

## 2. Godot 4.8 audio: what fits a turn-based battle

### 2.1 The building blocks (all **verified** in the 4.8 source and class reference [S10]–[S21])

| Class | What it does | Fit here |
|---|---|---|
| `AudioStreamRandomizer` | Picks one of N streams per play; modes `RANDOM_NO_REPEATS`, `RANDOM`, `SEQUENTIAL`; `random_pitch_semitones`, `random_volume_offset_db` (both directions), weights [S10] | Does what `AudioEntry.variants` does today, in the engine. Moving to it is optional; the custom system works. |
| `AudioStreamPlaylist` | Plays up to 64 streams in order or shuffled, with `fade_time` (default 0.3 s) between them, loops [S12] | A battle "album" of several loops. Not needed for one battle track. |
| `AudioStreamSynchronized` | Plays up to 32 streams in sync with per-stream volume [S13] | **Vertical layering**: add a drum stem when a boss phase starts. Needs music that comes as stems. |
| `AudioStreamInteractive` | Clips plus a transition table: switch from `IMMEDIATE`, `NEXT_BEAT`, `NEXT_BAR` or `END`; land on `SAME_POSITION`, `START` or `PREVIOUS_POSITION`; fades `DISABLED/IN/OUT/CROSS/AUTOMATIC` over `fade_beats`; optional filler clip; `hold_previous` + auto-advance "return to hold" for stingers [S11][S14] | **Horizontal re-sequencing**: battle → boss phase 2 → victory, switched on a bar line. The best fit for turns (section 4). |
| `AudioEffectCompressor` (`sidechain`) | Compressor keyed by another bus; threshold, ratio 1–48, attack 20–2000 µs, release 20–2000 ms [S15] | Possible ducking tool; tested and rejected for this game (2.3). |
| `AudioEffectHardLimiter` | Ceiling, pre-gain, release (0.01–3 s); the class reference recommends a limiter on Master. `AudioEffectLimiter` is deprecated in its favour [S16] | **Yes**, on Master. Tested: holds −1 dBFS exactly (section 10). |
| `AudioStreamPlayer3D` | Positional sound; `ATTENUATION_DISABLED` keeps the level and still pans; `panning_strength` × project `3d_panning_strength` (0.5) [S17][S18] | Optional stereo placement of hits by where the unit stands (2.4). |
| `AudioServer.playback_speed_scale` | Speeds up or slows every resampled stream, pitch included, apart from `Engine.time_scale` [S19][S21] | `BattleClock` sets it to the battle speed, which is why 2x pitches the music up [S22]. |

Godot 4.8 also has `AudioStreamOggVorbis.bpm`, `beat_count`, `bar_beats` (default 4), `loop_offset` [S20]. `AudioStreamWAV` has **no** BPM property [S23], so a WAV clip cannot snap to bars (tested, section 4). **verified**

### 2.2 Bus layout

Today `AudioHub._make_bus` creates Music, SFX and UI in code, all sent to Master, with no effects and no bus layout file [S1]. Keeping buses in code is fine (it survives without an editor-made `default_bus_layout.tres`). Proposed layout, all **guess** except where marked:

| Bus | Feeds | Effects | Level now → proposed |
|---|---|---|---|
| Master | output | `AudioEffectHardLimiter`, ceiling −1.0 dB, release 0.1 s (tested) | user slider |
| Music | Master | none (ducked by tween, 2.3) | `music_bus_db` −6 → **−12** |
| SFX | Master | none | 0 → 0 |
| UI | Master | none | −4 → **0**, and raise `ui_click`/`ui_hover`/`turn_start` entries 6–10 dB |
| Voice (new, when voice arrives) | Master | none | 0; ducks Music by tween while a line plays |

Why −1.0 dB: Sony's and the IESD's game guidance put true peak at **≤ −1 dBTP**, and Audiokinetic's mastering guide says a limiter should catch peaks at −1 to −2 dBFS while the mix itself should already hit its target [S30][S31][S32]. **verified** (sources). The limiter is a seat belt; the levels in 1.3 are the real fix.

### 2.3 Ducking: tween, not sidechain

Result 12 proposed a `duck` cue that tweens the Music bus to −12 dB over 0.3 s and back over 0.6 s [S8]. I tested that against a sidechain compressor on the Music bus keyed by SFX (section 10):

- **Sidechain** (`threshold −30`, `ratio 8`): music dropped **43 dB** under a −6 dBFS sound and came back 1.1 s after it ended. Gentler settings still swung with the SFX level: `−24/2` gave **18 dB** under a loud sound and **6 dB** under a quiet one; `−30/1.5` gave 16 vs 8 dB; `−18/3` gave 16 dB vs nothing. Bus order (SFX before or after Music) made no difference. **verified**
- **Tween** (0 → −12 dB over 0.15 s, hold, back over 0.6 s): exactly 12.3 dB, back within 1 dB 0.52 s after the sound. **verified**

In a turn-based game the code always knows *when* the big moment is (the ultimate cue, the victory event), so a fixed, scripted duck is predictable and easier to tune; a sidechain makes the music pump with every hit. **guess** (judgement from the test). So: keep `duck_db` and `duck_seconds` as they are in content, and change only *how* `apply_volumes()` reaches them (tween the bus volume; recipe in Appendix C).

### 2.4 Stereo placement (optional, later)

All SFX play centred today (plain `AudioStreamPlayer`) [S1]. A pool of `AudioStreamPlayer3D` with `ATTENUATION_DISABLED`, placed at the target unit, pans by position with no level change [S17]. Tested with sources 3 m left and right at 6 m depth (section 10): panning strength 1.0 gave a **2.4 dB** left/right difference, 2.0 gave **4.2 dB**, and **4.0 gave none at all**, because the stereo path computes `(1 − strength)²` clamped to 0..1, which wraps back to "no panning" once the product passes 1.0 [S18]. With the default project setting of 0.5, **never set a node's `panning_strength` above 2.0**. **verified**

Risk: the camera director cuts between shots, so a hit can jump from left to right between two cuts. **guess**. That is why I put it after the mix pass and music states, and only for hits and enemy sounds, never UI or music.

## 3. Libraries and AI tools: licences, quality, cost

### 3.1 Sound effect and music libraries

| Source | Licence (as read) | Cost | Quality and fit | Mark |
|---|---|---|---|---|
| **Kenney** (impact, interface, digital, RPG audio, **Music Jingles**, **Voiceover Pack: Fighter**) | CC0, no credit needed | free | Clean, short, game-ready; already the base of this repo. Music Jingles (stingers) and Voiceover Fighter ("Ready", "Fight", "Round 1–5", "You win", "You lose", "Combo", "Game over", normalized OGG) fill two gaps directly | verified [S34][S36][S5]; RPG Audio reported [S35] |
| **Sonniss GDC Game Audio Bundles** | Royalty-free, commercial use, no credit; **no redistributing the sounds as sound effects**, no AI training | free | Professional library recordings (impacts, whooshes, magic); bundles 2015–2024 are roughly 200 GB together; the 2026 bundle is separate (about 7.5 GB, 347+ WAVs, reported) | verified [S37], reported [S38] |
| **Freesound** | Per sound: CC0, CC BY (credit), CC BY-NC (no commercial use), old Sampling+ | free | Huge, uneven quality; filter by licence; keep a credit list for CC BY | verified [S39] |
| **OpenGameArt** | Per item (CC0, CC BY, CC BY-SA, GPL…), and some pages are incomplete (see the battle loop above) | free | Uneven; good CC0 RPG packs (Juhani Junkala JRPG Pack, already used) | verified [S40][S5] |
| **Pixabay** (music and SFX) | Pixabay Content License: free, commercial, no credit; no selling or distributing the files on their own | free | Decent music beds; read the licence per item | verified [S41] |
| **Incompetech** (Kevin MacLeod) | CC BY (credit required) or a paid standard licence | free with credit; paid price not shown on the page I read | Large library; widely used, so players may recognise tracks (guess) | verified [S42] |

The repo question from result 03 still applies: if the repo goes public, **Sonniss and Pixabay files must not be committed as raw files** (both forbid passing the sounds on as sound files), and the Welt files must not be committed at all [S6][S37][S41]. Kenney and CC0 OpenGameArt files are safe to commit. **verified** (licence text) / **guess** (that a public Git repo counts as "distributing"; it would to me, and the roadmap already lists Git LFS for audio as an open decision [S43]).

### 3.2 AI music and sound tools

| Tool | Terms for game use (as read) | Price (as read) | Loop quality | Mark |
|---|---|---|---|---|
| **Suno** | Free plan: personal, non-commercial only. Paid plans: Suno assigns its rights in the output to you for "permitted downloads", but gives **no warranty that the output is copyrightable**; terms revised 2026-08-10, in force 2026-09-03 | Pro $8/mo billed yearly ($96), 2,500 credits, 20 downloads/mo; Premier $24/mo ($288/yr), 10,000 credits, 60 downloads; Platinum $100/mo, 120 downloads; Free $0, no downloads | Full songs, not cut to loop points; you cut and BPM-tag the loop yourself | verified [S44][S45]; one review says Free gets 7 trial downloads (conflict, reported) |
| **Udio** | Downloads of audio, video and stems were **disabled** after the Universal Music Group deal (2025-10-29); a 48-hour download window opened 2025-11-03 | n/a | Not usable for a game right now | verified [S46], reported [S47] |
| **ElevenLabs** (music, SFX, voices) | Free plan: no commercial licence, credit required; paid plans include a commercial licence (beta features excluded) | not checked | Good for short SFX and character barks; separate music terms exist | verified [S48][S49] |
| **Stable Audio 3** (Stability AI) | Open weights (Small SFX 459M, Small 459M, Medium 1.4B), Community License free under $1M yearly revenue, you own the outputs; self-host | free self-hosted; hosted app Solo $12/mo (660 credits) up to Studio $199 | Small SFX runs on a laptop; useful for whoosh and magic variations | reported [S50][S51], verified [S52] |

My reading: AI music is a **plan B** for a boss theme or victory stinger. The Udio case shows terms can change under you, Suno gives no copyright warranty, and none of them hands you a loop with clean bar boundaries and a BPM tag, which section 4 needs. **guess**

## 4. Adaptive music for turns

### 4.1 What HSR does (from result 03)

HSR drives battle music with Wwise **states**: `StateGroup_Combat`, a `State_Battle_Speed` (Normal/Double), ultimate music states at priority 80 and boss states at 100, 208 states in `BattleBGM.json` [S6]. **reported** (result 03's extraction). The pattern is "battle loop by default, switch on big moments, bosses override".

### 4.2 What Godot 4.8 does, tested

`AudioStreamInteractive` reads BPM from each clip. In the 4.8 source, if the clip has no BPM, `NEXT_BEAT`/`NEXT_BAR` act as **immediate**, and `fade_beats` is used as **seconds** [S11]. **verified** (source). My test (section 10), switching from a 300 Hz clip to a 500 Hz clip at 1.3 s with `NEXT_BAR` and a 1-beat crossfade:

- **OGG with `bpm = 120`, `bar_beats = 4`** (bar = 2.0 s): the new clip took over at about **2.2 s** and the old one was gone by **2.4 s**, i.e. the crossfade started on the next bar line (2.0 s) and lasted one beat (0.5 s), within the ~0.1 s timing error of my capture. **verified**
- **No BPM**: the new clip was audible at **1.38 s**, right after the call, and the crossfade took about one second. **verified**

So the music files must be **OGG (or MP3) with BPM, beat count and bar length set on the import**, and loops must be cut on bar lines. `battle_fight_looped.ogg` is imported with `bpm=0`, `beat_count=0` (its `.import` file), so today it would switch immediately. **verified** (and WAV has no BPM at all [S23]). Whether the loop is cut on bar lines I did not check. **guess**

`AudioStreamSynchronized` also worked: a muted stem turned to 0 dB mid-play came in on the next mix block, with no built-in fade, so tween its volume [S13]. **verified**

### 4.3 Proposed states (all **guess**, cheap first)

| Moment | Music behaviour | How |
|---|---|---|
| Explore / menus | `menu_loop` (exists) | as now |
| Battle idle and target pick | `battle_loop`, unchanged | Target pick needs no music change; the "target lock" sound carries it. A gentle low-pass on Music while aiming an ultimate is an option to test later. |
| Ultimate | duck Music 8–12 dB from cast to impact, back over 0.6 s; music keeps its bar | tween duck (2.3); result 12's `duck` cue |
| Boss phase 2 / shield break | switch to `battle_boss` clip on `NEXT_BAR`, crossfade 1 beat | `AudioStreamInteractive` clip + transition |
| Victory | stop battle music on `NEXT_BEAT` and play a victory stinger (Kenney Music Jingles), then silence or menu loop | stinger clip with auto-advance, or plain player |
| Defeat | fade battle music 1 s, defeat stinger | same |
| 2x / auto speed | music at normal pitch and tempo | compensate `pitch_scale = 1 / AudioServer.playback_speed_scale` on music (tested, section 10) |

On 2x speed: today `BattleClock` writes `AudioServer.playback_speed_scale = max(factor, 0.001)`, where factor includes slow-motion, speed and pause, so every sound speeds up and the music jumps an octave at 2x [S22]. I tested the compensation: at speed 2.0 a 440 Hz loop played at 880 Hz; with the music player's `pitch_scale = 0.5` it was back to 440 Hz. **verified**. Whether hit SFX should also stay at normal pitch at 2x is a taste call; HSR changes music *state* rather than pitch at double speed (`State_Battle_Speed`, from result 03) [S6]. **reported**/**guess**.

## 5. Mixing targets

### 5.1 What the standards say

| Platform reference | Integrated loudness | True peak | Source | Mark |
|---|---|---|---|---|
| Sony, console ("home") | −24 LUFS ±2 LU | ≤ −1 dBTP | Audiokinetic mastering guide (PlayStation figures as of Feb 2024); Flux doc quoting Sony R001 | verified [S31] / reported [S32] |
| IESD / GANG, console and PC | −24 LUFS ±2 LU | ≤ −1 dBTP | IESD Mix Reference Levels v03.02 (2015) | verified [S30] |
| IESD, mobile/handheld | −16 to −18 LUFS ±2 | ≤ −1 dBTP | same | verified [S30] |
| Sony 2012 (PS3 / Vita) | −23 / −18 LUFS, measured over ≥ 30 min of typical play | — | Garry Taylor interview | verified [S53] |

All of these measure with ITU-R BS.1770 [S24]. **verified**

### 5.2 Where the game is now, and the target

Battle music alone measured **−18.1 LUFS integrated** as the game plays it (entry −4 dB, Music bus −6 dB) [S3] — already in "mobile" territory before any SFX, and 6 dB louder than a console mix. The music file itself has a true peak of **+0.7 dBTP**, so it is clipped or close to it at the source. **verified**

Target (**guess**, reasoned): **−20 LUFS ±2 integrated** over a whole rehearsal battle, **≤ −1 dBTP** (limiter ceiling −1 dB). −24 is the console reference but this is a PC game that players compare to HSR on laptops and headphones; −20 sits between the console and mobile references and leaves room. Relative targets inside the battle, all **guess**:

- Music bed: **10–12 LU below** light hits (today it is 6 LU *above*).
- Hits: light → heavy → crit → kill stepping about +3, +2, +1 dB (table 1.3).
- UI: clicks audible over the music; `turn_start` about level with a light hit.
- Ultimate: the loudest moment of the fight, music ducked under it.

How to measure (tested): put `AudioEffectRecord` on Master, play `--rehearse=welt` to the end, save the WAV outside the repo, and run Appendix A's script on it. **verified** (method; I ran it on test tones, not on the real game, since that needs the game's own scene).

## 6. Starter list: the first 25 sounds the golden battle needs

"Have" means a key exists in `audio.tres` now; the source is what I suggest keeping or adding. All files named "add" are CC0 unless marked. **verified** for what exists [S3][S5]; the picks are **guess**.

| # | Moment | Key (have / add) | Source | Note |
|---|---|---|---|---|
| 1 | Battle start | `wave_start` (have) | own synthesis | add Kenney Voiceover Fighter "Fight!" as a layer [S36] |
| 2 | Battle music | `battle_loop` (have) | OpenGameArt loop [S40] | fix credit; set BPM on import; −6 dB |
| 3 | Boss music, phase 2 | `boss_loop` (add) | a CC0 OpenGameArt or Kenney track; Suno Pro as plan B [S44] | must be bar-cut OGG with BPM |
| 4 | Your turn | `turn_start` (have) | Kenney interface | raise ~10 dB; it is 17 LU under the music |
| 5 | Hover a skill | `ui_hover` (have) | Kenney | raise ~8 dB |
| 6 | Pick a skill | `ui_click` (have) | Kenney | raise ~8 dB |
| 7 | Target lock | `target_lock` (add) | Kenney interface `select_*` / `switch_*` | polish checklist asks for it [S9] |
| 8 | Confirm action | `ui_confirm` (have) | Kenney | heavier than click (checklist) |
| 9 | Basic swing | `welt_basic_swing` / `swing` (have) | Welt (local only) / own swoosh | Welt files stay out of a public repo |
| 10 | Basic hit | `welt_basic_hit` / `hit_light` (have) | Welt / Kenney impactSoft | raise light tier ~6 dB vs music |
| 11 | Skill swing | `welt_skill_swing` (have) | Welt | |
| 12 | Skill hit | `welt_skill_hit` / `hit_heavy` (have) | Welt / Kenney impactPunch | |
| 13 | Crit sweetener | `hit_crit` (have) | Kenney impactMetal + layers | +3 dB over heavy |
| 14 | Kill | `hit_kill` (add) | crit + tail (Sonniss "debris/ring" tail, kept out of a public repo) | tier exists in result 10 |
| 15 | Ultimate ready | `ultimate_charge` (have) | Kenney powerUp | |
| 16 | Ultimate cast | `welt_ult_cast` (have) | Welt | 9.6 s long; duck music under it |
| 17 | Ultimate hit | `welt_ult_hit` (have, 9 variants) | Welt | play as a sequence, not random (result 03) |
| 18 | Hero voice: skill bark | `welt_vo_skill` (add) | own recording or paid ElevenLabs [S48] | needs Voice bus |
| 19 | Hero voice: ultimate line | `welt_vo_ult` (add) | same | duck music |
| 20 | Enemy attack | `enemy_bite`/`enemy_stomp`/`enemy_spit` (have) | Kenney + own | |
| 21 | Hero hurt | `hero_hurt` (add) | Kenney impactPunch + short grunt | today only defeat has a sound |
| 22 | Shield / break bar hit | `hit_shield` (have) | Kenney impactPlate | |
| 23 | Boss break | `boss_break` (have) | Kenney glass + layers | **clips at +4.8 dBTP**: lower 6 dB or let the limiter catch it |
| 24 | Buff / debuff / heal | `buff_up`, `debuff_down`, `heal` (have) | Kenney + own | |
| 25 | Victory / defeat stinger | `victory`, `defeat` (have, own synthesis) | swap to Kenney Music Jingles [S34] | stop battle music first |

## 7. Options

| Option | Gives | Cost | Risk |
|---|---|---|---|
| **A. Mix pass on the current system** (limiter, levels, tier ladder, tweened duck, music pitch held at 2x, fix `_free_player`) | The biggest step toward "finished": hits read over the music, no clipping, smooth ducks | 2–3 h, free | Low; all content-driven, easy to revert |
| **B. Music states with `AudioStreamInteractive`** (battle, boss phase, victory/defeat stingers) | HSR-like music that follows the fight | 1–2 days incl. finding a boss track and cutting loops; free with CC0 music | Medium: CC0 music rarely comes bar-cut with BPM; needs listening work |
| **C. Voice** (Voice bus, 2–3 barks per hero, ducking) | Character and impact on ultimates | Half a day for code; voice from own recording (free) or ElevenLabs paid plan | Medium: quality of free voice; no extracted HSR voice in a public repo |
| **D. Positional hits** (`AudioStreamPlayer3D`, attenuation off, strength ≤ 2) | Width; sounds come from where the unit stands | Half a day (pool of 3D players) | Medium: pans jump on camera cuts |
| **E. Middleware** (FMOD or Wwise through a Godot plugin) | Full mixing tools, profiler, HSR-style states | Days to set up; licence terms not checked for this report | High for a solo project; Godot 4.8 already covers states and transitions |
| **F. AI music** (Suno Pro) | Custom boss/victory themes | $8/mo; hours of picking and cutting | Medium-high: no copyright warranty; terms change (Udio) |

## 8. Recommendation

**Do A now, then B.** Evidence: the measurements in 1.2 and 5.2 show the weak point is levels, not missing features; Godot 4.8 already has the music tool for B, and the test in 4.2 shows it works on bar lines once the clips carry BPM.

**First step, about 2–3 hours, all in `game/audio/audio_hub.gd` and `content/audio/audio.tres`:**

1. In `_ready()`, add an `AudioEffectHardLimiter` (ceiling −1.0 dB) to Master (Appendix C). (10 min)
2. Set `music_bus_db` −6 → −12 and `ui_bus_db` −4 → 0; raise `turn_start`, `ui_click`, `ui_hover` by 8–10 dB; raise `hit_light` ~3 dB; give `hit_crit` +3 dB over `hit_heavy`; lower `boss_break` ~6 dB. (45 min, by ear in `--rehearse=welt`)
3. Replace the instant duck in `apply_volumes()` with a tween of the Music bus volume (down 0.15 s, release `duck_release` seconds) (Appendix C). (30 min)
4. In `BattleClock`, or in `AudioHub` when music plays, set the music players' `pitch_scale = 1.0 / AudioServer.playback_speed_scale` so 2x does not pitch the music. (20 min)
5. Fix `_free_player()` to steal the player that started first, and make `volume_random_db` spread both ways. (15 min)
6. Record one rehearsal battle with `AudioEffectRecord` on Master and run Appendix A; check about −20 LUFS integrated and nothing over −1 dBTP. (20 min)

How this fits [`BUILD-ORDER.md`](../BUILD-ORDER.md) (landed on `main` at `8188cbd` while I worked): the tweened duck in step 3 is the "music fade" piece of item D03 (ultimate takeover), so doing step 3 first makes D03 smaller; D09 (move sound timeline, voice packs) and D10 (keep sound variety) add *more* sounds, so the limiter and levels from steps 1–2 should land before them. **verified** (the file) / **guess** (the ordering).

Then **B**: import the battle loop with BPM and bar length, find a boss track and two Kenney jingles, and build one `AudioStreamInteractive` with `battle`, `boss`, `victory`, `defeat` clips and `NEXT_BAR` transitions (1–2 days). **C** (voice) and **D** (positional hits) after the golden battle looks finished.

### Trade-offs and limits

- The level numbers are a starting point; the ear in `--rehearse=welt` decides. The −20 LUFS target is my judgement, not a standard for PC.
- I measured loudness of files and of summed events in Python, not inside the running game; the real mix adds the user's sliders, variants and pitch spread.
- My capture had about 0.07 s of offset between game time and recorded audio, so the transition times in 4.2 are accurate to about ±0.1 s.
- I did not listen to anything; every quality judgement is from measurements and sources.

## 9. Where I agree and disagree with results 03, 10 and 12

- **03**: agree that `AudioEntry` maps onto Wwise containers and should stay [S6]. Agree that `welt_ult_hit`'s nine files look like a sequence; `AudioStreamRandomizer` in `SEQUENTIAL` mode (or the existing variants with a "sequential" flag) would play them in order. Brief 21 "owns the music design": section 4 is it.
- **10**: agree on "play the hit sound on the contact frame" and "don't freeze sound in hit-stop" [S7]. Partly disagree with "one sound per hit by tier, body layer only heavy+": right for the body, but my measurements say the problem is less the number of layers than their **levels** (the crit stack is no louder than heavy). I'd also not **cut** other SFX for two frames on an impact frame; a short duck of the SFX bus is gentler and cannot chop a whoosh mid-sound (**guess**, untested).
- **12**: agree with the tweened `duck` cue and tested it (2.3); a −12 dB duck is at the top of my range, start at −8 to −10 (`duck_db` is −10 today) [S8]. Result 12 notes 2x pitches music and voice; section 4.3 gives the tested fix.

## 10. Test log (scratch Godot 4.8, dummy audio driver, `AudioEffectRecord` on Master, 48 kHz)

| Test | Setup | Result |
|---|---|---|
| Sidechain duck, SFX bus first | Music 220 Hz loop at −10.5 dB; SFX 1 kHz, −6 dBFS, 0.5 s; compressor on Music, sidechain SFX, −30 dB, 8:1, 5 ms attack, 300 ms release | duck −42.8 dB, full after 50 ms, back within 1 dB 1.13 s after the SFX ended |
| Sidechain duck, Music bus first | same, bus order swapped | identical; order does not matter |
| Sidechain sweep | −24/2:1, −18/3:1, −30/1.5:1, SFX at −6 and −18 dBFS | depth 18 vs 6 dB, 16 vs 0 dB, 16 vs 8 dB: depth follows SFX level |
| Tween duck | 0 → −12 dB over 0.15 s, hold 0.35 s, back over 0.6 s | −12.3 dB, back within 1 dB 0.52 s after the SFX |
| Interactive, OGG 120 BPM | `NEXT_BAR`, `SAME_POSITION`, cross fade 1 beat; switch at 1.3 s | new clip louder at 2.24 s, old gone 2.41 s (bar at 2.0 s) |
| Interactive, no BPM | same, WAV clips | new clip at 1.38 s, old gone 2.24 s (immediate, 1 s fade) |
| Speed scale | 440 Hz loop; speed 2.0 at 1 s; music `pitch_scale` 0.5 at 2 s | 440 → 880 → 440 Hz |
| Hard limiter | three tones, 0.6 each, overlapping; ceiling −1 dB | sample peak −1.00 dBFS, true peak −0.99 dBTP; without it 1,456 samples at full scale |
| Randomizer | 3 tones, `RANDOM_NO_REPEATS`, ±1 semitone, ±2 dB, 13 plays | no repeats; pitch offsets −0.71…+0.90 st; level −6.3…−9.9 dB around −8 |
| 3D panning | two `AudioStreamPlayer3D` at x = ±3, z = −6, attenuation off | strength 1.0: 2.4 dB L/R; 2.0: 4.2 dB; 4.0: 0 dB (wraps, see 2.4) |
| Synchronized stems | stem 2 muted, set to 0 dB at 1.5 s | stem appears on the next mix block at full level, no fade |
| Loudness of repo sounds | all 161 WAV/OGG under `assets/audio` | 9 Kenney files and both music files have true peaks above 0 dBTP; placeholders peak at −3 dBFS; full table in Appendix A's output |

## Appendix A. Loudness script (my code, tested)

Measures sample peak, true peak (4× oversampling), max momentary loudness (400 ms, BS.1770 K-weighting) and integrated loudness of every WAV/OGG under a folder. Needs `numpy`, `scipy`, `soundfile`, `pyloudnorm` (all `pip install`). Run with `python3 measure_loudness.py assets/audio`.

```python
import sys, glob, numpy as np, soundfile as sf, pyloudnorm as pyln
from scipy.signal import resample_poly
root = sys.argv[1]
print("file\tsr\tch\tdur_s\tpeak_dBFS\ttp_dBTP\tmmax_LUFS\tint_LUFS")
for p in sorted(glob.glob(root + '/**/*.*', recursive=True)):
    if not p.lower().endswith(('.wav', '.ogg')):
        continue
    d, sr = sf.read(p, always_2d=True)
    dur = len(d) / sr
    peak = 20*np.log10(np.max(np.abs(d)) + 1e-12)
    tp = 20*np.log10(np.max(np.abs(resample_poly(d, 4, 1, axis=0))) + 1e-12)
    m = pyln.Meter(sr)
    # short sounds are padded; the -70 LUFS absolute gate drops the silence
    pad = d if dur >= 0.5 else np.vstack([d, np.zeros((int(0.5*sr), d.shape[1]))])
    try:
        integ = m.integrated_loudness(pad)
    except Exception:
        integ = float('nan')
    kw = pad.copy()
    for f in m._filters.values():
        kw = f.apply_filter(kw)
    w, h = int(0.4*sr), int(0.1*sr)
    mm = float('-inf')
    if len(kw) >= w:
        cs = np.cumsum(np.vstack([np.zeros((1, kw.shape[1])), kw**2]), axis=0)
        starts = np.arange(0, len(kw)-w+1, h)
        ms = (cs[starts + w] - cs[starts]) / w
        mm = (-0.691 + 10*np.log10(ms.sum(axis=1) + 1e-20)).max()
    print(f"{p[len(root)+1:]}\t{sr}\t{d.shape[1]}\t{dur:.2f}\t{peak:.1f}\t{tp:.1f}\t{mm:.1f}\t{integ:.1f}")
```

A mono file measures 3 dB lower than it sounds in game, because Godot plays it on both speakers; add 3 dB when comparing mono SFX to stereo music.

## Appendix B. How the engine tests captured audio (my code, tested)

Movie Maker (`--write-movie`) crashed in headless mode on this machine, so each test records Master instead:

```gdscript
var rec := AudioEffectRecord.new()
AudioServer.add_bus_effect(0, rec, AudioServer.get_bus_effect_count(0))
rec.set_recording_active(true)
# ... after N seconds:
rec.set_recording_active(false)
rec.get_recording().save_to_wav("user://capture.wav")
```

The same lines, behind a debug key, would capture a whole rehearsal battle for the loudness check in step 6 of section 8.

## Appendix C. Limiter and tweened duck (sketch, the pieces tested separately)

```gdscript
# In AudioHub._ready(), after the buses exist:
var limiter := AudioEffectHardLimiter.new()
limiter.ceiling_db = -1.0
AudioServer.add_bus_effect(0, limiter)

# Replace the instant duck step with a tween toward the same target:
var _duck_tween: Tween
func _set_music_duck(target_db: float, seconds: float) -> void:
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	var base := linear_to_db(music_volume) + music_db
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(func(v: float): AudioServer.set_bus_volume_db(bus, base + v),
		AudioServer.get_bus_volume_db(bus) - base, target_db, seconds)
# duck down: _set_music_duck(map.duck_db, 0.15); release: _set_music_duck(0.0, map.duck_release)

# Music unaffected by battle speed (call after BattleClock changes the scale):
for m in _music_players:
	m.pitch_scale = 1.0 / AudioServer.playback_speed_scale
```

The tween should run on real time, not game time, so a paused or slowed battle still releases the duck: create it with `create_tween().set_ignore_time_scale(true)` (the method exists in 4.8's `Tween` [S16b]). **guess** that this is needed (not tested; `BattleClock` changes `Engine.time_scale`).

## Sources

All read 2026-12-14. Godot sources are the `4.8-stable` tag of `godotengine/godot`.

**This repo (main at `5069d6d`)**

- [S1] `game/audio/audio_hub.gd` (verified)
- [S2] `game/content_types/audio_entry.gd`, `audio_map.gd` (verified)
- [S3] `content/audio/audio.tres` (verified)
- [S4] `game/battle/battle.gd`, `game/battle/cue_player.gd` (verified)
- [S5] `docs/assets.md` and the files under `assets/audio/` (verified)
- [S6] `docs/research/results/03-extract-audio-and-voice.md` (verified as a document; its HSR findings are reported)
- [S7] `docs/research/results/10-impact-frames-hit-stop-and-game-feel.md`, sections 6–7 (verified)
- [S8] `docs/research/results/12-ultimate-cinematics.md`, audio parts (verified)
- [S9] `docs/polish-checklist.md`, audio lines; `docs/art/target.md` pace budget (verified)
- [S22] `game/battle/battle_clock.gd`, line 134 (verified)
- [S43] `docs/roadmap.md`, open decision on Git LFS for audio (verified)

**Godot 4.8 (verified)**

- [S10] `doc/classes/AudioStreamRandomizer.xml`: https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/AudioStreamRandomizer.xml
- [S11] `modules/interactive_music/audio_stream_interactive.cpp`: https://github.com/godotengine/godot/blob/4.8-stable/modules/interactive_music/audio_stream_interactive.cpp
- [S12] `modules/interactive_music/doc_classes/AudioStreamPlaylist.xml`: https://github.com/godotengine/godot/blob/4.8-stable/modules/interactive_music/doc_classes/AudioStreamPlaylist.xml
- [S13] `modules/interactive_music/doc_classes/AudioStreamSynchronized.xml`: https://github.com/godotengine/godot/blob/4.8-stable/modules/interactive_music/doc_classes/AudioStreamSynchronized.xml
- [S14] `modules/interactive_music/doc_classes/AudioStreamInteractive.xml`: https://github.com/godotengine/godot/blob/4.8-stable/modules/interactive_music/doc_classes/AudioStreamInteractive.xml
- [S15] `doc/classes/AudioEffectCompressor.xml`: https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/AudioEffectCompressor.xml
- [S16] `doc/classes/AudioEffectHardLimiter.xml` (and `AudioEffectLimiter.xml`, deprecated): https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/AudioEffectHardLimiter.xml
- [S17] `doc/classes/AudioStreamPlayer3D.xml`: https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/AudioStreamPlayer3D.xml
- [S18] `scene/3d/audio_stream_player_3d.cpp` (`_calc_output_vol_stereo`): https://github.com/godotengine/godot/blob/4.8-stable/scene/3d/audio_stream_player_3d.cpp
- [S19] `doc/classes/AudioServer.xml` and `servers/audio/audio_server.cpp`: https://github.com/godotengine/godot/blob/4.8-stable/servers/audio/audio_server.cpp
- [S20] `modules/vorbis/doc_classes/AudioStreamOggVorbis.xml`: https://github.com/godotengine/godot/blob/4.8-stable/modules/vorbis/doc_classes/AudioStreamOggVorbis.xml
- [S21] `scene/audio/audio_stream_player_internal.cpp`: https://github.com/godotengine/godot/blob/4.8-stable/scene/audio/audio_stream_player_internal.cpp
- [S16b] `doc/classes/Tween.xml` (`set_ignore_time_scale`): https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/Tween.xml
- [S23] `doc/classes/AudioStreamWAV.xml` (no `bpm` member): https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/AudioStreamWAV.xml

**Standards, talks and craft**

- [S24] ITU-R BS.1770 loudness and true peak, as summarised in EBU R 128 v5.0: https://tech-qual.ebu.ch/files/live/sites/tech/files/shared/r/r128v5_0.pdf (not reread for this report; used for definitions; pyloudnorm implements BS.1770)
- [S25] ITU-R BT.1359-1, relative timing of sound and vision: https://www.itu.int/dms_pubrec/itu-r/rec/bt/R-REC-BT.1359-1-199811-I!!PDF-E.pdf (verified, stored copy)
- [S26] Walter Murch, "Dense Clarity – Clear Density": https://rompus-public.pages.dev/portfolio/dense_clarity_by_walter_murch.pdf (verified, stored copy)
- [S27] Audiokinetic, "Overwatch – Game Audio Using Wwise (part 1/2)": https://blog.audiokinetic.com/overwatch-game-audio-using-wwise-1/ (reported)
- [S28] Khris Brown, "Audio Bootcamp XVI: Fighting Legos: Audio Choreography for Battle Design", GDC 2017: https://gdcvault.com/play/1024396/Audio-Bootcamp-XVI-Fighting-Legos (abstract only, reported)
- [S29] Mike Niederquell, "The Sound Design for God of War", GDC 2019, on GDC Vault (abstract seen in search, reported; URL not kept)
- [S30] IESD / Game Audio Network Guild, Mix Reference Levels v03.02 (2015-03-11): https://www.audiogang.org/?p=458 (verified)
- [S31] Audiokinetic, "Mastering a Game with Wwise, Part 1": https://audiokinetic.com/en/mastering-a-game-with-wwise-part1 (verified)
- [S32] Flux, loudness metering doc (quotes Sony R001): https://doc.flux.audio/mira/Metering_Loudness.html (reported)
- [S33] Game Developer, "Horizontal resequencing and dynamic transitions" (GDC 2021 series): https://www.gamedeveloper.com/audio/horizontal-resequencing-and-dynamic-transitions-for-game-music-composers-from-spyder-to-sackboy-gdc-2021- (reported, for the terms)
- [S53] designingsound.org, "Video games and loudness standards: interview with Sony's Garry Taylor" (2012): https://designingsound.org/2012/07/30/video-games-and-loudness-standards-interview-with-sonys-garry-taylor/ (verified)

**Libraries and licences**

- [S34] Kenney Music Jingles, Godot Asset Library (CC0, 2023-04-21): https://godotengine.org/asset-library/asset/1839 (verified)
- [S35] Kenney RPG Audio: https://kenney.nl/assets/rpg-audio (reported: seen in search results; kenney.nl refuses automated reading, so I did not open it)
- [S36] Kenney Voiceover Pack: Fighter (CC0): https://opengameart.org/content/voiceover-pack-fighter-40-taunts and https://godotengine.org/asset-library/asset/1836 (verified)
- [S37] Sonniss GameAudioGDC licence and bundles: https://sonniss.com/gameaudiogdc (verified)
- [S38] Bedroom Producers Blog, Sonniss GDC 2026 bundle: https://bedroomproducersblog.com/2026/03/16/sonniss-gdc-2026-bundle/ (reported)
- [S39] Freesound licences: https://freesound.org/help/faq/ (verified)
- [S40] OpenGameArt, "Fast Fight / Battle Music (looped)": https://opengameart.org/content/fast-fight-battle-music-looped (reported, stored copy)
- [S41] Pixabay Content License: https://pixabay.com/service/license-summary/ (verified)
- [S42] Incompetech licences: https://incompetech.com/music/royalty-free/licenses/ (verified)

**AI tools**

- [S44] Suno Terms of Service (revised 2026-08-10, effective 2026-09-03): https://suno.com/terms-september-2026 (verified)
- [S45] Suno pricing: https://suno.com/pricing (verified)
- [S46] Udio help, "Changes associated with the Universal Music Group (UMG) partnership": https://help.udio.com/en/articles/12683565-changes-associated-with-the-universal-music-group-umg-partnership (verified)
- [S47] Digital Music News, Udio downloads resumed for 48 hours: https://www.digitalmusicnews.com/2025/10/31/udio-umg-deal-downloads-resumed-48-hours/ (reported)
- [S48] ElevenLabs, "Can I publish the content I generate on the platform?": https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform (verified)
- [S49] ElevenLabs, Eleven Music terms: https://elevenlabs.io/eleven-music-model-specific-terms (reported, not read in full)
- [S50] The Decoder, Stable Audio 3.0 launch (2026-05-20): https://the-decoder.com/stability-ai-launches-stable-audio-3-0-with-up-to-six-minute-tracks-and-open-weights/ (reported)
- [S51] Stability AI, "Meet Stable Audio 3": https://stability.ai/news-updates/meet-stable-audio-3-the-model-family-built-for-artistic-experimentation-with-open-weight-models (reported)
- [S52] Stability AI licence page (Community License): https://stability.ai/license (verified)

## Self-review

- **Omissions I know of:** I did not listen to any sound, did not analyse the battle loop's tempo, did not measure the real game's mix end to end, and did not check FMOD/Wwise-for-Godot licences or ElevenLabs prices. The Sonniss 2026 size and the Suno free-download conflict are reported only.
- **Weakest claims:** per-tier layer counts, lengths and dB steps (1.3), the −20 LUFS target (5.2) and the state plan (4.3) are judgement. They are marked **guess** and each says what it rests on.
- **Could be outdated fast:** AI tool terms and prices (Suno revised its terms in 2026; Udio changed overnight in 2025).
- **Missed opportunity, noted for later:** `AudioStreamRandomizer` could replace the custom variant code, but the custom code works and is content-driven, so I do not recommend the switch now.
