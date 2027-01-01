# Making Godot jobs faster on this PC: what the official sources say (31 December 2026)

> **Read this first**
> What this is: 12 minutes of web research on cutting Godot's import and start-up time for our many project copies. Nothing was run or changed.
> Verdict: nothing in the official sources forbids copying the import cache between copies of one project, and Godot's own docs say the cache can be carried to another machine. No magic flag makes a start faster; the gains are in not redoing imports and in measuring where the minutes go.
> Next step: run test 1 below (one command with `--benchmark-file`) so we know which part of a headless start is slow before changing anything.

## Words used here

- **Import**: Godot converts each model, picture and sound into its own format once. The results are the **import cache**, the folder `.godot/imported`.
- **`.import` file**: a small text file Godot writes next to each asset with its import settings. These are committed to git.
- **Headless**: Godot running with no window, no picture and no sound.
- **Flag**: a word starting with `--` added to the command that starts Godot.

Each finding says how sure it is: **read tonight** (I opened the page and quote it) or **from memory** (I know it from the engine but did not open a page tonight; treat it as a guess to test).

## Findings, biggest gain first

### 1. Copying the import cache into a new copy is supported in practice (read tonight)

- **What:** A new copy of the project with a copied `.godot` folder skips the import.
- **Source, official docs for 4.8:** imported files live in `res://.godot/imported/`; if they are erased "the asset or assets will be reimported automatically"; committing `.godot/` is not recommended for size, though it can shorten the reimport on another machine. So the cache is meant to be movable. <https://docs.godotengine.org/en/4.8/tutorials/assets_pipeline/import_process.html>
- **Source, a tested write-up (not an engine developer; Godot 4.7.2 on Linux, 300 pictures):** "Copy the hidden `.godot` folder into it so Godot doesn't reimport every asset" with `cp -r .godot ../<new folder>/`, then one `--headless --import`. Without the copy Godot printed `(Re)Importing Assets (300 steps)`; with it that line did not appear. <https://ziva.sh/blogs/parallel-ai-agents-godot>
- **What makes Godot redo a file (read tonight):** "the MD5 checksum of the source asset changes". MD5 is a fingerprint of the file's contents. Changed import settings also redo it.
- **Read tonight in the engine's source (newest code, not the 4.8 tag):** the cache file name is the asset's file name, a hyphen, and a fingerprint of its path inside the project: `get_imported_files_path().path_join(p_for_file.get_file() + "-" + p_for_file.md5_text())`. <https://github.com/godotengine/godot/blob/master/core/io/resource_importer.cpp> The path inside the project is the same in every copy, so the names match, whatever folder the copy sits in. Our own measurement agrees: 12,196 of 12,624 files had the same name and size in two helper folders (`docs/research/2026-12-31/godot-cache-on-ssd.md`, "What was measured").
- **Gain:** the 10 to 18 minute import of a fresh copy shrinks to the files that really differ.
- **Risk:** a different engine version would redo everything (from memory; all our copies use 4.8, so it does not bite). `uid` files are committed, so they are equal in every copy.
- **Hard links** (one file on disk shown in several folders): no official source covers them. From memory, the editor saves through a temporary file and then renames it (editor setting `filesystem/on_save/safe_save_on_backup_then_rename`, on by default), which is what makes hard links safe. Whether a headless import obeys it is **not verified**; the 10-minute safety test already written in `godot-cache-on-ssd.md` settles it. Symlinks (a folder that points at another folder): nothing found, and that doc already rules out one shared folder.
- **Applies to 4.8:** docs yes; the write-up was 4.7.2.

### 2. A fresh git copy makes Godot re-read every source file even when the cache is there (read tonight in the source, test the size of it)

- **What:** Godot first compares each file's "last changed" time with a list it keeps in `.godot/editor/`. If the time differs (`if (p_last_modification_time != p_modification_time)`), it reads the whole source file to fingerprint it (`String md5 = FileAccess::get_md5(p_path); if (md5 != source_md5)`), and may fingerprint the cache files too. Same fingerprint means no reimport (`return false; // Nothing changed.`), and the new time is remembered. A new git work folder gives every file a new time. So a copied cache still costs one full read of all models and pictures, and possibly of the 2.8 GB cache, from the hard disk. <https://github.com/godotengine/godot/blob/master/editor/file_system/editor_file_system.cpp> (newest code, not the 4.8 tag)
- **Fix to test:** after copying the cache, run `--headless --import` once and time it; then time a second run. If the first is much slower, that is this effect, and the cure is to copy the source files' times from the master folder too (`rsync -t` over the same files) before the first run.
- **Gain:** unknown; possibly most of what is left of a fresh copy's import. **Risk:** none, it is a measurement. **Sure for 4.8:** fairly; the logic was read in the newest code, not in the 4.8 tag.

### 3. Measure where a headless start spends its minutes (read tonight)

