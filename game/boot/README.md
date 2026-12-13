# Boot, menu and checks

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

### Also exists
- `game/main/main_menu.tscn`: Start opens the battle scene, Quit exits.
- `game/boot/screenshot_tool.gd`: an autoload that saves a screenshot when the game is started
  with `-- --screenshot=...`. With `--autoplay=<n>` it waits for the battle's autoplay first.
  It does nothing otherwise.
- `tools/check_magic_numbers.sh` (a `verify.sh` step): fails if `game/combat/`,
  `game/content_types/` or `game/battle/` contain number literals other than 0 and 1, unless
  the line ends with `# tune-ok`. Layout numbers live in the `.tscn` files.
