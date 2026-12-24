# Audit of the move pipeline: tasks and remarks (2026-12-24)

> **Read this first.** A second session audited the three move skills, their tools and Alice's four moves. It changed nothing.
> The design is right and proven for one kind of hero, a spell caster who stands still. Seven tasks stand between today and "the setup is ready".
> Next step: task 1 at once, then tasks 2 to 4 before any Haiku trial from the README.

## Where these tasks fit in the README's order

| Task here | When |
|---|---|
| 1. Fence the old skill | now, it takes minutes |
| 2 to 4. Make tools and skills agree, one `build` command, close the ultimate's gaps | after the README's step 1 (finish and commit), before its step 4 (Haiku builds the test moves) |
| 5. Haiku rebuilds Alice | the last proof, before the README's step 6 (telling the owner the setup is ready) |
| 6 and 7. Ready check, Alice repairs | any time after the commit |

## Open questions for the owner (none blocks work)

1. The light's white impact drawing. The light shows the full-screen white drawing with black speed lines on its last hit, every time it is used. Keep it, or save it for heavies?
2. The heavy's joke on every use. It lasts 6.8 seconds. One idea: play it in full the first time in a battle and a shorter cut after that.
3. The old skill `animate-character`. Retire it, or keep it for one-off clips that are not moves?

## The tasks

### 1. Fence the old skill that can wipe finished moves

**Done:** commits `5abf82f0` ("Move tools say exactly what to do next") and `b463a253` ("A check says what a hero still needs"). The old skill was kept for single clips, and rebuilding now keeps finished moves.

- What: `.claude/skills/animate-character/SKILL.md` (used by the `animator` agent, `.claude/agents/animator.md`) tells the reader to rebuild `assets/characters/<id>/<id>_anims.res` from pose files (lines 17 and 35).
- Why it matters: that is the file where `keep` stores the finished moves (`custom/Alice_*`). `tools/anim/build_library.gd` starts from an empty clip library (lines 77 to 80), so the rebuild drops them.
- Do: retire the skill and the agent, or make its first step refuse any hero whose skin plays a `custom/<Hero>_*` move clip. Point `character-pipeline` (lines 96 to 97) at the move skills instead.
- Done when: no skill or agent can run `build_library.gd` on a hero with kept moves.

### 2. Make the tools' words and the skills agree

**Done:** commit `5abf82f0` ("Move tools say exactly what to do next"), and `27692c13` (the one build command) hides most of the unexplained words. The `FOR THE FORM'S WRITER` words were removed later, with the handoff of 2026-12-24 about building new characters.

A small model does exactly what it reads, and each row is a place where that goes wrong today. Prefer fixing what the tool prints over adding a sentence to a skill: `animate-moves/SKILL.md` is 10,786 bytes against its own limit of 9,500.

| What Haiku meets | What goes wrong | Fix |
|---|---|---|
| `find` prints speeds 0.67, 0.10 and 0.47 for Phainon's heavy; step 4 of the skill allows 0.85 to 1.3 (0.3 to 0.4 for a wait) | it "repairs" numbers that are fine and the beats change length | take the ranges out of the skill; let `plan` or `try` print a `FIX` when a speed is really wrong (the tool only fails under 0.5) |
| `find` says "hiding her is battle work. Write it in the report"; step 2 says `wire` hides the hero | two instructions for one beat | change the tool's line; also "her" is printed for every hero |
| step 2 says "the form keeps the name `find` prints"; the form says `Ani_StandBy`, `find` says `imported/Ani_StandBy` | it may edit the form | say which name goes where, or let `plan` accept both |
| the skill's length rule gives 256 frames, `try` prints 279 with 23 frozen | it cannot tell which one must be within 10% | let `try` print PASS or FAIL for the length itself |
| five `FIX` lines of `tools/anim/move_checks.py` have no row in the fix tables (slow motion, the whole move shakes, the picture stands still, the blow lands early or late, turns too far in one frame); the skill says "not in the table: stop" | it stops on a message that already names its own fix | new rule: a `FIX` line that says what to change is followed as written |
| the same for ultimates: `references/failures.md` has no row for hit on frame 0, bars hidden, bars back, length, arena the same, errors in the game, eyes free | same | same rule |
| `wire` can print `NOT WRITTEN: reason`; `plan` can print `FAIL plan ... Nothing was written` | neither is in the skill | add both, with "stop and report the line" |
| exit code 2 comes back for every stop; the skill reads it as "memory, wait and run again" | it retries a spelling mistake | give memory its own code or its own word |
| three places allow "3 rounds" (steps 5, 6 and 8) | one shared count, or three? | say it once |
| `references/symptoms.md` tells Haiku to change pose numbers in a pose file; the skill says "you never write poses", and the next `plan` replaces the file (it keeps a backup and prints `REPLACED`) | hand fixes vanish in step 8's loop | decide: either `plan` keeps hand fixes, or pose fixes become words in the form |
| `references/worked-example.md` shows old steps 5 to 9 and ends with `kept` although the film check said no | it teaches the wrong result word | rewrite from a real run |
| `references/idle.md` line 7 says Alice borrows Welt's idle | stale; her skin uses `HSR_Idle_HandOnHip` | correct it |
| the brief in the older handoff asks for `FOR THE FORM'S WRITER` lines | no tool prints them | drop the words from the brief |
| output words nobody explains: `SAME`, `REPLACED`, `KEPT`, `Beats`, `Arms:`, `WATCHED`, `PICTURE`, `Rows:`, `Missing effects:`, `CHANGED:`, "(6 of 9 points)" | it guesses | one line each, or stop printing them |

