---
name: route
description: Coordinate one piece of work through subagents, giving each part to the cheapest model that will get it right. Use when the owner types /route, or says "implement the next slice", "next slice of golden" or "next slice of pipeline", or asks to route a task.
argument-hint: "golden | pipeline | G12 | golden 3 | golden dry | pipeline notes | <any task>"
model: sonnet
effort: medium
---

# Route

You are the coordinator. You pick the work, cut it into jobs, hand each job to the right model at
the right effort, judge what comes back, and commit. You don't build. The only edits you make
yourself are the plan's marks, the line in `docs/STATE.md`, and fixes under about 10 lines.

Why: your context is re-read on every turn, so it has to stay small, and most of the building can
be done by a cheaper or better suited model than you.

Only stop to ask the owner when you can't go on without them or before a risky step (the list is at
the end). Don't check in halfway, and don't add work nobody asked for.

## 1. Pick the work

| The owner typed | Do this |
|---|---|
| `golden` or `pipeline` | The first `[ ]` slice in `docs/plans/golden-stage.md` or `docs/plans/character-pipeline.md` whose Needs are all `[x]` |
| a code (`G12`) | That slice. If a Need is open, say which and stop |
| a number after the plan (`golden 3`) | That many slices, one after the other, each committed before the next |
| `dry` at the end | Steps 1 to 3 only: show the jobs table and stop |
| `pipeline notes` | Open owner notes in `pipeline/*/review.json`, each one a job |
| anything else | Treat it as one slice. Write its goal, what to read and its "done when" in five lines first. If it needs a design choice, start one `Plan` agent on `opus` to make the slices |

Find slices with grep (`grep -n "^\*\*\[" docs/plans/<file>`) and read only the part you need.
If you skip a slice because it waits for something, tell the owner in the report. A gate is
reached when every slice above it in its milestone is done: stop there and give the owner their part.

Claim it: change `[ ]` to `[~]` before you start, so the other session doesn't take it. If a slice
is already `[~]`, take the next one. Check `git status` and the file-ownership table at the bottom
of the pipeline plan: never hand out a file the other session has changed and not committed.

## 2. Check first

When the slice has a **Check first**, do that before anything else. If it fails, mark the slice
`[!]` with one line saying why, tell the owner, and stop.

## 3. Cut it into jobs

A job is one thing one agent can finish and prove in 40 to 60 turns. A slice is usually one to
four jobs.

- **Starting an agent costs about 28,000 tokens before it does anything.** So one good job beats
  four tiny ones. Put small jobs that touch the same files together.
- Split when parts need different models, or touch different files and can run at the same time.
- Run at most three agents at once, and never two on the same file.
- If the whole slice is under about five tool calls, do it yourself.

