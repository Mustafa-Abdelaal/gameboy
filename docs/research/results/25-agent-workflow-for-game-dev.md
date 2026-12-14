# 25. Agent workflow for game dev: what gives the best results per dollar, and what to change in ours

> **Read this first**
> **Answer:** our setup is already close to what works (short CLAUDE.md, small skills, fresh session per item, cheap subagents for simple jobs). The waste is in three places: a failing `tools/verify.sh` dumps whole logs (about 35,000 tokens a time), nothing *enforces* the checks (no hooks), and the two sessions share one working folder (one "sync all" commit already swept 215 files together). **Fix those three in that order; leave skills and models mostly alone.**
> **Confidence:** high for what the docs and our repo say and for the scripts' logic (tested in a scratch clone with a fake Godot); medium for the savings on the owner's WSL2 plus `Godot.exe` setup, which I could not run.
> **Next step:** copy the quiet `verify.sh` and the two hooks from [`25-agent-workflow-files/`](25-agent-workflow-files/) into `tools/` and `.claude/`, then run one failing and one passing verify with the real Godot (about 1 hour).

Research for brief [`25-agent-workflow-for-game-dev.md`](../25-agent-workflow-for-game-dev.md). Written 2026-12-14 against repo `main` at `5069d6d`, Claude Code 2.1.346, Godot 4.8-stable. It builds on result [08](08-godot-mcp-and-tooling.md) (tooling timings), the tooling digest ([`digest/tooling-design.md`](../digest/tooling-design.md)) and the workflow review of 2026-12-13 (the Claude Doc "Gameboy: workflow review and the path to a polished battle", already adopted in `CLAUDE.md` and `docs/STATE.md`). Where I disagree with those, I say so.

Every claim carries a mark and a source number from the list at the end:

