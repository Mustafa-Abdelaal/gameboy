---
name: voice-lines
description: Give a hero spoken battle lines in their own voice, with a mouth that moves along - list the lines, speak takes with a free voice model on this PC, measure them, save the best, wire them into moves, hits and defeat. Use for "give Welt a voice", "Alice should say X", "new line for the heavy", "her mouth does not move".
---

# voice-lines

Do the steps in order. `<hero>` is the id, such as `alice`. Never play a sound on the owner's PC.

## Words

- **Voice model**: a program that says any text in the voice of a short sample. **Take**: one try at a line.
- **Real clip**: a recording of the hero from their own game. The model copies its voice **and its mood**.
- **Mouth timings**: a list per sound file that says how far the mouth is open, 30 numbers a second.

## Before you start

- Everything big lives in `$VOICE_HOME` (default `~/.cache/gameboy-study-scratch/voice`), never in the repo.
- Real clips: 10 or more, `<n>_audio.wav` with `<n>_metadata.json` (its words) in `$VOICE_HOME/<hero>_en/`.
- Tools missing? `HEAVY_POOL=wsl tools/heavy.sh tools/voice/setup.sh "$VOICE_HOME" measure qwen` (a long download, run it in the background).
- The voice model and Godot go through `tools/heavy.sh` (the memory guard: it waits until the PC has memory). The voice model needs
  5000 MB, so say so with `HEAVY_MB=5000`. Never a voice model and Godot at the same time.

## Voices are Japanese (owner, 2026-12-26)

- Every hero speaks Japanese, with English subtitles that translate what is really said. Add `V | language | Japanese` to
  lines.md and keep the clips in `$VOICE_HOME/<hero>_jp/` (`V | real | <hero>_jp`). Gintoki's lines.md is the example.
- A real line that fits a move beats a made one: `real:<clip>[words]`. If the word cut fails, cut by seconds
  (`real:<clip>[0.0-2.0s]`) and `pick` the take by hand, since a seconds cut does not pass the words check.
- Finding clips: `uvx yt-dlp "ytsearch10:<character in Japanese> ボイス集" --flat-playlist`. Prefer rips of a game's voice
  gallery (dead silent between lines). Some videos mix in other characters. No ffmpeg here: decode with PyAV.
- The owner's Star Rail install also has the Japanese voice pack (`.../AudioPackage/Windows/Japanese`).
- A face posed by bones (Gintoki) has no mouth shape, so `wire` gives it no mouth.

## 1. Write the list

Copy `pipeline/alice/voice/lines.md` to `pipeline/<hero>/voice/lines.md` and change the rows. The file explains each row.
- Two to five words. The bigger the hit, the fewer words. A line for: basic, light, heavy, ultimate, hurt, heavy hurt, defeat.
- Mood rows (`R`): read the words of the real clips and pick 2 to 4 that a person would say in that mood. 4 to 11 seconds long.
- The longest allowed time comes from the form of the move: from the frame the line starts to the frame it must be over, at
  60 frames a second. Frames 60 apart = 1 second.
- **One word alone often fails.** Add a longer sentence with the word in [ ]: it gets cut out.

Check: `tools/voice/voice.sh <hero> lines` ends with `OK`.

## 2. Speak and measure

```
HEAVY_POOL=wsl HEAVY_MB=5000 tools/heavy.sh tools/voice/voice.sh <hero> say --takes 10      # minutes; run it in the background
HEAVY_POOL=wsl HEAVY_MB=5000 tools/heavy.sh tools/voice/voice.sh <hero> check
```

`check` prints the best takes of every line:

| Column | Good |
|---|---|
| pct | 30 or more. How much it sounds like the hero: it beats this share of pieces of the hero's own speech |
| nat | 2.5 or more. How natural it sounds, 1 to 5. One-word shouts score low in both, compare them only with each other |
| sec | inside the range of the list |
| pitch, range | near the hero's real clips; a playful line has a range of 6 or more, a flat one under 4 |
| heard | the right words |

