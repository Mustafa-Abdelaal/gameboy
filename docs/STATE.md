# State (one page: keep it under 60 lines)

> **Read this first.** Where the project stands. The run is built and playable on paper; checked against code and data, not played for this page.
> **Next step:** the owner plays a Short run (`docs/morning/2026-12-31-play-guide.md`) and says what bothers them.

Last updated: 2027-01-01. The list of all work is `docs/queue.md`. Setup on a new PC: `docs/handoffs/START-HERE.md`.
Older history is at the bottom of `docs/state-log.md` (search it, don't read it whole).

## Now

Four lines of work run side by side for a playable demo: the run, more heroes, polish of Welt, Madara, Archer and Alice, and
menus and screens (`CLAUDE.md`). Nothing is frozen.

## The run (the main mode: a map with fights, shops and a boss)

- Short, Normal and Long have 12, 20 and 30 stops on the map; you walk one path through them. Each opens by winning the one before.
- Start with 3 heroes and 0 gold. Levels 1 to 10 raise the team limit from 3 to 12, plus 2 places you can buy.
- Hero shop, experience, merging three copies, weapons, a weapon shop at reward stops, selling, and saving are in.
- The numbers are in `content/run/run.tres` and are first guesses. The plan is `docs/specs/04-hub-and-shops.md`.

## Battle rules added on 31 December and 1 January

- A follow-up attack (a free extra attack set off by something else) fires straight after the action that set it off.
- Back-row heroes are played by the computer with light or heavy attacks and their own energy (the charge for an ultimate).
- A stunned fighter can't fire its ultimate (a hero's big move).
- Status effects (timed buffs and harms on a fighter) have no stacking limit where they stack. Some don't stack at all.
- Three new rule types are built (`docs/plans/next-battle-rules.md`): a status that changes damage dealt or taken, a number that
  grows from health or defence, and a counter attack. No hero uses the first or the last yet.

## Heroes

- **Playable (23):** Welt, Madara, Archer, Alice, Saber, Mydei, Phainon, Gilgamesh, Acheron, Kafka, Himeko, Jingliu, Jotaro,
  Mash, Shirou, Gintoki, Sonic, Kenshiro, Raiden Mei, Kiana, Shisui, Minato Namikaze, Hashirama Senju.
- **Hidden (10), marked not finished** (`pending_roster = true` in `content/characters/`): DIO, Giorno, Jiraiya, Jolyne, Joseph,
  Josuke, Kurama, Naruto, Silver Wolf, Train Heartnet.

## Known to be missing or rough

- Buying all five shop offers brings a free new set only once per stop, and sold heroes go back into the shop's stock (fixed 1 January 2027). Nobody has looked at the shop on screen with all five cards sold and no free set left.
- A saved run's map is rebuilt from today's numbers, so a balance change can alter it. A save that names a removed hero or
  weapon is thrown away.
- Abandoning a saved run deletes it before the new one is set up.
- Several newer heroes have no moving face and no full-screen picture for their ultimate.
- Voice and sound: from the day-shift notes, not checked here. Jotaro, Kurama and Kiana miss some voice lines, and nobody has
  listened to the new sounds.
- From the same notes, not checked here (no Godot was run): two menu test files fail on main, and no full run of all checks was
  made that shift.

Open warnings and what waits for the owner: `docs/morning/2026-12-31-day-shift.md`.

## Tools for looking at a battle

Rehearsal (`tools/godot.sh run -- --rehearse=welt`, keys 1 to 4, R replays), slow motion F6, pause F7, step F8, tuning panel
F10, reload of the data F9. These are for developers.
