# Session 2: game systems, screens and menus

> **Read this first.** You work on the game around the heroes: how it loads, its menus and its battle screens. You make no hero moves or effects. Read `README.md` in this folder first. Jobs 1 and 2 help every other session, so they come first.

**Prompt to paste:** `Read docs/handoffs/2026-12-26-owner-review/README.md and session-2-systems-and-menus.md in full and do session 2. Work in ~/gameboy-work/helper-2.`

## Jobs, in order

### 1. One list file per hero
The sounds, subtitles and face expressions of all heroes sit in three long files (`content/audio/audio.tres` has 2,774 lines). Every hero session writes in them, and that is where work clashes most. Look at splitting each into one file per hero that the game reads together. The tools that write them have to follow: `tools/voice/voice.py`, `tools/voice/moments.py`, `tools/anim/wire_move.py`, `tools/ult/ult.py`, `tools/pipeline/board.py`.

Do it at the very start, while sessions 1, 3 and 4 are still collecting references, and join it the same day. If it turns out larger than a day's work, leave it and tell the owner. The sessions can live with the shared files.

**Done when:** all three lists work per hero, the content check is clean and the voice and move tools pass their own tests.

### 2. Reloading eats 8.4 GB of memory
Pressing F9 in a battle reloads all game data. `reload()` in `game/content/content_registry.gd` loads a shared file again for every file that points to it, and all copies stay in memory. In Linux it takes 2 minutes. On Windows with 6 to 7 GB free it took 18, and it made the last full check run out of time.

**Done when:** each shared file is loaded once per reload, edited values still show up after F9, the peak memory is measured again and written down, and one full `tools/verify.sh` passes in a single run.

### 3. Loose ends in the screens
- The look switcher on team select has only been tried with the arrow key. Check mouse and gamepad.
- Look at Shirou's, Kenshiro's and Jotaro's portraits in the battle bar and on team select. Nobody has.
- After Madara's old ultimate the buttons came back 0.8 seconds late. Find out whether that happens after other ultimates too.

### 4. Menus
The screens that exist: main menu, options, team select, Collection, pause and results, plus the run's screens. The owner hasn't listed what they want changed. Take one picture of each screen, put them in one folder with the full `F:\` path, and write next to each what looks unfinished compared with Honkai: Star Rail's menus. Then ask the owner which to do first. Fix plain faults (cut-off text, wrong focus, missing sounds) without asking.

## Ask before you start

`CLAUDE.md` and `docs/STATE.md` still freeze the run, the shop, the back row and the support zone until the golden battle is finished. The owner now wants a session on "the game systems itself and UI and menus". Jobs 1 to 4 fit inside the freeze. Don't add or change a frozen system until the owner names it.

## Don't touch

Files named after a hero, except the list files in job 1. A new menu never means shop money or account progress: there is none.