It ends with `PICKED one for every line`, or `NO GOOD TAKE for: ...`. Then, in this order: `say --only <file> --takes 24` (through `tools/heavy.sh`, as above);
a longer sentence with the word in [ ]; another mood; `real:<clip>[words]` to cut the word from a real clip, or `real:<clip>[0.0-0.6s] + Oops!` to put a real laugh (cut by seconds) in front.
Another take by hand: `tools/voice/voice.sh <hero> pick <file> <take>`.

## 3. Save

```
tools/voice/voice.sh <hero> mouth
tools/heavy.sh tools/godot.sh import
```

This trims, levels and saves the files in `assets/audio/<hero>/voice/` and writes `content/audio/mouth/<hero>.tres`.
Add a row per file to `docs/assets/<hero>.md` (see `docs/assets/alice.md`).

## 4. Put them in the game

1. `tools/voice/voice.sh <hero> wire --dry-run`, then without `--dry-run`. It writes the sounds, the subtitles, the skin's
   hurt and defeat lines, and the face's mouth. Safe to repeat.
2. For a line in a move it prints which `N` row is missing. Add it to the form (60 fps, 0 = the main hit):
   `N | -112 | alice_vo_light | Prototype B. Off you go.`
3. Wire the move again: `tools/heavy.sh tools/anim/move.sh <hero> wire <form>`, or `tools/heavy.sh tools/ult/ult.sh <hero> wire` for the ultimate. Never
   write a voice line into a timeline by hand: the next `wire` would delete it.

Placing a line:
- Start it 4 to 8 frames after the cut to the face, not on the cut.
- It is over before the hit, unless the joke is that it comes after.
- Only one voice plays at a time; a line with a higher priority cuts the other off.
- No other sound starts in a pause that belongs to a word.

## 5. The mouth

`content/presentation/faces/<hero>.tres`, the hero's `Mouth_<hero>` block: `open_shapes` (which face shape opens and how
far), `keep_expression` (how much of the smile's own mouth stays while she speaks; lower = words easier to see), `close_seconds`. `wire` makes the block once and never
overwrites it. A new hero without `Mouth_A01`: put in the shape that opens the mouth (`docs/pipeline/face-expressions.md`).

Look: `tools/move_strip.sh` does NOT show the mouth right, because its pictures are drawn slower than the sound plays. Film
it (minutes, in the background), then take pictures out of the film:

```
tools/heavy.sh tools/move_video.sh <film.avi> <hero> heavy 1 14
tools/voice/voice.sh <hero> film <film.avi> <out.png> [--at 300,306,312] [--crop 0.3,0.1,0.7,0.9]
```

## Battle moments (start, turn, ultimate ready, break, healed, revived, won)

`game/battle/voice_director.gd` speaks them; how often and which wins: `content/presentation/voice_rules.tres`. A new hero needs
data only. Do all of it for each file, and leave out a moment the hero has no line for (it stays quiet):
- `assets/audio/<hero>/voice/<hero>_<moment>.wav` (turn start: `_1`, `_2`), Japanese, and its row in `docs/assets/<hero>.md`.
- `content/audio/sounds/<hero>.tres`: a sound with key `<hero>_vo_<moment>`, bus `Voice`, `priority` 1 (so moves and hurts replace it). Its
  sub_resource id starts `moment_`, never `vo_`: `wire` deletes `vo_<hero>_*` blocks that lines.md doesn't name.
- `content/audio/subtitles/<hero>.tres`: an entry for the same key, the English for each file.
- The default skin's `moment_voice_sounds`: moment -> key. A skin with this one as its base speaks them by itself.
- A face with a `Mouth_A01` shape: `tools/voice/moments.py <hero>`, after the sounds are in the hero's file.
Then the content check names any missing file or subtitle.

## 6. Check

```
tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd
tools/heavy.sh tools/test.sh res://tests/unit/battle/test_face_mouth.gd
python3 tools/voice/_test/test_voice.py
```

Report: each line, its take and numbers, and which one the owner should listen to first. You can't hear; say so.
