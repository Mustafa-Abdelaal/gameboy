# The queue

The one list of work. The night shift (`/night`) takes from it; planning sessions add to it. Last filled: 27 December, from the 27 December
handoff (`docs/handoffs/2026-12-27-mega/START.md`) checked against git history. Updated that evening with your notes on Madara,
Archer, Welt and the menus.

**Your notes of 27 December come first.** In each lane, work from the top. These are fresh notes, so the two-run count of every move
they name starts again.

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
| J0 Measure one import, alone, before any helper starts (skip while a game is open) | helper-2 | DONE | Three imports peaked at 777 to 1024 MB. The budget went from 4500 to 2500 MB, not lower: none of them held a whole character model |
| J1 Battle display: status icons, top of the screen (boss bar, move banner, damage numbers), long move names | helper-2 | DONE | Joined 27 December. Tests pass, stills looked at |
| J2 Madara: his own entrance, hit, defeat and victory moves, better light (wall of fire) | check | DONE | Joined 27 December. Tests and content check pass, pictures looked at |

## Animation lane (2 helpers at most, two different heroes)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| A11 Welt's basic, light, heavy: as fluid as Star Rail, and write down how | FOR OWNER | joined | Opus | Run 1 of 2 done. Films on the morning page, how-to in `docs/animation/fluidity.md` |
| A12 Madara's light: the cinematic fire | FOR OWNER | joined | Opus | Both runs done. Films and a comparison with the anime on the morning page |
| A13 Archer's basic, light, heavy: as fluid as Star Rail | FOR OWNER | joined | Opus | Both runs done. Films and a comparison on the morning page |
| A14 Madara's heavy: Susanoo's look, and hits with weight | FOR OWNER | joined | Opus | Both runs done. Films and a comparison on the morning page |
| A15 Madara: fluid body movement in every move | FOR OWNER | joined | Opus | Both runs done. Films on the morning page. The camera jerks left in the ultimate belong to A2 |
| A16 Alice: fluid body movement in every move | FOR OWNER | joined | Opus | Both runs done. Films on the morning page |
| A1 Archer's ultimate, with the right swords | FOR OWNER | joined | Opus | Both runs done. Film and comparison on the morning page. The rain and the fireball are still weaker than Star Rail's |
| A2 Madara's ultimate (two meteors) | RUNNING | helper-2 | Opus | Run 1 joined. Run 2 of 2: the climb without a cut, the second impact, the ruined field at the end, the rocks' white lines |
| A3 Welt's ultimate: what still differs | FOR OWNER | joined | Opus | Both runs done. Film and comparison on the morning page; what still differs is in `docs/plans/welt-ultimate-demo-match.md` |
| A4 Flame Reaver's effects (second phase, real effects and sounds) | FOR OWNER | joined | Opus | Both runs done. Pictures on the morning page. Still weaker than Star Rail's: the slam's bright discs |
| A5 Flame Reaver's big move, recut | RUNNING | helper-3 | Opus | Run 1 joined. Run 2 of 2: brighter violet, the empty first quarter second, thinner slats, more rays and shards |
| A6 Flame Reaver's new attack (sinks into the floor, drops from above) | READY | helper-6 | Opus | A4 |
| A7 Madara's basic, smirk and idles | READY | check | Opus | A2 |
| A8 Jotaro's basic | READY | any | Opus | L7 is done. Together with L9 |
| A9 Mash's basic, then light | READY, CHECK FIRST | any | Opus | M3 |
| A10 Shirou's pipe and reinforced pipe basics | READY, CHECK FIRST | any | Opus | M4 |
| Archer's and Welt's basic, light, heavy | You looked: better, not fluid enough | | | A11, A13 |
| Madara's moves | You looked: stiff, light and heavy fall short | | | A12, A14, A15 |
| Alice (all moves) | DONE | | | What happens in her moves stays. A16 only makes the movement smoother |

## Models and Blender lane (1 helper)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| M1 Kenshiro's mouth faces | FOR OWNER | joined | Opus | Run 1 of 2 done. Pictures on the morning page |
| M2 Face check for the other heroes | FOR OWNER | joined | Sonnet | List: `docs/research/faces-2026-12-28.md`. Jotaro's and Gintoki's open mouths still look wrong |
| M3 Mash: shield on the right arm, sword in its scabbard | FOR OWNER | joined | Sonnet | Picture on the morning page. Only the full armour look has a scabbard |
| M4 Shirou: pipe, glowing circuits, weapon swaps | FOR OWNER | joined | Opus | Picture on the morning page |
| M5 Arenas | LOCKED | | | Files in `inbox/arenas/`, one folder each, with a line on the mood |
| M6 Dragon or other creatures | LOCKED | | | A written spec |
| M7 Shirou's Heaven's Feel arm, Jotaro's Part 3 look | LOCKED | | | Your go-ahead (and a model) |

