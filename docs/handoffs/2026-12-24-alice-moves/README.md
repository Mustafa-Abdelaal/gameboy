# Handoff: Alice's moves and the skills that build them (2026-12-24)

> **Read this first.** The tools that turn a described move into a playable one work for spell casters. The owner has played
> Alice's moves and wants a new heavy and a new ultimate. Next step: start job 1 and job 2 below, side by side.

The old session is closed. Nothing of it is running. Everything it made is committed and pushed (`e9fb654`); the full
`tools/verify.sh` passed on that state.

## What the owner wants in the end

He describes a move in words, a stronger model turns it into an exact plan, and Haiku builds it at Honkai: Star Rail (HSR)
quality. Normal moves and ultimates each have their own skill. Alice is the test hero. He said "spend as much as
possible during this planning and refining step that in the end I can get the 100% I want with just haiku".

He is waiting for one clear message: **"the setup is ready, build other characters in another session"**. Until then he
only fills in briefs in chats.

## What he said after playing (24 December)

- The moves look very nice in slow motion but were "way too quickly to appreciate". After the slower version: "Alice moves
  look way better now".
- She is relaxed, but moves her arms "way too much like she have anxiety". He "honestly didn't get" the light.
- **Heavy:** loves the idea. Her face must be on camera, with comedic timing and a "WAY BIGGER EXPLOSION that shakes the
  camera/arena".
- **Ultimate:** show the arena being built with two close-ups, then zoom out to all of it; then a short charge; then
  over-the-top power "instead of just bonking the enemy with something over its head".

His choices, so don't ask again:

| Question | His choice |
|---|---|
| Light | "One lazy hand": one hand stays on her hip, she tips the orb off the other and just watches |
| End of the heavy | soot on her face, crooked hat, two blinks, big innocent smile |
| Length of the ultimate | up to about 11 seconds |
| Hits | light, heavy and ultimate hit once each, same total damage (done, in the game) |

His texts for all four moves: `pipeline/alice/moves-owner.md`. The account's memory for this repo holds the same feedback.

## Where each move stands

| Move | Plan (form) | In the game now |
|---|---|---|
| Basic, Tiny Spark | new: 2.6 s, calm arms | still the old quick version |
| Light, Field Test: Prototype B | new: 3.8 s, one arm action | still the old quick, nervous version |
| Heavy, Oops, Too Much Powder | 4.0 s, but job 1 rewrites it; the present form fails the calm-body check (an arm rests 3%, needs 40%) | the old quick version |
| Ultimate, Storybook Rewrite | first version, 7.9 s; job 2 rewrites it | the first version |

Forms are in `pipeline/alice/forms/`. The recipes (poses the planner wrote) beside them already match the new basic and
light, so those two only need building.

## What to do, in this order

**1. Two jobs side by side** (Opus, `implementer-hard`). Their full instructions are ready:
[job-1-heavy.md](job-1-heavy.md) and [job-2-ultimate.md](job-2-ultimate.md). They were started and stopped before
they changed anything. Job 1 also makes the camera shot on a hero's face that the light and the basic need.

**2. Haiku builds the light and the basic**, one after the other, after job 1 is saved. One fresh `implementer` agent on model
`haiku` per move, with this brief:

> Repo: /mnt/f/Projects/gameboy. Build the move from the form `<form path>` (character id: alice), from start to finish. Read
> .claude/skills/animate-moves/SKILL.md and follow it step by step, reading the reference files only when a step tells you to.
> Never read docs/archive/. Don't commit. Before each command that starts Godot run `free -m`: start it only when at least
> 5000 MB is available. One command at a time. Report the table row the skill asks for, all ANSWER and FOR THE FORM'S WRITER
> lines, the picture paths, how many fix rounds, and every place where the skill was unclear or made you guess.

Look at the picture strip yourself against his words. Haiku's light took 3.5 minutes last time.

