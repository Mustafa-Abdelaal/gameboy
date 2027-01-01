# Audit of the work queue (`docs/queue.md`), 31 December, about 23:50

> **Read this first.** This checks the list of all work for stale, doubled and stuck rows, and comes with a cleaned copy: `docs/research/2026-12-31/sprint/queue-proposed.md`.
> **Verdict:** the rows are mostly right, but the page is hard to act on: 8 finished rows still sit in it, about 20 rows wait on things that are already finished, 9 rows are doubles, and the owner's top look priority (effects that give hits weight) is stuck behind a chain of four other rows.
> **Next step:** the coordinator applies the "Changes to apply" list below (about 15 minutes of text edits, no Godot).

Words used here. A **row** is one line of a table in the queue. A **join** is taking a helper's finished work into the main folder. **Godot** is the game engine; starting it is the slow, memory-hungry step tonight. A **done-check** is the sentence that says how we know a row is finished.

How it was done: `docs/queue.md` was read in full (567 lines, 355 coded rows); a script compared row codes with `docs/queue-done.md` (113 rows) and with the 276 files in `docs/queue-notes/`. No git, no Godot. Line numbers are those of `docs/queue.md` as it was at 23:44.

## Changes to apply, biggest gain first

### 1. Unblock the hit-weight effects (the owner's top look priority). Small, no Godot
- **Wrong:** `docs/queue.md:343` (LF23) says its step 5, the shared effect recipe for every hero, "waits for LF11 and a free turn there". LF11 (`:354`) is "after LF7", LF7 (`:351`) is "after LF6", LF6 (`:350`) is "after LF1", and LF1 (`:345`) "waits for Godot". So the thing the owner ranked first sits behind shadows and feet-on-the-floor work.
- **Why it matters:** the owner said at 22:50 that these effects come before arenas; the chain makes them come after three unrelated rows.
- **Fix:** make LF11 (weapon trails in shared moves) "READY, after LF1 only", since trails do not depend on shadows or feet. Then LF23 step 5 waits on one row, not four. In the proposed copy LF23 is at the top of the polish table; the coordinator should edit LF11's "after" text when applying (I left LF11's wording as it was, because changing an order of work is the coordinator's call).

### 2. Move 8 finished rows out. Small, no Godot
- BR1 to BR5 (`:117` to `:121`): "DONE (in the game since 22:55)". Five battle-rule fixes.
- LF22 (`:344`): "DONE 22:41". Keep its one open point as a note on the next full check: "not yet run inside a full check".
- R25 (`:163`) and LF20 (`:363`): "CLOSED (answered 22:50)".
- **Fix:** move all eight to `docs/queue-done.md`. Done in the proposed copy (listed at its end).

### 3. Rows waiting on something that is already finished. Small, no Godot
The script found these "after X" codes with no row in the queue; each is in `docs/queue-done.md` as DONE or CLOSED:

