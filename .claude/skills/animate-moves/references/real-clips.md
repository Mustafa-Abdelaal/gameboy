# Real Star Rail sword clips already on Gintoki

These are real game movements moved onto Gintoki. Play one as `imported/<name>`.
`bokuto` is the wooden sword, `katana` is the steel one.

## The clips

| Clip | What you see | Seconds | Use it for | How good |
|---|---|---|---|---|
| `HSR_TwoSword_String` | Two swords (katana right, bokuto left): swings, a turn, a low lunge that holds | 1.90 | Heavy attack hits | Good. In the last lunge the katana hangs a bit lower than the original |
| `HSR_Sword_RaiseWide` | Stands on one leg, both swords spread wide, held still | 1.00 | Heavy attack wind-up hold | Good |
| `HSR_AfterCut` | Sword comes down, he stands half turned away, blade low | 1.60 | Pose after the cut (light attack) | Good |

## Do NOT use these (the name is wrong)

They are in `gintoki_imported.res`, but do not show what they are called. Make the beat with a recipe.

- `HSR_Resheath`: no sheathing happens. He only stands with the katana held out to the side.
- `HSR_Guard_Push`: no guard push. His right hand goes to his chest and never reaches the sword.

To use a clip as one part of a move, write `{"clip": "imported/<name>"}` in a `.move.json` (SKILL.md).

The black trousers sometimes poke through the white robe. That is the model, not the clip.

## Import a new one

1. If the clip needs swords in his hands, add its name to `pipeline/gintoki/clip_weapons.json`
   first. Same format as a recipe's `"weapons"`: `[time, place, slide]`, times in seconds of the
   NEW clip. Places: `hip`, `right_hand`, `left_hand`, `none`. A sword you do not name stays on the hip.

   ```json
   "HSR_MyClip": {"katana": [[0, "right_hand"]], "bokuto": [[0, "left_hand"]]}
   ```

2. Run the import (one Godot run at a time):

   ```bash
   tools/anim/import_clip.sh gintoki pipeline/gintoki/work/sword_src/mar_7th/anim.glb \
     --name HSR_MyClip --anim Avatar_Mar_7th_10_Ani_Skill11_Alt \
     --segments 0.1-1.3@1.25,1.3-2.1@1.25+0.3 \
     --bonemap tools/anim/bonemaps/hsr_unity.json --in-place --fingers --fit-body
   ```

   Acheron's file is `pipeline/gintoki/work/sword_src/acheron/anim.glb` (animation names like
   `Ani_Skill03_End`). Leave `--bonemap` out and the import fails.

3. Look at it before using it:

   ```bash
   tools/anim/sheet.sh res://assets/characters/gintoki/gintoki_model.tscn \
     assets/characters/gintoki/gintoki_imported.res HSR_MyClip /tmp/HSR_MyClip.png 8 front,side
   ```

## Cutting and speeding up

| You want | Write |
|---|---|
| Keep only 6.9 s to 7.9 s | `--trim 6.9,7.9` |
| Keep it and play it 1.5 times as fast | `--trim 6.9,7.9 --speed 1.5` |
| Fast wind-up, then freeze 0.3 s | `--segments 0.1-0.7@1.5,0.7-1.4@2+0.3` |

In `--segments`, each piece is `from-to@speed+hold`. `@speed` and `+hold` can be left out.
Times are in the original clip and must go upwards. Do not mix it with `--trim` or `--speed`.

## Good to know

- Importing again under the same name replaces the clip. `pipeline/gintoki/clips.json` keeps the
  command used.
- The source files are in a git-ignored folder, so a fresh clone cannot re-import until they are
  copied back. The imported clips themselves are saved in `gintoki_imported.res`.