### 3. One `build` command for the happy path

**Done:** commit `27692c13` ("One command builds a whole move from its form").

- What: today Haiku runs eight commands in order, pastes the lines `keep` prints into the skin file by hand, and does the hit-time sums itself (step 7).
- Do: add `tools/anim/move.sh <id> build <form>`. It runs check, clip search, plan, try, keep, the skin lines, the hit-time check, the index update, wire, the content check and the film, and stops at the first line that needs a decision. Each stop prints the one next action.
- Why: every step that needs no judgement is safer as code than as a sentence Haiku has to follow. The skill then shrinks to "run `build`; when it stops, do what the line says".
- Done when: Alice's basic builds from its form with one command and no hand edits.

### 4. Close the ultimate skill's gaps before Haiku builds Gintoki's

**Done:** commit `c5ff304a` ("Ultimates: one command makes the hero's body clip from the card"). Haiku then built Gintoki's ultimate, commit `da480b94`.

Haiku's dry run of `animate-ultimate` on `pipeline/gintoki/forms/Gintoki_Ultimate_WhiteDemon.form.md` ended with "probably not".

- The body has no command. The skill (line 61) says the body's clip list "is there already". For Gintoki it is not. For Alice it was written by hand, with three arm-pose files (`_arms`, `_arms2`, `_arms3`) that no command writes. Add a step that writes the body from the card, as `plan` does for normal moves.
- The jump into the other skill. Step 2 sends the reader through steps 2 to 7 of `animate-moves` with "this line does not count here". Replace it with one command (for example `tools/ult/ult.sh <id> body`).
- A contradiction. Line 9 says the commands write every game file; the borrowed steps say to paste lines into the skin by hand.
- The floating guide (`references/floating.md`): `bring Shared_flame_reaver_Ani_Skill08` has the wrong form (the tool wants `hero/Clip`), `find "float hover air cast"` fails (it takes a form file), and "`try` refuses under 0.85" is false (it fails under 0.5).
- Gintoki's card itself: it says "our proposal, not the owner's words"; it has a "Before building" list the skill does not cover; it uses face shots (`HALF`, `FACE`) though its notes say a helmet and goggles cover his face, which `references/shots.md` line 24 forbids; and it uses words that `references/card.md` does not explain (`clip` in a `B` row, `L4` in a `C` row, `lie` and `tumble`, `strong:` with a colon).
- Small: the skill says "both `WARN body clip` lines"; the tool prints one.

### 5. The proof: Haiku rebuilds Alice from her plans

**Done in a copy, so there is no commit for it:** Haiku rebuilt all four of Alice's moves, first try each, with files the same or nearly the same. The copy is `/mnt/f/Projects/gameboy-alice-copy`.

- What: in a copy of the repo, remove Alice's four kept clips and written timelines. One fresh Haiku agent per move rebuilds them with today's skills, from the forms and the shot card only.
- Compare: the new film strips beside today's, and the data files.
- Why: it tests the owner's goal directly, results as good as Alice from Haiku alone. Whatever differs is hand-work that still has to move into a tool.
- Expect: basic, light and heavy should match. The ultimate will not until task 4 is done.

### 6. A "ready for moves" check and one settings file per hero

**Done:** commit `b463a253` ("A check says what a hero still needs before custom moves"). Five older heroes still have no usable idle: La Signora, Sonic, Kenshiro, Raiden Shogun, Raiden Mei.

The road from a new model to its first custom move is not written down.

- No hand-over. `character-pipeline` never names `describe-move`, `animate-moves`, `animate-ultimate` or `voice-lines`.
- No check. `tools/anim/ready_check.py` does not look at the things the move tools need.
- The idle trap. The set-up writes `anim_idle = &"custom/Idle"` (`tools/pipeline/pipeline.py` line 869). The move tools accept only an `imported/` idle or an own clip whose name ends in "Idle" (`tools/anim/find_clip.py` lines 209 to 219). La Signora, Sonic, Kenshiro and Raiden Shogun fail this today, so `plan` would stop with "no idle clip found".
- Choices nobody is told to make: temper (calm or wild; only Alice has one in `tools/anim/move_limits.json`, everyone else gets "playful"), the acting hand, whether the face can be shown, weapon places (`pipeline/<id>/weapons.json`), face shapes (`pipeline/<id>/face_shapes.json`), soot and hat parts in the skin.
- Do: extend the ready check to list what is missing for custom moves, with the command that makes each thing. Put the per-hero choices in one file (for example `pipeline/<id>/hero.json`) that the import step creates and `describe-move` reads.
- Also: `references/weapons.md` assumes a right-handed sword on the left hip, and `describe-move` offers only male run clips although female ones are in `tools/anim/clip_sources.json`.