## Light lane (2 helpers, more when another lane is empty)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| L12 Why does the game look low resolution? Find out and fix | FOR OWNER | joined | Opus | Page: `docs/research/sharpness.md`. Two questions on the morning page |
| L13 Menu polish: study real games, plan it, build the first piece | FOR OWNER | joined | Opus | Before and after films on the morning page. Plan: `docs/plans/ui-polish.md` |
| L14 Menu polish: build the rest of the plan | FOR OWNER | joined | Opus | Slices 1 to 6 joined. Slice 7 (menu sounds) needs your ears |
| L1 Battle display 7: elements and classes on screen | FOR OWNER | joined | Sonnet | Stills on the morning page. The toughness preview moved to L2 |
| L2 Battle display 8: motion and sounds | FOR OWNER | joined | Sonnet | Listen to the new sounds while playing. Film pictures on the morning page |
| L3 Battle display 9: small windows | FOR OWNER | joined | Sonnet | Pictures on the morning page |
| L4 One sound, subtitle and face list per hero | DONE | joined | Sonnet | Hero sounds go in `content/audio/sounds/<hero>.tres`, subtitles in `content/audio/subtitles/`, faces in `content/presentation/faces/` |
| L5 Loose ends in the screens | DONE | joined | Sonnet | All six points answered; what was found is on the morning page of 28 December |
| L6 Kenshiro reference pictures and notes (no kit ideas) | DONE | in `inbox/kenshiro/references/` | Sonnet | 18 sheets, 13 clips, 9 stills, 8 techniques, his lines with translation. Sound not checked |
| L7 Jotaro: references, voices, sounds | FOR OWNER | joined | Sonnet | Nobody has listened yet; the hurt and defeat grunts are the least sure |
| L8 Jotaro: the stand shows only during his moves | FOR OWNER | joined | Sonnet | Picture on the morning page |
| L9 Jotaro: kit data | READY | any | Sonnet | Goes in together with A8: the old moves have other hit counts |
| L10 Mash: her sounds and camera play with no target | DONE | in main | Sonnet | Was already built on 26 December (`c170521a`); its test passed again on 28 December |
| L11 Shirou: references | DONE | in main | Sonnet | Was already collected: every item of the plan's list is in `inbox/shirou/references/` |
| Menus (all 9 parts of the menu plan) | You looked: good start, not polished enough | | | L13, L14 |
| Kenshiro's kit and moves, Gintoki's kit | LOCKED | | | You write the kit (`pipeline/<hero>/briefs/`) |
| Sonic, Kurama | LOCKED | | | You write their kits |
| Element effects and team tag bonuses | LOCKED | | | You ask for it |
| Balance | LOCKED | | | You say what to change, or "balance it" |
| Run, shop, back row, support, endless | LOCKED | | | You lift the freeze |

## Details

Each item: **spec**, **reference**, **files** (the main ones), **done when**. Every move is also done when a film at normal speed matches
its reference.

**A11 to A16: your notes of 27 December (they are the spec, together with the reference footage).**
> "archer and welt are much better, they still low res and low fluid but they're much better than they were before"
> "archer and welt both have HSR references and that game is fluid so change their animations to match HSR in terms of fluidity, then
> break down what you did to make them seem fluid then apply it to both madara and alice!"
> "madara [...] his animation are very stiff and not fluid IN THE SLIGHTEST". "his basic is the most decent since I expect nothing from
> it".

**A11.** Reference `inbox/welt/references/` (his basic and skill, Star Rail footage). Files Welt's clips, timelines, camera moves. First
play ours and Star Rail's side by side at 60 pictures a second and list, moment by moment, why ours looks stiffer: poses per second,
jumps between movements, holds, parts that stop all at once instead of one after another, cloth and hair, camera movement. Then fix.
Write what worked into `docs/animation/fluidity.md`, as steps another helper can follow on a hero with no Star Rail footage. Done when
the films match the reference for smoothness and that page exists.

**A13.** As A11, for Archer (`inbox/archer/references/`). Follow `docs/animation/fluidity.md` and add to it. Done when his films match.

