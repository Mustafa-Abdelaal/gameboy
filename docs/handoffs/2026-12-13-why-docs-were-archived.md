# Archive (frozen material)

Why: the run, shop, meta and weapons are frozen until the golden battle is finished (see
`docs/roadmap.md`). Their specs, the dated build handoffs and the wayfinder tickets are finished
or frozen history. They are kept in git but hidden from Claude: `.claude/settings.json` denies
`Read(docs/archive/**)`, so no session pays tokens re-reading them.

What is here:
- `specs/`: specs 02 (run), 03 (meta), 04 (hub and shops), 05 (weapons).
- `handoffs/`: the dated build handoffs of 2026-12-12. From now on `docs/STATE.md` replaces handoff files.
- `wayfinder/tickets/`: the 12 closed decision tickets. `docs/wayfinder/map.md` still lists them with their one-line answers.

How to unarchive when the run unfreezes:
1. `git mv docs/archive/specs/0X-name.md docs/specs/` (and the same for anything else you need).
2. If a whole folder is needed, remove or narrow the `Read(docs/archive/**)` line in `.claude/settings.json`.
3. Search for `docs/archive/` in docs and `game/*/README.md` and point the links back.
