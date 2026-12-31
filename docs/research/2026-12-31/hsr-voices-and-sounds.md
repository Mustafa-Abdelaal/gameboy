# Voices and sounds for the new Star Rail heroes (31 December 2026)

## Read this first

- **Can we do it? Yes.** The real voice lines and move sounds are in your installed game, and the project already pulled them this way for Welt and others.
- **What is missing:** each new hero's sound names (not checked yet), and your OK to run the sound converter, which is a downloaded program. Nothing new to download.
- **Next step:** when the disk is quiet, pull Acheron's voice lines from the voice files only (step 1 below), then wire them in.

Tonight's test **did not produce a sound file**. The disk was overloaded and the pull hit its 7-minute limit.

## Words used here

- **Wwise**: the sound system Star Rail uses.
- **Pack (`.pck`)**: one big file holding thousands of sounds.
- **Bank**: a list inside a pack that says which sounds play for a given name.
- **Event name**: the name the game uses to call a sound, such as `Ev_vo_avatar_ultra_skill_cast_welt`.
- **`.wem`**: one sound in the game's own packed format. Godot cannot play it.
- **`.wav`**: an ordinary sound file. Godot plays it, and it is what Welt uses, so we do not need `.ogg`.
- **Converter (`vgmstream-cli`)**: the free program that turns `.wem` into `.wav`.
- **Skin**: the file that says how a hero looks and sounds.
- **Timeline cue**: one entry saying "at this moment of the move, do this".

## How Welt's sound is wired today

| What | File | Fields |
|---|---|---|
| Every sound he has | `content/audio/sounds/welt.tres` | one entry per sound: `key`, `path`, `variants` (other takes, picked at random), `volume_db` (loudness), `bus` (`Voice` or `SFX`), `priority` (which voice line wins), `chance`, `cooldown` |
| Line spoken on a move | `content/skins/welt_default.tres` | `move_voice_sounds`: move name to sound key |
| Grunt when hit | same skin | `hurt_sound`, `hurt_heavy_sound` |
| Line on defeat | same skin | `defeat_sound` |
| Sound when a move swings and when it hits | same skin | `move_swing_sounds`, `move_hit_sounds`: move name to sound key |
| Sound at one exact moment | the move's timeline in `content/presentation/` | a sound cue with the key and the frame (60 frames are one second) |
| Lines at battle start, turn start, victory and so on | same skin | `moment_voice_sounds` |
| English subtitles | `content/audio/subtitles/welt.tres` | per key: speaker, colour, and English text per file |
| Mouth movement | `content/audio/mouth/welt.tres` (written by a tool) and `content/presentation/faces/welt.tres` | how far the mouth opens over time |

The sound files are in `assets/audio/welt/voice/` and `assets/audio/welt/sfx/`.

## Where the game keeps voices and sounds

Under `E:\Games\Star Rail\Games\StarRail_Data\`:

| What | Folder | Size |
|---|---|---|
| Move sounds | `StreamingAssets\Audio\AudioPackage\Windows\` (`Banks*.pck`, `Streamed*.pck`) | about 5 GB |
| Newer move sounds, probably | its `SFX\` subfolder, and `SFX_4.8_*.pck` under `Persistent\...\Windows\` | 239 MB plus a little |
| Japanese voices | `Persistent\Audio\AudioPackage\Windows\Japanese\` | 8.0 GB (the voice banks and streamed voices we need are 1.7 GB) |
| English voices | `Persistent\Audio\AudioPackage\Windows\English\` | 7.5 GB |

**Which language:** use Japanese. Your rule of 26 December is that all voices are Japanese with English subtitles (`docs/helper-brief.md`). The English voices are installed too if you change your mind.

**The model export tool cannot do sound.** `AnimeStudio.CLI` reads the game's picture, model and animation files. Its help text shows no sound option, and the sounds live in the separate Wwise packs. We use our own script, `tools/hsr_audio/resolve_event.py`.

## Tools on this PC

| Tool | State |
|---|---|
| `tools/hsr_audio/resolve_event.py` (our script: event name to `.wem`) | here, used for Welt and others |
| Links to the Japanese packs: `~/.cache/gameboy-study-scratch/hsr_audio_links/jp` | here. It is in a cache folder, so it could get cleared |
| `vgmstream-cli` r2168 | here: `/mnt/c/Users/Mustafa/Downloads/hsr/audio_test/vgmstream/vgmstream-cli` (not found by `which`, so call it by full path) |
| `ffmpeg`, `ww2ogg`, `revorb`, `sox`, and Python sound modules | not installed, not needed |

**You have nothing to download.** The converter came from its official page, <https://github.com/vgmstream/vgmstream> (release r2168), as written in `docs/art/welt-sound-extraction.md`. Helpers are told never to run programs that came from a download, so I did not run it. Please say whether this one is allowed. It has been used many times for this project.

## The route, step by step

Run from `/mnt/f/Projects/gameboy`.

**1. Make a voice-only link folder (not tested).** A link is a shortcut to a file, so nothing is copied. The script then reads 1.7 GB instead of 6.8 GB.

```
L=~/.cache/gameboy-study-scratch/hsr_audio_links
mkdir -p $L/jp_voice
ln -s "$L"/jp/Banks_VoBanks*.pck "$L"/jp/Streamed_VoBanks*.pck $L/jp_voice/
```

**2. Pull the voice lines (script tested before on other heroes; not finished for Acheron).**

```
mkdir -p inbox/hsr_exports/acheron/audio_test
python3 -I tools/hsr_audio/resolve_event.py ~/.cache/gameboy-study-scratch/hsr_audio_links/jp_voice \
  inbox/hsr_exports/acheron/audio_test Ev_vo_avatar_ultra_skill_cast_acheron Ev_vo_avatar_atk_cast_acheron
