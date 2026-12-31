# Sounds, voices and effects: where we are and what to do next (31 December 2026)

**In one line:** Acheron and Kafka have nothing of their own, Sonic has sounds and voices sitting unused, and a tool for pulling Star Rail's sounds already exists.

This page came from reading the files in a copy of the game. Nothing was run, played or listened to.

## Words used on this page

- **Effect:** the flashes, sparks and slashes drawn on screen during a move.
- **Stock:** the plain shared version every hero gets when nobody made a special one.
- **Skin:** the file that says what one hero looks like and which sounds play (`content/skins/<hero>_default.tres`).
- **Timeline:** the list saying what happens at which moment of one move (`content/presentation/timelines/`). One entry in it is a **cue**, for example "play this sound now".
- **Sound key:** the short name the game uses for one sound, such as `welt_heavy`.
- **Sound event:** Star Rail's own name for one sound, such as `Ev_sfx_avatar_atk_cast_hit_...`.
- **Icon:** the small face picture. **Splash picture:** the big drawing shown when an ultimate (the hero's strongest move) starts.
- **Run:** one playthrough of the node-map mode.

## 1. Where every hero stands

"Own sounds" means sounds picked for that hero's moves. "Own effects" counts moves with something made for them (a special schedule or colour style); the four moves are basic, light, heavy and ultimate. All 18 playable heroes can be picked in a run.

| Hero | Own move sounds | Voice lines | Own effects (moves) | Icon | Splash picture |
|---|---|---|---|---|---|
| Welt | yes, all 4 | 22, Japanese | 4 of 4 | yes | yes |
| Archer | yes, all 4 | 25, Japanese | 4 of 4 | yes | yes |
| Madara | yes, all 4 | 18, Japanese | 4 of 4 | yes | yes |
| Alice | some (3 own files) | 19, Japanese | 4 of 4 | yes | yes |
| Mydei | yes, all 4 | 23, Japanese | 4 of 4 | yes | yes |
| Mash | yes, mostly shared files (1 own) | 19, language not checked by ear | 4 of 4 | yes | yes |
| Saber | some (basic has none) | 23, Japanese | 3 of 4 (basic stock) | yes | yes |
| Shirou | some (3 own files; heavy and ultimate not mapped by move) | 15, documented Japanese, not checked by ear | 3 of 5 (both heavy moves stock) | yes | yes |
| Jotaro | some (10 own files; sounds inside the light and heavy effects still waiting) | 22, language not checked by ear | 4 of 4 | yes | **no** (a banner only; three candidates wait for your pick) |
| Gintoki | shared game sounds, none his own | 15, Japanese | 4 of 4 | yes | yes |
| Phainon | heavy only, shared | 17, Japanese | 2 of 4 (heavy, ultimate) | yes | yes |
| Gilgamesh | none | 17, Japanese | 1 of 4 (ultimate) | yes | yes |
| Kiana | none | 7, language not checked by ear | stock (two moves have a colour only) | yes | **no** (banner) |
| Raiden Mei | none | 12, language not checked by ear | stock | yes | **no** (banner; a rework is not joined yet) |
| Sonic | **26 files exist, none attached** | **16 files exist, none attached** | stock | yes | **no** |
| Kenshiro | none | **none** | stock | yes | **no** (banner) |
| Acheron | none | none | stock (ultimate has camera moves only) | **no, shows a letter** | **no** |
| Kafka | none | none | stock (same as Acheron) | **no, shows a letter** | **no** |

- **Skill pictures** (the small image on each move button) exist only for Welt, Archer, Mydei and Saber.
- **Himeko, Jingliu, Blade and Silver Wolf** are not in `content/` yet. Their raw files are in `inbox/hsr_exports/` (Blade is filed as `ren`, Silver Wolf as `silwolf`). Himeko's model is in an unjoined helper folder.
- Twelve more hero files are hidden placeholders and are left out here.
- "Stock" sounds are not beeps: the shared defaults are real game sounds (`assets/audio/sfx/shared`).

## 2. How a hero gets real sounds and voices today

### Move sounds

1. Guess the event names. Star Rail keeps sounds in pack files (`.pck`) and finds each one by its event name. Seen patterns: `Ev_sfx_avatar_atk_cast_<name>_NN`, `Ev_sfx_avatar_atk_cast_hit_<name>`, `Ev_sfx_avatar_<name>_Skill01` (also `_Skill01_Hit`, `_Skill02`, `_Skill03`), `Ev_sfx_avatar_skill_cast_<name>`. For ultimates, `python3 -I tools/hsr/ult_audio_names.py <hero> <empty folder>` lists the names.
2. Pull them out: `python3 -I tools/hsr_audio/resolve_event.py <effects pack folder> <empty folder> <event name> [...]`. The pack folder is `/mnt/e/Games/Star Rail/Games/StarRail_Data/StreamingAssets/Audio/AudioPackage/Windows/`. It prints `NOT FOUND` for a wrong guess.
3. Convert each `.wem` file (the game's packed sound) to `.wav` with `/mnt/c/Users/Mustafa/Downloads/hsr/audio_test/vgmstream/vgmstream-cli`.
4. Cut and level. `tools/hsr_audio/real_sounds.py` does this from a list written inside the script, into `assets/audio/`.
5. Register each sound in `content/audio/sounds/<hero>.tres` (key, file, loudness, variants).
6. Attach it to a moment, in one of two ways:
   - in the skin: `move_swing_sounds` (the whoosh) and `move_hit_sounds` (the impact), each as "move name to sound key";
   - in the timeline: a sound cue carrying the key, at a chosen frame (60 frames are one second).
7. Import (`tools/godot.sh import`), run `tools/godot.sh headless --script res://tools/validate_content.gd`, add rows to `docs/assets/<hero>.md`.

### Voice lines

1. Write `pipeline/<hero>/voice/lines.md`, copying Phainon's: the event name, what the Japanese says (check against the game's Japanese text file, `TextMapJP.json`), an English subtitle, and which move or moment plays it. Seen names: `Ev_archive_vo_avatar_` followed by `atk_cast_<name>_01`, `skill_cast01_<name>_01`, `ultra_skill_cast_<name>`, `hit_light01_<name>_01`, `hit_heavy01_<name>_01`, `die01_<name>_01`.
2. Pull the files from the Japanese pack (`.../StarRail_Data/Persistent/Audio/AudioPackage/Windows/Japanese/`), convert, and rename into `assets/audio/<hero>/voice/`.
3. `tools/voice/voice.sh <hero> mouth` (trims, levels, times the mouth), then import, then `tools/voice/voice.sh <hero> wire --dry-run`, then `wire`. This writes the sound list, the subtitles and the skin entries.
4. Lines for battle moments (start, turn, healed, won) go in the skin's `moment_voice_sounds`; `tools/voice/moments.py <hero>` times their mouths.

### Effects

1. `python3 -I tools/hsr/export_effects.py <hero> --moves skill03,skill02` exports the pictures and shapes into `assets/effects/`. It needs `~/.cache/hsr-export/<hero>.json`, which exists for all six new Star Rail heroes. Run one at a time.
2. Then a person or model builds the effect by hand in Godot.
3. The cheaper road is to reuse the ready-made effect pieces (`content/presentation/fx_presets`, slashes, bolts and so on) in the hero's colours.

### Icon and splash picture

- Icon: a picture at `assets/icons/hsr/heroes/<name>.png`, named in the skin's `portrait` field.
- Splash: `assets/ui/<hero>_ult_splash.png`, a look file (copy `content/presentation/saber_ult_splash_look.tres`), a card scene in `assets/effects/<hero>/`, and a line in the ultimate's schedule (see `content/presentation/fx_schedules/saber_ultimate.tres`). Acheron and Kafka have no ultimate schedule yet, so they need one.
- Saber's splash came from the free StarRailRes picture collection on GitHub (`Mar-7th/StarRailRes`). The same place likely has the others (not checked).

### What is missing from the route

- **No list of a hero's event names.** They are guessed (except ultimates). I did not check that any new hero's names exist.
- **The pull tool may not open the Japanese pack as written.** It only reads files starting `Banks` or `Streamed`; the Japanese pack's files start `VoBanks` and `External`. Japanese lines were pulled with it before, but I found no note of how. Likely fix: a folder of links renamed to `Banks...`, or one added line. Test this first.
- **No single command** from "hero name" to sounds in the game. Convert, cut and register are separate hand steps.
- **No automatic effect maker.** Only the parts are exported.
- **Nobody can hear.** You have to listen and judge; a helper cannot.

## 3. The cheapest order of work (ten jobs)

Time-free ranking: what shows up most in a run, for the least work.

| Rank | Job | Why |
|---|---|---|
| 1 | Icons for Acheron and Kafka | A letter tile looks broken on every screen they appear in |
| 2 | Attach Sonic's 16 voice lines and 26 sounds | The files already exist |
| 3 | Kafka: voice lines, then hit sounds | New hero, silent today |
| 4 | Acheron: voice lines, then hit sounds | Same |
| 5 | Splash pictures for Acheron and Kafka | The ultimate is the moment you watch most |
| 6 | Hit sounds for Gilgamesh and Phainon | Both talk already, but their moves sound generic |
| 7 | Purple lightning (Acheron, Kafka) from ready-made effect pieces | Far cheaper than copying Star Rail's effects, but not a match for the original, so a stand-in only |
| 8 | Himeko and Jingliu get icon, voice and sounds as they join | Stops two more silent heroes |
| 9 | Jotaro's splash (your pick), then Kiana's | One decision unlocks it |
| 10 | Real copied effects for one new hero's ultimate (Acheron first) | The biggest wow, and the most work |

Left for later: Raiden Mei (rework not joined), Kenshiro (no voice source yet), Gintoki's own sounds, skill pictures for the other heroes, Blade and Silver Wolf until they join.

## 4. Template: "effects, sounds and voices" for one hero

For a mid-priced model (Sonnet). Replace `<hero>`. Do the parts in this order and save after each, so a half-done job still helps.

**Read first:** `docs/helper-brief.md`, `.claude/skills/voice-lines/SKILL.md`, `.claude/skills/hsr-export/SKILL.md`, `pipeline/phainon/voice/lines.md`, `content/skins/phainon_default.tres`, `content/audio/sounds/welt.tres`, `docs/assets/<hero>.md`.

**Rules:** real game sounds only, never made-up or beep sounds; voices Japanese with English subtitles that say what is said; never play sound on the owner's PC; heavy programs go through `tools/heavy.sh`; if a sound cannot be found, say so and leave the stock one.

| Part | Files to make | Check |
|---|---|---|
| A. Icon | `assets/icons/hsr/heroes/<hero>.png`, skin `portrait` | A screenshot shows the face, not a letter |
| B. Voice | `pipeline/<hero>/voice/lines.md`, `assets/audio/<hero>/voice/*`, the files `wire` writes | `wire --dry-run` lists no missing file |
| C. Move sounds | `assets/audio/<hero>/sfx/*`, `content/audio/sounds/<hero>.tres`, skin swing and hit entries | Every one of the four moves has a key, or is listed as not found |
| D. Splash | `assets/ui/<hero>_ult_splash.png`, look file, card scene, ultimate schedule | A screenshot during the ultimate shows it |
| E. Effects (only if asked) | pieces in `assets/effects/<hero>/`, schedules per move | Screenshots per move, compared with a picture or video of the original |
| F. Records | rows in `docs/assets/<hero>.md` | Every new file has its source |

**Done means:** import runs clean, the content check passes, `tools/test.sh` passes for the battle and content tests, the asset rows are written, the work is saved as `docs/helper-brief.md` says, and the report gives you a short listening list: "in a battle, pick `<hero>`, use each move, and tell me which sound is wrong".

## Queue rows to add

| Item | State | Model | Needs |
|---|---|---|---|
| Icons for Acheron and Kafka | READY | Haiku | download from StarRailRes, check the picture is the right hero |
| Attach Sonic's existing voice lines and sounds | READY | Sonnet | nothing; you listen afterwards |
| Make the pull tool read the Japanese voice pack, and write the steps into the voice skill | READY | Sonnet | the local Star Rail install |
| Kafka: voice and move sounds | READY | Sonnet | the row above for voice; your ears |
| Acheron: voice and move sounds | READY | Sonnet | same |
| Splash pictures for Acheron and Kafka | READY | Sonnet | pictures downloaded |
| Move sounds for Gilgamesh and Phainon | READY | Sonnet | your ears |
| Stand-in lightning effects for Acheron and Kafka | READY | Sonnet | you accept a stand-in |
| Himeko and Jingliu: icon, voice, sounds | BLOCKED | Sonnet | the hero joined |
| Splash pictures for Jotaro and Kiana | WAITS ON YOU (Jotaro) | Haiku | your pick of Jotaro's picture |
| Copy Star Rail's real effects for Acheron's ultimate | LATER | Opus | the export step run for Acheron |
