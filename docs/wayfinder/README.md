# How the wayfinder files work

> **Read this first.** This folder is the local issue tracker for planning the game.
> `map.md` (created when you chart) is the index. Each file in `docs/archive/wayfinder/tickets/` (archived 2026-12-13, frozen) is one decision ticket.
> To chart a new map, type `/wayfinder <your loose idea>`. To work the next ticket, type `/wayfinder docs/wayfinder/map.md`.

Wayfinder is the planning skill from `mattpocock/skills`. The skills copied in from it
(`wayfinder`, `grilling`, `domain-modeling`, `research`, `prototype`, `to-spec`, `to-tickets`,
`handoff`) are unedited copies from the owner's `rx-e2e` repo. Don't edit them here; if one
needs changing, change it at the source and copy it again.

### Ticket files

Each ticket is `tickets/<id>-<slug>.md`, with this front matter:

```yaml
id: "02"
title: Decide how turn order and speed work
type: grilling        # research | prototype | grilling | task
status: open          # open | closed
assignee:             # empty means unclaimed; a name means someone is working on it
blocked_by: ["01"]    # ids of tickets that must close first
```

### Operations

- **Claim a ticket.** Put your name in `assignee` before starting any work.
- **Find the frontier.** A ticket is takeable when it's open, unassigned, and every id in `blocked_by` is closed.
- **Resolve a ticket.** Add a `## Resolution` section to the ticket and set `status: closed`. Then add one line to the map's "Decisions so far".
- **Research findings** go in `research/<slug>.md`, and the ticket links to the file.
- **Glossary and decisions.** The `domain-modeling` skill keeps the game's vocabulary in `CONTEXT.md` at the repo root and hard-to-reverse choices in `docs/adr/`. The older numbered decisions stay in `docs/decisions/`.

### How the map feeds the build
Wayfinder only decides things. When a phase of the map is clear, `to-spec` turns it into a spec,
and building follows the recipe in the root `CLAUDE.md` (tests first, `tools/verify.sh`, screenshots, review).
