# Faces, voices, sounds and hit effects for six Star Rail heroes: what is on this PC

> **Read this first.** None of the six has a face picture, voice lines or attack sounds ready to use.
> The installed Star Rail game very likely holds all their sounds and Japanese voices (not yet tried by name); face pictures can be drawn from our own models today.
> Only Jingliu has a hit effect style; the others can borrow an existing one.

Looked on 31 December 2026 by reading and listing only. Nothing was run, pulled or downloaded.

## The words

- **Skin**: the file that says how a hero looks and sounds (`content/skins/<hero>_default.tres`).
- **Portrait**: the small face picture in menus and in the turn order.
- **Sound event**: the name the game uses to call one sound, such as `Ev_sfx_avatar_archer_Skill01`. Our tool finds the sound by that name.
- **Hit effect style**: a small settings file that says which spark or slash is drawn where a hit lands.

## The target: what Welt has

| Thing | Where the game reads it | The files |
|---|---|---|
| Face picture | skin: `portrait`, and `portrait_face` (the box around the face inside the picture) | `assets/icons/hsr/heroes/welt.png` |
| Attack sounds | skin: `move_swing_sounds`, `move_hit_sounds` (move to sound key) | list `content/audio/sounds/welt.tres`; 36 files in `assets/audio/welt/sfx/` |
| Voice lines | skin: `move_voice_sounds`, `hurt_sound`, `hurt_heavy_sound`, `defeat_sound`, `moment_voice_sounds` | the same sound list, `content/audio/subtitles/welt.tres`, `content/audio/mouth/welt.tres` (how open the mouth is), `content/presentation/faces/welt.tres` (face shapes); 14 files in `assets/audio/welt/voice/` |
| Hit effect style | skin: `move_effect_styles` (one per move). A skin may instead give one `effect_style` for all moves | `content/presentation/styles/welt_{basic,light,heavy,ultimate}.tres` |

The hero file (`content/characters/welt.tres`) points at none of these. It only names the skin.

## How each missing thing can be made

| Thing | Tool and command | Catch |
|---|---|---|
| Face picture, drawn from our model (works without internet) | `tools/heavy.sh tools/capture_clip_script.sh tools/make_icons.gd --out=<absolute folder> <hero>`, then copy into `assets/icons/` and set `portrait` | Needs the hero in the game with an idle clip. It will not look like Welt's round game icon |
| Face picture, the game's style | Download from StarRailRes (the public picture collection our splash pictures came from) into `assets/icons/hsr/heroes/<hero>.png`. Queue row `SV1` (icons for Acheron and Kafka) | Needs internet. The icon's address there was not checked |
| Voice lines | `python3 -I tools/hsr_audio/resolve_event.py ~/.cache/gameboy-study-scratch/hsr_audio_links/jp <empty folder> <event names>`, turn the `.wem` files into `.wav` with vgmstream (a sound converter), write `pipeline/<hero>/voice/lines.md` like `pipeline/phainon/voice/lines.md`, then `tools/voice/voice.sh <hero> mouth` and `wire` | Event names are guessed from the pattern (`Ev_archive_vo_avatar_atk_cast_<name>_01` and so on; underscores are irregular) |
| Attack sounds | The same pull tool with `Ev_sfx_avatar_<name>_Skill01` and `..._Skill01_Hit` style names, then cut, list in `content/audio/sounds/<hero>.tres`, name in the skin | No list of a hero's names; no one-step command |
| Real effect pictures and shapes (optional) | `python3 -I tools/hsr/export_effects.py <hero> --moves skill03,skill02` | Parts only; the effect is then built by hand |

Good news for queue row `SV3` (make the pull tool read the Japanese voice pack): a folder of renamed links that does this already exists, `~/.cache/gameboy-study-scratch/hsr_audio_links/jp`. It sits in a cache folder, so it could be cleared; `SV3` should write down how to rebuild it.

The `hsr-export` skill is at `~/.claude/skills/hsr-export/SKILL.md` (not in the project). It exports models, textures and animation clips only: no face icons, no sound.

The export lists `~/.cache/hsr-export/<hero>.json` exist for all six, and hold no face icon entry.

## Per hero

"Likely" means the game is installed and the tool has worked for other heroes, but this hero's names were not tried. No pulled sound or voice file for any of the six was found in `inbox/`, `assets/` or the voice cache.

### Acheron (in the game)

| Thing | Found on disk | How to make it | How sure |
|---|---|---|---|
| Face picture | nothing found (only model textures, `assets/characters/acheron/`) | draw from model, or download (game number 1308, check the picture) | sure / likely |
| Voice lines | nothing pulled; game install only | pull tool, name `acheron` | likely |
| Attack sounds | nothing pulled; game install only | pull tool, `Ev_sfx_avatar_acheron_...` | likely |
| Hit effect style | `content/presentation/styles/raiden_mei_thunder.tres` (purple slash) | set as her skin's `effect_style` | sure it works; closest match |

