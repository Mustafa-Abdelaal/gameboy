# Content registry (game/content)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

### Content registry (`game/content/`)
- `ContentRegistry` (plain class): walks `res://content` with `ResourceLoader.list_directory`
  (works in exported builds, unlike `DirAccess`), loads every `.tres`/`.res`, and indexes it by
  type (the script's `class_name`) and `id`. Helpers: `character(id)`, `move(id)`, `skin(id)`,
  `enemy(id)`, `encounter(id)`, `balance()`, `sandbox()`, `find(type, id)`, `all_of(type)`.
- `reload()` reloads with `CACHE_MODE_IGNORE_DEEP`, so a file and everything it points at are
  read fresh from disk. The resources are new objects afterwards: fetch them again.
- Autoload `Content` (`game/content/content.gd`): one shared registry, loaded at startup.
  `Content.reload()` reloads and emits `reloaded` (meant for a debug hot-reload key).
- `ContentValidator`: the data checks (duplicate ids per type, empty ids, missing skills,
  skills with no effects, stats at or below 0, skin mistakes, empty encounters or party,
  impossible balance values). `tools/validate_content.gd` runs it in `tools/verify.sh`.
