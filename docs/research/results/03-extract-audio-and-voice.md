# 03. Getting each character's sounds, voice lines and music out of HSR, ready to use in Godot

> **Read this first**
> **Answer:** stop guessing event names. The game's own battle configs, published as plain JSON in the public TurnBasedGameData repo, list every sound and voice event each move fires and the exact moment in the animation. Feed those names to our existing resolver, add bank parsing with wwiser so random, layer and pitch settings survive, then convert with vgmstream r2168.
> **Confidence:** high for the names, timings, tools and Godot 4.8 side (read in the data or run here). Medium until the resolver runs on your real voice and music packs, which I could not reach.
> **Next step:** run `move_sound_plan.py` (Appendix A) on Welt, then add `VoBanks*.pck` to `resolve_event.py` and pull Welt's English battle voice (about 2 hours).

Research for brief [`03-extract-audio-and-voice.md`](../03-extract-audio-and-voice.md). Written 2026-12-14 against repo `main` at `22daed5`, Godot 4.8-stable (`6b1d9928d`, run headless here), vgmstream r2168, wwiser v20260808 (master `9412b38`), TurnBasedGameData `957e082a` (HSR 4.7, 2026-12-01). Every claim carries a mark and a source number from the list at the end:

- **verified**: I read it in the primary source (code, data, engine docs) or ran it myself.
- **reported**: a secondary source says so, or a primary source says it but I could not run it.
- **guess**: my judgement, with the reason given.

Nothing in the game code or content was changed. All tests ran in a scratch folder outside the repo (`/tmp/scr` in a Linux sandbox, Python 3.13, Godot 4.8-stable Linux build). No game files were available to me, so every test used made-up sounds or the public config files. No extracted game audio was added to the repo.

---

## Words used here

- **Wwise**: the sound engine HSR uses (by Audiokinetic). The game never plays a file directly. It posts an **event** and Wwise decides what to play.
- **Event**: a named trigger such as `Ev_sfx_avatar_atk_cast_welt`. Its id is the FNV-1 32-bit hash of the lowercase name [S3, verified], so a name can be tested against the banks without knowing it in advance.
- **Bank (`.bnk`)**: a file holding events, the sound graph behind them, and small sounds embedded inside. The graph section is called **HIRC**.
- **Pack (`.pck`)**: a Wwise container (AKPK) that holds many banks and loose sounds. HSR ships `Banks*`, `Streamed*`, `Music*`, `External*` and, per language, `VoBanks*` packs [R2, verified].
- **`.wem`**: one encoded sound (here mostly Wwise Vorbis). **vgmstream** turns it into `.wav`.
- **Containers** (inside HIRC): **random** (pick one child each time, optionally avoid repeats), **sequence** (play children in order, one per trigger), **layer/blend** (play several children together), **switch** (pick a child by a game value, such as surface type). Wwise stores **randomizers** on volume, pitch (in cents, 100 cents = 1 semitone) and delay as min and max values [S2, verified in the parser].
- **External source**: a sound the game picks by a 64-bit id at runtime. HSR uses these for story and profile voice.
- **State / state group**: a global value such as `StateGroup_Combat = State_Combat_Boss`. Wwise music follows it.
- **TXTP**: a small text file vgmstream reads to play several `.wem` as one song or one event (layers, segments, loops).
- **Normalized time**: a moment in an animation as a fraction of its length, 0.0 to 1.0. HSR's configs store sound timing this way.
- **Config JSON / TurnBasedGameData**: HSR's design data (skills, animation events, voice tables) as exported and published by the datamining project Dimbreath/TurnBasedGameData on GitLab [S1].

---

## What is already solved, and what the brief gets slightly wrong