- **Flag:** `--benchmark` ("Benchmark the runtime and print it to console") and `--benchmark-file <path>` ("save it to the given file path, in JSON format. `<path>` should be absolute"). <https://docs.godotengine.org/en/4.8/tutorials/editor/command_line_tutorial.html>
- **Gain:** none by itself; it tells us whether the minutes are engine start, script loading or our own loading of 50 models. **Risk:** none. **4.8:** yes, the 4.8 page lists it.

### 4. Textures are imported a second time the first time they are seen on a 3D model (read tonight)

- **What:** "Detect 3D": when a picture is first used in a 3D scene "the compression mode is changed to VRAM Compressed" and "The texture is also reimported automatically." This rewrites the `.import` file. <https://docs.godotengine.org/en/4.8/tutorials/assets_pipeline/importing_images.html>
- **Why it matters:** if those rewritten `.import` files are not committed, every fresh copy imports those pictures twice. A forum user saw exactly this after each checkout ("compression and RGB channel remaps added" to `.import` files). <https://forum.godotengine.org/t/repeat-imports-of-unchanged-assets-using-source-control-git/125706>
- **Check:** after a fresh import in a clean copy, see whether git shows any changed `.import` files. If yes, commit them once.
- **Gain:** removes a double import for those pictures. **Risk:** none. **4.8:** yes.

### 5. `--import` is the right way to import, and export commands already include it (read tonight)

- **Flag:** `--import`: "Starts the editor, waits for any resources to be imported, and then quits. Implies `--editor` and `--quit`." `--export-pack` "Implies `--import`". Added by <https://github.com/godotengine/godot/pull/90431> (merged for 4.3), which replaced the old trick `--editor --quit-after 1000`.
- **Gain:** nothing new, we use it. It confirms there is no faster official import route. **Risk noted in the pull request:** a reviewer doubted that every kind of resource is covered when importing on several threads; if an import ever ends with files missing, run it a second time.

### 6. Importing on several processor threads: on by default, and a known cause of freezes (read tonight)

- **Setting:** `editor/import/use_multiple_threads`, default `true` (4.8 class reference). <https://docs.godotengine.org/en/4.8/classes/class_projectsettings.html>
- **Gain when it was added:** 64 large pictures imported in 7 seconds instead of 46 on a 12-thread machine. <https://github.com/godotengine/godot/pull/47343>
- **Risk:** in 4.7 on Windows, reimporting many files could freeze for ever; the fix was `import/use_multiple_threads=false` under `[editor]` in `project.godot`. <https://forum.godotengine.org/t/godot-4-7-crashes-when-its-reimporting-a-lot-of-files/141845> The issue behind it, <https://github.com/godotengine/godot/issues/114121>, is about importing 3D models (`.glb` and `.fbx`), is still **open** with no fix, and users report it on 4.5.1, 4.7 on Linux, 4.7.2 and 4.8 beta 4. One user traced the hang to the picture compressor that runs on the graphics card (`BetsyCompressor`). So if one of our imports ever hangs without end, this is the first suspect, and the setting below is the workaround. The original reporter said turning it off "did not noticeably slow imports".
- **For us:** on a spinning disk, many threads reading at once can be slower, and they use more memory. Worth one timed import with it off. It can be set per copy in an `override.cfg` file without touching `project.godot` (from memory).

### 7. Flags that do not save time, so stop looking (read tonight)

- `--headless` already means "`--display-driver headless --audio-driver Dummy`", so adding a dummy sound or picture driver gains nothing.
- `--no-header` only hides the version line. `--quit-after <n>` stops after n frames; it does not shorten loading.
- `--recovery-mode` starts the **editor** with "tool scripts, editor plugins, and GDExtension addons" off. It is meant for crashes; it would also switch off GdUnit4, so it is no use for tests. Whether it speeds up `--import`: not tested.
- All from <https://docs.godotengine.org/en/4.8/tutorials/editor/command_line_tutorial.html>.

### 8. GdUnit4: many files in one process is the supported way (read tonight)

- **Options:** `-a <folder or test file>` may be repeated ("You can specify one ore more directories for execution"); `-i <suite or suite:test>` skips some; `-c` runs everything "instead of stop after first failure"; `-rd <folder>` sets the report folder; `-rc <count>` how many old reports are kept (default 20). <https://godot-gdunit-labs.github.io/gdUnit4/latest/advanced_testing/cmd/>
- **`--ignoreHeadlessMode`:** in the newest source it is "Deprecated, has no effect anymore. Headless mode is supported by default." <https://github.com/godot-gdunit-labs/gdUnit4/blob/master/addons/gdUnit4/src/core/runners/GdUnitTestCIRunner.gd> Whether our 6.2.3 still needs it: not checked (I did not open `addons/`).
- **Speed options:** none found. No documented switch turns off the HTML report.
- **For us:** `docs/testing.md` already measured this (three files: 30 seconds together, 60 apart). The official docs back it; nothing more to gain from options.

