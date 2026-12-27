# The queue

The one list of work. The night shift (`/night`) takes from it; planning sessions add to it. Last filled: 27 December, from the 27 December
handoff (`docs/handoffs/2026-12-27-mega/START.md`) checked against git history.

## How to use it

- **States:** READY (can be started), RUNNING (a helper has it), FOR OWNER (built, waits for your look), LOCKED (needs something from you),
  DONE (you said it's good).
- **CHECK FIRST** means this could not be confirmed. The helper's first step is to check it.
- **Order:** top to bottom inside each lane. The golden battle (Alice, Archer, Welt, Madara, the boss Flame Reaver) is on top.
- **Folder:** the work folder under `~/gameboy-work/`. "any" means any free one.
- Your answers from the morning page go in here: a new item, a changed state, or a line under "Details".

## Join first (the coordinator does this itself)

| What | Folder | State | Needs |
|---|---|---|---|
| J0 Measure one import, alone, before any helper starts (skip while a game is open) | helper-2 | READY | `GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64 HEAVY_WAIT=3000 tools/heavy.sh tools/godot.sh import`, then put the peak from `~/.cache/gameboy-heavy-peaks.tsv` plus about 10% in `IMPORT_MB` in `tools/heavy.sh`. This folder has new files to read in, so the number is honest |
| J1 Battle display: status icons, top of the screen (boss bar, move banner, damage numbers), long move names | helper-2 | READY | Built and merged with main. Run its tests, look at stills, join |
| J2 Madara: his own entrance, hit, defeat and victory moves, better light (wall of fire) | check | READY | Look at the pictures, run its tests, join. `helper-1` is inside it |

## Animation lane (2 helpers at most, two different heroes)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| A1 Archer's ultimate | READY | helper-3 | Opus | Merge main into the folder first |
| A2 Madara's ultimate (two meteors) | READY, CHECK FIRST | check | Opus | J2 joined |
| A3 Welt's ultimate: what still differs | READY | any | Opus | |
| A4 Flame Reaver's effects (second phase, real effects and sounds) | READY | helper-6 | Opus | Main is merged in (27 December, the sound lists clashed and were combined). First run an import, then the content check: it couldn't run yet |
| A5 Flame Reaver's big move, recut | READY | helper-6 | Opus | A4 |
| A6 Flame Reaver's new attack (sinks into the floor, drops from above) | READY | helper-6 | Opus | A4 |
| A7 Madara's basic, smirk and idles | READY | check | Opus | A2 |
| A8 Jotaro's basic | READY | any | Opus | L7 (stills) |
| A9 Mash's basic, then light | READY, CHECK FIRST | any | Opus | M3 |
| A10 Shirou's pipe and reinforced pipe basics | READY, CHECK FIRST | any | Opus | M4 |
| Archer's basic, light, heavy | FOR OWNER | | | Rebuilt and joined 27 December |
| Welt's basic, light, heavy | FOR OWNER | | | Joined |
| Madara's heavy and light | FOR OWNER | | | After J2 |
| Alice (all moves) | DONE | | | You're happy with her |

## Models and Blender lane (1 helper)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| M1 Kenshiro's mouth faces | READY | any | Opus | Collect face pictures first |
| M2 Face check for the other heroes | READY | any | Sonnet | |
| M3 Mash: shield on the right arm, sword in its scabbard | READY, CHECK FIRST | any | Sonnet | |
| M4 Shirou: pipe, glowing circuits, weapon swaps | READY, CHECK FIRST | any | Opus | |
| M5 Arenas | LOCKED | | | Files in `inbox/arenas/`, one folder each, with a line on the mood |
| M6 Dragon or other creatures | LOCKED | | | A written spec |
| M7 Shirou's Heaven's Feel arm, Jotaro's Part 3 look | LOCKED | | | Your go-ahead (and a model) |

## Light lane (2 helpers, more when another lane is empty)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| L1 Battle display 7: elements and classes on screen | READY | any | Sonnet | J1 |
| L2 Battle display 8: motion and sounds | READY | any | Sonnet | L1 |
| L3 Battle display 9: small windows | READY, CHECK FIRST | any | Sonnet | L1 |
| L4 One sound, subtitle and face list per hero | READY, CHECK FIRST | any | Sonnet | Nothing else writing those lists |
| L5 Loose ends in the screens | READY, CHECK FIRST | any | Sonnet | |
| L6 Kenshiro reference pictures and notes (no kit ideas) | READY | any | Sonnet | |
| L7 Jotaro: references, voices, sounds | READY | any | Sonnet | |
| L8 Jotaro: the stand shows only during his moves | READY | any | Sonnet | |
| L9 Jotaro: kit data | READY | any | Sonnet | |
| L10 Mash: her sounds and camera play with no target | READY, CHECK FIRST | any | Sonnet | |
| L11 Shirou: references | READY, CHECK FIRST | any | Sonnet | |
| Menus (all 9 parts of the menu plan) | FOR OWNER | | | Play through the menus |
| Kenshiro's kit and moves, Gintoki's kit | LOCKED | | | You write the kit (`pipeline/<hero>/briefs/`) |
| Sonic, Kurama | LOCKED | | | You write their kits |
| Element effects and team tag bonuses | LOCKED | | | You ask for it |
| Balance | LOCKED | | | You say what to change, or "balance it" |
| Run, shop, back row, support, endless | LOCKED | | | You lift the freeze |

## Details

Each item: **spec**, **reference**, **files** (the main ones), **done when**. Every move is also done when a film at normal speed matches
its reference.

**J1.** Spec `docs/plans/ui-battle-hud.md` (slices 5 and 6). Files `game/battle/` screen pieces, `content/ui/`. Done when its tests pass and
stills show the boss bar, banner and icons with nothing cut off. No stills were checked here: CHECK FIRST.

**J2.** Spec `docs/plans/madara-moves.md`, `docs/handoffs/2026-12-26-owner-review/session-1-madara.md`. Files `pipeline/madara/`, his skin,
his move timelines, the fire shader. Done when tests and the content check pass and the pictures look right.

**A1.** Spec: `~/gameboy-work/helper-3/docs/plans/archer-ultimate.md` (only in that folder until joined), `docs/plans/welt-archer-effects.md`.
Reference `inbox/archer/references/archer_ultimate.mp4`, `archer_ultimate_activation.mp4`. Files: what the "Unfinished" commit `7c0132d6`
touches. Done when the shot table's moments all match.

**A2.** Spec `docs/plans/madara-moves.md` ("Ultimate: Tengai Shinsei"), `pipeline/madara/forms/Madara_Ultimate_TengaiShinsei.form.md`,
`pipeline/madara/briefs/Madara_design.md` (yours; read only). Reference `inbox/madara/footage/` (`NOTES.md`). CHECK FIRST: the handoff says
it was barely started, but no ultimate work was found in `check`; look in `~/gameboy-work/helper-1` and `check` before starting over.
Done when two grey rock meteors, the real voice line, 7.8 seconds.

**A3.** Spec `docs/plans/welt-ultimate-demo-match.md`, `docs/plans/welt-ultimate-cinematography.md`; differences listed in
`reports/welt_archer_compare/welt_ultimate.md` and `welt_ultimate_dive.md`. Reference
`inbox/downloaded welt assets/Gameboy Welt Ultimate demo.mp4`. Already joined: the fall and the white flash (`9a00ce44`). Done when the listed
differences are closed.

**A4, A5, A6.** Spec `docs/plans/flame-reaver.md` (jobs A and C for A4, D for A5, E for A6; you said yes to the new attack). Reference
`inbox/flame_reaver/footage/`, `effects/`, `sounds/`. Already built in `helper-6`, not joined: second-phase colours, violet slashes, sounds,
Japanese voice, his four normal moves' effects, half the big move's effects. Stills only for films (the video tool can't film a boss).
Done when the plan's job is met and stills of both phases look right.

**A7.** Spec `session-1-madara.md`, `docs/plans/madara-moves.md`, `Madara_Basic_GunbaiStrike.form.md`. Reference `inbox/madara/footage/`.
His foot slides and sinks in the basic; the smirk is half done; idle draft in `inbox/madara/review/idle_variations_skin.patch`.

**A8, L7, L8, L9 (Jotaro).** Spec `docs/plans/jotaro-moves.md` (slices 9 basic, 8, 1, 5; your answers are at the top),
`docs/handoffs/2026-12-26-owner-review/jotaro-output.md`, forms in `pipeline/jotaro/forms/`. Reference `inbox/jotaro/references/`.
Done when the plan's "Done when" for that slice. The splash picture (slice 10) needs your approval.

**A9, M3, L10 (Mash).** Spec `docs/plans/mash-moves.md` (your answers at the top win: shield right arm, no separate sword, castle only in
the ultimate), `mash-output.md`, forms `Mash_Basic_ShieldStrike`, `Mash_Light_CombatTechnique` (the other shield forms are old).
Reference `inbox/mash/references/`. CHECK FIRST: which slices are done (the kit data looks done, `a278d1a0`; her skin already holds a
sword, `assets/weapons/mash_sword/`). A9 done when the plan's slices 7 and 8; M3 when stills show the shield on the right arm and no sword
in hand; L10 when slice 1's test passes.

**A10, M4, L11 (Shirou).** Spec `docs/plans/shirou-moves.md` (slices 4, 3, 1), `shirou-output-2.md` then `shirou-output-1.md`, forms
`Shirou_Basic_PipeStrike`, `Shirou_Basic_ReinforcedPipe`. Reference `inbox/shirou/references/`, `pipeline/shirou/references/`. The change of
state (slice 2) is built. **Never open or use the undressed body in `inbox/shirou`.** CHECK FIRST: what slices 1 and 3 already have. If his
voice is still missing, it needs you to save the file from the sounds page into `inbox/shirou/`.

**M1, M2.** Spec `docs/handoffs/2026-12-26-owner-review/session-4-faces-and-references.md` (jobs 1 and 2). Reference: pictures to collect
into `inbox/kenshiro/face_reference/` (does not exist yet); `reports/night_1226/kenshiro_faces.png`. Files `assets/characters/<hero>/` face
files. Done when (M1) all 16 faces have a comparison picture a reviewer recognises as him; (M2) a list of faces that don't look right.

**L1, L2, L3.** Spec `docs/plans/ui-battle-hud.md` (slices 7, 8, 9, each with its files and check). Icons for L1 are in
`content/ui/attribute_icons.tres`. CHECK FIRST for L3: the menus already set a 960 x 540 minimum window.

**L4.** Spec `docs/handoffs/2026-12-26-owner-review/session-2-systems-and-menus.md`, job 1. Files `content/audio/`,
`content/presentation/face_expressions.tres` and the tools that write them. Done when all three lists work per hero, the content check is
clean and the voice and move tools pass their tests.

**L5.** Spec: the same page, job 3. CHECK FIRST which loose ends are still loose.

**L6.** Spec: `session-4-faces-and-references.md`, job 3. Files `inbox/kenshiro/references/`. Done when pictures and notes on his real moves,
weapons and lines are there, with sources. Facts only.
