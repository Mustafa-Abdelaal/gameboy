# Ready-made arena models: what we could use (31 December 2026)

> **Read this first**
> What: ready-made scenery for the run arenas (the roguelike mode's battle floors). Best option: free Sketchfab downloads.
> Next step: download the "Swamp Scene" (first link under Marsh) into `F:\Projects\gameboy\inbox\arenas\marsh\`.

Nothing was downloaded, imported or opened in the game. Every "looks like" below comes from the
model's name and description, **not from seeing it**. Open the link and look before you download.

## Words used here

- **Model**: a 3D object file. A **mesh** is its shape, a **texture** is the picture painted on it.
- **glb / FBX**: two common 3D file types. Godot imports both.
- **XFBIN**: the file type of CyberConnect2's games (Naruto Storm, JoJo All-Star Battle R). Godot cannot read it, so it has to be converted first.
- **Blender**: the free 3D editor used to convert and fix models. A **.blend** file is its own format.
- **Face**: one small flat triangle or square of a mesh. More faces means more detail and more work for the graphics card.
- **Diorama**: a small finished scene sitting on its own patch of ground.
- **Rip**: a model pulled out of a game by a fan.
- **Shader**: the small program that decides how a surface is drawn. A game's own shaders do not come along with its models.
- **Collision**: invisible shapes that stop things walking through walls. Our fights are scripted, so arenas need none.

## Ranked: what to try

| Rank | Option | Your click | Work for Claude | Main doubt |
|---|---|---|---|---|
| 1 | Sketchfab models | Download, needs a free account | Small | Unseen; quality and style vary |
| 2 | Naruto Storm Connections stage pack (Nexus Mods) | Download, needs a free account | Medium | Converting a stage is untried |
| 3 | Star Rail's own battle areas | None | Large | Pieces exist; putting a whole arena together is the hard part |
| 4 | Open3DLab (Genshin and Star Rail maps) | Download | Medium to large | Very big files; page not checked |
| 5 | JoJo stage already on disk | None | Medium | A school courtyard, fits no run arena well |
| 6 | The Models Resource | Download | Unknown | Could not check |

The look plan (`docs/plans/look-and-feel.md`) currently picks "improve the arenas with our own
ground, light and air now, marsh first". That work is not wasted: light and air are reused on a
downloaded arena. But your rule says a ready asset beats a hand-made one, so it is worth trying one
model on the marsh before spending long on a hand-made ground.

## Matched to our arenas

The run has six arenas in `content/stages/`: five ordinary ones and the boss arena. The two duel
arenas (dirt, obsidian) already look good and are left out.

All links in this section are Sketchfab, downloadable as glb, free account needed (I did not test
the download itself).

| Arena | First pick | Looks like (from its description) | Faces |
|---|---|---|---|
| Marsh | [Swamp Scene](https://sketchfab.com/3d-models/none-94b743481a774e2492c1badefe79fe77) | Swamp with a cabin, plank walkways, grass, lily pads | 35,000 |
| Ruins | [Ancient ruined arch diorama](https://sketchfab.com/3d-models/none-ee7f68d8b22849a29ee10c91b62cb3a9) | Low-detail arch ruins with ground | 1,900 |
| Crystal cave | [The Cave of Eternity](https://sketchfab.com/3d-models/none-db7952f26213449ea35a7f6099b91005) | Textured cave scene | 97,000 |
| Forest clearing | [Training Field, Naruto stage](https://sketchfab.com/3d-models/none-c6cd7082ee864ec984b11f8cdaeefa64) | Naruto training ground | 123,000 |
| Ember wastes | [Low Poly Lava Fighting Arena](https://sketchfab.com/3d-models/none-6c9918fa61014829ab10048aa6c3171b) | Fighting stage with lava and rock platforms | 1,400 |
| Boss arena | [Fallen Angel Arena, Crystal Nexus](https://sketchfab.com/3d-models/none-9d68df1a886e464494557b373be583c2) | Dark boss arena with a corrupted crystal; no textures, plain colours | 2,700 |

Backups:

| Arena | Backup models |
|---|---|
| Marsh | [Swamp location](https://sketchfab.com/3d-models/none-7ede00c0dfe14574bd8f06ee36020609); [Valley of the End](https://sketchfab.com/3d-models/none-cba6fe75daf641a3810ec8b95544327c) (Naruto's waterfall valley) |
| Ruins | [Chunin Exams Final Stage](https://sketchfab.com/3d-models/none-896cb83064484d0c96a085ce1883590e) (Naruto exam stadium, about 27 MB); [Temple Ruins Asset Pack](https://sketchfab.com/3d-models/none-d1e25cdbe51e467a87baf94ead0afa63) (loose pieces, not a scene); [Cell Arena](https://sketchfab.com/3d-models/none-9a451d8d3c364e1998a32d1fa3b2f1c7) (Dragon Ball ring, no textures) |
| Crystal cave | [Magical Abandoned Mine](https://sketchfab.com/3d-models/none-7ae4754b0db74ba884072215b5d013f5); [Crystal Cave 008](https://sketchfab.com/3d-models/none-cb6e5cbca0d14604b4e3a125894728e9) (no textures) |
| Forest clearing | [Kingdom Hearts forest clearing](https://sketchfab.com/3d-models/none-52c8393731d14f7f83ab79e11319284f) (cartoon game rip); [Stylized forest "May holiday"](https://sketchfab.com/3d-models/none-c4baeda6e099461ab507b48245609eae) (picnic mood) |
| Boss arena | [Neo Vortex boss arena](https://sketchfab.com/3d-models/none-a77c107f84f24dbeb3d3f1d8689a1e6c) (Sonic) |

Your steps for each one: open the link, sign in, press "Download 3D Model", pick **glb**, save it
in `F:\Projects\gameboy\inbox\arenas\<arena name>\` with a short text file saying the mood you
want. That is exactly what the locked queue row "M5 Arenas" in `docs/queue.md` is waiting for.
The `inbox\arenas` folder does not exist yet.

## What each arena would need

The same for all six:

1. **Import** the glb into `assets/stages/<arena id>/` and add a row to `docs/assets/shared-arenas.md`.
2. **Scale** to metres, judged against the heroes (about 1.6 to 1.8 m tall). The duel arenas keep a 16 m radius for the fight.
3. **Floor height**: the ground where fighters stand must be flat and at height 0.
4. **Clear the middle**: nothing may stand where fighters stand, or block the fixed camera or the back view.
5. **No collision**: remove any that comes with the file.
6. **Hide or replace our floor.** The game always draws a 120 by 120 m checkered floor. A model with its own ground needs that floor swapped (`floor_mesh`) or lowered (`ground_height`).
7. **Retune the light** in `content/lighting/<arena id>.tres` (sun, rim light on the fighters' edges, haze, brightness).
8. **Check** with the content check and stills of the front and back views.

One catch in the code: a prop (a scenery object listed in a stage file) takes **one mesh only**.
A downloaded scene usually has many. Either split it into saved meshes, as was done for the dirt
duel arena, or make a small change to `game/battle/stage_builder.gd` and
`game/content_types/stage_data.gd` so a stage can place a whole scene. I would make the change:
it pays off from the second arena.

| Arena | Extra work to expect |
|---|---|
| Marsh | Plank walkways and cabin must be kept out of the fight circle; replace the reed cylinders |
| Ruins | The small diorama may look coarse when scaled up; keep the floor flat |
| Crystal cave | A closed cave may need walls or roof cut away for the camera; crystals should glow |
| Forest clearing | Most faces of the six picks, so check speed; trees must not block the view |
| Ember wastes | Rock platforms must be level at height 0; lava should glow |
| Boss arena | No textures, so it needs our own materials or glow; it uses a lowered floor today (-0.8) |

## What is already on disk

- **One real stage:** `inbox/jojo_all_animations/data_win32/stage/sd06a.xfbin` (46 MB). The mod's README says it is the Tracen Academy courtyard (from the horse-girl series Uma Musume). The XFBIN add-on for Blender is installed, but `tools/storm/export.py` only converts characters; nobody has converted a stage.
- **Not arenas:** the Naruto packs and other mod packs looked at hold characters (names only checked, two levels deep). `tools/storm/stage.py` sounds relevant but only copies character files around. The two "field" scenes in the downloaded Welt files are move effects.
- `assets/` holds no other arena sets beyond the dirt duel one and the hero props.
- `C:\Users\Mustafa\Downloads\hsr\` holds characters and enemies only, no stages.

## Star Rail's own battle arenas

The export skill (`~/.claude/skills/hsr-export/`) handles **characters only**. The tool it drives,
AnimeStudio (a program that pulls files out of the game), can be pointed at scenery by hand.

**What I found:** I read the first tenth of the game's file index (the "map", a list saying which
game file holds what). Scenery is there, under `assets/asbres/stages/originalrespos/chapter00` to
`chapter05`. Examples: `chap01_battlearea_01.fbx`, `chap01_bat_grd_area_snowfield_02.fbx`,
opera house floor pieces, and `chap04_pcg_otd_a101_bat_arena_01_damaged_lod0.prefab` (a prefab is
a saved arrangement of pieces). The names do not start with "Stage_", "Level_" or "Scene_".

**The command to try** (not run). `<block>` is the game file that the map lists for the piece:

```
AnimeStudio.CLI.exe "E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows\<block>.block" <output folder>
  --game SR --map_op Load --map_name <map file name> --map_type MessagePack
  --types GameObject
  --containers "assets/asbres/stages/originalrespos/chapter01/_dependencies/model/chap01_battlearea"
  --export_type Convert --group_assets None
```

**Uncertain:**

- Whether `GameObject` gives a usable FBX for scenery, or whether it needs `Mesh Texture2D` instead.
- A whole arena is probably built from many pieces placed by level data. Rebuilding that layout may not be possible, so expect to arrange pieces by hand.
- Surfaces will not look as in the game (shaders do not come along).
- Today the AnimeStudio `Maps` folder holds only `hsr_map.2026-12-12.map`, while the skill asks for `hsr_map`. A newer copy is at `inbox/hsr_enemies_run/_map_out/hsr_map_1231.map`. Sort this out before any export.

## Other web sources

**Nexus Mods** (refused my visit; from search results only; free account needed to download).
These are XFBIN stage mods, so each needs conversion:

- [Storm Connections Stage Modpack](https://www.nexusmods.com/narutoxborutoultimateninjastormconnections/mods/980): says it adds 47 stages. The most interesting one.
- [Storm Connections Moon Stage](https://www.nexusmods.com/narutoxborutoultimateninjastormconnections/mods/774)
- [Storm 4 Unplayable Stages Modpack](https://www.nexusmods.com/narutoultimateninjastorm4/mods/373): may only switch on stages already in the game, so may hold no stage files.
- [JoJo All-Star Battle R, anime Morioh stage](https://www.nexusmods.com/jojosbizarreadventureallstarbattler/mods/697): a recolour.

**Open3DLab** (showed a robot check; from search results only; .blend files; login need unknown):

- [Narukami Shrine](https://open3dlab.com/project/33404/) (Genshin, about 93 MB)
- [Tenshukaku](https://open3dlab.com/project/2ab9aa2d-dd57-4a24-8e00-36be7c735cb0/) (Genshin, about 99 MB)
- [The Flagship](https://open3dlab.com/project/fa058bd8-fa39-4e58-95bf-1e507f0991c5/) (Genshin, about 660 MB)
- [Star Rail Maps](https://open3dlab.com/project/c0521dea-d540-4a27-87f1-f3801e8f366c/)

**The Models Resource** (refused; login need unknown): a search result showed a
[Sonic and the Black Knight stages](https://models.spriters-resource.com/wii/sonicandtheblackknight/)
category. I found no confirmed Naruto, Genshin or Star Rail stage pages.

## Not checked

- How any of these models actually look, and whether each download works.
- Inside the mod pack archives, and anything deeper than two folders in `inbox/`.
- The other nine tenths of the Star Rail file index.
- Sites skipped after they refused automated visits: The Models Resource, Nexus Mods, Open3DLab.
