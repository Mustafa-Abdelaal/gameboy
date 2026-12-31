# Using less memory for each Godot job

Written 31 December 2026. Reading only: nothing was run in Godot and no tracked file was changed.

> **Read this first**
> Every test job loads the whole game first, about 1.8 GB of pictures, models and animations.
> Try first: load it only when something asks (a few lines of code), then shrink the pictures (about 1 GB of the 1.8).
> Sharing import results between work folders saves disk time, not memory.

## Words used on this page

- **Windowless ("headless") Godot:** Godot run from a command, with no window, picture or sound.
- **Import:** Godot turning models and pictures into its own format, kept in a `.godot/` folder.
- **Content:** the `.tres` files under `content/` that hold heroes, moves and every gameplay number.
- **Autoload:** a script Godot starts by itself, before anything else, every time the project runs.
- **Peak memory:** the most memory a job held at any one moment.
- **Texture:** the picture wrapped around a 3D model.

## What does one job weigh today?

From this PC's own log (`~/.cache/gameboy-heavy-peaks.tsv`), 31 December, jobs on the Linux Godot that
ended well. "Half under" is the middle job. "9 in 10 under" shows the heavy end. Numbers are in MB.

| Job | How many | Half under | 9 in 10 under | Biggest |
|---|---|---|---|---|
| One test file | 23 | 2325 | 2743 | 3047 |
| Several test files in one call | 54 | 2520 | 3202 | 3469 |
| Content check (`tools/validate_content.gd`) | 47 | 2302 | 3037 | 3283 |
| Import | 68 | 800 | 2489 | 3102 |

- Jobs after 13:00 were heavier. The content check's middle job was 3037 MB, several test files 3105 MB
  (only 9 and 15 jobs, so a rough figure).
- The log has no column with the command itself, only a kind of job.
- Several test files in one call cost about the same memory as one file. That is already the rule in
  `docs/helper-brief.md`, so there is nothing new to do there.

## Why is a windowless Godot so big here?

**Because it loads the whole game before doing anything.**

1. `project.godot` has an autoload called `Content`. When it starts, it loads every `.tres` and `.res`
   file under `content/` (`game/content/content_registry.gd`, `load_all`). There are about 1,400.
2. A hero's data file points straight at his model, moves and pictures. Godot loads whatever a file
   points at, so the chain pulls in about 3,000 files.
3. Godot runs autoloads for command-line scripts too, tests and checks included
   ([Godot 4.8 source, `main.cpp`](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/main/main.cpp)).