| Row | Line | Waits on | Truth |
|---|---|---|---|
| F14 memory guard watches the disk; F16 scripts set their own settings | 95, 96 | "after F11" (memory guard's stuck line) | F11 joined 18:47: both are plain READY |
| TX8 texts state no false limit | 303 | "after TX7" (32 wording fixes) | TX7 joined 21:43: READY |
| NV13 say "Stop", not "Node" | 328 | "after NV9" (developer words) | NV9 joined 21:25: READY. Check first that NV9 did not already fix "node" (its done row says it removed "node" from screens); if so, close NV13 |
| G7 Archer heavy one hit | 278 | G5 | says so itself; fine |
| LF13 body under a light hit | 356 | "after LF7 and LF10" | LF10 done; only LF7 left |
| L27 stale pages | 503 | "with L46 and R21" | both done; L27 stands alone |
| R13 seven run faults | 45 | "with TX1" | TX1 was closed into R13; drop the mention |
| MF2 Sonic's Shadow skins | 144 | "after `work/helper-14` joins" | `:35` says `helper-14` is on hold (Kenshiro), and `:31` says `helper-18` is doing "Sonic's two skins" right now. Probably already being built: check before starting |
| SW2 films not finishing | 111 | "F23, F24 fix it" | same work as F23 and F24 (`:100`, `:101`): close SW2 into them and give F24 its done-check "one film finishes". SW3 (`:112`) then waits on F24 |

Not checked: whether F14, F16, TX8 and NV13 were quietly built already.

### 4. States that contradict the row's own notes or another row. Small, no Godot
- **E2, E7, PW6, TX2** (`:165`, `:170`, `:267`, `:301`): state "RUNNING" but the note says "On the boss-balance branch, not joined". They are built and wait for one join. Proposed state: "BUILT, waits for the boss-balance join (`helper-10`)".
- **EC6, EC7** (`:187`, `:188`): "RUNNING (approved)" with no helper named anywhere. Either they ride on the boss-balance branch too, or nobody has them. Coordinator to confirm.
- **H2 kits for Star Rail heroes** (`:215`): "LOCKED", but its own note says "Silver Wolf is wanted" and `:31` lists Silver Wolf as being built in `helper-17`; `:34` says "Blade waits to be built". Proposed: READY for Silver Wolf, Blade after the wanted heroes.
- **H40 real moves for heroes** (`:222`): "READY (owner stopped it)". Both cannot be true. Proposed: ON HOLD, except the wanted heroes Kiana and Raiden Mei.
- **H22 JoJo route** (`:221`): READY, yet its work is rows H51 to H54 (Josuke running since 20:02). It is a heading, not a job.
- **H21 Storm heroes** (`:220`): names Minato, Hashirama, Sasuke; `:31` says the two helpers are on Shisui, Jiraiya, Mecha-Naruto and Naruto's Hokage skin. Say which heroes are actually in hand.
- **F5, F7, H68** (`:90`, `:91`, `:241`): states "WRITTEN, NOT PROVEN", "JOINED ... NOT DONE", "BLOCKED" are not in the legend at `:13`. Proposed: IN PROGRESS, IN PROGRESS, LOCKED.
- **H68 Endou and Gouenji** (`:241`): waits on "borrowed moves" that no row finds. Waiting on nothing. Add a one-line search row or leave LOCKED.
- **The code H60 is used twice:** in `docs/queue-done.md` it is "kit plans for nine Star Rail heroes"; in the queue (`:229`) it is "next battle rules". Rename the queue one (for example H69) so a search finds the right thing.
- **Top of the page:** "Last filled: 31 December at 13:15" (`:3`); the "RUNNING at 22:40" lists (`:30` to `:32`) are over an hour old; helper limits disagree: "Up to 16 helpers" (`:25`), "ten helpers at most" (`:57`), "Up to 10 helpers" (`:377`).
- **Lanes table** (`:65`): game polish points at "U4, U4b, U6, U7c, L23, L38, L40, M15, L27". U4, U6 and L40 are FOR OWNER; U4b, U7c, L38 and M15 have no row. Only L23 and L27 are real.
- **Light lane** (`:554`, `:555`): "see K4, K5 at the top", "see K3, K6 at the top". There are no K rows at the top; K3 and K4 are in the done file. Delete both lines.

### 5. Doubles and rows that should merge. Small, no Godot
- **SV1 and MF1** (`:243`, `:143`): both "Acheron and Kafka icons". Keep MF1 (it has the done-check), put SV1's source (StarRailRes) in it.
- **C1a and H60 step 1** (`:231`, `:229`): both the rule "deals or takes more damage". C1a says "after C0", H60 says "after H56 joins", about 110 helper turns. One job, two rows, two different waits. Keep C1a (with C1b, C2a, C2b, C3 behind it) and cut step 1 out of H60.
- **SV2 and L32** (`:244`, `:494`): Sonic voices READY and Sonic voices FOR OWNER. Check L32 first.
- **SV4, SV5, SV9, SV12, FV3** (`:246`, `:247`, `:251`, `:254`, `:255`): five rows about the voices and sounds of Acheron, Kafka, Himeko, Jingliu. SV12 (wire the picked voices) is the current one; FV3 ("table of voice names found") looks answered by the 23:35 picks doc. Proposed: SV12 does voices, SV4/SV5/SV9 keep only move sounds, FV3 closes if the picks doc covers it.
- **Archer's heavy, three FOR OWNER rows:** G1 (`:277`), GW6 (`:295`), A19 (`:526`). One verdict from the owner answers all three: merge into G1.
- **Madara's light, three FOR OWNER rows:** G3 (`:281`), MO6 (`:386`), A20 (`:527`), plus MC8 READY (`:289`). Merge the three FOR OWNER rows into G3.
- **BH9** (`:137`) is an order of work over BH1, BH2, BH5, NV11, RD1, RD4, NV12, not a job. Keep as a note above the table. **BH5 and RD6** share a fix; **BH4 and F21** go together; **BH2 and RD1** go together (the rows say so): give each pair to one helper.
- **A26 to A86** (`:394` to `:454`): 60 LOCKED rows, most with empty notes. One line does the same job (done in the proposed copy).

### 6. Rows too big for one helper (more than about 60 turns), with a split
| Row | Why too big | Split |
|---|---|---|
| H60 next battle rules (`:229`) | its own text: "about 110", "about 60", "about 150 helper turns" | three rows; split the 110 and 150 ones in two each along the build plan `docs/plans/next-battle-rules.md` |
| H56 follow-ups and R15 back row (`:228`, `:154`) | "ten steps", three more rows (C0, BR11, BR13) in the same helper | already running; review after step 5, not only at the end |
| H11 Genshin heroes (`:218`) | "30 names" | one row per wanted hero (19 have kit plans), as H51 to H54 do for JoJo |
| H21 Storm heroes (`:220`) | a list of heroes | one row per hero |
| H3 effects, sounds, voices (`:216`) | every Star Rail hero, three kinds of work | per hero; overlaps the SV and HR rows, so maybe close into them |
| E3 enemies of any body shape (`:166`) | a new import route plus "five enemies, four clips each" | (a) the route with one enemy, (b) four more enemies |
| E8 more bosses and enemies (`:171`) | three unrelated enemies | one row each |
| BH7 hit effects per hero (`:135`) | all heroes | Acheron and Kafka as one row, the rest later |
| GW8 to GW11 (`:296` to `:299`) | each spans two or three heroes | now Madara (and Welt) only; fine once Alice's part is cut off into its own LATER row |
| R18 enemies grow with the run (`:157`) | rule, data, and before/after balance numbers | (a) rule and data, (b) balance numbers |
| UX7 weapon cards (`:319`) | says "heavy job" itself | (a) one weapon picture route, (b) all cards |

### 7. Rows with no done-check
A helper cannot tell when these are finished. Each needs one sentence ("done when ..."):
- Setup: F16, WF7, WF8 (half), WF10, F27.
- The run: R17, R22 (has "with a test", fine), E1, E4, E5, E6, E8, E9, RD5, RD7, RD9, RD11, EN6.
- Heroes: H3, H52, H53, SV2 to SV11 (their "Needs" cells are fragments such as "Your ears", "Nothing first", "The hero joined"), HR1 to HR6, H65.
- Polish: MC2, MC4 to MC7, MC9, MC11, MC12, GW8 to GW11, GW12.
- Game polish: P13, NV6, NV13 to NV16 (UX rows are covered by `:333` to `:335`).
- 36 active rows also have no notes file, though `:4` says each row has one: F27, BR11 to BR13, BH9, H60, H62, H63, H65, H67, SV12, PW8, TX9, TX10, M5 and all LF rows. That is fine where the row is self-contained; fix the sentence at `:4` to "where a row has long notes".

### 8. Notes files against rows
- **Rows naming a notes file that does not exist:** none (every `docs/queue-notes/<name>.md` named in the queue exists, including `R14.md` and `R13-review.md`).
- **Notes files with no row in the queue or the done file:** `L7.md`, `L8.md`, `L9.md`, `L10.md`, `L11.md`, `M3.md`, `M4.md` (old lanes). Harmless; leave them.
- 67 notes files belong to rows that are only in the done file. Leave them.

## What to build first

1. **Join what is built** (it frees rows more than any new work): the boss-balance branch in `helper-10` (carries R12's rest, R16, R19, E2, E7, PW6, TX2 and frees BR12, PW8, R18), R13 with R20 in `helper-16` (frees about 15 rows that say "after R13": BH1, BH2, BH4, BH5, RD1, RD4, R22, UX2, UX4, UX6, UX7, NV5, NV6, NV11, NV12, F21, F25), then R11 in `helper-11` (frees TX10).
2. **The run:** RD1 with BH2 (a won fight can be lost, and the test can write over the owner's saved run), RD3, RD2, EC2, then R17 and R18.
3. **Heroes:** the ones already in helpers (Silver Wolf, Jingliu, Josuke, Train, Storm heroes), then H52 Jolyne and DIO from H53, then SV12 voices.
4. **Polish of Welt, Madara, Archer:** LF23 hit weight, then MC1 (pictures of Madara's pack clips; six rows wait on it), G7 and G8 (Archer, small, approved).
5. **Game polish:** UX1 (battle boxes overlap, waits on nothing), NV2, then the UX rows freed by R13.
6. **Setup, only what speeds the rest:** F12 (shared game files on the fast disk: reads measured 10 to 25 times faster), F23 and F24.

## The "no Godot needed" list for the next shift

Text, data, script or download work only. Rows marked (check later) change game data, so the content check must run once, in a batch, when Godot is free.

- **The run:** EC3 (correct the run spec), RD11 (correct the play guide), RD9 (compare the run's hero lists), EC2 (check later), EN3 and EN4 (enemy move texts, check later).
- **Heroes:** H1 re-export of Star Rail heroes (Blender and Python, heavy but not Godot), H55 (Genshin name list, about 85 minutes, heavy), H67 (Lancer file), H58, H62, H63, SV3, SV6, MF4; data edits with the check later: MF1, MF3, MF5, PW2, PW3, PW4, PW8, TX9.
- **Polish:** MC2 (unpack Madara's sound files), TX8 (check later).
- **Setup:** WF1, WF2, WF4, WF10, WF11, F13, F16, F19, F27, L27.
- **Also no Godot:** every change in this audit, per-hero kit plans, and writing the missing done-checks.

Everything else needs Godot. MEM3 (the memory setting trial) looks like a script job but must run tests to measure, so it needs Godot.

## What the proposed copy changed (`queue-proposed.md`)

1. Regrouped all rows into: the run; battle rules both the run and new heroes need; more heroes; polish of Welt, Madara and Archer; game polish; tools and setup; older heroes and old lanes. Old tables by date (31 December day, night, 30 December, older lanes) are gone.
2. Sorted each table: running, built, ready now, ready after something, for the owner, locked.
3. Added a "Godot" column: "needs Godot", "no Godot", or "-" where nothing is to be built.
4. Took out BR1 to BR5, LF22, R25, LF20 (listed at its end for the done file).
5. Changed states, with the reason in this file's sections 3 to 5: H2, H40, H22, E2, E7, PW6, TX2, EC6, EC7, F5, F7, SW2, SV1, SV2, FV3, BH9, C1a, MF2, H68, BH5, LF1.
6. Folded 60 LOCKED rows (A26 to A86, except A28) into one line.
7. Rows with a "Folder" column lost it; a folder name that mattered was put into the notes cell.
8. Left out on purpose: the rules text of `docs/queue.md` (`:1` to `:84`, `:365` to `:373`, `:505` to `:517`). Keep it, minus the stale parts in section 4.
9. Not changed, left for the coordinator: the "after" wording inside rows (sections 1 and 3 say what to change), the merges in section 5 other than SV1 and SW2, the splits in section 6, and the H60 rename.

The copy was made by a script from the 23:44 text of `docs/queue.md`; edits made to the queue after that are not in it. Rows whose state names no "after" but whose notes cell does may be sorted one step too high.

## Not checked

- Whether any helper's work matches its row (no git, no look into `~/gameboy-work/`).
- `docs/queue-done.md` itself, beyond looking up codes in it.
- The contents of the notes files; only whether they exist.
- Whether rows marked READY were quietly built already (F14, F16, TX8, NV13, MF2, EC6, EC7 are the likely ones).
- The Godot marks are my reading of each row's one-line text, not of its notes file; a few may be wrong either way.
- `docs/roster.md` and `docs/plans/hero-build-order.md` were not read; hero order follows the queue's own words.
