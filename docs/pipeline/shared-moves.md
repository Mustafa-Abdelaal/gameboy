# The shared move library

A move belongs to everyone. A clip is stored once, with its body type and weapon, and each character plays it adjusted to
their own body. You give a character a whole set of moves with one command instead of importing clip by clip.

Not to be confused with `tools/anim/apply_set.sh` (the old nine-clip stock sets `Set_*`): this is the newer move library.

## Where things live

| What | File |
|---|---|
| The list of shared moves (id, name, moment, weapon, suited body types, source clip, loop) | `content/shared_moves/catalog.tres` (class `SharedMoveCatalog`, entries `SharedMove`) |
| Named sets (a set fills idle, three attacks, two hits, three stagger parts, defeat, victory) | `content/shared_moves/sets.tres` (`SharedMoveSets`, entries `SharedMoveSet`) |
| The tool | `tools/anim/apply_move_set.sh` (wraps `apply_move_set.py` and `apply_move_set.gd`) |
| The workshop part | `tools/viewer/workshop_shared.gd`, words and sizes in `content/presentation/workshop_look.tres` |

A move's source is `<character>/<clip>` (for example `saber/Ani_Skill01`, a clip in that character's
`<id>_imported.res`) or `stock/<clip id>` (a Mixamo clip in `content/animation_catalog/stock_clips.json`). The source body
type is read from the source character's body profile. `body_types` lists the body types the move has been checked on; it
starts as just the source body and grows only after the motion meter and a look at a strip say it is fine.

`tools/validate_content.gd` checks the catalog: known moments, weapons and body types, no duplicate ids, the source clip
really exists, the source body matches the profile. Run `tools/test.sh res://tests/unit/tools/test_shared_moves.gd` for the data tests.

## Add a move

1. Make sure the clip is in its character's library (`tools/anim/import_clip.sh ...`, see `porting.md`).
2. Add an entry to `content/shared_moves/catalog.tres`: id (`<character>_<moment>` is the habit), display name, moment
   (one of the moments listed in the catalog), weapon kind (or `none`), `source`, `source_body`, `body_types`,
   and `loop` / `no_root_motion` / `in_place` the way the clip was imported.
3. Optionally put it in a set in `sets.tres`.
4. `tools/godot.sh headless --script res://tools/validate_content.gd` must say 0 problems.

## Apply a set

```
tools/anim/apply_move_set.sh --sets                          the sets
tools/anim/apply_move_set.sh --list --moment light_hit       the catalog, filtered (--weapon, --body too)
tools/anim/apply_move_set.sh gintoki sword_basic             DRY RUN: a table of what would change, nothing is touched
tools/anim/apply_move_set.sh gintoki sword_basic --write     does it
tools/anim/apply_move_set.sh gintoki sword_basic,heavy=welt_heavy --write      a set with one moment swapped
tools/anim/apply_move_set.sh gintoki idle=saber_idle,basic=saber_basic         a few moves, no set
```

With `--write` each source clip is exported next to the target (`pipeline/<id>/work/shared`, git-ignored), imported onto the
target with `--fit-body` (feet, two-hand grip and hands-in-body passes) and `--source-profile <source character>`, and named
`Shared_<move id>` in the target's `<id>_imported.res`. The target's skin then gets the lines (`anim_idle`, `anim_hit`,
`anim_defeat`, `moments`, `move_anims`). It is about ten seconds a move.

The plan says `shared/`; a library does not allow "/" in a clip name, so the prefix is `Shared_` and the skin says
`imported/Shared_<move id>`.

Try it on a copy first: `--skin FILE` (the skin to write), `--lib res://...res` (put the clips in a scratch library, nothing
recorded in `pipeline/<id>/clips.json`), `--model res://...tscn`, `--work DIR`. The proof for this slice was run that way
(`reports/p19/`). Then look: `tools/anim/p16_meter.gd` for a clip in any library (hands in body, foot slide), and
`tools/anim/sheet.sh <model> <library> Shared_<move id> out.png` for a picture strip.

## In the workshop

Right column, under the clip list: a filter (moment, weapon, body type), the catalog moves that fit, **Use this move** and a
set picker with **Apply whole set...**. Both buttons run the tool as a dry run and show its table in a popup; **Write it** in
the popup runs it again with `--write`. The tool takes up to two minutes for a whole set and the window waits. After a write,
press Refresh and reopen the character.
