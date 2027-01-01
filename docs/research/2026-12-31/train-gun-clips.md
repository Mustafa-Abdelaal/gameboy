# Gun clips for Train Heartnet

> **Read this first**
> Pick: Boothill's second shooting move, `Skill11` (five fast shots), as the light attack; his `Skill02` as the heavy.
> Nobody has watched any of these. This is read from file names and lengths; pictures come later.

Words used here: a **clip** is one saved animation. A **skeleton** is the set of bones inside a model.
**Retargeting** means playing a clip made for one skeleton on another skeleton.

## What Boothill brings

Files are in `inbox/hsr_exports/boothill/avatar_00/anim/`, each named `Avatar_Boothill_00_Ani_<name>.anim`.
All are on his own skeleton, so none needs retargeting.

The "Shows" column is a guess from the name, the usual Star Rail naming and our kit notes
(`docs/research/2026-12-31/star-rail-kit-specs.md`, section 7).

| Clip | Length | Shows (guess) | Job |
|---|---|---|---|
| `Skill01` | 2.0 s | Basic attack; our notes say a spinning spur kick | Basic |
| `Skill02` | 2.6 s | His skill, Sizzlin' Tango: one shot that calls a duel. Has a camera file | Heavy or light |
| `Skill03` | 7.7 s | Ultimate. Has a camera file | Ultimate |
| `MazeAttack01` | 3.3 s | Attack used when walking the map. Other heroes often use it as light | Spare |
| `MazeAttack01_RT01` | 3.3 s | A second version of the one above | Spare |
| `Skill11` | 2.0 s | The stronger basic he gets during the duel, Fanning the Hammer | **Spare, the best one** |
| `Skill11_Bonus` (camera file `Skill11_Bonus_Start_Camera`) | 3.0 s | Probably an extra finishing shot | Spare |
| `MazeSkill01` | 4.3 s | His technique (a move used on the map before a fight) | Spare, long |

Also there, but only helpers for the moves above: `Skill01_Ready`, `Skill11_Ready` (1.7 s), the `_Loop` holding poses,
`Skill01toSkill02` and `Skill02toSkill01` (changing stance), `Skill03_Ready`.
The many `Adv_Ani_*` files are story clips. Some have promising names (`Adv_Ani_DrawWeapon01...`, `Adv_Ani_Akimbo...`),
but `DrawWeapon` could at most be a flourish before a shot, and "akimbo" usually means hands on hips, not two guns.

## Ranked candidates

| Rank | Clip | Skeleton | How "guns blazing" (guess) |
|---|---|---|---|
| 1 | Boothill `Skill11` | His own | High: rapid fire is the whole move |
| 2 | Boothill `Skill11_Bonus` | His own | Medium to high: looks like a finisher, may be one big shot or mostly a pose |
| 3 | Boothill `MazeAttack01` | His own | Unknown: could be a shot, could be a kick |
| 4 | Kafka `Skill02` (3.5 s) | Another Star Rail hero: retargeting needed | Medium to high: from memory, a sword slash and then submachine gun fire |
| 5 | Kafka `MazeAttack01` (3.5 s) | Same as above | Unknown |
| 6 | `Pistol_Shoot` (0.63 s) from the free animation pack | A plain practice mannequin: retargeting needed | Low: one simple shot |

Where the last three are:
- Kafka: `inbox/hsr_exports/kafka/avatar_00/anim/`. She already uses both clips in our game, so Train would look copied.
- Pistol shot: `assets/animations/humanoid/UAL1_Standard.glb`. The same pack has aim, idle and reload clips, which could help as filler.

## Other places I looked

- **Other Star Rail exports:** Acheron, Himeko, Silver Wolf, Ren and Jingliu have clips, but none is a pistol fighter.
  Anaxa and Bronya are gun users, but their folders held no `.anim` files when I looked. Jing Yuan, Fu Xuan, Lancer and
  Tohsaka Rin also had none.
- **Silvermane gunner** (a rifle enemy in the game, `assets/characters/silvermane_gunner/`): a rifle pose on an enemy body. Not useful.
- **Kiana:** our `Kiana_Shoot` (0.35 s) is a short home-made clip. `inbox/kiana/references/` has only pictures and videos to look at.
- **Genshin folders in `inbox/`** (Raiden Shogun, Alice, La Signora): no gun users.
- **JoJo roster zip** (`inbox/jojo_all_animations/`): its credits list Mista and Hol Horse, two pistol characters, played on
  horse-girl bodies. I did not open the zip. It is another game and skeleton, so it would be hard.
- **Train's own gun** is already here: `inbox/train heartnet/weapon/hades_gun_black_cat_base.glb`.

## Pick, second choice, and light or heavy

**Pick: `Skill11`. Second choice: `Skill11_Bonus`.**

My guess is that `Skill11` is the **light** attack and `Skill02` the **heavy**:
- `Skill11` is shorter (2.0 s against 2.6 s).
- It is five quick shots, which fits our rule that light attacks hit many times and end quickly.
- `Skill02` is one deliberate shot with its own camera work, so it likely has more wind-up (the getting-ready part before the hit).

This matches what our kit notes already say. The owner asked for the heavier **looking** one to be heavy, so swap them if
the pictures show the fast volley looking bigger. Nobody has watched either clip yet.

If `Skill11` turns out too plain, try `Skill11_Bonus` next, then look at `MazeAttack01`.

## What to search for online if none of these is good enough

Games with stylish pistol fighters whose models often get shared with animations:
- Zenless Zone Zero (Billy Kid, two revolvers)
- Devil May Cry 5 (Dante, Nero)
- Bayonetta
- Persona 5 (Joker's gun moves)
- Overwatch (Cassidy, fanning the hammer)
- Wuthering Waves (Chixia, two pistols)
- Final Fantasy VII Remake and Rebirth mods (Vincent)
- Trigun games or fan models (Vash)
- JoJo's Eyes of Heaven (Mista, Hol Horse)