### 7. Alice: small repairs and a new film

**Partly done:** commit `42a44fcd` ("Alice's small repairs": the blast, the boop, the chime, the stamp, the sparks). Nobody did these: the light is still 40 frames (of 60 a second) from last hit to idle with the freeze counted; the short reading times (stamps, bomb jumps, the enemy looking up) were not looked at again, and the check's own numbers allow them; the heavy's tilted camera is still missing; the saved films of the light and basic in `docs/art/moves/` were not renewed; old pictures still lie in `pipeline/alice/work/`. Open from the heavy against several enemies: some health bars float at the picture's edge.

- The light is back in idle 40 frames after its last hit once the impact freeze is counted. The limit is 36. The check in `form` does not count the freeze.
- Several new things get less than the half second the reading rule asks for, and `form` stayed silent: the sigil's stamps (0.2 s), the bomb's second and third jump (0.33 and 0.37 s), the enemy looking up (0.33 s). Decide whether these are meant to be exempt; if not, the check has a hole.
- Dropped from the owner's text without a word in the report: the tilted camera in the heavy, the lock-on chime in the light, and the "tiny boop" sound (the game plays `swing_heavy`).
- In the basic, the camera shows the enemy for about 0.3 seconds before the spark arrives (frames -22 to -10 of the strip).
- The heavy and the ultimate were filmed again after the last effect changes (`docs/art/moves/alice_heavy_battle.png`, `docs/art/ult/`). The light's and the basic's films are older than their last timeline changes: film those two again.
- Every film is against one training dummy, alone. Film the heavy against several enemies, and one face shot with allies standing beside her.
- `pipeline/board.json` still lists Welt's clips for Alice. Old pictures and backups lie in `pipeline/alice/work/`.

## A stage that has no owner yet: "build what is missing"

Alice's showpieces were not made by the move commands: the orb, bomb, seal and storybook stage, the giant blast, the soot, the crooked hat and the camera on her face were game code and art from Opus jobs. A new hero with a new idea needs the same. Write it down as a stage between the plan and Haiku: run `wire --dry-run`, give the list of missing props, effects and camera words to an Opus agent, then let Haiku build.

## What to keep as it is

- The owner's complaints turn into automatic checks (reading time, calm body). Keep doing that for every new complaint.
- The tools answer yes or no; Haiku's eyes are not trusted; "can't tell" never stops the work.
- The film check plays the move in the real battle, and about 270 tests cover the tools.

## The owner's new wishes (2026-12-24): not part of this handoff

Recorded so they are not lost. Suggested order: after the setup is proven.

| Wish | Suggested shape |
|---|---|
| Style fit: a step in the model import that changes the model itself to suit the game's look, without losing who it is. Test cases: Gintoki (low-poly, flat-shaded, spiky hair) and Kenshiro (realistic, dark textures with painted-in light) | a `style` step after `convert`: smooth the shading, remove junk parts, flatten and brighten the textures, give the model the toon materials; settings saved per hero so it can be repeated; a before-and-after picture beside Welt; the original file is never changed |
| Skins as colour swaps: several per hero, same skeleton, animations never break; skin-specific moves later | split the skin file: a skin holds only the look and points at a base skin for every clip; a skin-specific move is one override on top; the content check refuses a colour swap whose skeleton differs |
| Summoners, level 1: the hero stands, a creature appears, attacks and leaves | a prop with its own skeleton and clips, placed by the form like the orb or the seal; no rule change |
| Level 2: a partner stands behind the hero all the time and does the attacking | a second body in the skin with its own idle; the form gets a second row group for it; a human-shaped partner can use the whole existing pipeline |
| Level 3: a hero who turns into a big creature, or a big creature that is the hero | first test: make an imported Star Rail monster playable in the rehearsal and see what breaks (camera, line-up, bars). Creatures need their own clips, because pose files and clip borrowing are human-only. A change of stats or moves is a new gameplay system and waits for the golden battle |

## How this was checked

- The main session read the three skills, both handoffs and Alice's four film strips.
- Two Haiku agents followed the skills on paper (Phainon's heavy, Gintoki's ultimate) and listed every guess.
- Three Sonnet agents compared skills with tools, audited Alice's files and traced the road from a new model to a first move.
- Spot-checked by the main session: the speeds `find` prints, the missing clip list for Gintoki, and the old skill's rebuild command. Not run: Godot, tests, any build.
