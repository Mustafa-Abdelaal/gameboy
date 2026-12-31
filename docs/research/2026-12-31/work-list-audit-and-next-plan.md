# Audit of the work list and a plan for the next five hours

> **Read this first.** Finish and join what is already built (Himeko, the seven run faults, level balance, placeholder removal) before starting anything big.
> Stop joining into the main game at about 21:30, so it can load and be checked before you play.
> Eleven rows need a new state, mostly because two pages wrote down the same work twice.

Written 31 December, about 18:40, from `docs/queue.md`, the git history and the work folders. Nothing was run or changed.

Words used here:

- A **row** is one line of work in the queue, with a short code such as `R13`.
- **Godot** is the program the game is made in. A **Godot job** is one run of it with no window (tests, a data check, or an import).
- An **import** is Godot loading new pictures and models into the game.
- A **film** is a short recorded video of the game, made on the graphics card, one at a time.
- **Blender** is the 3D program that prepares models and animations.
- A **work folder** is a helper's own copy of the game, and its **branch** is that copy's line of saved changes.
- To **join** is to bring a branch into the main game.

## What is going on right now

- About a dozen Godot jobs were open in the line at 18:34, and only two or three can run at once.
- Built but not yet joined: Himeko (`helper-4`), run faults (`helper-16`), placeholder removal (`helper-11`), level leftovers (`helper-10`), the Madara light camera (`helper-15`), the motion tool (`helper-8`, the shared tool that eases movement in and out), and the memory guard fix (`check`).
- `helper-2` has nothing unjoined and can be reused.
- `helper-1`, `helper-3`, `helper-7`, `helper-9` and `helper-14` hold parked, unjoined work (Shirou, Raiden Shogun, Kiana, Raiden Mei, Kenshiro and Sonic). Leave them.
- Every row marked "running" does have a folder with saved or unsaved changes. None is empty.

## Audit of the queue

### State changes

| Row | What it is | Change |
|---|---|---|
| `GW3` | Archer's sword-throw light attack | Close; same work as `G5` |
| `GW4` | Madara's basic and entrance from the pack | Close; covered by `MC1`, `MC4`, `MC7` |
| `GW5` | Watch Madara's light and Alice's arms | Merge into `G3`; copy the Alice check there |
| `GW7` | Madara's heavy with the real blue giant | Merge into `MC3`; keep "lighter dust" |
| `P12` | No "PLACEHOLDER" text for players | Close; same work as `TX3` |
| `TX1` | Team screen shows real health and attack | Merge into `R13`, already built in `helper-16` |
| `L46` | Fix stale docs and a skill | Merge into `L27`, with `R21` (level docs) |
| `H2` | Kits (moves and numbers) for new Star Rail heroes | Locked until Blade or Silver Wolf joins. Acheron and Kafka are done; Himeko and Jingliu are in their folders |
| `G3` | Madara's light attack | "For owner" to "built, not joined": `helper-15` has commit `04b3a86b` |
| `MO7` | Hair, cloth and breathing for every other hero | Locked. Polish is for the four main heroes only |
| `F11` | Memory guard's stuck line | "Running" to "built, in review, waiting to join" |

### Other fixes to the text

| Row | Problem | Change |
|---|---|---|
| Film priority, `F8` | Two rows are called `F8` (the other is the clip index) | Rename the film one `F22` |
| `R14`, the script that clicks real buttons | Its script is unsaved in `check`, which now holds `F11` | Commit `tools/capture/run_through.gd` and its `.uid` now; drop "keep that folder as it is" |
| `GW8`, own sounds for Alice and Madara | Madara's half is `MC2` and `MC9` | Cut to Alice only |
| `GW9`, own assist moves for Madara and Alice | Madara's half is `MC6` | Cut to Alice only |
| `R2`, real enemies | Says enemies show a letter for a face | Delete; fixed in `98de4cf0` |
| `R8`, shops | Says drag-to-sell is not built | Delete; built in `cb99d3cd` |
| `H1`, Star Rail heroes | Lists Acheron and Kafka work already done; 2,000 characters | Start with one "Next:" line each for Himeko, Jingliu, Blade, Silver Wolf |
| `H40`, real moves for stock-move heroes | Next step buried | One line per hero: folder, next command |
| `U4`, team select; `U6`, options and pause | "What remains" notes look older than the joins | Check once, then delete |
| `F5`, films on the graphics card | Morning page says it is saved in `helper-15` | It is on branch `f5-build-films` |
| `H56`, new battle rules | Its design page warns about Dax, a placeholder being removed | Ignore the Dax risk once `R11` joins |
| `F21`, flash limit (keeps bright flashes safe) | Edits a test that the placeholder removal also edits | Start only after `R11` joins |
| `R1`, `R2`, `R11` details | Name heroes and enemies being removed | Move to the done file with `F17` (the short-queue row) |