### Kafka (in the game)

| Thing | Found on disk | How to make it | How sure |
|---|---|---|---|
| Face picture | nothing found (textures in `assets/characters/kafka/`) | draw from model, or download (1005) | sure / likely |
| Voice lines | nothing pulled; game install only | pull tool, name `kafka` | likely |
| Attack sounds | nothing pulled; game install only | pull tool, `Ev_sfx_avatar_kafka_...` | likely |
| Hit effect style | `styles/gun_magenta.tres` (pink-purple gunshot) | set as `effect_style` | closest; no lightning or wire look |

### Himeko (in the work folder `helper-4`, not on main yet)

| Thing | Found on disk | How to make it | How sure |
|---|---|---|---|
| Face picture | nothing found (`inbox/hsr_exports/himeko/` has model, textures, clips) | draw from model once joined, or download (1003) | sure / likely |
| Voice lines | nothing pulled | pull tool, name `himeko` | likely. Her names may clash with the second Himeko (`himekonova`) |
| Attack sounds | nothing pulled | pull tool, `Ev_sfx_avatar_himeko_...` | likely |
| Hit effect style | `styles/slash_ember.tres` (orange slash) | set as `effect_style` | closest for fire and a saw blade |

### Jingliu (in the work folder `helper-5`, not on main yet)

| Thing | Found on disk | How to make it | How sure |
|---|---|---|---|
| Face picture | nothing found | draw from model once joined, or download (1212) | sure / likely |
| Voice lines | nothing pulled | pull tool, name `jingliu` | likely |
| Attack sounds | nothing pulled | pull tool, `Ev_sfx_avatar_jingliu_...` | likely |
| Hit effect style | **done**: `helper-5` has `content/presentation/styles/jingliu_slash.tres` (ice-blue slash), already in her skin | nothing; arrives with the join | sure |

### Blade, id `ren` (not imported)

| Thing | Found on disk | How to make it | How sure |
|---|---|---|---|
| Face picture | nothing found (`inbox/hsr_exports/ren/avatar_00/`) | import first, then draw; or download (1205) | likely |
| Voice lines | nothing pulled | pull tool; try `ren`, then `blade` | likely, name unsure |
| Attack sounds | nothing pulled | pull tool, `Ev_sfx_avatar_ren_...` | likely, name unsure |
| Hit effect style | `styles/slash_steel.tres` (pale slash) | set as `effect_style`; a greener copy would suit wind | closest |

### Silver Wolf, id `silwolf` (not imported)

| Thing | Found on disk | How to make it | How sure |
|---|---|---|---|
| Face picture | nothing found (`inbox/hsr_exports/silwolf/avatar_00/`) | import first, then draw; or download (1006) | likely |
| Voice lines | nothing pulled | pull tool; try `silwolf`, then `silverwolf` | likely, name unsure |
| Attack sounds | nothing pulled | pull tool, `Ev_sfx_avatar_silwolf_...` | likely, name unsure |
| Hit effect style | `styles/gun_cyan.tres` (cyan shot) | set as `effect_style` | stand-in: it shows a muzzle flash though she holds no gun |

## What has no source on this PC

- **Ready face icons**: none found. They must be drawn from our model, downloaded, or dug out of the game files (how Welt's was made; no script for it was kept).
- **A digital "glitch" hit effect, a wind slash, a wire-and-lightning shot**: no such style exists. They would have to be built.
- Nothing needs the owner to fetch it by hand, unless a guessed sound name turns out not to exist.

A face picture for the big ultimate card (the "splash picture", such as `assets/ui/welt_ult_splash.png`) is also missing for all six. It is queue row `SV6` (splash pictures for Acheron and Kafka) for two of them.

## Work rows, cheapest first

| Id | What to do | State | Size | Done when |
|---|---|---|---|---|
| FV1 | Give Acheron and Kafka their hit effect style (`raiden_mei_thunder`, `gun_magenta`) | READY | very small | content check passes and a still shows the right colour on a hit |
| FV2 | Face pictures for Acheron and Kafka (same job as `SV1`) | READY | small | a screenshot shows a face, not a letter |
| FV3 | Try one voice name and one attack name for each of the six with the pull tool; write down which names exist | READY | small | a table of hero, name, found or not |
| FV4 | Write into the voice skill how to use and rebuild the Japanese link folder (same job as `SV3`) | READY | small | a fresh helper can pull one line by following it |
| FV5 | Kafka voice lines and attack sounds (`SV4`) | LOCKED until FV3 | medium | `wire --dry-run` lists nothing missing; owner listens |
| FV6 | Acheron voice lines and attack sounds (`SV5`) | LOCKED until FV3 | medium | same |
| FV7 | Himeko and Jingliu: picture, voice, sounds, Himeko's style `slash_ember` (`SV9`) | LOCKED until joined | medium, twice | same, plus the screenshot |
| FV8 | Blade and Silver Wolf: picture, voice, sounds, style | LOCKED until imported | medium, twice | same |