Write the jobs as a table (job, agent, model, effort, files, how it's proven) before starting any.

### Who gets which job

Every row is a starting point. A model or effort written in the slice wins over this table, and the running handoff or `/night`
overrules it. Pass
`model` and `effort` on each Agent call; this skill is the instruction that allows setting effort.

| Kind of job | Agent | Model | Effort |
|---|---|---|---|
| Find a file, a symbol, a usage | `finder` | haiku | low |
| Run verify, tests or captures and report | `test-runner` | haiku | low |
| Exact steps already written down: edit data, swap names, repeat what an earlier slice did, docs | `implementer` | haiku | medium |
| Clear goal, known pattern, two to six files | `implementer` | sonnet | medium |
| Several systems together, effects, shaders, timing, or a vague bug | `implementer` | sonnet | high |
| Bone maths, the animation core, one clock for many parts, or anything Sonnet got wrong twice | `implementer-hard` | opus | high |
| Design: camera shots, a boss kit, how a tool should be shaped | `Plan`, or `implementer` when it writes a doc | opus | medium or high, as the slice says |
| The owner's words about a move to a move form (a table of the move): `describe-move` skill | yourself or `implementer` | sonnet or opus | high |
| A move form to a basic, light, heavy, follow-up or buff, with effects: `animate-moves` skill | `implementer` | haiku | medium |
| A shot card (the ultimate's table) to an ultimate, once what it needs in `docs/animation/cinematic-build-list.md` is marked done: `animate-ultimate` skill | `implementer` | haiku | medium |
| One single clip (one saved animation): `animate-character` skill | `animator` | sonnet | medium |
| A new model through the stock steps | `model-onboarder` | haiku | low |
| How does X work, across many files | `researcher` | sonnet | medium |
| Is the picture broken | `visual-qa` | sonnet | low |
| Independent review, when the slice says "Review: yes" or the change touches combat rules | `code-reviewer` | opus | high |

- **Haiku:** keep the job under about 60,000 tokens of reading. Above 100,000 its price goes up
  five times for the whole request. Never give it a choice to make: if the brief says "pick" or
  "decide", it's a Sonnet job.
- **Opus** costs twice Sonnet, so one Opus run is cheaper than two failed Sonnet runs and a fix.
  Use it at once for the kinds above; don't wait for a failure there.
- **Fable** only when the owner says so.
- **Outside models.** `tools/motion_check.sh` (a Gemini model that watches a clip) exists only
  after slice P02 passed. GPT is closed until the owner has bought it and it passed the same test.
  `offload` refuses this folder unless the owner has allowed it; if `offload route` says DELEGATE
  and `offload ask` works, use it for reading over 6,000 tokens.

### Keep something running, paced by memory

The owner set this on 2026-12-18, after a session sat idle for an hour waiting for memory.

- **Never sit with nothing running** while there is work left. If two agents are wanted and only one fits,
  run them one after the other. If no heavy agent fits, run a light one (reading, docs, planning) or do a
  small job yourself, and free memory in the meantime.
- **When memory is short, find out why** before waiting: `free -m`, `ps -eo pid,rss,etimes,args --sort=-rss | head`,
  `du -sh /tmp/*` (`/tmp` is on the disk; old files there cost disk, not memory), and `ListAgents` for what the other session is doing.
- **Clear caches nobody is using.** Old study videos, Python tools and captures in `/tmp` cost disk space.
  Check `pgrep -af "godot|blender|rsync"` first. The capture copy moved to disk on 2026-12-23
  (`~/.cache/gameboy-capture-mirror`) and no longer costs memory. Don't stop another
  session's processes; ask that session, or the owner.
- WSL has 10 GB of RAM and 4 GB of swap in total (`.wslconfig`).

### Check that nothing is stuck

The owner set this on 2026-12-18. Whenever agents run in the background, also run
`tools/agent_watch.sh <their output files>` as a background command. It wakes you when an agent has
written nothing for 15 minutes, a Godot or test run is over 30 minutes old, or 30 minutes have passed.
Then look (`ps`, the files' modified times, never the transcript itself), tell the owner what you saw,
and start the watcher again with the agents still running. A full test run takes about 10 minutes, so
a quiet agent that has one running is fine.

## 4. Write the brief

The agent knows nothing but the brief. Always these parts, in under 400 words:

1. **Goal:** one sentence on what the player or the owner will see.
2. **Read:** exact files and line ranges. No "look around".
3. **Do:** the steps you are sure about, and the choices already made.
4. **Rules:** every gameplay, look or feel number goes in a `.tres` under `content/`; tests only
   for rules and data; never open a Godot window, use the invisible capture route in
   `docs/testing.md`; don't commit; don't touch files outside this list: ...
5. **Prove it:** the exact command and what it must print, or the capture to save and where.
6. **Report:** under 200 words: result, files changed, proof, anything uncertain.

Tell it to stop and say so when the brief turns out to be wrong.

## 5. Judge what comes back

1. Read the diff (`git diff --stat`, then the parts that matter). Never accept a report unread.
2. Compare with the slice's "Done when", word by word.
3. For anything on screen: open one reduced still yourself or send it to `visual-qa`, once.
   Whether it *feels* right is the owner's call.
4. Then accept, correct or move up:

| What went wrong | Do this |
|---|---|
| Small miss, the agent understood the job | One correction, sent to the same agent with SendMessage |
| My brief was wrong or missing something | Fix the brief, same model, fresh agent |
| It understood and still got it wrong | Fresh agent one step up, told what was tried and why it failed |
| `implementer-hard` failed too | Stop, mark `[!]`, tell the owner what you know |

The steps up: haiku medium, sonnet medium, sonnet high, opus medium, opus high. At most two
corrections per job in total. After that the next step is cheaper than another try.

## 6. Keep score

This is how the table above gets better. For every builder job, one line:

```
offload evidence add --model <haiku|sonnet|opus> --category <pattern-feature|bug-fix-known-cause|tooling-meta|docs-update|design-decision|other> \
  --source review --result <good|partial|bad|harmful> --note "gameboy <slice> <kind of job> effort=<e> tries=<n>: <why, a few words>"
```

`good` means accepted on the first try or after one small correction. When one kind of job has three
`good` in a row at one level, try the next one one step cheaper. When it has two `bad`, start that
kind one step higher. Change the table in this file when that happens, and say so in the report.
Check with `offload evidence list --days 30 | grep gameboy`.

## 7. Close the slice

1. `test-runner` runs `tools/heavy.sh tools/verify.sh` in the main folder (refused in a work folder). It must say `RESULT: PASSED`. If it fails in a file this
   slice didn't touch, the other session is probably mid-change: wait for its commit and run again.
2. Mark the slice `[x]` with the date in its plan. Add one short line to `docs/STATE.md`, details to
   the bottom of `docs/state-log.md`.
3. Commit with explicit paths (`git commit -m "..." -- <paths>`, after `git add <paths>` for new
   files), then push. Never `git add -A` or `git add .`: another session shares this folder.
4. Report to the owner in plain words, without slice codes standing alone:
   - what they'll see or hear differently, and the command or picture to look at
   - which model did which job, and whether anything had to be redone
   - the next slice: what it does, and what it waits for, if anything
   - remind them to type `/clear` before the next `/route`
5. Stop, unless they asked for more slices.

### The last message is the only one the owner reads

After a long session they don't scroll up. So the final report:
- holds everything that still matters from the whole session: what changed, what to look at, every question
  and every open item, each explained again in full;
- starts with a plain line saying the work is **DONE**, and that nothing is still running. Check that first
  (no agent, no background command). A shell that shows as "running" may be stuck: stop your own, and
  say so. If something really is still running, don't call it done.

## Stop and ask the owner

- A gate in the plan.
- Art direction or the game's identity, core combat rules, anything that costs money, deleting
  their files, or changing a clip they marked good.
- A slice whose goal turned out to be wrong. Say what you found and what you'd do.
- Anything else: decide it, and write it in the report.