1. **The repo already extracts Welt's effect sounds.** `tools/hsr_audio/resolve_event.py` walks event, action, container, sound and media across all `Banks*.pck` and `Streamed*.pck`, and 36 Welt wavs sit in `assets/audio/welt/sfx/` [R2, R3, verified]. The brief's item 1 (tools and commands) is half answered by our own doc. What is new below is where the names and timings come from, and how to keep the container settings.
2. **"The skill logic is encrypted, so names must be guessed" is no longer true for us.** Our doc says the main attack names "are not in anything we can read" and were guessed by pattern [R2, verified]. The same data is public: `Avatar_Welt_00_Audio_AnimEvent.json` names every sound and voice event per animation state with its normalized time, and `Avatar_Welt_00_Ability.json` names the hit sound played when damage lands [S1, verified]. Finding 2.
3. **Pattern guessing will fail for every newer character.** Mydei's sound events are `Ev_sfx_avatar_Mydeimos_Skill01`, `..._Skill21` and so on, one per animation state, while his voice events use `mydei` [S1, verified]. Archer follows the same new scheme. Welt's `atk_cast_hit` style does not carry over. Finding 2.
4. **The game side already handles variants, layers, pitch, volume, buses and ducking.** The brief says flattening "loses randomisation and layering". `AudioEntry` has `variants` (random, never the same file twice in a row), `layers`, `pitch_random`, `volume_random_db`, `cooldown`, `bus` and `duck_seconds`, and `AudioHub` makes Music, SFX and UI buses and crossfades music between two players [R4, R5, verified]. So nothing is lost on the Godot side. **What is lost is in extraction**: the resolver scans container bodies for known ids and returns every reachable `.wem` as `_01`, `_02`, ... with no record of whether they were random choices, a sequence or layers, and no pitch or volume ranges [R3, verified]. Our `audio.tres` then treats all of them as random variants, for example nine `welt_ult_hit` variants [R6, verified]. Some of those may really be layers or a sequence that should play together or in order (**guess**: nine variants for one hit is unusual for a random container; I cannot check without the banks). Finding 3 fixes this at the source.
5. **Music exists in the repo, just not HSR's.** Two CC0 tracks (`battle_fight_looped.ogg`, `menu_grasslands.ogg`) are wired into `audio.tres` [R6, verified].
6. **The 2 missing ultimate sources** (179163742, 839856154) are not explained by anything I could check. **Guess**: they sit in a pack the resolver does not read (`Banks_Add`, `Extra.pck` or a newer patch pack), since the game config lists `Banks_Add`, `VoBanks_Add` and `External_Add` as extra pack names [S1 `AudioConfig.json`, verified] and the resolver only globs `Banks*.pck` and `Streamed*.pck` from one folder [R3, verified].
7. **Heads-up, not part of this brief:** the 36 HSR wavs (and the HSR models and textures) are committed to this public repo while `docs/assets.md` marks them "local learning use only, not for distribution" [R7, verified]. Result 02's licensing section covers the terms. You may want them in a private repo or ignored by git.

---

## Findings

### 1. Tools, versions and commands (brief item 1)

| Tool | Version checked | What it does for us | Status |
|---|---|---|---|
| vgmstream-cli | r2168 (newest tag; Linux binary dated 2026-10-25) [S4] | `.wem`, `.bnk` (embedded sounds as subsongs) and `.txtp` to `.wav` | **verified**: ran here on Linux |
| wwiser | v20260808 (newest tag), master `9412b38` 2026-12-09 [S2] | Parses banks into XML, makes TXTP per event, applies a name list | **verified**: CLI runs on Python 3.13; parser supports bank version 135 = Wwise 2019.2, which is HSR's [S2 `wdefs.py`, R2] |
| wwiser-utils | master `33339f6` [S5] | Name lists, including `Honkai - Star Rail (PC).txt` | **verified**: file read |
| Our `tools/hsr_audio/` | repo `22daed5` [R3] | Reads `.pck` directly, resolves names to `.wem` | **verified**: code read; owner's run on 2026-12-13 per R2 |
| AnimeWwise | master `deba689` 2026-10-23, map `hkrpg 4.6` [S6] | GUI that extracts whole packs and restores paths for external (story) voice | **verified**: code and map read; GUI not run |

- **WSL or Windows?** Everything here is Python plus one native binary. vgmstream ships `vgmstream-linux.zip` and `vgmstream-win64.zip` for r2168 [S4, verified: both URLs answer]. The Linux build ran here, and our own doc records it running in your WSL against `/mnt/e/...` [R2, verified]. Keep WSL2 for the tools and Windows `Godot.exe` for the game, as the brief prefers. One practical point: reading the 6.8 GB of packs across `/mnt/e` is slower than native Windows, but our resolver reads packs in place and indexes in about 90 s [R2, reported].
- **wwiser does not open `.pck`.** Its docs say to unpack first [S2 `WWISER.md` "PCK", verified]. Our `extract_pck.py <pack> <out> b` already writes the banks [R2, verified].

Exact commands (paths as in your doc R2; `$T` is your scratch folder):

```bash
# banks out of the packs (only the ones you need; see finding 3)
python3 -I tools/hsr_audio/extract_pck.py "$G/StreamingAssets/Audio/AudioPackage/Windows/Banks0.pck" "$T/banks0" b 0
# bank structure as XML, with HSR names applied
python3 wwiser.py "$T/banks0"/*.bnk -nl "Honkai - Star Rail (PC).txt" -d xml
# one TXTP per event (random parts are marked {r}; see limits below)
python3 wwiser.py "$T/banks0"/*.bnk -g -gw "$T/wem"
# render
vgmstream-cli -o "?n.wav" "$T/txtp/Ev_sfx_avatar_atk_cast_welt.txtp"
# music: keep loop points inside the wav instead of rendering two loops plus fade
vgmstream-cli -L -o "?n.wav" song.txtp
```

