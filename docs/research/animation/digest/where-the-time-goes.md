# Where the time and tokens go when an AI makes a move

**Short answer:** about half of the working time is the computer running things, not the AI
thinking: 29% running checks and 20% making pictures. Another 19% is waiting. The complaints
that cost whole rebuilds were about the look not matching what you had in mind.

Source: Claude Code transcripts (the saved log of every session) from 12-13 to 12-23: 67
subagents (helper sessions) that worked on moves and ultimates, 34 hours of agent work together.

Words used below:
- **Verify:** `tools/verify.sh`, the full check of the whole game, mostly automated tests.
- **Capture:** running the game invisibly to save pictures of a move. A **try** is
  `tools/anim/move.sh <id> try`, which builds a move and makes two picture sheets.
- **Token:** a small piece of text the AI reads or writes. **Re-read** tokens are the earlier
  conversation, read again on every step.
- **Dollars:** what it would cost at public list prices, not what your plan charged.

## 1. Per move

"Elapsed" is time with at least one helper running. "Work" adds helpers that ran side by side.
Tokens are written / re-read, in millions.

| What was made | Elapsed | Work | Tokens | Cost | Capture runs | Redone after a complaint |
|---|---|---|---|---|---|---|
| Welt basic, light, heavy: first pass | 2.1 h | 2.1 h | Sonnet 0.16 / 20 | $6 | 28 | 2 (stiff; "punching air", no real effects) |
| Welt basic, light, heavy: polish 12-20 | 1.4 h | 1.4 h | Sonnet 0.14 / 11, Opus 0.04 / 4 | $7 | 21 | 1 more ("not HSR assets", left open) |
| Welt ultimate: early builds | 2.5 h | 2.5 h | Sonnet 0.18 / 10, Opus 0.01 / 0.3 | $5 | 19 | 0 (rebuilt twice as the plan changed) |
| Welt ultimate: black hole restage | 0.7 h | 0.7 h | Sonnet 0.07 / 6 | $2 | 5 | 0 |
| Welt ultimate: rebuild from your demo video | 6.4 h | 7.9 h | Sonnet 0.46 / 51, Opus 0.11 / 5 | $22 | 88 | 3 (not the same assets, twice; presentation totally different) |
| Saber ultimate (built twice) | 0.7 h | 0.7 h | Sonnet 0.08 / 5 | $2 | 16 | 1 rebuild |
| Archer ultimate (built twice) | 1.2 h | 1.2 h | Sonnet 0.08 / 5 | $2 | 11 | 1 rebuild |
| Mydei ultimate (built twice) | 1.0 h | 1.0 h | Sonnet 0.09 / 6 | $3 | 9 | 1 rebuild |
| Shared by all ultimates (cameras, effect export) | 3.8 h | 5.6 h | Sonnet 0.28 / 22, Opus 0.23 / 22 | $22 | 21 | part of the above |
| Gintoki: tools, clips, skill | 7.7 h | 7.9 h | Sonnet 0.49 / 29, Opus 0.08 / 3 | $22 | 35 | 1 (your "very jank") |
| Gintoki Haiku round 1 (4 moves) | 0.1 h | 0.1 h | 0.08 / 3 | $0.28 | 1 | no owner message between rounds |
| Haiku round 2 | 1.0 h | 1.0 h | 0.05 / 6 | $0.41 | 12 tries | |
| Haiku round 3 | 0.5 h | 0.5 h | 0.03 / 4 | $0.21 | 9 tries | |
| Haiku round 4 | 1.3 h | 1.3 h | 0.02 / 5 | $0.20 | about 12 tries | |

- **Coordinator sessions** (the one you talk to) add about $30 over 11 sessions. Some of that
  was other work. They also sat idle for many hours waiting for you or stalled.
- **Token money, helpers only ($93):** 43% storing new text for re-reading, 32% writing, 26%
  re-reading. 742 pictures were opened.
- Welt's three small moves were built together, so they cannot be split per move.

## 2. Where the helpers' time went (34 hours)

| Activity | Share |
|---|---|
| Running checks (verify and tests) | 29% |
| Making pictures (tries and captures) | 20% |
| AI thinking and writing | 18% |
| Waiting and sleep-loops not tied to one job | 19% |
| Reading files, small scripts | 8% |
| Other Godot, Blender, game-file export | 5% |
| Editing files | under 1% |

In the Welt demo rebuild, checks alone were 4.2 of 7.9 hours.

### Slowest single commands (in the move helpers)

| Command | Runs | Typical | Slow end (1 in 10 is longer) |
|---|---|---|---|
| `tools/verify.sh` | 44 | **11 min** | 13 min |
| `move.sh try` | 18 | **3 min 52 s** | 3 min 56 s |
| Capture and picture-strip scripts | 105 | 31 s | 67 s (worst 17 min) |
| `tools/test.sh` (part of the tests) | 26 | 29 s | 2 min |
| `move.sh keep` | 10 | 6 s | 9 s |

