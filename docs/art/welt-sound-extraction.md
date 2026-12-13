# Getting HSR sound effects out of the game as wav files

> **Read this first**
> 0. UPDATE 2026-12-13: SOLVED for effects. See "What worked (event names to wavs)" at the end. 36 Welt wavs are in `assets/audio/welt/sfx/`. The text below is the earlier state.
> 1. Verdict (earlier): partly works. Unpacking the Wwise packs (`.pck`) and converting sounds (`.wem`) to wav works today (tested, 5 sounds, valid wav). Finding WHICH sound belongs to Welt does not work yet: the packs hold only numbers, no names.
> 2. Tools: our own small unpacker `tools/hsr_audio/` (the popular unpackers were not needed) plus `vgmstream-cli` r2168. Test files are in `C:\Users\Mustafa\Downloads\hsr\audio_test\`.
> 3. Next step needed: a list of event names (for example `Play_..._Welt_...`) from the game's data, then hash each name and look it up in the sound banks (see "Names").

## What is in the audio folder
Game folder: `E:\Games\Star Rail\Games\StarRail_Data` (WSL `/mnt/e/Games/Star Rail/Games/StarRail_Data`). All packs use the Wwise container `AKPK`.

| Where | Pack | Count / size | What it holds |
|---|---|---|---|
| `StreamingAssets/Audio/AudioPackage/Windows/` | `BanksN.pck` | 32 files, 63-87 MB each | Soundbanks (`.bnk`), 1069 in `Banks0`. A bank holds the events (the "play this" triggers), the mixing graph, and small sounds embedded inside (`DATA` section). |
| same | `StreamedN.pck` | 32 files, 67-96 MB | Loose `.wem` sounds (the longer ones that banks point to). `Streamed0` has 251. |
| same | `MusicN.pck` | 32 files, 43-84 MB | Music (not tested, not needed). |
| same | `ExternalN.pck` | `External0/1` 14 MB | External sounds; ids are 64-bit. |
| same | `Minimum.pck` | 4 MB | Small starter set (2 banks, 6 sounds). |
| `.../Windows/SFX/` | `ExternalN.pck` | 32 files, 228 MB total | More external sounds (ids 64-bit, 15 in `External0`). |
| `StreamingAssets/Audio/AudioPackage/Windows/DecodedBanks/` | empty | | |
| `Persistent/Audio/AudioPackage/Windows/English/` and `Japanese/` | `VoBanksN.pck`, `ExternalN.pck` | 6.8 GB English, 7.2 GB Japanese | Voice lines (downloaded later, all installed). `Extra.pck` (17 MB) sits beside them. Voice is not tested. |

Total of the StreamingAssets audio: 6.8 GB. Only one language tag exists in the base packs (`sfx`).

## Recipe (tested 2026-12-13)
Folders: `T=/mnt/c/Users/Mustafa/Downloads/hsr/audio_test` (each download and extraction in its own new folder).

1. Converter: download `vgmstream-linux.zip` from `https://github.com/vgmstream/vgmstream/releases/download/r2168/` into `$T/vgmstream_dl/`, unzip into `$T/vgmstream/`. The binary `$T/vgmstream/vgmstream-cli` runs straight in WSL (the Windows `vgmstream-win64.zip` is also available if needed). Version: r2168.
2. Unpack: `python3 -I tools/hsr_audio/extract_pck.py <pack.pck> <empty out folder> <s|b> <how many>` where `s` writes the sounds table as `<id>.wem` and `b` writes the banks table as `<id>.bnk`. It uses `tools/hsr_audio/akpk.py`, a ~40 line reader of the AKPK container (header, language list, then tables of banks, sounds and externals; each entry is id, block size, size, start block, language). The file id is the filename of the sound.
3. Convert: `$T/vgmstream/vgmstream-cli -o out.wav in.wem`. Sounds are "Custom Vorbis" (Wwise Vorbis), 32 kHz stereo (48 kHz for some), 16-bit.