### Contradictions

- The queue's "demo night" section still says to stop at 95% of usage and wait for a reset. The owner lifted that. Delete it.
- The same file says ten, 16 and five helpers in different places, and the old "Welt's ultimate goes first and alone" rule is still there. Keep only the newest section.
- The handoff says "strongest model first"; the owner's 13:47 rule says cheapest that does the job well. The queue is right.
- The handoff still asks where to buy back-row places. Player levels replaced that.
- The handoff allows four imports at once; memory allows about three Godot jobs.
- `R16` and `R19` (weapon shop in every run, reachable levels) say Haiku; a Sonnet helper is doing them. `R11`, `P1` and `H21` (Storm heroes) say Sonnet; Opus is doing them.

### Rows with no "done when"

- **Already covered:** the menu rows `UX1` to `UX10` and the test rows `T2` to `T5` say elsewhere how to check them. No change needed.
- **Add one line:** the Madara pack rows `MC1`, `MC2`, `MC4` to `MC13`; golden-four rows `GW10` to `GW12`; sound rows `SV1` to `SV8`; text rows `TX2` to `TX5`; enemy rows `E1`, `E4`, `E5`; `R17` (balance bot), `R21`, `H55` (Genshin name list), `L23` (drawing speed), `L27`.
- **Suggested line:** "stills or a test show the change, the data check passes, committed".

## What the open rows need

Every row also needs a free work folder, except a coordinator's one-line edit. Job counts are rough guesses.

### Nothing but an editor (check later, in a batch)

| Row | What | Model |
|---|---|---|
| `TX2` | Cut "Placeholder numbers." from move texts | Sonnet |
| `TX3` | Real move texts for Kiana, Phainon, Gilgamesh | Sonnet |
| `TX4` | Fix five wrong sentences | Sonnet |
| `L27` | Bring stale pages up to date | Sonnet |
| `R21` | Docs match the level system | Haiku |
| `F15` | Helper brief and manual agree | Sonnet |
| `F17` | Shorten the queue | Haiku |
| `SV1` | Icons for Acheron and Kafka (download) | Haiku |
| `SV3` | Sound tool reads the Japanese voices | Sonnet |
| `MC2` | Unpack Madara's pack sounds | Sonnet |
| `F8` (film) | Films run at normal priority: one line in `tools/capture/hidden_desktop.ps1`, then one real film | Sonnet |

### One to three Godot jobs

| Row | What | Jobs | Model |
|---|---|---|---|
| `T2`, `T3`, `T4`, `T5` | Missing tests | 1 to 2 each | Sonnet; Haiku for `T5` |
| `R17` | Balance bot plays the level rules | 2 | Sonnet |
| `R18` | Enemies grow with the run | 3 to 4 | Opus |
| `E4` | Enemies use burn, slow and the like | 2 | Sonnet |
| `R22` | Screen asks the rules about merging | 1 to 2 | Sonnet |
| `F19` | No-numbers check covers run rules | 1 | Sonnet |
| `F21` | Sword effect obeys the flash limit | 2 | Opus |
| `TX5` | Saber's light hits several times | 2 and a still | Sonnet |
| `F13`, `F12`, `F16`, `F14` | Speed up how we work | 1 to 3 | Sonnet or Opus |
| `R14` | Click through a run | 2 long ones | Haiku |

### Imports and several jobs (new heroes and enemies)

| Row | What | Also | Model |
|---|---|---|---|
| `E1` | One more enemy, already exported | 1 import | Sonnet |
| `E3`, `E5` | More enemies | imports, Blender | Opus, Sonnet |
| `E6`, `E8`, `E9` | New bosses | imports | Sonnet, Opus |
| `H1` rest | Blade, Silver Wolf | imports, Blender | Sonnet |
| `H51`, then `H22` | Josuke, then the JoJo route | Blender | Sonnet |
| `H10`, `H11` | Genshin heroes | Blender | Sonnet |
| `H55` | Genshin name list | one 85-minute job | Haiku |
| `H40` | Real moves for stock-move heroes | films | Sonnet |

### Pictures or films

| Row | What | Model |
|---|---|---|
| `UX1` to `UX10` | Menu and battle screen polish (stills) | Sonnet; Opus for `UX2` |
| `L23` | Drawing speed in battle (graphics card) | Sonnet |
| `MC1`, `MC13` | Pictures of the Madara pack (Blender stills) | Sonnet |
| `MC4`, `MC5`, `MC6`, `MC8`, `MC10` | Madara moves from the pack (films) | Sonnet |
| `MC7`, `MC11`, `MC12` | Madara basic, hands, stance | Opus |
| `GW10`, `GW12` | Body faults; check faces and trails (films) | Sonnet |
| `GW11` | Missing voice lines | Sonnet |
| `SV2`, `SV4` to `SV8` | Sounds, splash art, stand-in effects | Sonnet |

