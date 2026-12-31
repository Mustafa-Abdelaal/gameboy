# Setup upgrades: more work per hour and per unit of usage

31 December 2026. Research only: nothing was installed or changed.

## Read this first

1. The biggest waste found: helpers stop while their job waits in line, and when they wake, the whole conversation is paid for again. That was about a quarter to a third of what helpers used.
2. Next: the work list file is still 176 KB (196 KB before tonight's tidy-up), which fills the coordinator's memory, and every work folder carries its own 2.8 GB copy of the same Godot files.
3. Start with upgrades 1, 2 and 3. All savings below are guesses unless they say "measured".

## Words used here

- **Coordinator**: the main Claude session that hands out work. **Helper**: a second Claude session it starts for one job (Claude Code calls it a "subagent").
- **Work folder**: a helper's own copy of the project. **Godot import**: Godot turning models, pictures and sounds into files it can load fast.
- **Token**: a small piece of a word. **Usage**: how much of the weekly Claude allowance gets spent, counted in tokens.
- **Saved copy** (Claude calls it the "prompt cache"): Anthropic keeps the conversation so far, so re-reading it is cheap. A helper's copy expires after 5 minutes of silence, and writing a new one costs about 25 times more than reading it ([prices](https://platform.claude.com/docs/en/about-claude/pricing), [how it works](https://code.claude.com/docs/en/prompt-caching)).
- **Turn**: one round where Claude reads the whole conversation and answers.
- **Summarising** (Claude Code calls it "compaction"): when a conversation gets too long, it is replaced by a short summary.
- **Hard link**: two file names that point at one stored file, so it sits on the disk once.
- **Hook**: a small script Claude Code runs by itself at a set moment.

Dollar figures are today's token counts at list price. You pay a subscription, so use them only to compare sizes.

## The upgrades, best first

| # | What it is | What it fixes | What it could save (guess) | Effort | Risk | Link |
|---|---|---|---|---|---|---|
| 1 | A helper waits for its job without ending its turn, checking every 4.5 minutes | Idle helpers, "still waiting" messages, usage | 20 to 27 of every 100 units helpers use; about 6 of 10 messages that wake the coordinator | 1 hour | Low to medium | [saved copy](https://code.claude.com/docs/en/prompt-caching) |
| 2 | Make the work list short | Coordinator's memory filling | 1 in 6 fewer summaries, and less usage on every coordinator turn | 1 hour | Low | `docs/queue.md` |
| 3 | Work folders share Godot's imported files by hard link | Slow folder setup, busy disk | 2.8 GB not copied per folder; setup from about 8 minutes to 2 or 3 | 2 hours | Medium | [rsync manual](https://download.samba.org/pub/rsync/rsync.1) |
| 4 | Let the coordinator grow to 300,000 tokens before summarising (now 180,000) | Coordinator's memory filling | 25 summaries a day become about 8; about 20 to 40 minutes a shift | 5 minutes | Medium: each turn re-reads more | [setting](https://code.claude.com/docs/en/model-config#set-the-auto-compact-window) |
| 5 | At most about 6 helpers that need Godot at once, and reuse their folders | Busy disk, idle helpers | Shorter lines: one test file takes 21 s alone and 140 s with 3 or more beside it (measured) | 15 minutes | Low | `docs/research/2026-12-31/workflow-audit.md` |
| 6 | On ordinary days, start the day coordinator on Opus at medium effort, like the night one | Usage | About 45 of every 100 units the day coordinator used | None | Low to medium: weaker judgment than Fable | [prices](https://platform.claude.com/docs/en/about-claude/pricing), [Fable limits](https://support.claude.com/en/articles/15424964-claude-fable-models-on-your-plan) |
| 7 | Tell Claude what every summary must keep | Coordinator forgetting after a summary | A few re-reads after each summary | 10 minutes | Low | [Compact instructions](https://code.claude.com/docs/en/costs) |
| 8 | Hide tools and skills this project never uses | Coordinator's memory filling | 5,000 to 10,000 tokens on every turn | 15 minutes | Low | [settings](https://code.claude.com/docs/en/settings-reference) |
| 9 | Only if 1 is not done: keep builders' saved copy for 1 hour | Usage | 2 (day) to 18 (night) of every 100 helper units | 5 minutes | Low to medium: short jobs cost more | [helper settings](https://code.claude.com/docs/en/sub-agents) |
| 10 | A hook that sends a helper's report back once if it is too long or full of codes | Hard-to-read reports | Little usage; easier reading | 1 to 2 hours | Medium: a bad hook can lose a report | [hooks](https://code.claude.com/docs/en/hooks) |
| 11 | A hook that stops a whole-file read of a very big document and shows its headings instead | Coordinator's memory filling | Small once 2 is done | 1 hour | Medium: may get in the way | [example](https://github.com/Donchitos/Claude-Code-Game-Studios) |

## Top five, step by step

### 1. Helpers wait inside their turn

**Why.** Today `docs/helper-brief.md` tells a helper to start a long job, do other work, and if there is none, stop. Each time it wakes more than 5 minutes later, the whole conversation is written to the saved copy again.

Measured from today's records:

| | Day shift | Night shift |
|---|---|---|
| Waits over 5 minutes | 185 (average 19 min) | 136 (average 18 min) |
| Cost of rewriting after them | $59 of $231 | $28 of $84 |
| "Helper has not reported yet" messages to the coordinator | about 230 | 134 |

Replaying those sessions with the new way gave $185 instead of $231 (day) and $61 instead of $84 (night). Checking every 4.5 minutes stays cheaper than rewriting for waits up to about 1.5 hours.

**Steps.**

1. Add `tools/wait_for.sh`:

```bash
#!/usr/bin/env bash
# wait_for.sh <done-file> [seconds]: returns when the file appears, or when the time is up.
end=$(( $(date +%s) + ${2:-270} ))
while [ ! -s "$1" ] && [ "$(date +%s)" -lt "$end" ]; do sleep 5; done
if [ -s "$1" ]; then echo "DONE exit=$(cat "$1")"; else echo "STILL RUNNING"; fi
```

2. A helper starts its job in the background like this (N is its folder number):

```bash
rm -f ~/.cache/helper-N-job.done
tools/heavy.sh <command> > ~/.cache/helper-N-job.log 2>&1; echo $? > ~/.cache/helper-N-job.done
```

3. It does its other work. When nothing is left, it runs `tools/wait_for.sh ~/.cache/helper-N-job.done 270` with the Bash time limit set to `290000` (milliseconds), again and again until it says DONE.
4. In `docs/helper-brief.md`, replace the "Don't sit waiting on a queue" bullet with step 3, and allow this one script in the "Never sleep and look again" sentence.
5. Each check is one turn, so raise `maxTurns` (the most turns a helper may take) from 70 to 100 in `.claude/agents/implementer.md` and `implementer-hard.md`.

**Check it worked.** After the next shift, count the "has not reported yet" messages (today about 230 and 134; aim for under 30). Then have a Sonnet helper count the rewrites after a pause over 5 minutes in the helpers' session records (today 185 and 136).

**Try first** on two helpers. It has not been run here.

### 2. A short work list

**Why.** `docs/queue.md` was 196 KB, with lines up to 2,900 characters. Commands that mentioned it returned 32% (day) and 40% (night) of all the text the coordinator got back from its tools. That counts some commands that only named the file, so it is on the high side.

**Where it stands.** About 21:45 tonight, while this was being written, the list's item for shortening it (F17) was marked done: finished rows moved to `docs/queue-done.md`. The file is now 176 KB, not the 40 KB aimed for. About 110 KB is table rows and 65 KB is paragraphs, so the long text itself has to move.

**Steps.**

1. Cut each open row to one or two sentences. Long notes and the detail paragraphs go in `docs/queue-notes/<row id>.md`.
2. Add to `.claude/skills/night/SKILL.md`: "Find a queue row by searching for its id. Don't print big ranges of the file, and don't print a row back after editing it." Say the same in the day handoff.

**Check it worked.** `wc -c docs/queue.md` shows under 40000. In the next shift the coordinator summarises fewer times (today 25 in the day, 23 at night).

### 3. Work folders share the imported files

**Why.** In two folders measured, `.godot/imported` (Godot's ready-to-load files) was 2.7 and 2.8 GB. `tools/worktree.sh` copies it for every new folder. There are 19 helper folders, so this is up to about 50 GB of the same files. Shared files are also read from disk once and then held in memory for all folders (expected, not tested).

**Why it looks safe.** A shared file is dangerous if one folder overwrites it. Godot 4.8 by default saves by writing a new file and renaming it over the old name, which leaves the other folder's file alone. I read this in Godot's source: [the setting is on by default](https://github.com/godotengine/godot/blob/4.8-stable/editor/settings/editor_settings.cpp), [the editor applies it](https://github.com/godotengine/godot/blob/4.8-stable/editor/editor_node.cpp), [and the file is written this way](https://github.com/godotengine/godot/blob/4.8-stable/drivers/unix/file_access_unix.cpp). It only covers files Godot's editor or import writes from scratch, so test it.

**Steps.** (the list's item F12, "work folders share their game files")

1. With two idle folders A and B: `rm -rf B/.godot/imported && cp -al A/.godot/imported B/.godot/imported` (`cp -al` makes hard links instead of copies).
2. Take a fingerprint of every file in A: `(cd A/.godot/imported && find . -type f -exec md5sum {} + | sort -k2) > before.txt`.
3. Change one picture in B, run the import in B, take A's fingerprints again. They must be identical.
4. If they are, in `tools/worktree.sh`, where the cache is copied (line 46), copy `imported` first with links: `mkdir -p "$dest/.godot/imported"; rsync -rt --link-dest="$cache/imported" "$cache/imported/" "$dest/.godot/imported/"`. Then add `--exclude=/imported` to the existing copy.
5. Make `worktree.sh next` bring over the main folder's newly imported files the same way (item F13).

Never link `assets/`: Blender and Python scripts can write into those files in place. Links only work inside the Linux disk, not to `F:`.

Neither the link command nor the script change has been run here.

**Check it worked.** Time `tools/worktree.sh new` before and after, and check `df -h /` grows far less.

### 4. Summarise less often

**Why.** Right after a summary the coordinator still holds about 90,000 tokens, and it summarises again at about 147,000. That leaves only about 58,000 of working room. At 300,000 the room is about 177,000, three times as much. Today summarising took 57 minutes in the day and 26 at night.

**Your call.** The note in `tools/night.sh` says a conversation that grew to 366,000 on 27 December was expensive. My rough model says 300,000 costs less than 180,000, because each summary writes a new saved copy. Try it for one shift.

**Steps.** In `tools/night.sh`, last line, change `--autocompact 180000` to `--autocompact 300000`. Use the same number in the command that starts a day shift. Leave helpers at 180,000.

**Check it worked.** Count summaries (today 25 and 23; expect under 10) and compare the weekly usage that one shift took.

### 5. Fewer Godot helpers at once

**Why.** Everything sits on one spinning disk. Test files measured 21 seconds alone and 140 seconds with three or more jobs beside them. More helpers past that point mostly means more helpers standing in line.

**Steps.** (the list's item WF5) Put one number, 6 helpers that need Godot, in `.claude/skills/night/SKILL.md` (it now says at most ten helpers) and the day handoff. Helpers that only read or write text don't count. When a job is joined, give the folder its next job with `tools/worktree.sh next <name>` (seconds) instead of making a new one (about 8 minutes).

**Check it worked.** Godot checks wait under 10 minutes, not 20 to 50.

## Looked at and not worth it

- **Godot MCP servers** (add-ons that let Claude drive Godot directly): the 14 December research found no large saving for routine checks, and the trial was parked. [godot-ai](https://github.com/hi-godot/godot-ai) is busy but needs the editor open; [godot-mcp-runtime](https://github.com/Erodenn/godot-mcp-runtime) was last updated 13 November.
- **Claude Code's Workflow tool** (a script that runs many helpers): it can't ask you anything mid-run, and the shift needs judgment between items ([docs](https://code.claude.com/docs/en/workflows)).
- **A newer Godot import option**: I found no official one that shares or speeds up imports ([command line page](https://docs.godotengine.org/en/4.8/tutorials/editor/command_line_tutorial.html)).
- **Filming with no screen at all** (`--headless`): it can't draw. Filming on the graphics card already works and needs far less memory.
- **Faster still pictures**: already done, the screenshot tool skips drawing the lead-in frames.
- **Shorter check output**: already done, `tools/verify.sh` prints only errors and the last lines.
- **Claude Code's own `isolation: worktree`**: it makes a fresh folder without Godot's files, so the slow setup returns.
- **Timers that wake the coordinator**: finished jobs already wake it.
- **1-hour saved copy for every helper**: short jobs would pay more for nothing.
- **Installing a community game-dev skill pack**: each skill takes room in every session. [godogen](https://github.com/htdt/godogen) reports that newer models need less step-by-step guidance, only engine traps and tool recipes.
- **A new report style**: the Easy Read style is already on. The gap is checking helpers' reports (upgrade 10).
- Already on your list and being worked on, so not repeated: using less memory per Godot run, and holding films while the disk is stuck.

## Could not confirm

- That a helper's 4.5-minute wait script runs smoothly. Claude Code's built-in advice discourages long sleeps in the foreground.
- How your plan's weekly limit weighs writing the saved copy against reading it. Anthropic does not publish it.
- That hard links make loading faster, and by how much.
- That 300,000 is cheaper than 180,000 in real use. It comes from a rough model.
- Which parts of `.godot/imported` Godot might ever change in place. The two-folder test answers this for imports.
- **A second Linux disk on the fast C: drive for work folders.** Windows can attach one ([Microsoft's page](https://learn.microsoft.com/en-us/windows/wsl/wsl2-mount-disk)), but it needs administrator rights, I don't know that it stays attached after a restart, and C: had only about 31 GB free. With shared imports, 5 folders would be much smaller, so look again after upgrade 3.
