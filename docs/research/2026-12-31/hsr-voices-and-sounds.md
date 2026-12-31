# Voices and sounds for the new Star Rail heroes (31 December 2026)

## Read this first

- **The sounds for Acheron, Kafka, Himeko and Jingliu are pulled** into `inbox/hsr_exports/<hero>/audio/`. Nothing is wired into the game, and nobody has listened yet.
- **The "voice-only folder" shortcut does not work.** Use the full Japanese folder, as described below.
- **Next:** check the picks in `voice-picks-four-heroes.md`, then wire them in.

## Words used here

- **Wwise**: the sound system Star Rail uses.
- **Pack (`.pck`)**: one big file holding thousands of sounds.
- **Bank**: a list inside a pack that says which sounds play for a given name.
- **Event name**: the name the game uses to call a sound, such as `Ev_vo_avatar_ultra_skill_cast_welt`.
- **`.wem`**: one sound in the game's own packed format. Godot cannot play it.
- **`.wav`**: an ordinary sound file. Godot plays it.
- **Converter (`vgmstream-cli`)**: the free program that turns `.wem` into `.wav`.
- **Skin**: the file that says how a hero looks and sounds.

## The route that works

Run from `/mnt/f/Projects/gameboy`. The scripts are in `tools/hsr_audio/`, and each one explains itself at the top.

**Character numbers** in the game's tables: Acheron 1308, Kafka 1005, Himeko 1003, Jingliu 1212. Himeko is 1003, the first Himeko. "Himeko Nova" is a different character.

**1. Get the names.** The voice lines and their text come from the game's `VoiceAtlas.json`, `TextMapJP.json` and `TextMapEN.json` (copies in `~/.cache/gameboy-study-scratch/hsr_text/`). Move sound names come from the public copy of the game's move settings (see `docs/research/results/03-extract-audio-and-voice.md`).

```
python3 -I tools/hsr_audio/find_voice_names.py --text ~/.cache/gameboy-study-scratch/hsr_text \
  --settings <folder with the Avatar_*.json move settings> --out <names folder> acheron:Acheron:1308
```

This writes `voice_names.txt` and `sfx_names.txt`. Without `--settings`, the move sound names are only guesses.

**2. Pull the sounds.** Give the full Japanese folder, which is a folder of links (shortcuts to the game's own files).

```
python3 -I tools/hsr_audio/pull_sounds.py ~/.cache/gameboy-study-scratch/hsr_audio_links/jp \
  <out folder> @<names folder>/voice_names.txt > pull.log
```

Put all names in one `@` file, because every run reads all the packs again. A full run took about 25 minutes while other jobs were running.

**3. Convert to `.wav`.** For one file:

```
V=/mnt/c/Users/Mustafa/Downloads/hsr/audio_test/vgmstream/vgmstream-cli
$V -i -o out.wav in.wem
```

`-i` means "play it once, don't repeat loops". Use this program only to convert game sound files.

**Or do step 3 for a whole hero**, which also writes a `LIST.md` describing every file:

```
python3 -I tools/hsr_audio/build_lists.py --names <names folder>/names.json \
  --voice-list <names folder>/voice_names.txt --sfx-list <names folder>/sfx_names.txt \
  --pull pull.log <out folder> --vgmstream $V --out inbox/hsr_exports acheron
```

**4. If a sound is "missing".** `find_sound_ids.py` searches every pack of the game for a sound's number.

## Three traps

- **A folder with only the voice packs finds nothing.** The earlier version of this page suggested linking only `VoBanks` files to save reading. Those packs hold the voice audio, but the names are defined in the ordinary `Banks*.pck` packs. The try ended with every name `NOT FOUND`.
- **One kind of sound group was skipped without a word.** A "blend" group (type 9 in the bank) plays several sounds together. `resolve_event.py` now follows it, like the other group types.
- **"Cannot allocate memory".** Reading a whole big pack at once from the game drive failed. `pull_sounds.py` reads in 4 MB pieces.

## What is still missing

- Sounds that are in no pack we searched: 8 pieces of Acheron's ultimate hit sounds, 2 of Kafka's ultimate hit, 2 of Himeko's ultimate cast, 2 of Jingliu's ultimate hit.
- Voice takes used during a fight (`Ev_vo_...`) have no text in the game's tables. Only the archive lines (`Ev_archive_vo_...`) do.

## Putting them in the game

This was used for Phainon and is not yet tried on these four.

- Copy voices to `assets/audio/<hero>/voice/` and move sounds to `assets/audio/<hero>/sfx/`.
- Write `pipeline/<hero>/voice/lines.md`, copying `pipeline/phainon/voice/lines.md`.
- Run `tools/voice/voice.sh <hero> mouth` (works out the mouth movement), then `tools/heavy.sh tools/godot.sh import`.
- Run `tools/voice/voice.sh <hero> wire --dry-run`, then again without `--dry-run`.
- Add the move sounds to `content/audio/sounds/<hero>.tres` and the skin's `move_swing_sounds` and `move_hit_sounds` by hand.
- Add a row per file to `docs/assets/<hero>.md`.
- Run the content check: `tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`.

## Where the sound settings live in the game project

| What | File |
|---|---|
| Every sound a hero has | `content/audio/sounds/<hero>.tres` |
| Which line or sound goes with which move | the hero's skin in `content/skins/` |
| A sound at one exact moment | the move's timeline in `content/presentation/` |
| English subtitles | `content/audio/subtitles/<hero>.tres` |
| Mouth movement | `content/audio/mouth/<hero>.tres` and `content/presentation/faces/<hero>.tres` |

All voices are Japanese with English subtitles (your rule of 26 December). Check each subtitle against the Japanese, not the game's freer English.