**3. Make sword and fist fighters work in a real battle** (Opus). Known gaps, reported by the agent that wrote the
fighters' plans and not measured again:
- The plans put the enemy 6.3 m away; in the battle it is about 11.5 m, so a hero who runs in stops short.
- The camera doesn't follow a hero who runs: he is out of the picture when he hits.
- A buff has no slot in the game, and an ally can't act in it.
- `wire` doesn't name the foot for a ribbon behind a kick (`bone = RightFoot` in the effect schedule).
- Older effects such as `hit_burst` appear where the enemy stood, not where it was thrown.
- The plans still say `(missing)` beside `slash_arc`, `blade_trail`, `hit_blunt`, `dash_lines` and `aura`; all of them exist now.

**4. Haiku builds the five test moves:** `pipeline/gintoki/forms/` (calm cut; vanishing cut; ninja run with kick and air punch, his
own example), `pipeline/phainon/forms/Phainon_Heavy_Skyfall.form.md` (the weakest: the blow lands early, a foot lifts), and
`pipeline/alice/forms/Alice_Buff_StandTall.form.md`.

**5. Haiku builds one ultimate alone** from a card for another hero. Only then is the ultimate skill proven.

**6. Tell the owner the setup is ready**, with a short list of what changed in skills and docs. He asked for that briefing.

Later: a wave of small polish items is in `docs/animation/cinematic-build-list.md`.

## The tools in one minute

| What | Where |
|---|---|
| The file he pastes into a chat to describe a move | `docs/animation/move-brief.md` |
| Words or brief to plan (Opus or Sonnet) | skill `describe-move` |
| Plan to playable move (Haiku) | skill `animate-moves`, command `tools/anim/move.sh <id> form, find, bring, plan, try, keep, wire, watch` |
| Shot card to ultimate | skill `animate-ultimate`, command `tools/ult/ult.sh <id> card, wire, watch, unwire` |
| Pace: every new thing gets about half a second | `tools/anim/reading.py`; `form` refuses a crowded move |
| Calm bodies: temper limits arm actions | `tools/anim/calm.py`; `form` refuses waving arms |
| Effects shelf | `content/presentation/fx_presets/`, pictures in `docs/art/fx/` |
| Her storybook world, seal, book, pages | pictures in `docs/art/ult/` |

`watch` films a move in the real battle, invisibly, and writes a labelled strip to `pipeline/<id>/work/watch/`.

## Traps we already fell into

- **Pictures hide speed.** Still strips made the moves look clear when they were far too quick. Read the line "What the viewer
  sees" that `form` prints, and imagine it once at normal speed.
- **Judge with the battle's own camera.** The normal one stands behind the hero.
- **A tool's PASS is not a good move.** `watch` passed a washed-out face and a tiny hero until those checks were added.
- **Two jobs on Alice share her clip file and skin file.** Run `keep`, `wire` and `unwire` through `flock`, as the job files say.
- **"Identifier not declared"** after somebody adds a class: run `tools/godot.sh import` once.
- **Agents stop at 120 steps.** Ask for a working state and a report at about 100.
- **Stars have five points.** Six read as a religious symbol.
- `sakugabooru.com` and `dustloop.com` forbid automated reading in their robots.txt: don't fetch them.

## House rules that matter here

- Three files hold unsaved edits from **another session**. Don't change or commit them:
  `.claude/skills/hsr-character-import/SKILL.md`, `docs/STATE.md`, `docs/plans/golden-stage.md`.
- Commit by explicit path, only after the checks pass. Never `git add -A`. Never read `docs/archive/`.
- Memory: `free -m` before every batch of agents, keep 3000 MB spare, at most two agents that run Godot.
- Never a Godot window on his desktop. Never loosen `game/battle/flash_limiter.gd` (it protects players with epilepsy).
- Talk simply and explain each game-development word. He judges the feel by playing; don't wait for him between steps.
- Three idle invisible screens (`Xvfb :99`, `:100`, `:101`) are still open. Their origin is unknown and they use little memory, so
  they were left alone.
- Old scratch and backups: `$HOME/.cache/gameboy-study-scratch/` (the moves before the slower pace are in `pace/before/`, before the
  calm light in `calm/before/`).
