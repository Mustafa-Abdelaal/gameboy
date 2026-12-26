# Skins with a base, and recolours

Status: decided 2026-12-26 (owner away; the session decided. The goal is the owner's: skins act like
colour swaps on the same skeleton, so animations never break on a skin.)

A skin (`SkinData`, one file in `content/skins/`) holds a hero's model and also every clip, sound,
timeline and effect that goes with his moves. The move tools write only `<id>_default.tres`, so a
second skin with its own copy of those settings missed every move added later.

## Decision
- A skin can name a **base** (`base`). It takes everything from the base except what it sets itself.
  `id` and `display_name` are always its own.
- **What counts as "sets itself":** a field that differs from its default. Tables (`move_anims`,
  `timelines`, `moments`, the sounds...) are joined entry by entry, so a skin can replace one move and
  keep the rest. That is the place for skin-specific moves later.
- **Refusing something the base has:** write an entry as `null` in a table, or name the field in
  `keep_own` to keep it at its default ("no aura").
- An own entry in `timelines` or `move_anims` also drops the base's "second use" look of that move.
- **The joining happens in one place, `SkinData.worn()`.** It makes a new joined skin on every call;
  no file or shared object is changed. A battle unit does it by itself (`Combatant.skin`), so
  everything that reads `unit.skin` sees the joined skin. Code that takes a skin straight from content
  calls `worn()` first. Tools that write a skin file use the file as written, not `worn()`.
- Faces and close-ups are kept per skin id: a skin without its own set uses its base's
  (`lineage_ids()`).
- A base may have a base. **A circle** (A based on B, B based on A) is reported by the content check
  before anything loads, and stops the F9 reload with the old content still in place.
- **Recolour** (`recolour`, a `SkinRecolour`): per toon material either another picture, or **dyes**.
  A dye is a colour for one area of the model; the areas are the ones the light map already marks for
  the toon shading (cloth, metal, skin...). The picture keeps its light and dark and gets the dye's
  colour. No new model or picture file is needed.

## How a chosen skin reaches a battle
`Combatant.from_character()` dresses the hero in `default_skin`. To send him in with another look, set
`unit.skin` to a skin from `CharacterData.skins` after that and before the battle scene builds its
views. For films: `--heroskin=<skin id>`. The player chooses on team select or in the
Collection (`LookPicker`); the choice is saved per hero and put on by `HeroLooks.dress()` before the fight's views are built.

## Why
- Copying the settings into every skin is what went wrong: Mash's outfits were full copies.
- Joining when a skin is worn, not when it loads, keeps the files as written for the tools that edit
  them, and a hot reload needs no extra step.
- Dyes work on the picture in the shader, so a recolour is a few lines of data and moves exactly like
  the base: it is the same model.

## Limits
- Only toon materials can be recoloured. Alice has none yet, so she cannot have one.
- A face cannot be dyed (skin and eyes are one area). Give it another picture.
- A dye covers its whole area. Two things in one area (red and grey cloth) both turn that colour,
  light and dark kept apart.
- The model viewer's look list (`tools/viewer.sh`) shows only skins that name a model themselves.