Test result: `Streamed0.pck` first 5 sounds (161318, 223727, 423803, 895450, 955771; 2.9 s to 2:11 long) all converted; `file` reports valid RIFF WAVE PCM 16-bit stereo. (`ffprobe` is not installed in WSL; vgmstream's own duration output matched the file sizes.) Unpacking all 1069 banks of `Banks0` took a few seconds and 72 MB.

## Names: how to find "Welt" sounds (the open problem)
- Banks contain no readable names. Their ids and even the bank "names" (`SB_858350335`) are numbers. Plain search for "Welt" in all 1069 banks of `Banks0`: no hit. The bank name list section (`STID`) exists in only 83 banks and holds only numeric names.
- Wwise convention: an event id is the FNV-1 32-bit hash of the lowercase event name. Events are in the bank's `HIRC` section (object type 4). `Banks0` has 1101 events. `tools/hsr_audio/event_hash_check.py <folder of .bnk>` lists them and tests guessed names. Ten guessed names (`Play_Welt_Skill01` and similar) matched nothing, so real names must come from data.
- Where the names probably are: the Welt effect prefabs have a `MonoEffectPluginAudio` component on each effect (seen in the effects dump), but our dump tool did not print its fields, so the event name is not visible yet. Other candidates: the character skill/animation data in `Persistent/DesignData/Windows/*.bytes` and `StreamingAssets/DesignData` (not read yet; a plain search for `Play_Avatar` found nothing, they may be encrypted or binary), and the animation event tracks in the character's animation clips.
- Not tried: community lists of Wwise event names for HSR (would need research and maybe a mismatch with game version).

## Chain once names are known
event name -> FNV hash -> `HIRC` event -> action -> sound object -> source wem id (in a bank's `DATA`, embedded) or in `Streamed*.pck` / `External*.pck` -> wav. The `HIRC` walk (event, action, random/sequence container, sound) is not written yet; a tool like wwiser would do it.

## Cost to extract only Welt's sounds
- Disk: unpacking all `Banks*.pck` banks is about 2.4 GB (`Banks0` alone 72 MB); needed once because the names do not tell which pack holds the bank. Wavs for Welt: probably 50-200 files, under 100 MB.
- Time: the unpack is minutes for all banks; vgmstream converts a sound in well under a second. The expensive part is the work of getting names and walking `HIRC`, about one session of work, not machine time.

## What worked (event names to wavs, 2026-12-13)
**Event names.** The `MonoEffectPluginAudio` component on a Welt effect prefab holds the name as a length-prefixed string, but the JSON export prints no fields. The raw export does: `AnimeStudio.CLI ... --types MonoBehaviour --export_type Raw` writes `MonoEffectPluginAudio.dat` and the name is plain text in it. `tools/hsr_audio/dump_welt_audio_names.py <empty folder>` does this for every Welt effect prefab. Only 13 of 76 prefabs have the component; they give 7 names:
`Ev_Sfx_Eff_Avatar_Welt_00_Skill02_Ready`, `Ev_sfx_avatar_ultra_skill_loop_welt` (+ `_stop`), `Ev_sfx_avatar_ultra_skill_hit_welt`, `Ev_sfx_avatar_atk_maze_hit_welt`, `Ev_sfx_avatar_skill_maze_loop_welt` (+ `_stop`), `Ev_sfx_avatar_common_weaponeffect` (+ `_stop`, shared by all characters, not Welt only).
Not found in the data: the character prefab, camera timeline (`Character_Welt_00_Skill03_TimeLine`) and animation clips carry no audio names (checked with `tools/hsr_audio/scan_strings.py`, which prints Ev_/Play_ strings from raw MonoBehaviours; the `.anim` clips have no events). The names of the main attack sounds are not in anything we can read (the skill logic is in encrypted DesignData/Lua), so they were GUESSED from the pattern of the found names (`Ev_sfx_avatar_<atk|skill|ultra_skill>_<cast|hit|maze|loop>_welt`) and tested by hash against all event ids in all 32 `Banks*.pck`. Guessing is cheap (3,000 names in one 90 s run). Hits: `Ev_sfx_avatar_atk_cast_welt`, `..._atk_cast_hit_welt`, `..._atk_maze_welt`, `..._skill_cast_welt`, `..._skill_cast_hit_welt`, `..._skill_maze_welt`, `..._ultra_skill_cast_welt`, `..._die_welt`.

**HIRC walk.** `tools/hsr_audio/resolve_event.py <audio folder> <empty out folder> <names or @file>` reads the packs directly (no unpacking, ~90 s to index 129,000 objects). Bank version 135. Event (type 4: count byte, action ids) -> action (type 3; action type byte 4 = play; target id at offset 2) -> sound (type 2: plugin u32, stream type u8, source id u32, size u32) or container (types 5 and 6: children found by scanning for known ids, not a full parser) -> source id. Media lookup: the embedded media of a sound can sit in a DIDX/DATA of a DIFFERENT bank, so the lookup is global over all banks; otherwise in `Streamed*.pck`. Convert with `vgmstream-cli -o x.wav x.wem`.

**Result: 36 wavs** in `assets/audio/welt/sfx/` (mono 32 or 48 kHz): basic attack cast (2) and hit (3), skill cast (2) and hit (3), ultimate cast (2), hit (9), loop (1), skill02 ready (1), maze (overworld) attack (3), maze hit (3), maze skill (1) and loop (1), death (2), weapon effect (3, shared). Two sources of the ultimate (ids 179163742, 839856154) are in no pack we have (not in Streamed, Extra or any bank), so they are skipped.

**Still unknown.** (1) Which event is played at which moment of each move (the real timing lives in the encrypted skill config; use the cast/hit split and the clip lengths). (2) Events for the other moves (follow-up attack, assist, enhanced basic, technique) if they exist: more guesses are needed, or the DesignData must be decrypted. (3) Voice: English `VoBanks*.pck` hold the voice events; their names were not found in the effect data (voice is played from config, not from prefabs); guessing names like `Ev_vo_...` is possible with the same tool by pointing it at the VoBanks packs (the tool only reads `Banks*.pck` and `Streamed*.pck` for now, so a folder option for VoBanks and External is needed). Not done.
