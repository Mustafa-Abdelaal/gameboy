# day-shift-rules: long notes (moved word for word from docs/queue.md)

**Read `docs/handoffs/2026-12-31-day-shift.md` first.** It holds the order of work, the models, and what slowed the night down.
The owner is online and answers in chat.

**Owner's standing rule, 31 December 20:20 (numbers that are easy to change don't stop the work):** "I don't want to stop for such
specific numbers/things that can easily be tweaked later like damage numbers, stats and stuff as the actual balancing comes later, just
put whatever values make sense for now and go with it and change it however you want later, as long as I didn't set a value myself then
it's yours to tweak". So a helper picks such a number and carries on; a number the owner set himself stays.

**Also decided at 20:20, with no row of their own:** the helper type that brings in heroes (`model-onboarder`) may write files itself,
and the line in `CLAUDE.md` for the full check (`tools/verify.sh`) now says "main folder only". Both are done (`99069bca`).

**Usage rule for this shift (owner, 31 December, 13:00): there is no usage stop.** "Spare no expenses", "remove the 95% limit, work
until there's no more usage". Every row is open now, the Opus rows too; "after the reset" in the tables below no longer holds anything
back. The strongest model goes first (the Model column below is last night's; the handoff's table replaces it). Up to 16 helpers; at
most three on work that needs films, at most four imports or Blender jobs at once.

**Owner, 14:05: no usage stop.** "Not needed since I'll just continue after reset." So new work starts whenever a helper place is
free, on the cheapest model that does the job well (the 13:47 rule below still holds). If helpers fail on the week's limit, set one
background wait until 16:00 and carry on. The owner's other answers at 14:05: the team is 12 heroes at level 10 plus the 2 bonus
slots; Train Heartnet waits ("leave him for now"); the film recorder's priority: "do what's best for the run and makes our work
finish faster", so it goes to normal priority (row F22 below).

**Owner, 13:47: the cheapest model that does the job well, not the strongest.** Usage was going too fast (the week at 93% with the
reset at 16:00; the 5-hour window, which resets at 18:40, filling by about 1.6 points a minute). The owner wants the most work for the
usage. So every new helper starts on the cheapest model that can do its job competently: Sonnet (`implementer`) for hero imports that
have a one-command route, kits, data, docs, web searches and clean-ups; Haiku (`test-runner`) to run checks; Opus (`implementer-hard`)
only for run rules, shared battle code and a move that must match a reference; Fable only if Opus failed. Helpers already deep in a
job finish it. This replaces "the strongest model goes first" above and in the handoff.
