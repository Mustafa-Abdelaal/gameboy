# Train Heartnet: third-party and made asset files that belong only to this hero

Train has no model of his own yet, so he is built on Star Rail's Boothill. Boothill's body, revolver and animations
are his second skin, "Boothill" (`content/skins/train_boothill.tres`). His default skin is the short blue jacket (`content/skins/train_base.tres`).

| File or folder | What it is | Source URL | Author | License | Added |
|---|---|---|---|---|---|
| `assets/characters/train/` | Model (his revolver included, on its own gun bones), textures and battle animations of Boothill | Honkai: Star Rail game files, exported with AnimeStudio from the owner's install | HoYoverse | Proprietary game asset, private learning project | 2026-12-31 |
| `assets/characters/train_base/` | Model and textures of Caelus (plain base look, avatar_00), the stand-in body for Train, playing Boothill's battle animations. Skin `content/skins/train_base.tres` | Honkai: Star Rail game files, exported with AnimeStudio from the owner's install | HoYoverse | Proprietary game asset, private learning project | 2027-01-01 |
| The gun mesh inside `assets/characters/train_base/train_base.glb` | Train's gun Hades (`hades_gun_black_cat_base.glb`, untextured, coloured dark), put in the left hand by `tools/pipeline/graft_gun.py` and `tools/anim/hold_gun.gd` | Owner's download in `inbox/train heartnet/weapon/` (page not recorded) | Unknown | Downloaded fan model, private learning project | 2027-01-01 |

## Hit sounds (2027-01-01, no new files, nobody has listened)

The basic move is a spinning spur kick, so its hit uses Jotaro's punch sound (`jotaro_punch_1`, `content/audio/sounds/jotaro.tres`) on both outfits. Before, it played a pistol shot.
