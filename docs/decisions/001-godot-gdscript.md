# 001: Godot 4 with GDScript

Date: 11 Dec 2026. Status: accepted.

## Context
A turn-based 3D RPG, made by one person learning game development, with Claude Code doing much
of the coding from WSL2 on Windows.

## Options
- **Unity (C#)**: huge ecosystem, but heavy editor, licence changes, and less friendly to
  text-based tooling.
- **Godot 4 with C# (.NET build)**: typed language, but needs the .NET build and SDK, and the
  WSL to Windows build loop gets more complicated.
- **Godot 4 with GDScript (standard build)**: free and open source, small download, scenes and
  resources are plain text (good diffs, easy for an AI agent to read and edit), fast to iterate,
  runs headless for tests.

## Decision
Godot 4 (4.8-stable at the start), standard build, GDScript only, Forward+ renderer.

## Consequences
- Use static typing in GDScript (`var x: int`, typed arrays) to catch errors early.
- Tests use GdUnit4 (see `docs/testing.md`).
- Upgrading Godot: update the version in `CLAUDE.md`, `docs/handoffs/START-HERE.md` and check
  GdUnit4 still supports it.