### Waiting for the owner

- Which way for heroes that cannot stand in the back row (`R15`).
- Stunned ultimates and buying with a full bench (`T6`).
- The new battle rules the hero kits need (`H56`).
- Second runs of the four main heroes' big moves (`GW1`, `GW2`, `GW6`) and the real blue giant (`MC3`).
- Tough enemies earlier (`E2`) and the Cannoneer's name (`E7`).
- Downloads for more JoJo heroes (`H52` to `H54`), a splash picture for Jotaro (`SV10`), a faster disk (`F18`), Kushina (`H57`).

### Rows that must not run together

| Shared files | Rows | Rule |
|---|---|---|
| Battle code, `game/battle/` | `R11`, `R13`, `F21`, `F9` (each hero's own camera list), `UX1`, `UX5` | One at a time |
| Run rules, `game/run/` | `R13`, `R18`, `R22`, level leftovers | One at a time |
| Run screens, `game/run_ui/` | `R13`, `R22`, `UX2` to `UX4`, `UX6` to `UX10` | One at a time, after `R13` |
| `content/run/run.tres` | `R16`, `R19`, `R18`, `E1` to `E9`, every new hero | Join one by one |
| `content/meta/meta.tres` | Himeko, Jingliu, Storm heroes | Join one by one |
| `pipeline/board.json` (import progress list) | `R11`, every import | Coordinator settles it at each join |
| `tools/heavy.sh` (memory guard) | `F11`, `F14`, `F12` | `F11` first |
| Same hero | the `MC` rows; `G5` with `GW12`; `TX3` with `R13` (Gilgamesh, Phainon names) | One at a time |

## Plan for the next five hours

At 7 to 9 minutes a job and three at once, there is room for about 20 Godot jobs an hour. The line already holds most of the first hour.

### 18:40 to 19:45: join what you would see broken

Join in this order, one at a time, merging the main game into the folder first:

1. **Himeko and the Acheron and Kafka stat fix** (`helper-4`, row `H1`). This repairs the one failing test.
2. **The seven run faults and honest counters** (`helper-16`, rows `R13` and `R20`). Merging that looks broken, a counter that never fills, wrong weapon pictures.
3. **Placeholder heroes out and Kiana's pistol** (`helper-11`, rows `R11` and `P1`). It is big (146 content files). If it is not through by 20:30, leave it for tomorrow.
4. **Levels you can reach, weapon shop, boss strength** (`helper-10`, rows `R16` and `R19`).
5. **Memory guard fix** (`check`, row `F11`), at a quiet moment.

Use `helper-2` now for one no-Godot helper on move texts (`TX2`, `TX4`, and `TX3` for Kiana only; Gilgamesh and Phainon after join 2).

### 19:45 to 21:30: smaller visible things

1. **Click through a run with real buttons** (`R14`), run on the main folder's state after join 4. It covers save, continue and pause, which nobody has tried. Check first that it cannot delete the owner's saved run.
2. **Battle boxes that cover each other** (`UX1`), after join 3.
3. **Madara's light in a real battle** (`G3`), join `helper-15` once its stills are clean.
4. **Acheron and Kafka icons** (`SV1`).
5. Join Jingliu (`helper-5`) only if her stills are clean by 21:00; she goes straight into the run's shop.

Films, one at a time, in this order: Archer's light (`G5`), Madara's light (`G3`), then Jingliu.

### 21:30 to 22:30: freeze and prove

- No more joins. New work stays in its folder.
- Let the main folder import once (it took 55 minutes after one join today, so this is the real risk).
- Run the full check on the main game, then the scripted run (`R10`).
- Fix only what stops a run. Update the play guide and hand over.

If you want to play earlier, move the freeze earlier by the same amount.

### 22:30 to 23:40: while you play

Keep the main folder untouched. Helpers carry on in their own folders: Storm heroes (`H21`), motion tool join preparation (`F7`), tests (`T2` to `T4`), and the Madara pack pictures (`MC1`). Graphics-card films wait while a game on the heavy-games list runs.

### Fillers while Godot jobs wait

- `F17`, the short queue (do it first; every helper reads that file).
- `TX2` to `TX4`, the move texts.
- `L27` with `L46` and `R21`, the stale docs.
- `SV3`, the Japanese voice tool.
- `MC2`, Madara's pack sounds.