- **verified**: I read it in the primary source (Anthropic's docs, Godot's source at the `4.8-stable` tag, the project's own code or git history, a project's own repository), or ran it myself.
- **reported**: a secondary source says so, or a primary source says it but I could not check it (for example a cost table in someone else's repo).
- **guess**: my judgement, with the reason given.

All sources were read on 2026-12-14. Every test ran in a scratch folder outside the repo (`/home/claude/scratch25`, a throwaway clone), on Linux with git 2.43. **Godot was not run**: a script that prints Godot-like output (`fake_godot.sh`) stood in for it, so the tests check the scripts' logic, not Godot's real output on Windows. Nothing in the game, `tools/` or `.claude/` was changed; the only new files are this report and the folder [`25-agent-workflow-files/`](25-agent-workflow-files/).

## Words used here

- **Session:** one Claude Code conversation. **Context:** everything the model re-reads on each turn (instructions, files it opened, tool output).
- **Token:** the unit the model reads and is billed by, about 4 characters of English or code (**guess**, the usual rule of thumb).
- **Prompt cache:** Claude Code re-sends the whole context every turn, but the unchanged part is read from a cache at a twentieth of the normal input price on Opus 5.5 and Sonnet 5.5 [S15]. It lasts about an hour on a subscription and five minutes on an API key [S1].
- **Skill:** a folder in `.claude/skills/` with a `SKILL.md`. Only its name and description sit in context until Claude decides to load it [S2].
- **Subagent:** a helper Claude with its own fresh context, started by the main session; only its final report comes back [S3].
- **Hook:** a command Claude Code runs itself at a fixed moment (before a tool call, after an edit, when Claude tries to stop). Unlike an instruction, it always runs [S1][S4].
- **Deny rule:** a line in `.claude/settings.json` that forbids a tool call outright [S12].
- **Worktree:** a second checkout of the same git repo in another folder, on its own branch, sharing one history. `claude -w <name>` makes one under `.claude/worktrees/<name>/` [S9].
- **Effort:** Claude Code's setting for how long the model thinks; Opus 5.5, Sonnet 5.5 and Haiku 5.5 default to medium [S1][S8].

## What is wrong, and what is already solved

Wrong or out of date in the repo (all **verified** by reading the files at `5069d6d`):

1. **A failing `tools/verify.sh` prints the whole log of every failing step** (`cat "$log"`, `tools/verify.sh` line 44). Result 08 measured a failing run at 140 KB, about 35,000 tokens [R1]. That output stays in the session's context for the rest of the session.
2. **No hooks.** `.claude/settings.json` has an allow list and one deny rule, nothing that runs checks. "Run verify before saying anything is done" is only a line in `CLAUDE.md` [R2]. Anthropic's guidance is that a rule that must always hold belongs in a hook or deny rule, not in an instruction [S1].
3. **The two sessions share one working folder, and it has already gone wrong once.** Commit `1f3f14e` (2026-12-14), "Sync all pending work … Includes unsaved work from the model session", committed 215 files and 7,659 added lines in one go [R3]. `CLAUDE.md` asks each session to commit only its own files by explicit path [R2]; nothing enforces it.
4. **Stale instructions:**
   - `content-authoring` documents `content/skills/` and `SkillData`, but the repo has `content/moves/` (103 files) and `MoveData` in `game/content_types/move_data.gd` [R4]. A script that checks every repo path named in `CLAUDE.md` and `.claude/**` found this one real broken path among 24 files [T1].
   - `production-director` sends work to global agents that are not in the repo (`finder`, `test-runner`, `implementer`, `implementer-hard`, `code-reviewer`) and to `offload ask`, and names `docs/research/BUILD-ORDER.md`, which does not exist yet [R5]. Whether those global agents exist on the owner's machine is unknown (**guess**: they do, since `CLAUDE.md` says they come from the global setup).
   - `docs/workflows.md` says `visual-qa` rates P0 to P3 on frame strips and fixes over up to 3 rounds; `visual-qa.md` and `CLAUDE.md` say broken-only, stills, one pass [R6]. Two texts that contradict each other make Claude pick one at random [S6].
   - `CLAUDE.md`'s command table says `verify.sh` runs "import, scripts, content, tests"; it also runs `run`, `boss`, `roster` and `numbers` [R1][R2]. Minor.
5. **Worktrees would leak into commits today.** `.gitignore` has no `.claude/worktrees/` line, so after `claude -w` the main checkout shows the whole copied game as one untracked folder, and a sweep commit like `1f3f14e` would add it [T3][S9].

Already solved, so not researched further (**verified**):

- `CLAUDE.md` is 93 lines, under Anthropic's 200-line target, and holds only what Claude can't find in the repo [R2][S6]. No `IMPORTANT`, `MUST` or all-caps emphasis anywhere in `CLAUDE.md` or `.claude/` (0 hits) [T1], which matches Anthropic's "what you can stop doing" list [S1].
- The 16 skills are all under 130 lines (Anthropic's limit is 500); their listing is about 3,000 characters, well inside the listing budget (1% of the context window); `claude plugin validate` on a copy passes [T1][S2].
- Fresh session per item, `/clear`, one line in `docs/STATE.md`: matches Anthropic's cost advice ("`/clear` between unrelated tasks. It costs nothing") [R2][S1].
- Cheap subagents for simple jobs: `model-onboarder` runs Haiku at low effort, which is what Anthropic recommends for simple subagents [R7][S1].
- A rule already turned into a check: `tools/check_magic_numbers.sh` enforces "no gameplay numbers in combat code" [R1].
- Scene files are checked with the real engine: `check_scripts.gd` loads every `.gd` and `.tscn` [R1]. A no-Godot `.tscn` checker exists (NHTanvir's `tscn_check.py` [C7]) but ours is stronger because it uses Godot itself (**guess**).
- Godot MCP servers: covered by result 08; not repeated.

## Findings

### 1. Published guidance and case studies

**Anthropic (all verified, Claude Code docs as of v2.1.346):**

- Split instructions into two kinds. *Non-deterministic* (CLAUDE.md, skills, prompts: Claude usually follows them) and *deterministic* (hooks, deny rules: Claude Code applies them every time). "If you keep adding emphasis to a `CLAUDE.md` line and Claude still misses it, that's a sign the line belongs in a hook" [S1].
- The model: "the default Opus 5.5 handles most coding well and Sonnet costs less on routine work … Haiku is a good fit for subagents doing simple jobs" [S1]. The API pricing page says to start with Opus 5.5 and compare cost per *completed task* when trying lower effort, Sonnet or Haiku [S15].
- Subagents cost tokens and "the same model … on the same task" gives "parallelism or a fresh pair of eyes … but not a smarter answer"; ask them for short reports [S1].
- "What you can stop doing": no `think hard`, no all-caps, no "use subagents to protect your context", no architecture in `CLAUDE.md`, no "keep going" lines; give Claude a check to pass instead [S1].
- Parallel work: "give each its own checkout so the edits can't collide", with `claude -w <name>` [S1][S9].
- Agent teams (several Claudes talking to each other) are experimental, use "significantly more tokens" and should avoid two members editing the same file [S10]. Not worth it for two sessions (**guess**).

**Godot projects built with agents** (reported unless marked):

- **GameDevBench** (paper, Feb 2026, 132 Godot 4 tasks) [C1]: the best agent solved 54.5%. Claude Sonnet 4.5 in Claude Code went from 33.3% to 41.7% when it could watch a video of the running game, and to 46.2% with video plus screenshots; an editor screenshot alone did not help (33.3%). The weakest category was 2D graphics and animation (31.6% average) against 46.9% for gameplay. Typical errors: wrong sprite, node at the wrong level of the scene tree, signal not connected, wrong resource assigned. Visual feedback "almost always" raised cost. In that study Opus 4.5 cost about half of what Sonnet 4.5 did per task while scoring higher (39.4% vs 33.3% baseline). These are older models than ours, so the numbers are a direction, not a forecast.
- **ABA Games** (two posts, Feb and Mar 2026) [C2][C3]: code that compiles but looks or feels wrong is the main gap ("Execution Gap"). With Godot 4.6.1 headless on WSL2, a text description of a collision bug made the agent keep changing code without fixing it; a debug-drawing screenshot let it fix the bug "in one pass". Headless `--script` regression tests were useful; human play-testing stayed essential. "The bottleneck … is the quality of your feedback loops."
- **Godot forum post-mortem** (Apr 2026) [C4]: a failed vibe-coded metroidvania. A "refactor" to a state machine turned out to be a global variable; agents handled 2 to 3 scripts at a time well and lost the thread beyond that; an adversarial review exposed the fake refactor.
- **godogen** (skills for Claude Code and others) [C5]: its early version had a planner, an architect, per-task subagents, a 10-step workflow and an 828-line GDScript reference. "As models got better, each of those became something the agent does better on its own. What's left is simple building blocks: the engine traps, capture recipes and asset tools."
- **tide-pool** (a Godot 4.7 game built by Claude agents, Nov 2026) [C6]: one task card per piece of work, "makers" each in their own git worktree writing only their own folder (a guard script enforces it), contracts committed first; a single `tools/check.sh` prints one line per step, at most 8 error lines, a final `check: PASS` or `check: FAIL (<steps>)`, and logs to files. Their audit: a first batch cost $1.14 in total (1.36M tokens, of which 1.13M were cache reads), 9.2 minutes; Haiku 5.5 at low effort for a data card $0.01, Sonnet 5.5 makers $0.27 to $0.36 each, an Opus 5.5 integrator about $0.10 per merge. Their maker prompt: "Batch shell commands where you can: every tool call re-sends your whole context" and "Two fixes per failure, then stop and report".
- **Godot Director** (Claude Code plugin for Godot 4.5+, v4.10) [C8]: a builder subagent with a fresh context per item returning a ~20-line report; model by size (small items Haiku, medium Sonnet, large Opus; a failed build retries once on the next size up); a Stop hook that runs the check only for a session that wrote code, scenes or data; a check script that remembers the last passing state and can run one test; "give each building session its own git worktree … so sessions don't share `.godot/`, the check's lock or each other's half-written files".
- **"48-hour AI game, two-month polish"** (Dec 2026, not Godot, and it links a commercial tool repeatedly, so weak evidence) [C9]: AI scaffolded fast; feel ("juice": shaders, screen shake, sound) took two weeks of hand work; AI balance "kept normalizing the fun out".

**What this means for us** (**guess**, from the above): agents fail at *feel and art judgement* and at *scene wiring*, and succeed when given a fast check to pass and a picture of motion. Our setup already keeps feel with the owner and checks scenes with the real engine. What we lack is the cheap, quiet, enforced check that every one of these projects converged on.

### 2. Skills and CLAUDE.md: size, structure, testing

- **Size limits** (verified [S2][S6]): `CLAUDE.md` under 200 lines; `SKILL.md` under 500 lines with detail in side files; each skill's description plus `when_to_use` is cut at 1,536 characters in the listing; the whole listing gets 1% of the context window. After compaction, each used skill is re-attached up to 5,000 tokens (25,000 total). We are well inside all of these (see "already solved").
- **Structure:** put only what Claude can't find in the repo into `CLAUDE.md`; move rules that matter for one folder into `.claude/rules/` with a `paths:` line so they load only there [S6]. Our `CLAUDE.md` is fine as is (**guess**: nothing in it is folder-specific enough to move).
- **Finding stale text:** `/doctor prompt-audit` (Claude Code 2.1.283+) flags instructions written for older models, paths that don't exist and contradictions, and proposes a diff without changing files [S6][S1]. `/skill-doctor` (2.1.252+) shows what each skill costs and how often it is used [S2]. Both would catch item 4 above; I could not run them here (they run inside an interactive session on the owner's machine).
- **Overlap:** two pairs of skills compete for the same requests: `animate-character` ("make X do Y") vs `author-animation` ("new character animation such as a dodge"), and `character-pipeline` (includes rigging) vs `rig-humanoid` [R8]. **guess**: Claude may load the wrong one of a pair; measure before merging (next point).
- **How to test whether a skill triggers** (verified [S2]): run a few realistic prompts in a *fresh* session with the skill on and again with it set to `"off"` in `skillOverrides`, and compare. For a plugin, `claude plugin eval` automates this with a `tool_used: Skill` grader; the skill-creator plugin keeps test prompts in `evals/evals.json`. A cheap scripted version (**guess**, not run, because it would spend the owner's usage): `claude -p "<prompt>" --model haiku --max-turns 2 --max-budget-usd 0.05 --output-format stream-json --verbose | jq -r 'select(.type=="assistant") | .message.content[]? | select(.type=="tool_use" and .name=="Skill") | .input.skill'`, once per prompt. Don't add `--bare`: it skips skills [S19].

### 3. Verification loops for games

- **One quiet check with a verdict line.** tide-pool and Godot Director both print one line per step, a few error lines and a final verdict, with full logs in files [C6][C8]. Our digest already asked for "print only failing lines" [R9]. I wrote and tested that version of `verify.sh` [T2]: same steps; a failing step prints at most 12 lines that explain it (engine errors with their `at:` line, GdUnit4's `FAILED` line with its report) and the log path; logs go to `reports/verify/` (already git-ignored); `--fast` runs import, scripts and content; `--only tests` runs one step; `VERIFY_VERBOSE=1` brings back the old full dump. With fake Godot output shaped like the real thing (44 GdUnit4 suites, 278 tests, colour codes):

  | Failing step (simulated) | Old output | New output |
  |---|---|---|
  | one test | 44,285 bytes | 363 bytes |
  | one parse error | 7,787 bytes | 488 bytes |
  | content | 7,299 bytes | 273 bytes |
  | import | 66,366 bytes | 323 bytes |
  | parse error and test | 51,895 bytes | 695 bytes |

  The real failing run in result 08 was 140 KB [R1]. The new output keeps the expected and actual values of a failed test ("Expecting '41' but was '42'") and the file and line of a parse error. **What was not tested:** the real GdUnit4 failure text (I copied its format from `addons/gdUnit4/src/reporters/console/GdUnitConsoleTestReporter.gd` [R10]), and real Windows `Godot.exe` output through WSL.
- **Make the check run by itself (hooks).** Anthropic's example is a Stop hook that runs the type checker and exits 2 to send the errors back; Claude Code stops re-sending after 8 blocks in a row [S1][S4]. A Stop hook that runs the full verify on every turn would be too slow (tests alone take 97.8 s [R1]), so the prototype `stop-check.sh` [T2]:
  - does nothing if no game file changed (`git status` on `game content tests tools addons assets project.godot`), or if exactly these files already passed (a fingerprint saved by the last passing run);
  - otherwise runs `verify.sh --fast` (import, scripts, content: 13.5 s warm in result 08's Linux measurements [R1]; unknown on WSL2 with `Godot.exe`);
  - on failure exits 2 with the short output; if Claude then stops again without changing anything, it lets it stop (no loop);
  - works in the folder Claude is in (`cwd` from the hook input), because `${CLAUDE_PROJECT_DIR}` stays at the start folder after Claude enters a worktree [S9].
  
  A second hook, `post-edit-content.sh`, validates `content/` right after Claude edits a file there (`if: "Edit(content/**)"`), so a bad `.tres` is caught on the spot [S4]. All 12 test cases pass (table under "What I tested") [T2].
- **Rules as checks.** Cheap ones from our own `CLAUDE.md` [R2]: deny `git add -A`, `git add .`, `git commit -a` (enforces "commit only your own files"); optionally deny `tools/godot.sh editor` and `tools/godot.sh run` (enforces "never open a Godot window on the owner's desktop"). Deny rules match a command even inside `cd x && …` chains [S12]. A deny rule is a guard against mistakes, not a security wall: `git -C . add -A` would get past it (**guess**, from the matching rules in [S12]).
- **Pictures of motion for animation and effects work.** GameDevBench's clearest gain came from video of the running game, and its weakest area was animation [C1]; ABA Games saw the same with one screenshot [C3]. We already have `tools/capture_clip.sh`, which saves 16 frames as one 1920×1080 sheet in about 80 s [R11]. Token cost is small: a 1920×1080 image is 2,691 tokens on Opus 5.5 and Sonnet 5.5, about $0.011 of input on Opus 5.5 (verified formula and table [S16]); shrinking to 960×540 makes it 700 tokens. **I disagree in part with the 12-13 review and `visual-qa.md`** ("stills only, no frame strips"): for an item that changes motion (an animation, a hit reaction, an effect), the builder itself should look at one contact sheet of its clip before calling the item done. The cost is mostly the 80 s wait, not tokens. Keep `visual-qa` broken-only, and keep feel with the owner.

### 4. Two sessions on one repo

Godot facts that decide this (verified in Godot's source at `4.8-stable` [S17]): the editor's file scan skips hidden folders (names starting with `.`) and skips any folder that holds its own `project.godot` ("Detected another project.godot … The folder will be ignored"). So a worktree under `.claude/worktrees/` is invisible to the owner's editor on the main checkout, twice over, and each worktree has its own `.godot/` import cache: the first check there is a cold import (26.5 s in result 08's Linux run [R1]). Our own scripts don't wander in either: `check_scripts.gd` lists folders with Godot's `DirAccess`, which skips hidden ones by default; `cleanup.py` only walks `assets/…` folders [R12].

What I measured on a scratch clone (ext4, not `/mnt/f`) [T3]: a worktree of the current repo is 316 MB of checked-out files and took 1.3 s to create; the main checkout then shows `?? .claude/worktrees/` until `.gitignore` gets that line; the worktree's `.git` file holds an **absolute** path (`gitdir: /…/.git/worktrees/b`). On WSL that path would be `/mnt/f/…`, which Windows git tools can't follow; git 2.48 added `worktree.useRelativePaths` to fix this, but it needs git 2.48 or later in both WSL and Windows (verified in git's docs and release notes [S18]); Ubuntu's git in our container is 2.43 [T3]. Creating 316 MB on `/mnt/f` through WSL will be slower than 1.3 s (**guess**: WSL's Windows-drive access is known to be slow; not measured).

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| A. Keep one shared folder (today) | Owner's editor sees both sessions' work at once | Nothing | Already failed once (`1f3f14e`); one session's half-written file breaks the other's verify; both share one `.godot/` cache |
| B. Shared folder plus deny rules against sweep commits | Stops the exact mistake we saw | 10 min | Half-written files and the shared cache remain; the Stop hook would also see the other session's changes |
| C. **Model session stays in the main folder; gameplay/UI session in a worktree** (`claude -w ui`, plus `.gitignore` line) | Separate files, separate cache, separate checks; the model session keeps the git-ignored `inbox/` and `pipeline/*/work/` it needs and the owner's editor | 316 MB disk, one cold import, a merge step (rebase the `worktree-ui` branch, then fast-forward `main`) | The owner sees UI work only after it is merged, or by opening the worktree's `project.godot` as a second project; Windows git can't read a WSL-made worktree (fix: git 2.48+ and `worktree.useRelativePaths`) |
| D. Both sessions in worktrees | Full symmetry | Twice C's disk | Model session loses easy access to git-ignored `inbox/` and pipeline work folders (`worktree.symlinkDirectories` can link them in [S13]) |
| E. Agent teams or cross-session messages | Sessions can talk | Experimental; "significantly more tokens" [S10][S11] | Overkill for two sessions that own different folders |
| F. A lock or ownership file | Shows who owns what | Small | Only works if read; tide-pool needed a guard script to make it stick [C6] |

**Pick C** (**guess**, reasoned): the two sessions already own different folders [R2], so they rarely touch the same file and a merge is usually a fast-forward; the model session needs the git-ignored downloads and pipeline folders that a worktree doesn't get; and it matches Anthropic's and Godot Director's advice [S1][C8]. Add option B's deny rules too, since they cost nothing.

How the UI session hands its work over (tested on the scratch clone [T3]: the fast-forward went through while the main folder had an uncommitted change in an unrelated file):

```bash
# in the worktree, when an item is done and checked
git rebase main
# in the main folder (either session, or the owner)
git merge --ff-only worktree-ui
```

If the rebase stops on a conflict, the two sessions touched the same file; that is the case to look at by hand.

### 5. Cost

Prices for our models (verified, API list prices per million tokens [S15]):

| Model | Input | Output | Cache read |
|---|---|---|---|
| Opus 5.5 | $4 | $20 | $0.20 |
| Sonnet 5.5 | $2 | $10 | $0.10 |
| Haiku 5.5 (prompts up to 100k tokens) | $0.10 | $0.50 | $0.01 |

On a subscription these show up as usage, not dollars; which the owner has is unknown to me.

- **The biggest avoidable cost is the failing verify dump** (**guess** from the numbers): about 35,000 tokens enter the context once (about $0.18 to $0.28 on Opus 5.5 to write into the cache, depending on cache length [S15]) and are then re-read every later turn (about $0.007 a turn at the cache price) until `/clear`. A session that hits three failing runs carries about 100,000 extra tokens on every turn. The quiet verify cuts each to about 150 tokens [T2].
- **Which tasks to give a small model** (verified advice [S1], our mapping is a **guess**): Haiku 5.5 for finding files, data-only cards (a `.tres` with known fields), the model-onboarding checklist (already done). tide-pool's Haiku data card cost $0.01 [C6]. Keep Opus 5.5 at the default medium effort for the main building session: per-token prices are not per-task prices; GameDevBench found the bigger model cheaper per task than the mid-size one [C1], and Anthropic says to compare cost per completed task [S15]. **I disagree with `CLAUDE.md` line 41** ("cheapest model that gets it right") only in how it reads: "cheapest" should mean per finished item, checked with `/usage`, not per token.
- **The `test-runner` subagent** that `production-director` uses for running verify (Haiku [R5]) becomes unnecessary once verify is quiet: a subagent has to start a fresh context to run one command whose useful output is ~10 lines; Anthropic notes a fresh subagent "can end up slower" [S1]. **guess**: keep it only for capture batches, which are long and noisy.
- **Caching tips** (verified [S1][S14]): keep one session per item and `/clear` after (already done); don't let a session idle past the cache life (an hour on a subscription, five minutes on an API key) in the middle of an item; batch shell commands into one call where you can, since each call is another turn [C6]; set effort in the project's `.claude/settings.json` or per agent, because user-level `effortLevel` is ignored for Opus 5.5, Sonnet 5.5, Haiku 5.5 and Fable 5.2 [S8]. Our agents already set effort in their own files [R7].
- **`/usage`** breaks usage down by skill and subagent on subscription plans [S1][S7]; it is the way to check any of the above on the owner's real work.
- **No paid add-on is worth buying for this** (**guess**): everything recommended here is free with Claude Code.

### 6. Concrete changes to our setup, ranked

Ranked by saving per hour of work (**guess** for the ranking, sources per row):

| # | Change | Gives | Effort | Risk |
|---|---|---|---|---|
| 1 | Replace `tools/verify.sh` with the quiet version; add `tools/changed_fingerprint.sh` | Failing runs cost ~150 tokens instead of ~35,000; one verdict line; `--fast` and `--only` | 30 min plus one real run of each kind | The error filter misses a kind of Godot error on Windows; fallback: it prints the last 5 log lines and the log path, and `VERIFY_VERBOSE=1` restores the old dump |
| 2 | Add the Stop hook and the content hook (`settings.hooks.json`) | Checks run every time Claude finishes with changed game files, no reminder needed | 30 min | A slow `--fast` on WSL makes every finishing turn wait (measure; if over ~30 s, drop `import` from `--fast`); the fingerprint hashes new untracked files, so many large new models in `assets/` make it slower (**guess**, not measured on `/mnt/f`) |
| 3 | Deny rules: `git add -A`, `git add .`, `git commit -a` (and optionally `tools/godot.sh editor` / `run`) | Stops sweep commits like `1f3f14e` | 10 min | Claude asks the owner to run a blocked command instead; harmless |
| 4 | Add `.claude/worktrees/` to `.gitignore`; start the gameplay/UI session with `claude -w ui` | Sessions stop sharing files and the import cache | 15 min plus one cold import | Merge step; Windows git can't open the worktree (see section 4) |
| 5 | Fix stale text: `content-authoring` (`content/moves/`, `MoveData`), `docs/workflows.md` vs `visual-qa`, `CLAUDE.md` command table; then run `/doctor prompt-audit` | Claude stops following wrong paths and contradictions | 45 min | Low |
| 6 | Builders of motion items look at one `capture_clip.sh` sheet of their clip before "done" | Better animation and effect items (GameDevBench direction) | 10 min to write into `production-director` | 80 s per item; owner still judges feel |
| 7 | Stop using `test-runner` for plain verify runs | Fewer subagent starts | 5 min | Low |
| 8 | Measure the two overlapping skill pairs with the on/off trigger test; merge or narrow descriptions only if they misfire | Right skill loads | 1 h | Spends some usage |

## Recommendation

**Do changes 1 to 3 first, as one small step, then 4.** They are the parts of what every successful Godot-with-agents project converged on (a quiet check with a verdict, run automatically, plus file separation between workers [C6][C8]) that we don't have, and each targets a cost or failure we have actually seen in this repo (the 140 KB dump [R1], the sweep commit [R3]). Don't add more structure (planners, architects, longer skills): Anthropic and godogen both report that newer models no longer need it [S1][C5].

**What to try first, and how long:** about 1 hour.

1. Copy `25-agent-workflow-files/verify.sh` and `changed_fingerprint.sh` into `tools/`, `stop-check.sh` and `post-edit-content.sh` into `.claude/hooks/`, and merge `settings.hooks.json` into `.claude/settings.json`.
2. On the owner's machine, break one test on purpose and run `tools/verify.sh`: the output should be about a dozen lines ending in `verify: FAIL (tests)` and still show the expected and actual values. Then fix it and see `verify: PASS`. Time `tools/verify.sh --fast`.
3. In a session, change one `.gd` file and let Claude finish: the Stop hook should run the quick checks once, and not again if nothing changed.

If `--fast` takes much longer than 30 s on WSL2, keep the hook but drop `import` from `--fast`. After a week, check `/usage` for the share of tokens going to tool output.

## What I tested, and what I did not

Tested in a scratch clone (Linux, git 2.43, fake Godot) [T2][T3]. Re-run any time with `docs/research/results/25-agent-workflow-files/test_prototypes.sh` (it clones the repo into a temporary folder and changes nothing):

| Case | Result |
|---|---|
| Stop hook, clean tree | exit 0, no check run |
| Changed file, quick checks pass | exit 0, check ran, pass remembered |
| Same files again | exit 0, check skipped |
| Changed file, parse error | exit 2, a 9-line message to Claude |
| Sent back, Claude changed nothing | exit 0 (no loop) |
| Sent back, Claude edited, still failing | exit 2 |
| Change inside a worktree (`cwd` = worktree) | exit 2, logs in the worktree's own `reports/verify/` |
| Main checkout clean while worktree dirty | exit 0 |
| Content hook, bad `.tres` / good | exit 2 / exit 0 |
| `.gitignore` before / after `.claude/worktrees/` | 1 untracked entry / 0 |
| Worktree create and remove | 1.3 s, 316 MB, absolute `gitdir` path |
| Rebase the worktree branch, fast-forward `main` with an unrelated uncommitted change in the main folder | works |
| Skills folder through `claude plugin validate` | passes [T1] |

Not tested: the real Godot (not downloaded: running a downloaded program here needs the owner's yes, and the owner's setup is Windows `Godot.exe` anyway); WSL2 and `/mnt/f` speed; the hooks inside a live Claude Code session (the JSON shape and exit codes follow the docs [S4]); deny-rule matching; the skill trigger test (it spends usage); `/doctor prompt-audit` and `/skill-doctor`.

## Sources

**Repository** (read at `5069d6d`, verified):

- R1. `tools/verify.sh` (`run_step`, lines 25 to 53: full log on failure); result 08 measurements (failing run 140 KB, tests 97.8 s, warm import 4.8 s, cold 26.5 s, scripts 5.1 s, content 3.6 s), [`08-godot-mcp-and-tooling.md`](08-godot-mcp-and-tooling.md); `tools/check_magic_numbers.sh`; `tools/check_scripts.gd`.
- R2. `CLAUDE.md` (93 lines; lines 34 to 41 working mode; command table; Git section).
- R3. `git show --stat 1f3f14e` (2026-12-14, 215 files, 7,659 insertions, message "Sync all pending work…").
- R4. `.claude/skills/content-authoring/SKILL.md` lines 18 and 29; `content/moves/` (103 files); `game/content_types/move_data.gd`.
- R5. `.claude/skills/production-director/SKILL.md` lines 57, 66, 74 to 82, 101 to 102.
- R6. `docs/workflows.md` lines 57 and 71; `.claude/agents/visual-qa.md` lines 3 and 21 to 22.
- R7. `.claude/agents/animator.md`, `model-onboarder.md`, `visual-qa.md` (model and effort lines); `.claude/settings.json`.
- R8. Descriptions of `animate-character`, `author-animation`, `character-pipeline`, `rig-humanoid`, `hsr-character-import`.
- R9. `docs/research/digest/tooling-design.md` item 1.
- R10. `addons/gdUnit4/src/reporters/console/GdUnitConsoleTestReporter.gd` (FAILED line, "Report:" block).
- R11. `tools/capture_clip.sh`, `docs/testing.md` lines 47 to 61.
- R12. `tools/cleanup.py` (`SCOPE` = `assets/…` folders, line 27); `tools/check_scripts.gd` line 34.

**My own tests** (2026-12-14, scratch, not in the game):

- T1. Path check of every repo path named in `CLAUDE.md` and `.claude/**` (3 missing: one example name, one planned file, one real staleness); skill sizes and listing length; emphasis-word count; `claude plugin validate` on a copy of `.claude/skills`.
- T2. Quiet `verify.sh`, Stop hook and content hook with `fake_godot.sh`; files in [`25-agent-workflow-files/`](25-agent-workflow-files/).
- T3. `git worktree add` / `remove` on a clone, timing, size, `.gitignore` effect, `.git` file contents; `git --version` 2.43.0.

**Anthropic** (read 2026-12-14, Claude Code 2.1.346, all verified):

- S1. Best practices: deterministic vs non-deterministic instructions, Stop hook example and block cap, models and effort, subagent costs, `/usage`, prompt cache life, parallel worktrees, "What you can stop doing". https://code.claude.com/docs/en/best-practices
- S2. Skills: frontmatter, 1,536-character cap, listing budget, 500-line advice, compaction re-attach, `/skill-doctor`, evaluating and testing triggering, `claude plugin validate`. https://code.claude.com/docs/en/skills
- S3. Subagents. https://code.claude.com/docs/en/sub-agents
- S4. Hooks reference: exit code 2 per event, `stop_hook_active`, `if` field, timeouts (600 s default), `asyncRewake`. https://code.claude.com/docs/en/hooks
- S5. Hooks guide. https://code.claude.com/docs/en/hooks-guide
- S6. Memory: 200-line target, path-scoped rules, contradictions, `/doctor prompt-audit`. https://code.claude.com/docs/en/memory
- S7. Costs. https://code.claude.com/docs/en/costs
- S8. Model configuration: default effort, `effortLevel` ignored at user level for current models, `opusplan`. https://code.claude.com/docs/en/model-config
- S9. Worktrees: `claude -w`, `.gitignore` advice, `.worktreeinclude`, hook paths and `cwd`, cleanup. https://code.claude.com/docs/en/worktrees
- S10. Agent teams (experimental, more tokens). https://code.claude.com/docs/en/agent-teams
- S11. Cross-session messaging. https://code.claude.com/docs/en/cross-session-messaging
- S12. Permissions: wildcard and compound-command matching for deny rules. https://code.claude.com/docs/en/permissions
- S13. Settings reference: `worktree.symlinkDirectories`, `worktree.baseRef`, `skillListingBudgetFraction`. https://code.claude.com/docs/en/settings-reference
- S14. Prompt caching in Claude Code. https://code.claude.com/docs/en/prompt-caching
- S15. API pricing (Opus 5.5, Sonnet 5.5, Haiku 5.5, cache prices; "compare cost per completed task"). https://platform.claude.com/docs/en/about-claude/pricing
- S16. Vision: image token formula and resize table. https://platform.claude.com/docs/en/build-with-claude/vision

**Engine and tools** (verified):

- S17. Godot `editor/file_system/editor_file_system.cpp` at tag `4.8-stable`, lines 1171, 1467 (hidden folders skipped), 3475 to 3490 (nested `project.godot`, `.gdignore`). https://github.com/godotengine/godot/blob/4.8-stable/editor/file_system/editor_file_system.cpp
- S18. Git `worktree.useRelativePaths` (git 2.48 release notes and `Documentation/config/worktree.adoc`). https://github.com/git/git/blob/master/Documentation/RelNotes/2.48.0.adoc
- S19. Claude Code headless mode: `--bare` skips skills, hooks and `CLAUDE.md`. https://code.claude.com/docs/en/headless

**Community** (read 2026-12-14, reported):

- C1. "GameDevBench", arXiv 2602.11103. https://arxiv.org/abs/2602.11103
- C2. ABA Games, "Is game programming actually harder for AI agents?". https://dev.to/abagames/is-game-programming-actually-harder-for-ai-agents-4hh1
- C3. ABA Games, "Godot is well-suited for game development with AI coding agents". https://dev.to/abagames/godot-is-well-suited-for-game-development-with-ai-coding-agents-2lcm
- C4. Godot forum, "Post-mortem of my failed attempt to vibe-code a metroidvania game". https://forum.godotengine.org/t/post-mortem-of-my-failed-attempt-to-vibe-code-a-metroidvania-game/137567
- C5. htdt/godogen README. https://github.com/htdt/godogen
- C6. wbryceangell/tide-pool: README, `docs/audit.md`, `tools/check.sh`, `.claude/agents/maker.md`. https://github.com/wbryceangell/tide-pool
- C7. NHTanvir/godot-game-skills README. https://github.com/NHTanvir/godot-game-skills
- C8. Freakling/Godot-Director README (plugin v4.10). https://github.com/Freakling/Godot-Director
- C9. Cleo Wagner, "48-hour AI game, two-month polish" (Dec 2026; promotional, weak evidence). https://dev.to/cleowagner/48-hour-ai-game-two-month-polish-759