```

It prints `NOT FOUND` for a wrong name. Give all of a hero's names in one go, because each run reads the packs again.

Tonight's try used the full `jp` folder, was cut off after 7 minutes and wrote no file. The empty test folder was removed. An earlier note says reading all packs took about 90 seconds on a quiet PC.

**3. Pull the move sounds (not tested for these heroes).** Same command, but with the game folder itself:

```
"/mnt/e/Games/Star Rail/Games/StarRail_Data/StreamingAssets/Audio/AudioPackage/Windows"
```

**4. Convert to `.wav` (not tested tonight; needs your OK for the converter).**

```
V=/mnt/c/Users/Mustafa/Downloads/hsr/audio_test/vgmstream/vgmstream-cli
for f in inbox/hsr_exports/acheron/audio_test/*.wem; do $V -o "${f%.wem}.wav" "$f"; done
```

**5. Put the files in the game (used for Phainon; not tested for these heroes).**

- Copy voices to `assets/audio/<hero>/voice/` and move sounds to `assets/audio/<hero>/sfx/`.
- Write `pipeline/<hero>/voice/lines.md`, copying `pipeline/phainon/voice/lines.md`.
- `tools/voice/voice.sh <hero> mouth`, then `tools/heavy.sh tools/godot.sh import`.
- `tools/voice/voice.sh <hero> wire --dry-run`, then again without `--dry-run`.
- Add the move sounds to `content/audio/sounds/<hero>.tres` and the skin's `move_swing_sounds` and `move_hit_sounds` by hand.
- Add a row per file to `docs/assets/<hero>.md`.
- Run the content check: `tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`.

**A better way to find names (tried on Welt, Mydei and Archer by an earlier research job).** A public fan project publishes the game's move settings, which list every sound each move plays and when. See `docs/research/results/03-extract-audio-and-voice.md`. Use it if guessed names fail.

## What each hero needs first

None of these names has been checked. They follow Welt's pattern. Replace `<h>` with `acheron`, `kafka`, `himeko` or `jingliu`.

| Order | Need | Name to try | Goes into |
|---|---|---|---|
| 1 | Ultimate line | `Ev_vo_avatar_ultra_skill_cast_<h>` | `move_voice_sounds` |
| 2 | Light and heavy shout | `Ev_vo_avatar_atk_cast_<h>`, `Ev_vo_avatar_skill_cast_<h>` | `move_voice_sounds` |
| 3 | One hit sound per move | `Ev_sfx_avatar_atk_cast_hit_<h>`, `Ev_sfx_avatar_skill_cast_hit_<h>`, `Ev_sfx_avatar_ultra_skill_hit_<h>`, or `Ev_sfx_avatar_<h>_Skill01_Hit` | `move_hit_sounds` |
| 4 | Hit grunts | `Ev_vo_avatar_hit_light_<h>`, `Ev_vo_avatar_hit_heavy_<h>` | `hurt_sound`, `hurt_heavy_sound` |
| 5 | Defeat line | `Ev_archive_vo_avatar_die_<h>_01` | `defeat_sound` |
| 6 | Swing sounds | the same names as row 3 without `_hit` | `move_swing_sounds` |

| Hero | State | Watch out for |
|---|---|---|
| Acheron | in the game, silent | do her first |
| Kafka | in the game, silent | gunshots and sword hits are probably separate sounds |
| Himeko | her skin and moves are in `content/` | there is a second Himeko in the game, so check the pulled voice is the right one |
| Jingliu | about to join | wire after she has joined, so the move names are final |

## Risks

- **Names may not match.** Underscores and numbers are not consistent between heroes. Fallback: the public move settings above.
- **A sound may be missed.** The script only reads packs named `Banks*` and `Streamed*` directly in the folder it is given, not the `SFX\` subfolder or the `SFX_4.8` pack.
- **Disk load.** Reading gigabytes from the game drive is slow while other jobs run. Do the pulls one at a time on a quiet PC.
- **Nobody can listen but you.** A helper cannot tell whether a line fits its move. Expect a short listening list after wiring.
- **Subtitles.** Check each against what the Japanese actually says, not the game's freer English text.
- **Mouth movement** needs a mouth shape on the face. Without it the voice plays with a still mouth.