Flags: `-d xml` dump, `-g` make TXTP, `-gw` folder of `.wem`, `-nl` name list [S2 CLI help, verified]. vgmstream `-L` "append a smpl chunk and create a looping wav", `-i` ignore loops, `-l`/`-f` loop count and fade [S4 CLI help, verified].

**What I tested (scratch, made-up sounds):** three 0.5 s PCM `.wem` files read by vgmstream r2168 as "Audiokinetic Wwise RIFF header"; a TXTP random group `-R3>2` rendered one fixed pick; a layer group `-L2` with the second file padded `#p 0.25` gave 0.75 s but 2 channels, and `#@layer-v` mixed it back to mono [S4 `TXTP.md`, verified]. A looping wav: vgmstream `-L` kept loop 8000 to 32000 samples, and Godot 4.8's `AudioStreamWAV.load_from_file` read it as loop mode Forward with the same points [verified]. So looping music can come out as `.wav` and loop in Godot with no hand edits.

**Limits that matter (all verified in [S2 `WWISER.md` "Missing features"]):** TXTP plays a pre-selected random pick, simulates no pitch or effects, does no real-time switch transitions, and plays every probability-weighted action. So TXTP is right for **listening and rendering each source once**, and wrong as the record of **how** to play them. That record must come from the XML dump (finding 3).

### 2. Mapping each move to its events, with timing (brief item 2)

**The answer to "can effect prefabs or animation clips tell which event fires when?" is: the animation event configs do, exactly.** Each character's config lists six animation-event files: Designer, DesignerBaked, Effect, **Audio**, plus two common ones [S1 `Avatar_Welt_00_Config.json`, verified]. Three of them give us everything:

| File (TurnBasedGameData) | What it holds |
|---|---|
| `Config/ConfigAnimEvents/Avatar/Audio/Avatar_<Name>_Audio_AnimEvent.json` | Per animation state: normalized time, `TriggerSoundInAnim` with `SoundName` (sound and voice events) |
| `Config/ConfigAbility/Avatar/Avatar_<Name>_Ability.json` | Skill logic: `WaitAnimState` with `NormalizedTimeEnd`, then `DamageByAttackProperty`, sometimes with `SpecialHitSoundEvent` |
| `Config/ConfigAnimEvents/Avatar/Effect/Avatar_<Name>_Effect_AnimEvent.json` | Per state: normalized time, `TriggerEffect` with the effect prefab path (some prefabs carry their own sound, `MonoEffectPluginAudio`, which our dump already reads) |

All three **verified** by reading the files for Welt, Mydei and Archer [S1].

Welt, from these files (normalized time, then seconds using the clip lengths in our imported library `welt_imported.res`, read with Godot 4.8 headless):

| State (our clip) | Time | Event | From |
|---|---|---|---|
| Skill01 (`Ani_Skill01`, 2.50 s) | 0.000 | `Ev_sfx_avatar_atk_cast_welt` | anim |
| | 0.132 (0.33 s) | `Ev_vo_avatar_atk_cast_welt` | anim |
| | 0.529 (1.32 s) | `Ev_sfx_avatar_atk_cast_hit_welt` | damage |
| Skill02 (`Ani_Skill02`, 3.43 s) | 0.000 | `Ev_sfx_avatar_skill_cast_welt` | anim |
| | 0.050 (0.17 s) | `Ev_vo_avatar_skill_cast_welt` | anim |
| | 0.302, 0.323, then bounces at 0.358, 0.439, 0.507 | `Ev_sfx_avatar_skill_cast_hit_welt` | damage |
| Skill03 (ultimate) | 0.000 / 0.002 | `Ev_sfx_avatar_ultra_skill_cast_welt` / `Ev_vo_avatar_ultra_skill_cast_welt` | anim |
| | 0.102, 0.911 | hits with no own sound (the hit sound rides on effect prefabs, R2) | damage |
| Skill01_Ready | 0.0 | `Ev_sfx_avatar_turn_begin_welt` | anim |
| Skill01toSkill02 | 0.0 | `Ev_sfx_avatar_skill_select_welt` | anim |
| Hit_H / Die | 0.0 | `Ev_vo_avatar_hit_heavy_welt`, `Ev_sfx/vo_avatar_die_welt` | anim |

Events and normalized times: **verified** [S1]. Seconds: **guess-level conversion**, because a Unity animator state can play at a speed other than 1 and our clips were resampled at import. Cross-check against our hand-set hit marks in `content/clip_marks/welt.tres` [R8, verified]: Skill02 1.04 s and 1.11 s vs marks 0.967 and 1.1; Ani_Skill03 second hit 1.37 s vs mark 1.35; Skill01 1.32 s vs mark 1.067, which disagrees by 0.25 s. So use the normalized times as the starting point and confirm by eye in one replay.