4. With no window there is no graphics card to hand pictures to, so Godot keeps its own copy of every
   texture in ordinary memory
   ([4.8 source](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/dummy/storage/texture_storage.h)).
   It does the same with model shapes
   ([4.6 source](https://raw.githubusercontent.com/godotengine/godot/4.6-stable/servers/rendering/dummy/storage/mesh_storage.h)).

The evidence from this repo: the empty "does Godot start" test takes 2285 MB (a note in `tools/heavy.sh`),
while an import, which does not start `Content`, is often only about 800 MB.

**`preload` is not the cause.** `preload` means "load this file as soon as the script is read". There
are 77 such lines in `game/`, and 53 of them load shaders (small programs that colour the screen).
Changing them to `load` (load when the line runs) would gain very little.

## What is in the files it loads?

I added up, from the files themselves, what each one takes once loaded. This is a calculation on one
work folder's copy, not a measurement in Godot.

| Kind | Files | MB |
|---|---|---|
| Pictures stored as plain pixels | 666 | 1027 |
| Animation and shape files | 133 | 326 |
| Pictures already compressed for the graphics card | 149 | 278 |
| Models | 105 | 143 |
| Everything else (data, scenes, scripts) | about 2000 | 7 |
| **Total** | **3057** | **1781** |

That leaves about 0.5 GB of the 2285 MB smoke test for Godot itself, which fits the other figures.

What one folder of `content/` pulls in on its own (folders share files, so these do not add up):

| Folder | MB |
|---|---|
| `skins`, `run`, `presentation` | about 1300 each |
| `characters`, `meta` | about 1100 each |
| `endless`, `encounters` | about 550 each |
| `enemies` | about 200 |
| `moves`, `statuses`, `balance`, `weapons`, `upgrades` | about 1 or less |

So a test of battle rules that loads only moves, statuses and balance numbers needs almost none of it.

## Ideas, best saving for the work first

### 1. Load content only when something asks for it (windowless runs only)

- **What:** today `Content` loads everything the moment Godot starts. Instead, in a windowless run it
  would load the first time some code asks for `Content.registry`. The real game, with a window, keeps
  loading at the start as it does now.
- **Saves:** for a test that never asks, probably 1.5 GB or more of its 2.3 GB. This comes from the
  table above, not from a Godot run. A test that does ask saves nothing.
- **Who benefits:** 36 of 200 test files name `Content.` themselves. Others reach it through game code,
  so the number of files that gain is somewhere below 164. At least 32 never mention content, models or
  scenes at all. A job with several files saves only if none of them asks.
- **Risk:** low. A test that counted on everything being loaded first could behave differently. A full
  test run would show it.
- **Work:** about 10 lines in `game/content/content.gd`. Sonnet.
- **Experiment:** run this before and after the change, in one work folder, then read the last line of
  the log: `tools/heavy.sh tools/test.sh res://tests/unit/combat/test_heal.gd`

### 2. Store hero pictures compressed for the graphics card

- **What:** each picture has a small settings file (`.import`). 666 of the loaded pictures are kept as
  plain pixels. Godot can instead keep them "compressed for the graphics card", which takes 4 to 6 times
  less memory, or cap their size
  ([Godot docs, importing images](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html)).
- **Saves:** up to about 750 MB on **every** job that loads the game (tests, content check, and the game
  itself), if all 1027 MB shrank 4 times. Some will have to stay as they are, so expect less.
- **Risk:** this changes how things look (blurry edges, colour bands). Some hero "light map" pictures are
  not really pictures: their colours are instructions for the cartoon shading, and compression can break
  that. The four biggest pictures (34 MB each) are of this kind, so halving their size may be safer.
  Every work folder has to import those pictures again.
- **Work:** medium: change the settings files by script, then the owner looks at the heroes. Opus.
- **Experiment:** in a throwaway work folder, run
  `sed -i 's|^compress/mode=0$|compress/mode=2|' assets/characters/*/*.png.import`, then
  `HEAVY_MB=4000 tools/heavy.sh tools/godot.sh import`, then
  `tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`, and read the log.

### 3. Let rule tests ask for one hero, not all of them

- **What:** after idea 1, give tests a small way to load only the files they need. Some already do
  (`load("res://content/characters/welt.tres")` loads one hero and what he points at).
- **Saves:** probably most of the 1.8 GB for a test that only needs moves, statuses and numbers. Unknown
  until measured. It only matters for files that now use `Content.registry`.
- **Risk:** tests stop noticing a broken file elsewhere. The content check still catches that.
- **Work:** medium, one test folder at a time. Sonnet.
- **Experiment:** `tools/heavy.sh tools/test.sh res://<one changed test file>`

### 4. Limit how many memory pools Linux keeps (`MALLOC_ARENA_MAX`)

- **What:** Linux gives a busy program several separate pools of memory. A setting caps their number
  ([manual](https://man7.org/linux/man-pages/man3/mallopt.3.html)). No administrator rights needed.
- **Saves:** unknown until measured. Do not expect much.
- **Risk:** Godot may run a little slower.
- **Work:** one line in `tools/godot.sh`, only if the test shows a gain. Sonnet.
- **Experiment:** `MALLOC_ARENA_MAX=2 tools/heavy.sh tools/test.sh res://tests/unit/test_smoke.gd`
  (then the same without the first part, and compare).

### 5. Data files name a model's path instead of holding the model

- **What:** a hero's data would store where his model is, and load it only when a battle needs him.
- **Saves:** probably the most of all, for every job and for the game's own start. Unknown until measured.
- **Risk:** high. Many files and much code change, and a mistyped path shows up later than it does now.
- **Work:** large. Opus. Do it only if ideas 1 to 3 are not enough.
- **Experiment:** `tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd` on a
  branch where one hero has been changed.

### 6. Run tests against a stripped copy of the game

- **What:** Godot can pack the game with pictures and materials swapped for empty stand-ins, made for
  game servers
  ([docs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html)).
- **Saves:** unknown. The page talks about file size, not memory, and does not mention model shapes.
- **Risk:** the pack must be rebuilt after every change, and tests that look at pictures would fail.
- **Work:** large. Not recommended now.
- **Experiment:** `tools/heavy.sh tools/godot.sh headless --export-pack <preset> /tmp/test.pck`, then run
  one test with `--main-pack /tmp/test.pck`.

## Godot's own switches

None of these is worth a change
([command line docs](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html), current stable version).

- `--headless` already picks the empty screen driver and the silent ("Dummy") sound driver, so adding
  `--audio-driver Dummy` does nothing more.
- `--rendering-driver` chooses how to talk to a graphics card. With no window there is nothing to choose.
- `--disable-render-loop` stops drawing unless asked. There is no drawing here to stop.
- `--import` opens the editor, imports, and quits. It is already what `tools/godot.sh import` does.
- Importing on one processor core is a project setting. A forum report says it stopped crashes during
  big imports in 4.7
  ([thread](https://forum.godotengine.org/t/godot-4-7-crashes-when-its-reimporting-a-lot-of-files/141845)).
  It gives no memory figure, and imports here are mostly small.
- I found no new memory-saving switch in 4.6 to 4.8. I did not read every release note, so this is not proof.

## Which tests load models or content?

A count of files whose text mentions them. A test can also reach them through game code, so "neither" is
the most certain column.

| Test folder | Files | Name a scene or model | Name content | Neither |
|---|---|---|---|---|
| `tests/integration` | 37 | 29 | 26 | 2 |
| `tests/unit` (top level) | 29 | 14 | 18 | 8 |
| `tests/unit/battle` | 80 | 34 | 68 | 8 |
| `tests/unit/combat` | 14 | 0 | 5 | 9 |
| `tests/unit/animation` | 10 | 3 | 7 | 3 |
| `tests/unit/run` | 11 | 3 | 9 | 2 |
| `tests/unit/tools` | 10 | 4 | 6 | 1 |
| `tests/unit/ui`, `audio`, `gallery`, `animation_ui` | 8 | 0 | 2 | 6 |

The test tool (GdUnit4) runs all the files you give it inside one Godot
([its command line page](https://mikeschulze.github.io/gdUnit4/advanced_testing/cmd)).

## Sharing the import cache between work folders

- A new work folder already gets a copy of another folder's `.godot/`, so it does not import everything
  again (`tools/worktree.sh new`). `tools/worktree.sh next` does not copy; the work list already has a row
  for that (`F13`, one command to join, push and import).
- Making folders share identical files to save disk reading is also on the list already (`F12`, work
  folders share their game files).
- **It saves disk space and time, not memory.** A Godot process loads its own copy either way.
- **Do not point two folders at one `.godot/imported` with a link.** Two imports could write the same file
  at once, and folders on different versions of a picture would overwrite each other. This is my reasoning;
  I found no Godot page that promises it is safe.

## Linux and Windows settings

What this PC has now (read today): Linux is allowed 10 GB, with 4 GB of swap (disk used as extra memory)
on an ordinary disk partition. I found no compressed swap, and adding one needs administrator rights.

- `ulimit -v` caps what a program may ask for. It saves nothing, and Godot asks for far more than it uses,
  so a tight cap would crash good jobs. The memory guard already picks what to stop. Not recommended.

## For the owner

- **Windows file `.wslconfig`** ([Microsoft's page](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)).
  Yours says `memory=10GB` and `swap=4GB`.
  - `memory` is how much of the PC Linux may use. Raising it leaves less for Windows and your own games.
  - `swap` is disk used when memory is full. More swap on your slow disk would not speed anything up.
  - `autoMemoryReclaim` controls handing unused memory back to Windows. You have not set it, so the default
    (`dropCache`, hand it back at once) applies. It also throws away files Linux was keeping in memory,
    which may make the slow disk work harder. Trying `gradual` is your choice; the effect is unknown.
  - My pick: change nothing until idea 1 is measured.

## Rows ready for the work list

| Item | State | Model | Notes |
|---|---|---|---|
| MEM1 Windowless runs load content only when asked | READY | Sonnet | `game/content/content.gd`. Done when the peak of `tests/unit/combat/test_heal.gd` is written down before and after, and a full test run passes. |
| MEM2 Rule tests load only the files they use | READY, after MEM1 | Sonnet | Start with `tests/unit/combat`. Done when the folder's peak is written down before and after. |
| MEM3 Measure the memory pool setting | READY | Haiku | Two runs of the smoke test, with and without `MALLOC_ARENA_MAX=2`. Change `tools/godot.sh` only if it saves over 100 MB. |
| MEM4 Try compressed hero pictures and show the owner | READY for the trial, FOR OWNER to keep | Opus | Throwaway work folder. Done when the content check's peak before and after is written down and there are side-by-side stills of each golden-four hero (Welt, Madara, Archer, Alice). |
| MEM5 Data files hold model paths, loaded when needed | FOR OWNER | Opus | Large change to shared code. Decide after MEM1 and MEM2 are measured. |
