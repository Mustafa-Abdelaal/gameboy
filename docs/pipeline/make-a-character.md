# Make a character from stock move templates

A big roster is cheap when moves come from a menu. You pick one move template per slot
(Basic, Light, Heavy, ultimate, and optionally assist and support). Each template holds number
ranges (for example "damage 1.3 to 1.7"). The tool rolls every number once, then writes the
results into the character's own move files. After that the numbers never change, and nothing
is rolled while the game runs.

## The command

```
export GODOT_BIN=/mnt/f/DevTools/Godot/Godot_v4.8-stable_win64_console.exe
tools/make_character.sh --id=hero_id --name="Hero Name" \
  --hp=900 --attack=140 --defense=55 --speed=108 \
  --basic=basic_jab --light=light_flurry --heavy=heavy_crusher --ultimate=ult_sweep \
  --assist=assist_chip --support=support_attack_aura --seed=7
```

| Argument | Meaning |
|---|---|
| `--id` | lowercase id; becomes the file names (`content/characters/<id>.tres`, `content/moves/<id>_<slot>.tres`) |
| `--name` | display name (default: the id) |
| `--hp --attack --defense --speed` | stats, all required |
| `--energy` | size of the energy bar (default: exactly the rolled ultimate cost; it must be at least that) |
| `--basic --light --heavy --ultimate` | template id for each slot, required |
| `--assist --support` | template id, optional (no assist = no back row, no support skill = no support zone) |
| `--skin` | id of an existing skin to reuse. Without it the tool writes `content/skins/<id>_default.tres`, a plain colored capsule |
| `--seed` | same seed and same arguments give the same numbers (default 0) |
| `--spec=file.json` | a JSON object with the same keys (`id`, `name`, `hp`, ...); the command line wins over the file |
| `--description` | text for the character |
| `--force` | overwrite an existing character (without it the tool refuses) |

The tool prints what it rolled, then runs the content check on the new character. It never
writes anything with "kiana" in the id or skin.

## The menu: `content/move_templates/`

Each file is a `MoveTemplate` (`game/content_types/move_template.gd`): a slot, a one-line
summary, tags, and an effect list where each number has a min and a max. Light and Heavy
templates use the same range, and the tool rolls Light and Heavy with the same fractions, so
they end up with the same total damage (the guideline in `docs/adr/0002`). To add a template,
copy one, change the ranges, and run `tools/validate_content.gd` (the validator checks it).
Current menu: basic_jab, basic_twin_strike, light_flurry, light_double, light_barrage,
heavy_crusher, heavy_two_stage, heavy_triple, ult_sweep, ult_nuke, assist_chip,
support_attack_aura, support_hit_heal.

## Checks

`tools/verify.sh` validates every template and character, and `tools/check_roster.gd` makes
every character fight a headless battle against the sandbox encounter with a bot (front row,
and back row or support zone when it has those). New characters are not added to the run roster
or the endless config; that is the owner's decision.

## A body no human rig fits (Kurama, `pipeline/kurama/`)

- Give it its own script: bones as a table of positions, skin by closeness to each bone, then
  spread over the surface to the points no bone is close to.
- Try poses in plain numpy (`rig.skin`) before building; no Blender queue needed.
- A file that shrinks its picture places in the material (KHR_texture_transform) looks patchy in
  Blender's flat view; bake the scale into the places first.
- A prop fused into a hand: don't cut the prop off and patch the holes (it leaves flat fans). Cut at the
  wrist and copy the model's best whole hand there, with its paint (`geo.whole_hands`).
- A simple prop (a ball) is better made new, as a sphere with a shader, than cut from the model.
- The numpy pictures (`softrender.py`) eat memory: a whole body at 1 mm took 8.6 GB. Crop to the part in view.

## A ripped model whose face pieces are in the wrong place

Some games (Sonic Forces) move face pieces with their face animation, so in the ripped file they sit unposed: two mouths at once,
a nose sticking out as a rod. Fix it with a script the manifest names (`"repair": "pipeline/<id>/repair.py"`, run on each converted
model, safe to run twice) and hide spare pieces with `model_fixes.hide`. Example: `pipeline/sonic/repair.py`.