Four events above are **new to us**: the turn-begin and skill-select sounds, and all voice events. `turn_begin` and `skill_select` were also absent from our guessed list [R2].

**Newer characters work differently (verified [S1]):** Mydei and Archer fire one sound event per animation state at about t = 0.001 (`Ev_sfx_avatar_Mydeimos_Skill22`, `Ev_sfx_avatar_Archer_Skill02_C02`, ...) and their damage steps carry no hit sound field. Archer's ability file has 17 `"TriggerHitSound": true` flags instead. **Guess**: the whole move's sound, hits included, is baked into one event whose actions carry delays, plus a generic hit sound by damage type. The wwiser dump will show the delays (finding 3). Some newer field names are obfuscated (for example `LAJIKDENEOO`), so the ability walk is less reliable for them; the audio and effect files are not obfuscated.

Prototype `move_sound_plan.py` (Appendix A) merges the three files into one timeline per state. Output counts: Welt 11 states, 47 entries; Mydei 14 states, 99 entries; Archer 16 states, 88 entries [verified, run here].

**Fallback name list.** wwiser-utils' HSR list has 61,272 names plus 131,894 externals, last changed 2024-02-24 (about HSR 2.0) [S5, verified]. It has 111 Welt names, including names that the configs above do not reach (`foley_*`, `idleshow_*`, `skill_maze_open/close`) and none for Mydei or Archer. Use it for older characters' extras, never as the main source.

### 3. Keeping random, layers, pitch and volume, then playing them in Godot 4.8 (brief item 3)

**Where the data is.** wwiser's parser reads, for random/sequence containers, `eMode` (Random or Sequence), `eRandomMode` (Normal or Shuffle), `wAvoidRepeatCount`, loop count and per-child weights; for every object, the ranged property bundle (min and max for Volume, Pitch, delay and others); and layer containers separately [S2 `wparser.py` L1510-1560, L2063, L148-165; `wdefs.py` AkContainerMode and AkRandomMode, verified by reading the code]. So `-d xml` on the right banks gives every number we need. Not run on a real HSR bank here (no game files); our resolver already walks the same objects on your banks [R3].

**How it maps to what we have (Godot 4.8, verified by running a headless script on 4.8-stable and by the 4.8 class reference [S7]):**

| Wwise | Our `AudioEntry` today [R4] | Godot 4.8 built-in alternative |
|---|---|---|
| Random container, avoid repeat ≥1 | `path` + `variants` (already never repeats the last file) | `AudioStreamRandomizer`, `PLAYBACK_RANDOM_NO_REPEATS`; weights via `add_stream(index, stream, weight)` |
| Random, Shuffle mode | close enough with `variants` | no exact shuffle-bag in 4.8 (modes are RANDOM_NO_REPEATS, RANDOM, SEQUENTIAL) |
| Sequence container (one child per trigger) | not supported | `AudioStreamRandomizer` with `PLAYBACK_SEQUENTIAL` |
| Layer container | `layers` (other entry keys) | `AudioStreamSynchronized` (sub-streams start together; per-stream volume) |
| Pitch randomizer (cents, min/max) | `pitch_random` = ± fraction of pitch scale, max 0.5 | `random_pitch_semitones` (= cents / 100), symmetric |
| Volume randomizer (dB, min/max) | `volume_random_db` (only lowers) | `random_volume_offset_db` (± around 0) |
| Delay on a play action | none; use the move timeline | none built in; schedule from the move timeline |
| Bus routing | `bus` (SFX, UI, Music) | `AudioServer` buses |

Godot facts here, all **verified** on 4.8-stable: the four classes exist; `AudioStreamRandomizer` has `playback_mode`, `random_pitch`, `random_pitch_semitones`, `random_volume_offset_db`, `streams`; a randomizer with three generated tones saved as a `.tres` and instanced a playback; `AudioStreamSynchronized` up to 32 streams with per-stream volume; `AudioStreamPlaylist` up to 64 streams with `shuffle`, `loop`, `fade_time`.

**Recommendation for item 3:** keep `AudioEntry` and generate it from the dump. Random becomes `variants`, layers become `layers`, pitch cents become `pitch_random = 2^(max_cents/1200) - 1`, volume dB becomes `volume_random_db`. Add one small field only if the dump shows real sequence containers in battle sounds (**guess**: rare for hits; seen more in footsteps and music). This keeps one system, one file format and the existing cooldown and ducking.

### 4. Voice lines per character and language (brief item 4)

**Where they live.** `Persistent/Audio/AudioPackage/Windows/English/` and `Japanese/` hold `VoBanks*.pck` and `External*.pck`, 6.8 and 7.2 GB [R2, verified]. The game config names the voice packs `VoBanks` and `VoBanks_Add` [S1 `AudioConfig.json`, verified].

**Two kinds of voice, two routes:**