### 9. Model and picture import settings that cost time (mixed)

- **Read tonight:** picture mode "VRAM Compressed" loads "Fast" and cuts video memory "by a factor between 4 and 6"; "Lossless" loads "Slow". "Basis Universal" has "slow compression times". The default lower-quality compression is "the faster" one; the High Quality tick box is the slower one. `Process > Size Limit` shrinks a picture on import. (importing_images page above.)
- **Read tonight, 4.8 docs:** each model's import settings include "Generate LODs" (it "generates lower detail variants of the mesh which will be displayed in the distance"); the page says turning it off can reduce the file size and speed up importing. The same is said of "Ensure Tangents" when the model has none. "Create Shadow Meshes" builds extra meshes for shadows. Animation "Trimming" and "Remove Immutable Tracks" can shrink files and memory. <https://docs.godotengine.org/en/4.8/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html>
- **For us:** with a fixed camera close to the fighters, the lower-detail copies are probably never shown. Turning "Generate LODs" off changes every model's `.import` file, so every copy reimports all models once.
- **Gain:** unknown until measured on one model. **Risk:** slightly more drawing work if a model is ever far away. **Sure for 4.8:** yes for the options; the size of the gain is not measured.

### 10. WSL: keep Linux-run projects on the Linux side (read tonight)

- Microsoft: "For the fastest performance speed, store your files in the WSL file system if you are working in a Linux command line"; a `/mnt/` path works "but your performance speed will improve" on the Linux side. <https://learn.microsoft.com/en-us/windows/wsl/filesystems>
- **For us:** helper folders are already on the Linux side, and the main folder on `/mnt/f` is read by the Windows Godot, which is also the right pairing. The pairing to avoid is the Linux Godot reading `/mnt/f` or `/mnt/c`; `docs/testing.md` already measured that at about 10 MB per second. Nothing new to do.

### 11. Every copy shares one save folder unless told otherwise (read tonight)

- Godot names its private data folder after the project, so copies can overwrite each other's saves. Fix per copy, in an `override.cfg` file: `config/use_custom_user_dir=true` and `config/custom_user_dir_name="<own name>"` (both exist in the 4.8 class reference, defaults `false` and empty). Source: the ziva.sh write-up above.
- **For us:** `tools/test_parallel.py` already gives each part its own folder (`docs/testing.md`). Whether single helper runs do: not checked. This is about safety, not speed.

### 12. Release notes 4.5 to 4.8 on import speed (barely covered)

- 4.6 development notes: the picture compressor now converts on the graphics card "for faster compression", and low-detail mesh generation changed. <https://godotengine.org/releases/4.6/> A headless import has no graphics card, so the first one probably does not help us (from memory).
- 4.8 release page (first three quarters read): nothing about import speed, start-up time or headless mode. It adds texture streaming (pictures load bit by bit depending on distance to the camera) and an import option to keep cut-out edges crisp; neither speeds up our jobs. <https://godotengine.org/releases/4.8/>
- 4.5 and 4.7 notes: not read.

## Five things to try first

1. **Find the slow part.** In one idle helper folder: `tools/heavy.sh tools/godot.sh headless --benchmark-file /abs/path/bench.json --script tools/validate_content.gd` (adjust to how the content check is really started). Read which stage holds the minutes. Decides everything else.
2. **Hard-link safety test.** The 10-minute test already written in `docs/research/2026-12-31/godot-cache-on-ssd.md`, "Exact steps", step 1. Pass means new copies get a cache in seconds.
3. **Copied cache, first run against second run.** In a fresh copy with a copied cache, time `--headless --import` twice. A slow first run means Godot is re-reading every source file because of new file times (finding 2); then try copying the times across first.
4. **Is git clean after an import?** In a fresh copy, after the import, look for changed `.import` files. If there are any, commit them (finding 4).
5. **Import with one thread.** In one copy, add `import/use_multiple_threads=false` under `[editor]` in an `override.cfg`, delete a few hundred cache files, and time the import with and without it while the disk is busy (finding 6).

## Not checked

- Nothing was run. Every gain above is from sources or memory, not measured here.
- The engine source was read in its newest version, not at the 4.8 tag. The hard-link reasoning (Godot saves through a temporary file, then renames) still rests on memory.
- Whether an engine version change throws the whole cache away: no version check was seen in the one source file read; not followed further.
- Release notes for 4.5 and 4.7, and the last quarter of the 4.8 page.
- The project settings for picture compression on the graphics card, and whether a headless import uses it at all.
- Our GdUnit4 6.2.3 copy in `addons/` (only the newest online source was read).
- Running tests from an exported game pack instead of the project folder, which might skip loading work: no source read.
- Godot's GitHub issues about WSL2 itself: none searched.