- **Verify got much slower:** typical 32 s on 12-11, 3 min on 12-17, 11 to 14 min from 12-19.
- Three recent verify runs: everything except tests took about 70 s; tests took about 12.5 min.
  In the newest test report, 10 of 95 test files take 600 of 733 seconds (battle scene 105 s,
  clip fade 90 s, ultimate timeline 70 s).
- **Inside a try:** building took 1 s; each of the two picture sheets took about 110 s (file
  times of one Gintoki idle run). One timed run used 3 min 41 s of clock but only 1.5 min of
  processor time.

## 3. Why work was repeated

Counted by hand from helpers' final reports and your messages. Treat the counts as approximate.

| Cause | Count | Example |
|---|---|---|
| Guessed a number, then adjusted it | about 15 fix rounds | Haiku changing the blend (how long one pose slides into the next) from 0.25 to 0.31 to 0.4 |
| Tool fault: animation or effect tool | 9 | Arms flipped in one frame (an Opus helper spent an hour on the fix); the move checker rejected every slow return to standing |
| Tool fault: verify failed because of another helper's half-done files | 7 | The black hole helper reported failure for three errors in files it never touched |
| Wrong look: passed the checks, looked bad | about 6, plus 3 of your complaints | Gintoki's basic came out as a flat swipe across the chest |
| Unclear brief, or not what you asked | 4 complaints | "Not the same assets", twice, on the Welt demo rebuild |
| Missing asset | 4 | No sheathing clip, no low crouch, no normal-attack clip, no splash art in the game files |
| Own change broke a project rule or test | 3 | A colour written in code tripped the "no numbers in code" check |
| Misread picture | 2 | Haiku wrote "a finger of blade shows as he draws"; its picture does not show that |

## 4. The Haiku rounds

**Did well**
- Stopped after three fix rounds, as told, instead of looping.
- Usually admitted weak results ("the strike is a flat swipe", "the low stance lasts a few frames").
- Listed 8 to 10 gaps in the skill each time, which drove the improvements.
- Obeyed "do not edit content, do not commit". All four rounds cost about $1.10.

**Got wrong, misread or skipped**
- Round 1 overwrote the saved animation file, which the template notes forbid (it restored it).
  It left the real clips (ready-made animations) unjoined, since no step said how, and opened
  only one picture.
- Rounds 2 and 4: the skill says to wait for the notice when a command goes to the background.
  Haiku slept and re-checked instead (23 sleep calls).
- Round 2 wrote two moves by hand where real clips later did better.
- Round 3 kept two moves over the length limit, and one that "reads more as a lunge than a hit".
- Round 4 described the quick-draw as a low stance with the blade just showing. The picture
  shows him turning his back, standing fairly upright, then the blade fully out.
- Round 4 did not zoom in on a 127-degree arm jump, so it never saw whether it shows.
- Rounds 3 and 4 skipped the hit-timing check.

## 5. Five changes that would save the most time

Savings are estimates for work of the same size as these 34 hours. They overlap, so do not add them.

1. **One full verify per batch, not inside each move.** A move helper runs only the content check
   and the few related tests. Evidence: 44 runs at about 11 min. Cutting to about 14 saves about
   **5 hours**, and neighbours' half-done files stop turning checks red.
2. **Move the 10 slow test files out of the everyday verify** (run them only for code changes).
   Evidence: 600 of 733 test seconds. Verify would drop from about 13 min to 3 min: **about 2
   hours** on top of change 1, about 6 hours without it.
3. **For ultimates, agree a shot list against reference frames before building:** which shots,
   which assets, side by side. Evidence: the demo rebuild took 7.9 work hours, $22 and three
   complaints. Avoiding one or two of those cycles saves **2 to 4 hours per ultimate**. This is
   the roughest estimate, and the one most likely to raise quality.
4. **Make the try pictures load from the fast copy in memory.** `tools/screenshot.sh` already
   does this because the Windows drive is slow; `tools/anim/sheet.sh` does not. If the disk is
   the cause (likely, not tested), a try drops from 4 min to about 1 to 1.5 min: **about 30 min
   per four-move round**, the biggest gain for mass-producing moves.
5. **Stop sleeping in slices.** Commands move to the background after 3 minutes, even when the
   helper asked for 10. It then sleeps and overshoots. Evidence: in 40 jobs the sleeping ran
   past the job's end by **57 minutes** in total. Keep each command under 3 minutes, or have the
   helper wait for the notice.

## What the transcripts cannot tell

- **Why you rate a result 70%.** They hold times and messages, not how a move feels.
- Whether you played or watched a given version.
- How much of a command's time was the permission check, a slow disk or other programs running
  at once. Parallel helpers probably made some runs slower.
- What the AI was thinking; that text is hidden. Only its length is counted.
- Exact cost on your plan.
- Exact per-move splits where one helper did several moves. Grouping helpers by move, and
  sorting causes of repeats, was my judgement.