1. **Battle voice is event-based.** Welt's battle lines are posted as events from animations (`Ev_vo_avatar_atk_cast_welt`, finding 2). The voice table `VoiceAtlas.json` has 60 rows for Welt (AvatarID 1004), 26 marked `IsBattleVoice`, each with an `AudioEvent` such as `Ev_archive_vo_avatar_turn_begin_welt_01`, `..._skill_cast_welt_02`, `..._hit_light_welt_01`, `..._ultra_skill_select_welt`, `..._battle_victory_maze_welt` [S1, verified]. **Guess**: the `Ev_archive_vo_*_NN` events are the profile menu's "play this line" events, one per line, so they give each line separately, while `Ev_vo_avatar_*` is the in-battle random pick across them. Of AnimeWwise's 213,518 mapped voice files, only 12 are battle `voice\vo\avatar` paths [S6 map, verified], which fits battle voice being in banks, not externals. Route: add the language folder and `VoBanks*.pck` to the resolver's globs (it reads only two pack types today; see "What is already solved", item 6).
2. **Profile and story voice is external.** VoiceAtlas rows with `AudioID` (71004001 to 71004021 for Welt) map through `VoiceConfig.json` (92,131 rows) to paths like `archive_welt_N` [S1, verified]. Those are the 64-bit external ids that AnimeWwise's map turns back into names [S6, verified]. Route: AnimeWwise, or compute the id the same way and read `External*.pck` with our `akpk.py`.

**Text for each line:** `VoiceTitle` and `Voice_M` are text hashes into `TextMap/TextMapEN.json` (and JP, CHS, KR and others) in the same repo [S1, verified the files exist; lookup not run]. That gives filenames like `welt_turn_begin_01 "..."` and subtitles.

**Language:** each language is a separate folder with the same event names [R2, S1, reported from layout]. Export one folder per language, `assets/audio/<char>/vo/<lang>/`, and pick the folder from a game setting.