**A15, A16.** Follow `docs/animation/fluidity.md`. A15: all of Madara's moves, idle, hit, defeat and victory. A16: all of Alice's moves.
**Her moves keep what happens in them, their length and their cameras** (you're happy with those); only the movement gets smoother.
Done when a before and after film of each move shows the difference, and both films are on the morning page.

**A12 (Madara's light).** Your words:
> "light needs to be a lot more cinematic !! like check the references you have ! how the camera pans to his face when doing the signs,
> how he moves his head back, and how his breath starts as a small fire then explodes into a BIG FIRE filling the entire screen !!
> the fire volume is good tbh and I like how it's filling the screen but it's really low res it's not that believable"

Reference `inbox/madara/footage/b1_fire_signs_and_blow.jpg`, `b3_*`, `b4_*` and `NOTES.md` section b (camera order and timing are
written there). Done when a film shows, in order: the camera moving to his face, the hand signs, the head pulling back, a small flame,
then fire filling the screen; and the fire looks sharp up close. Keep how much of the screen it fills.

**A14 (Madara's heavy).** Your words:
> "his susanno form [...] lacks the texture that makes it pop in the anime or storm games, probably the color but idk you compare and
> see, but his hits don't really have weight. they should feel heavy but they feel whatever"

Reference `inbox/madara/footage/a1` to `a5` and `stills/`, plus Naruto Storm footage of the same form (find it online). It stays the
first, half-body form. Put ours beside the reference first and list the differences in colour, see-through glow, the light lines on the
body, the eyes and the ragged flame blades. For weight, start from `NOTES.md`: dust and rock after a swing last over a second, a still
pose before the cut, camera shake, a short freeze on contact, a low deep sound. Keep the 1, 1, then 2 at once rhythm. Done when the
comparison picture matches and the morning page has the film.

**L12.** You said Archer, Welt and especially Madara's fire look low resolution. Find the cause before changing anything. To check:
the game's window opens at 1280 x 720 (`project.godot`, `window_width_override`), the size of effect pictures when stretched over the
screen, how character textures are imported, edge smoothing, and the size films are recorded at. Done when the morning page says the
cause with before and after pictures at full screen. A change that costs a lot of speed goes to you as a question.

**L13, L14 (menu polish).** Your words:
> "ours is starting to look good but not good enough, check out any of the polished games like HSR, naruto storm, most polished
> fighting game, I'm not saying copy their UI (although make the UI/UX good enough) but I want the feeling of browsing the menu of an
> actual polished game not a student project, you feel me?"

L13: watch **video** of menus being used (Star Rail, Naruto Storm 4, Guilty Gear Strive, others), since the feeling is in movement and
sound. `inbox/ui_references/menus/` has only still pictures; add clips and their sources. Write `docs/plans/ui-polish.md`: what those
menus do that ours don't (screen changes, highlight movement, sounds, moving backgrounds, big character models, lettering), then build
slices. Pick one look and say which on the morning page. Build slice 1 on the screen you see most (main menu or team select). L14: the
remaining slices, one helper each. Files `game/ui/`, `content/ui/`; no other helper works on menu files meanwhile. Short films are
allowed for these items. Done when the layout test passes, a gamepad still works, and the morning page shows before and after films.

**J1.** Spec `docs/plans/ui-battle-hud.md` (slices 5 and 6). Files `game/battle/` screen pieces, `content/ui/`. Done when its tests pass and
stills show the boss bar, banner and icons with nothing cut off. No stills were checked here: CHECK FIRST.

**J2.** Spec `docs/plans/madara-moves.md`, `docs/handoffs/2026-12-26-owner-review/session-1-madara.md`. Files `pipeline/madara/`, his skin,
his move timelines, the fire shader. Done when tests and the content check pass and the pictures look right.

**A1.** Spec: `~/gameboy-work/helper-3/docs/plans/archer-ultimate.md` (only in that folder until joined), `docs/plans/welt-archer-effects.md`.
Reference `inbox/archer/references/archer_ultimate.mp4`, `archer_ultimate_activation.mp4`. Files: what the "Unfinished" commit `7c0132d6`
touches. Done when the shot table's moments all match.
**Swords (your note of 27 December):** "Archer still uses the damn weird swords in his ult/ubw which doesn't match any references which
I've banned". Every sword in the ultimate (planted in the ground, flying, the huge ones, the ones around the frame) must be one of the
models taken from Star Rail (`assets/weapons/archer_field_swords/`, spiral sword, twin blades) and match the footage. Remove the older
ones: `sword_meshes` in `content/presentation/stage_sets/archer_unlimited_blade_works.tscn` and the gold swords (`archer_ult_volley`,
`archer_ult_great`, `archer_ult_frame` in `content/presentation/fx_schedules/archer_ultimate.tres`). Shirou's sword field shares these
files: check his swords against the Unlimited Blade Works anime too and swap any that don't match. Done when a still of each shot sits
beside the reference with no made-up sword in it.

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
`content/ui/attribute_icons.tres`. For L1: in a boss
fight the boss's health shows twice (top bar and target box). CHECK FIRST for L3: the menus already set a 960 x 540 minimum window.

**L4.** Spec `docs/handoffs/2026-12-26-owner-review/session-2-systems-and-menus.md`, job 1. Files `content/audio/`,
`content/presentation/face_expressions.tres` and the tools that write them. Done when all three lists work per hero, the content check is
clean and the voice and move tools pass their tests.

**L5.** Spec: the same page, job 3. CHECK FIRST which loose ends are still loose.

**L6.** Spec: `session-4-faces-and-references.md`, job 3. Files `inbox/kenshiro/references/`. Done when pictures and notes on his real moves,
weapons and lines are there, with sources. Facts only.
