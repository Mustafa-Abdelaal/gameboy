# The queue

The one list of work. The night shift (`/night`) takes from it; planning sessions add to it. Last filled: 28 December, from the owner's
review of the night of 27 December. Older rows and their details: `git show a280f7bc:docs/queue.md`.

**The owner's review comes first:** `docs/handoffs/2026-12-28-owner-review/README.md` (called "the review" below) says for every move what is wrong
and what to build. These are fresh notes, so the two-run count of every move in it starts again.

## How to use it

- **States:** READY (can be started), RUNNING (a helper has it), FOR OWNER (built, waits for your look), LOCKED (needs something from you),
  DONE (you said it's good).
- **Order:** top to bottom inside each lane. "After X" means X must be joined first.
- **Folder:** the work folder under `~/gameboy-work/`. "any" means any free one.
- Your answers from the morning page go in here: a new item, a changed state, or a line under "Details".

## Learn, then apply (the owner's order for tonight)

> "start with the one with most detailed and constructive feedback and build it, then update your skills and docs and everything with the new
> stuff you learn to apply it on the next one, so we're actually levelling up our animations"

1. **A17 (Welt's ultimate) goes first and alone in the animation lane.** The second animation place goes to the light lane meanwhile.
2. When its first run is joined, its lessons must stand in `docs/animation/flow-and-impact.md`. Then the second animation place opens, and A17's
   second run goes on beside it.
3. After every later run the same: lessons first, then the next item. Its brief says: "read what the moves before you taught".
4. A lesson that changes how a skill works (`animate-ultimate`, `animate-moves`, `describe-move`) goes into that skill too, in the same run.

## Animation lane (2 helpers at most, two different heroes)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| A17 Welt's ultimate: one flowing event, not a slideshow | FOR OWNER (both runs joined 29 December) | helper-2 | Opus | goes first |
| A18 Madara's ultimate: the anime scene, both meteors | FOR OWNER (both runs joined) | joined | Opus | after A17 run 1, and M8 |
| A19 Archer's heavy: weight and impact, from the shot and not from his body (owner, 29 December: he strains too much, it must look like routine, as in Star Rail) | FOR OWNER (run 1 joined 29 December; run 2 is kept for your comments) | helper-4 | Opus | after A17 run 1. Starts first if M8 isn't done |
| A20 Madara's light: the fire travels, hits, dies down | FOR OWNER (joined, two runs done) | helper-2 | Opus | after A18 (same hero) |
| A21 Archer's ultimate: rain, impact, speed lines | FOR OWNER (both runs joined) | joined | Opus | after A19 (same hero) |
| A22 Madara's heavy: he commands, light, dust, the giant's exit | FOR OWNER (both runs joined) | helper-2 | Opus | after A20 (same hero) |
| A6 Flame Reaver's new attack (sinks into the floor, drops from above) | FOR OWNER (both runs joined) | helper-3 | Opus | after T1, so it can be filmed |
| A7 Madara's basic, smirk and idles | FOR OWNER (joined, 2 runs) | - | Opus | after A22 (same hero) |
| A8 Jotaro's basic, with his move numbers (L9) | FOR OWNER (both runs joined) | | Opus | |
| A9 Mash's basic, then light | FOR OWNER (both runs joined) | joined | Opus | |
| A23 Mash's ultimate, Lord Camelot: your design in the FGO order, with the new wall and gate (today's has a fault, see the details) | FOR OWNER (joined, 2 runs) | - | Opus | after A9, and M10; starts when an animation place is free |
| A24 Mash's heavy, Guardian's Protection: your design (a wave of shields over the party, no dome, no damage) | RUNNING (run 2 of 2; run 1 joined) | helper-2 | Opus | after A23 run 2 is joined (same hero, same files) |
| A10 Shirou's pipe and reinforced pipe basics | FOR OWNER (both runs joined) | any | Opus | |

## Models and Blender lane (1 helper)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| M8 The two meteors: real rock, clouds round them, pieces that break off | DONE (joined 29 December) | helper-1 | Opus | goes first, A18 waits for it |
| M9 Shirou's flower shield (Rho Aias) | FOR OWNER (both runs joined) | joined | Opus | after M8 |
| M10 Mash's Camelot wall and gate | FOR OWNER (both runs joined) | joined | Opus | after M9 |
| M5 Arenas | LOCKED | | | Files in `inbox/arenas/`, one folder each, with a line on the mood |
| M6 Dragon or other creatures | LOCKED | | | A written spec |
| M7 Shirou's Heaven's Feel arm, Jotaro's Part 3 look | LOCKED | | | Your go-ahead (and a model) |

## Light lane (2 helpers, more when another lane is empty)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| L15 Ultimates out of turn: focus on their owner, extra place in the turn list | DONE | helper-4 | Sonnet | Joined `c9e6fcbb`. `pipeline/ult_focus/film.gd` never reaches the enemy turn: it must play the other heroes' turns first |
| S1 Collect real game sounds for all 150 fake ones | DONE | joined | Sonnet | goes first |
| T1 Films with real enemies, and of the boss | DONE | joined | Sonnet | |
| S2 Menus and battle screen: put the real sounds in | DONE | helper-5 | Sonnet | Joined `110906c9`. Loudness measured in the game for 7 of 19 |
| S3 Heroes and enemies: put the real sounds in | DONE | helper-3 | Sonnet | Joined `7e0c6521`. Madara, Archer and Welt go with their animation items; Jotaro's effect sounds wait for his moves |
| L16 Options: 3D picture at 150%, a switch, on by default | DONE | helper-6 | Sonnet | Joined `d9c0b62a`. Speed not measured in a battle |
| L17 Welt's mouth moves when he speaks | FOR OWNER | joined | Sonnet | after A17's last run (his lines change there) |
| L18 Jotaro's time stop (the code) | DONE | helper-3 | Opus | after L15, S2 and S3 are joined |
| L19 Shirou's own music in battle | FOR OWNER (joined, listen to it) | helper-5 | Sonnet | started beside L18, no shared files |
| Kenshiro's kit and moves, Gintoki's kit | LOCKED | | | You write the kit (`pipeline/<hero>/briefs/`) |
| Sonic, Kurama | LOCKED | | | You write their kits |
| Element effects and team tag bonuses | LOCKED | | | You ask for it |
| Balance | LOCKED | | | You say what to change, or "balance it" |
| Run, shop, back row, support, endless | LOCKED | | | You lift the freeze |

## Waiting for your look (built on the night of 27 December, no complaint so far)

Welt's and Archer's basics and lights, Alice's moves, the Flame Reaver's look, effects and big move, Madara's small moves, Kenshiro's and
the other heroes' faces, Mash's shield arm, Shirou's "Trace On" look, Jotaro's voices, all menus and the battle display. Films and pictures:
`docs/morning/2026-12-28.md`. Nothing here needs work until the owner says so.

## Details

Each item: **spec**, **reference**, **files** (the main ones), **done when**. Every move is also done when a film at normal speed matches
its reference.

**A17 to A22.** Spec: the item's section in the review, the owner's file beside it, and `docs/animation/flow-and-impact.md` (chain line, shot
table, how to use Gemini). The reference film and Gemini's first comparison are named there. Done when: every row of that section is
closed or the report says why not; no link of the weight chain is missing; Gemini's last scores for flow, movement and weight are
clearly above the first ones (Welt 3, 3, 2 of 10; Archer's heavy 6, 5, 3); the lessons are written down; film, small MP4 and a comparison picture
are on the morning page. Damage numbers stay as they are; hit times and lengths may change. If a change in the shared battle code is
needed (a cue that is missing), build it small, with a test.

**M8.** Spec: "Rock" in the review's Madara section. Reference `inbox/madara/footage/c2`, `c3`, `c4` and `clips/`. Files
`pipeline/madara/make_meteor.py`, `make_tengai_set.py`, `assets/effects/madara/`. Needed: two rocks (the second larger) with an uneven outline,
large craters, layers, cracks and small stones; an underside that stays detailed when it fills the picture; a version that breaks
into 8 to 15 large blocks; the ring of clouds that gives way; dust and crumbs that trail off. Done when stills from far, from below and from
very close sit beside c4 and read as the same rock.

**M9.** Spec `docs/plans/shirou-moves.md` ("Rho Aias" and the part about the seven-petal shield picture). Reference `inbox/shirou/references/d1` to `d5`.
Model and its opening only; the move itself waits. Done when stills of front, side and half open match the reference.
**Never open or use the undressed body in `inbox/shirou`.**

**M10.** Spec `docs/plans/mash-moves.md` (row "White wall of Camelot"; the answers at the top win: castle only in the ultimate's own shots).
Reference `inbox/mash/references/a2`, `b1`. Model only; her ultimate waits. Done when stills beside the reference match.

**L15.** Spec: "Ultimates out of turn" in the review, with the cause, the files and the traps. Files `game/battle/battle.gd`, `camera_director.gd`,
`turn_rail.gd`, `turn_entry.gd`, `battle_hud.gd`. Done when a test covers: another hero's ultimate on a hero's turn and on an enemy's turn, two waiting ones, and
cancelling; and stills show the owner of the ultimate in focus and the extra entry on top. Short film on the morning page.

**S1.** Spec: "Sounds" in the review. First write the list `docs/plans/real-sounds.md`: every fake entry (made by `tools/make_*_sounds.py`,
`pipeline/jotaro/make_sounds.py`, or from `sfx/kenney/`), where it plays, and the real sound that takes its place with its source. Then collect them into
`assets/audio/` with a row each in `docs/assets.md`. Pick with `tools/watch_film.sh listen` (at most 20 sounds a question; it counts toward the same free limit
as the films, so ask for `--model gemini-3.5-flash` and at most 8 questions). No voice and no music baked in. Done when at least 9 of 10
entries have a real sound and the rest are named.

**S2, S3.** Spec `docs/plans/real-sounds.md` from S1. Files `content/audio/audio.tres`, `content/audio/sounds/<hero>.tres`. Loudness like the
sounds around them (`tools/measure_mix.sh`). S2 done when no menu or battle screen sound comes from a script or from Kenney; S3 the same
for each hero and enemy. Leave out Madara, Archer and Welt while their moves are being built: their animation helper uses the list for that move.

**T1.** The film tool (`tools/move_video.sh`) shows a hero alone against a training dummy that hardly reacts, at 30 pictures a second, and can't film a
boss. Add: `--enemy=<real enemy>` that reacts, `--boss=<move>`, 60 pictures a second, and a small MP4 beside the AVI through
`tools/watch_film.sh shrink`. Update `docs/testing.md` and the night skill's "Clips". Done when a film of Archer's heavy shows a real enemy
reacting and a film shows the Flame Reaver's big move.

**L16.** Files `game/ui/` (options), `content/options/`. The cost measured before: 2 to 2.5 milliseconds a picture, 260 MB of graphics memory
(`docs/research/sharpness.md`). The game keeps opening in the window. Done when the switch works at once, is remembered, and has a test.

**L17.** The `voice-lines` skill (mouth timings). Done when a still of a spoken line shows his mouth open and the content check passes.

**L18.** Spec `docs/plans/jotaro-moves.md`: "Ultimate: THE WORLD!" and the rows on the world freeze, held hits and bursts that hang still. Only the
code that lets it happen (everyone else freezes, hits land when time goes on, the world turns grey), with tests; his new ultimate
waits. Done when a test and a still show it on his present ultimate.

**L19.** Spec `docs/plans/shirou-moves.md` (his theme). The code for a hero's own music exists, but nothing starts it. Done when it starts as his
plan says, goes back afterwards, and a test covers both.

**A6.** Spec `docs/plans/flame-reaver.md`, job E (the owner said yes to this attack). Reference `inbox/flame_reaver/footage/`, `effects/`, `sounds/`.
Done when the plan's job is met.

**A7.** Spec `session-1-madara.md`, `docs/plans/madara-moves.md`, `Madara_Basic_GunbaiStrike.form.md`. Reference `inbox/madara/footage/`.
His foot slides and sinks in the basic; the smirk is half done; idle draft in `inbox/madara/review/idle_variations_skin.patch`. **New on 28 December:** the hands of his ultimate changed to crossed arms, so his idle with
crossed arms must look right up close.

**A8, L7, L8, L9 (Jotaro).** Spec `docs/plans/jotaro-moves.md` (slices 9 basic, 8, 1, 5; your answers are at the top),
`docs/handoffs/2026-12-26-owner-review/jotaro-output.md`, forms in `pipeline/jotaro/forms/`. Reference `inbox/jotaro/references/`.
Done when the plan's "Done when" for that slice. The splash picture (slice 10) needs your approval.

**A23, A24 (Mash's ultimate and heavy).** Added 29 December by the night shift, from what you had already written: your design
`docs/handoffs/2026-12-26-owner-review/mash-output.md` (part 2) and your answers at the top of `docs/plans/mash-moves.md`, which win: FGO order
(shield over her head, planted, round blue circle, walls form, the look down the gate, white-out), castle only in the ultimate's own shots, shield on
the right arm, no clutter. Plan: that page's "Ultimate" and "Heavy" tables and slices 9 and 11. Reference `inbox/mash/references/` (`b1`, `a2`,
`clips/`, `stills/`). CHECK FIRST: slice 1 (sounds and camera play when she stands alone) and what `content/moves/mash_*.tres` already does.
Fault in today's ultimate (film `mash_ultimate_check.mp4`, 29 December): she floats above the floor at 6.0 s, is out of the picture at 6.7 s and still hangs
in the air when the battle view is back. A film of the version from before that night shows the same, so the fault is old. Its body clip is borrowed from Mydei. Done when the film beside the FGO reference shows the same order, her feet
stay on the floor, both lines are heard, and it works with four heroes and with her alone.

**A9, M3, L10 (Mash).** Spec `docs/plans/mash-moves.md` (your answers at the top win: shield right arm, no separate sword, castle only in
the ultimate), `mash-output.md`, forms `Mash_Basic_ShieldStrike`, `Mash_Light_CombatTechnique` (the other shield forms are old).
Reference `inbox/mash/references/`. CHECK FIRST: which slices are done (the kit data looks done, `a278d1a0`; her skin already holds a
sword, `assets/weapons/mash_sword/`). A9 done when the plan's slices 7 and 8; M3 when stills show the shield on the right arm and no sword
in hand; L10 when slice 1's test passes.

**A10, M4, L11 (Shirou).** Spec `docs/plans/shirou-moves.md` (slices 4, 3, 1), `shirou-output-2.md` then `shirou-output-1.md`, forms
`Shirou_Basic_PipeStrike`, `Shirou_Basic_ReinforcedPipe`. Reference `inbox/shirou/references/`, `pipeline/shirou/references/`. The change of
state (slice 2) is built. **Never open or use the undressed body in `inbox/shirou`.** CHECK FIRST: what slices 1 and 3 already have. If his
voice is still missing, it needs you to save the file from the sounds page into `inbox/shirou/`.