**How a turn-based game uses them (from HSR's own data, verified [S1]):** a line on turn start, on choosing the skill and on choosing the ultimate (select), on each cast, on light and heavy hits taken, on death, revive, healing, being at an advantage or under high threat, after idling (`waiting`), and on victory. `AudioConfig` sets `LightHitVODelayTime` 0.1 and has events to mute battle voice and to duck music. In our game: put voice on its own **VO bus**, give voice entries a cooldown (the hub already has one) so rapid hits don't stack lines, and duck music under casts with `duck_seconds` [R4]. **Guess**: `hit_light` is posted by code, not an animation, since it appears in VoiceAtlas but in no animation event.

### 5. Music: where it is, extracting it, adaptive music in Godot (brief item 5)

**Where:** `StreamingAssets/Audio/AudioPackage/Windows/Music*.pck`, 32 packs [R2, verified listing]. Not opened by anyone yet.

**How HSR drives it (verified [S1]):** one global event `Ev_global_set_bgm_state` plus states. `AudioConfig` names the combat state group `StateGroup_Combat`, a speed group `State_Battle_Speed` (Normal_Speed, Double_Speed), `Ev_Global_Combat_Begin` at battle start, and dozens of menu states. `BattleBGM.json` lists 208 battle music states (`State_Combat_Silence`, boss phases and so on); `BattleBGMConfig.json` gives priorities (80 for an ultimate music state such as `State_Combat_ZhiGengNiao_UltraSkill`, 100 for bosses). The name list adds `StateGroup_Combat_ultra_skill` [S5, verified]. So HSR battle music is a **music switch container keyed by state**, with a separate ultimate state for some characters only. Welt has no music state of his own (none in these files, verified by search).

**Extracting:** unpack the music banks from `Music*.pck` with `extract_pck.py b`, then `wwiser -g` with the name list. wwiser makes one TXTP per state combination ("auto parameters") [S2, verified in docs], and `vgmstream-cli -L` writes each as a looping wav that Godot 4.8 loops natively (tested, finding 1). Not run on real music packs (**reported** route).

**Adaptive music in Godot 4.8 (verified [S7] and run):** `AudioStreamInteractive` holds named clips plus a transition table (from: immediate, next beat, next bar, end; to: same position or start; fade: in, out, cross, automatic), switched with `switch_to_clip_by_name` on its playback. `AudioStreamSynchronized` plays stems in sync for intensity layers. Our `AudioHub` already crossfades two music players [R5]. Brief 21 owns the music design; for this brief the point is: HSR's state model maps one-to-one onto `AudioStreamInteractive` clips (normal, boss, ultimate sting, victory), and HSR's own music must stay local, like the rest.

### 6. One command for a new character's full sound set (brief item 6)

`tools/hsr_audio/export_character.py <AvatarName> --lang English` (to be written; plan in the Recommendation). Inputs: the game folder (already in `tools/hsr_audio`), and a pinned TurnBasedGameData commit. Output, outside the repo or in a git-ignored folder:

```
<out>/<char>/sfx/<event>_NN.wav
<out>/<char>/vo/<lang>/<event>_NN.wav
<out>/<char>/manifest.json   # per event: kind (random/sequence/layer), files, weights, avoid-repeat, pitch and volume ranges, delays
<out>/<char>/timeline.json   # per state: normalized time and seconds, event, source (anim/damage/effect)
<out>/<char>/suggested_audio_entries.tres  # AudioEntry list for content/audio, and the skin's move_swing/move_hit table
```

---

## Licensing and terms

Same position as result 02, which read the HoYoPlay terms and the HSR fan creations guide [result 02, S12 and S13 there, reported here]: game audio from your own install is for local learning; it must not be redistributed. TurnBasedGameData is data about the game, not audio; using its names and timings to find files on your own disk adds no new assets. Tool licences: vgmstream uses an ISC-style permissive licence (`COPYING`) [S4, verified]; AnimeWwise is CC BY-NC-SA 4.0 [S6, verified], fine for private use, not for selling a tool built on it; I found no licence file in wwiser's repo [S2, verified absence], so use it as a tool, don't copy its code into ours.

---

## Options

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| A. Keep guessing names + effect dumps (today) | Works for Welt-era characters | Free; ~1 session per character | Misses voice, turn-begin and select sounds; fails for Mydei and Archer naming; no timing; container kinds lost |
| **B. Config JSON (TurnBasedGameData) for names and timing + our resolver extended to VoBanks/Add packs + vgmstream** | Every move's sfx and voice event with its animation time, for any character | Free; ~1 day to build | Depends on a third-party datamine staying online and matching your game version; some newer fields obfuscated |
| C. B plus wwiser XML dump for structure | Random vs sequence vs layer, avoid-repeat, weights, pitch and volume ranges, action delays, all as data | Free; +½ day | wwiser's TXTP is not a player; the XML needs our own small converter |
| D. AnimeWwise GUI | Bulk extract with real paths for external (story, profile) voice | Free (CC BY-NC-SA) | GUI only; battle voice and sfx come out as numbers; map lags the game (4.6) |
| E. wwnames community list only | Many names, no timing | Free | Stale since 2024 (HSR 2.0); no new characters |
| F. Run Wwise itself in Godot (wwise-godot-integration) | Exact Wwise behaviour | Indie licence free up to $250k budget, Pro $8,000 first platform [S8, reported] | You would author your own Wwise project; HSR's built banks are not a supported input (**guess**); big new dependency. Not needed. |

---

## Recommendation

**B + C.** Take names and timings from the game's own battle configs, resolve and convert with our resolver plus vgmstream, and read container settings from a wwiser XML dump to write `AudioEntry` data. Keep playback in our existing `AudioHub`.

Why: it is the only option that gives **which sound, at what moment, played how**, for old and new characters alike, at no cost, and it reuses tools that already work on your machine. Guessing (A, E) cannot reach new characters, and TXTP alone (wwiser's player side) drops the random and pitch behaviour the brief wants to keep.

**What to try first (about 2 hours):**
1. Run Appendix A on Welt's three JSON files and compare the times with one replay of Ani_Skill01 (the 0.25 s disagreement).
2. In `resolve_event.py`, add `VoBanks*.pck`, `*_Add.pck` and the `Persistent/.../English` folder to the globs, then resolve `Ev_vo_avatar_atk_cast_welt`, `Ev_vo_avatar_turn_begin_welt`, `Ev_sfx_avatar_turn_begin_welt`, `Ev_sfx_avatar_skill_select_welt`, and retry the two missing ultimate sources.

**Then (about 1 to 1½ days):**
3. `extract_pck.py b` only the banks that hold the resolved events (the resolver's index knows which), run `wwiser -d xml` on them, and write a ~150-line converter from XML to `manifest.json` (kinds, weights, avoid-repeat, pitch and volume ranges, delays).
4. Wrap steps 1 to 3 plus vgmstream into `export_character.py` (finding 6) and regenerate Welt. Check whether `welt_ult_hit`'s nine files are really random variants.
5. Run it on Mydei and Archer to prove the new naming scheme end to end.

Music (state-driven, `Music*.pck`) and profile voice (externals) come after, and only if brief 21 wants HSR music for local testing.

---

## Self-review: gaps and limits

- **No game files here.** Real bank parsing, VoBanks, Music packs and the two missing ultimate sources are untested. All claims about where voice and music live rest on your doc's listing [R2] and the game config [S1].
- **Version match.** TurnBasedGameData is HSR 4.7 (2026-12-01). If your install is another version, event names for older characters are very likely the same, but check one character against the banks before trusting a batch (cheap: the resolver reports misses).
- **Seconds from normalized time** assume animator speed 1 and our resampled clips; one of three Welt checks is off by 0.25 s.
- **New characters' baked events**: that hits are inside one event with delays is a guess until the dump of one Mydei event is read.
- **Datamine availability:** a third party publishes it; if it disappears, the same JSON exists inside the game's DesignData but is encrypted [R2]. Pin a commit and keep a local copy of the few files per character.
- **Not checked:** the wwise-godot-integration release against Godot 4.8; Wwise prices come from a stored copy of the pricing page.
- **Missed opportunity noted for later:** TextMap gives each voice line's text; it could drive subtitles in battle.

---

## Appendix A: `move_sound_plan.py` (prototype, run on Welt, Mydei and Archer)

```python
"""Prototype: list every sound event a character's battle animations fire, with the time inside the animation.
Reads three TurnBasedGameData JSON files (data only, no game files):
  <Audio_AnimEvent.json> <Ability.json> <Effect_AnimEvent.json>
Prints JSON: {state: [{"t": normalized 0..1, "event": name, "from": source}]}.
Usage: python3 -I move_sound_plan.py AUDIO ABILITY EFFECT"""
import json, sys

def load(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)

plan = {}
def add(state, t, ev, src):
    plan.setdefault(state, []).append({"t": round(t or 0.0, 4), "event": ev, "from": src})

# 1. sounds and voice lines that animations fire directly
for s in load(sys.argv[1])["AnimatorStateEvents"]:
    for e in s["EventList"]:
        if e.get("SoundName"):
            add(s["AnimatorStateName"], s.get("NormalizedTime", 0.0), e["SoundName"], "anim")

# 2. hit sounds that the skill logic plays when damage lands (older characters only)
def t_of(task):
    v = task.get("NormalizedTimeEnd") or task.get("NormalizedTimeStart") or {}
    return (v.get("FixedValue") or {}).get("Value")
def walk(node, st):
    if isinstance(node, list):
        for x in node: walk(x, st)
        return
    if not isinstance(node, dict): return
    ty = node.get("$type", "").split(".")[-1]
    if ty == "WaitAnimState":
        st["anim"], st["t"] = node.get("AnimStateName"), t_of(node)
    elif ty == "TriggerAnimState":
        st["anim"], st["t"] = node.get("AnimStateName"), 0.0
    if ty == "DamageByAttackProperty":
        snd = node.get("SpecialHitSoundEvent")
        add(st["anim"] or "?", st["t"], snd or "(hit, no own sound)", "damage")
    for k, v in node.items():
        if k in ("NormalizedTimeEnd", "NormalizedTimeStart", "TargetType"): continue
        if isinstance(v, (list, dict)): walk(v, st)
for ab in load(sys.argv[2])["AbilityList"]:
    for key in ("OnStart", "OnAdd"):
        walk(ab.get(key) or [], {"anim": None, "t": None})

# 3. effect prefabs, which may carry their own sound (MonoEffectPluginAudio, read from the prefab itself)
for s in load(sys.argv[3])["AnimatorStateEvents"]:
    for e in s["EventList"]:
        if e.get("$type", "").endswith("TriggerEffect") and e.get("EffectPath"):
            add(s["AnimatorStateName"], s.get("NormalizedTime", 0.0), e["EffectPath"].split("/")[-1], "effect")

for k in plan: plan[k].sort(key=lambda x: x["t"])
json.dump(plan, sys.stdout, indent=1)
```

Get the inputs from `https://gitlab.com/Dimbreath/turnbasedgamedata/-/raw/<commit>/<path>` with the paths in finding 2. Seconds = `t` × clip length; our clip lengths can be printed with Godot headless from `assets/characters/<char>/<char>_imported.res`.

## Appendix B: Godot 4.8 check script (run headless, abridged)

```gdscript
extends SceneTree
func _init():
	print(Engine.get_version_info().string)  # 4.8-stable (official)
	var r := AudioStreamRandomizer.new()
	# ...three generated AudioStreamWAV tones added with r.add_stream(-1, w, 1.0)
	r.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	r.random_pitch = 1.1
	r.random_volume_offset_db = 2.0
	var inter := AudioStreamInteractive.new()
	inter.clip_count = 2
	inter.set_clip_name(0, "calm"); inter.set_clip_name(1, "boss")
	inter.add_transition(0, 1, AudioStreamInteractive.TRANSITION_FROM_TIME_NEXT_BAR,
		AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_CROSS, 1.0)
	print(inter.has_transition(0, 1))  # true
	quit()
```

---

## Sources

All read or run 2026-12-14 unless noted.

**Game data**

- **S1** Dimbreath, TurnBasedGameData (HSR data export), commit `957e082a`, "OSPRODWin4.7.0", 2026-12-01. https://gitlab.com/Dimbreath/turnbasedgamedata. Files: `Config/ConfigCharacter/Avatar/Avatar_Welt_00_Config.json`; `Config/ConfigAnimEvents/Avatar/Audio/Avatar_{Welt_00,Mydeimos_00,Archer_00}_Audio_AnimEvent.json`; `.../Effect/Avatar_*_Effect_AnimEvent.json`; `Config/ConfigAbility/Avatar/Avatar_*_Ability.json`; `Config/AudioConfig.json`; `Config/BattleBGMConfig.json`; `ExcelOutput/VoiceAtlas.json`, `VoiceConfig.json`, `BattleBGM.json`, `BackGroundMusic.json`; `TextMap/` (listing only).

**Tools**

- **S2** wwiser (bnnm), tag v20260808, master `9412b38` 2026-12-09. https://github.com/bnnm/wwiser. `doc/WWISER.md` ("PCK", hashing L179-182, "Missing features" L405-425); `wwiser/parser/wparser.py` L148-165, L1510-1560, L2063; `wwiser/parser/wdefs.py` (bank version 135, AkContainerMode, AkRandomMode). CLI run.
- **S3** Same as S2, `doc/WWISER.md` L179-182: event ids are the FNV-1 32-bit hash of the lowercase name.
- **S4** vgmstream, release r2168 (newest tag by `git ls-remote`), master `cd98dc3` 2026-12-08. https://github.com/vgmstream/vgmstream, binaries https://github.com/vgmstream/vgmstream/releases/download/r2168/vgmstream-linux.zip (sha256 `2dfdfddd…84`) and `vgmstream-win64.zip`. `doc/TXTP.md` L184-225, L640; `doc/USAGE.md`; `doc/FORMATS.md` L905-910, L1478-1482; `COPYING`. CLI run.
- **S5** wwiser-utils (bnnm), master `33339f6` 2026-12-08; `wwnames/Honkai - Star Rail (PC).txt` and `(External).txt`, last changed `4d21a1b` 2024-02-24. https://github.com/bnnm/wwiser-utils
- **S6** AnimeWwise (Escartem), master `deba689` 2026-10-23, CC BY-NC-SA 4.0, `version.json` map hkrpg 4.6. https://github.com/Escartem/AnimeWwise. WwiseMapper `6635af6` 2026-10-03: https://github.com/Escartem/WwiseMapper (README: HSR maps built from the Excel dumps).

**Engine**

- **S7** Godot 4.8-stable, tag `6b1d9928d`, Linux build https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip, run headless. Class reference at the same tag: `doc/classes/AudioStreamRandomizer.xml`; `modules/interactive_music/doc_classes/AudioStreamInteractive.xml`, `AudioStreamPlaybackInteractive.xml`, `AudioStreamSynchronized.xml`, `AudioStreamPlaylist.xml`; `editor/import/resource_importer_wav.cpp` L84-85 (loop mode "Detect From WAV"). https://github.com/godotengine/godot/tree/4.8-stable (docs.godotengine.org was not reachable from my sandbox).

**Other**

- **S8** Audiokinetic, "Pricing for games" (stored copy, date unknown). https://audiokinetic.com/pricing/for-games. Community Godot integration: https://github.com/alessandrofama/wwise-godot-integration (not checked).

**This repo (main at `22daed5`)**

- **R1** `docs/research/03-extract-audio-and-voice.md`: the brief.
- **R2** `docs/art/welt-sound-extraction.md`: pack layout, recipe, how Welt's names were found and guessed, missing sources.
- **R3** `tools/hsr_audio/resolve_event.py` L1-12, L29, L50: bank version 135, globs `Banks*.pck` and `Streamed*.pck`, containers scanned for known ids.
- **R4** `game/content_types/audio_entry.gd` L5-22: variants, layers, pitch_random, volume_random_db, cooldown, bus, duck_seconds.
- **R5** `game/audio/audio_hub.gd` L10, L28, L57-59, L111-170: buses, crossfade, ducking, no-repeat pick.
- **R6** `content/audio/audio.tres` L431-529: CC0 music entries and Welt entries (`welt_ult_hit` with nine files).
- **R7** `docs/assets.md` L23-28: HSR asset rows, "local learning use only, not for distribution".
- **R8** `content/clip_marks/welt.tres`; `content/skins/welt_default.tres` L28-40; clip lengths from `assets/characters/welt/welt_imported.res` (read with Godot 4.8 headless).

**Local tests (scratch, not committed), all 2026-12-14:** vgmstream r2168 on synthetic PCM `.wem` and TXTP random and layer groups; vgmstream `-L` loop wav read by Godot 4.8 `AudioStreamWAV.load_from_file` (loop 8000 to 31999, Forward); Godot 4.8 class and property check, randomizer, synchronized, interactive and playlist objects built and saved; `move_sound_plan.py` on Welt, Mydei, Archer configs; wwiser CLI start-up.
