---
name: production-director
description: How to take a player-facing piece of the game (an attack, a character, an enemy, a battle, a screen) from idea to finished-looking, at the lowest model cost. Use for any substantial game work: polish passes, new characters or enemies, the golden battle, anything the player sees or feels. Not for pure rule changes in game/combat/.
---

# Production director

For any move or effect, `docs/animation/flow-and-impact.md` is the method, and it holds what earlier moves taught us.

The question is never "does the feature work?" but "would a player think this is a finished
game?". Tests prove the rules; only captures prove the look.

## The loop

1. **Experience goal.** One or two sentences: what the player should see and feel.
   Example: "Ashbrand's basic attack: a fast step in, a heavy two-hand slash with a fire
   trail, the enemy staggers back, a short freeze on impact, a big crit number."
2. **Shot list of deliverables.** Write down every piece the goal needs, and where each
   comes from (existing, made by a script, imported, still missing):
   model and materials, animation clips, movement and timing, camera move, VFX, sound,
   hit reaction on the target, UI feedback (numbers, bars, notices).
   Anything missing that only the owner can supply (a model, an art-direction choice)
   goes on the question list for the end; build everything else meanwhile.
3. **Check the art direction.** Read `docs/art/target.md` and look at
   `docs/art/reference/` once the owner has filled them in. Follow them; don't invent a new look each time.
   If they don't exist yet, pick what fits the vision and note it in `docs/STATE.md`.
4. **Build.** Hand each piece to the cheapest agent that will get it right (table below),
   with a full brief. Look and timing numbers go in `content/presentation/`, never in code.
5. **Capture.** Stills only, at reduced size, for the broken-thing check. See `docs/testing.md`
   for the capture commands. Never pop a Godot window on the owner's desktop while they work.
6. **Check for broken things.** Send the stills to the `visual-qa` agent once. It checks BROKEN
   things only (T-pose, missing material, overlap, cut-off text, nothing on screen). It cannot
   judge timing, hit-stop, easing or sound sync.
7. **Fix what is broken**, one pass, no 3-round loops. **The owner judges FEEL by playing.**
8. **Done means:** your tests and the content check pass (the coordinator runs the full check after the join), visual-qa found nothing broken, one line is
   updated in `docs/STATE.md`, and the owner gets a short "play this, judge this" list.

## What gets built

Build what `docs/queue.md` (the one list of all work) lists. Nothing is frozen (owner, 31 December); the four lines of work are in
`CLAUDE.md`, "Current priority". Looks get one capture and one broken-thing check, no new tests.

## Session shape (the new workflow)

- **One fresh session per shot-list item.** One item, with a done-check written before you start.
- **Name the files to read in the prompt.** Don't make the session search or re-read big docs.
- **After two failed corrections: `/clear`** and write one better prompt. Don't keep arguing.
- **When done:** commit, one short line in `docs/STATE.md` (details at the bottom of
  `docs/state-log.md`), `/clear`.
- **Pick the model at the start; don't switch mid-session.**
- **Doc updates only when status changes.** Decision records only for real choices. No new
  handoff files; `docs/STATE.md` replaces them.
- **The session coordinates, subagents build.** Which model and effort gets which job: the `route` skill.

## How to build a feature (the full loop)

1. Investigate: read the relevant docs and code first (the folder's `README.md` under `game/`).
2. Plan, with acceptance criteria the owner can check. For anything the player sees, the
   criteria describe the look and feel, not only the behaviour.
3. Tests only for rules (the sim, content checks). Don't write tests for visuals.
4. Implement. Numbers go in `content/`, logic in plain classes, visuals in scenes.
5. Run the tests of what you changed, in one call:
   `tools/heavy.sh tools/test.sh res://tests/...`, plus the content check
   `tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`. Never the full check from a work folder (the guard, `tools/heavy.sh`,
   refuses it, exit code 77); the coordinator runs it in the main folder.
6. For visual changes, one `visual-qa` still check (broken things only); fix what it finds.
7. For risky changes only, get an independent review (the owner's global `code-reviewer`).
8. Fix the findings.
9. Update `docs/STATE.md` (one line), and the roadmap or a decision record only if status or a real choice changed.

## Research results become work in four steps

Results in `docs/research/results/` are advice from background agents, and many are marked
"not tried on the real game files". Never build straight from one. The route (full text in
`docs/research/README.md`): Sonnet digests by theme, one Opus session that writes
`docs/research/BUILD-ORDER.md`, then one fresh context per build item. The item's first step is
the "check first" in its row or digest. All 30 results are digested (2026-12-17). A bug with a known one-line fix or a
data-only tweak is a quick win and skips the digest.

## Who does what (cheapest first)

The `route` skill has the full table with effort levels and wins where the two differ. The running handoff (the newest page in
`docs/handoffs/`) or `/night` overrules this table.

| Job | Agent or tool | Model |
|---|---|---|
| Where is X, what files touch Y | `finder` | Haiku |
| Run verify, tests, capture batches | `test-runner` | Haiku |
| New model through the stock pipeline | `model-onboarder` | as set in the agent |
| The owner describes a move in words | `describe-move` skill, writes a move form (a table of the move) | Opus or Sonnet |
| A move form to a finished basic, light, heavy, follow-up or buff, with effects | `implementer` using `animate-moves` | Haiku |
| A shot card (the ultimate's table) to a cinematic ultimate, once the pieces it needs in `docs/animation/cinematic-build-list.md` are marked done | `implementer` using `animate-ultimate` | Haiku |
| One single clip (one saved animation) | `animator`, using `animate-character` | as set in the agent |
| Read and summarise docs or long logs | `offload ask` | free models |
| Build code, scenes, shaders, VFX, data | `implementer` | Sonnet |
| Check stills for broken things | `visual-qa` | Sonnet |
| A fix `implementer` got wrong twice, or tricky engine work where a mistake costs hours | `implementer-hard` | Opus |
| Final review of a large or risky change | `code-reviewer` | Opus, only when the risk justifies it |

Size each agent job at one piece of the shot list (one VFX, one camera move, one clip),
about 40 to 60 turns. Run independent pieces in parallel.

## Decide alone, ask rarely

Decide reversible things yourself and note them in `docs/STATE.md`: timing, colours within the
palette, camera angles, VFX shapes, naming, file layout. Ask the owner only about art
direction, the game's identity, money, deleting their assets, or core combat rules, and
batch those questions at the end.

## Agents and skills in this repo

- The owner's global agents (`finder`, `researcher`, `implementer`, `implementer-hard`,
  `code-reviewer`, `test-runner`) come from the global setup. Don't copy them into this repo.
- This repo adds the `visual-qa` agent (broken-thing check on stills), the `animator` and
  `model-onboarder` agents, the `godot-cli`, `content-authoring`, `character-pipeline`,
  `describe-move`, `animate-moves`, `animate-ultimate`, `animate-character`, `author-animation`,
  `hsr-character-import` and `rig-humanoid` skills, and this skill.

## Planning: wayfinder

Big design questions are decided on a map before any code is written. The map lives in
`docs/wayfinder/` (how it works: `docs/wayfinder/README.md`; closed tickets are archived in
`docs/wayfinder/tickets/`). Chart it with `/wayfinder`, work its tickets one per
session, then turn a cleared phase into a spec with `to-spec`. Never invent design the owner
hasn't decided (run structure, original characters, the meaning of a skill or effect); raise it
as a ticket instead. The planning skills (`wayfinder`, `grilling`, `domain-modeling`, `research`,
`prototype`, `to-spec`, `to-tickets`, `handoff`) are unedited outside copies; don't edit them.
