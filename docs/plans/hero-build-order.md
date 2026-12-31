# Hero build order

> **Read this first.** The list the coordinator works down, one hero per helper. If a hero is blocked, skip it and take the next.
> Wanted and not yet playable: 46. "Yeah sure": 24. Not wanted: 8. (Heroes already playable are not counted.)
> Start next: **Minato**, **Hashirama**, then **Bronya** as soon as her re-export has animation files.

Written late on 31 December, from `docs/roster.md`, `docs/queue.md` (its "Running" table is stamped 22:20) and the kit plans. Check the Running table again before starting anyone.

## Words used here

- **Model:** the 3D body. **Rig** (or skeleton): the bones inside a model that move it.
- **Clip:** one saved animation, such as a punch.
- **Retargeting:** moving a clip from one rig to another.
- **Stitching:** joining clips from different sources by hand, for a hero with no clips of their own.
- **Kit:** a hero's moves and their numbers. The four moves are basic, light, heavy and ultimate.
- **Export:** taking a model and clips out of another game's files. **Import:** loading them into our game.
- **Sonnet, Opus:** the cheaper and the stronger Claude model for a helper.

## The three routes

| Route | What it needs | How | Helper |
|---|---|---|---|
| Star Rail import | An export folder `inbox/hsr_exports/<name>/avatar_00/` with `model/`, `textures/` and `anim/` | `tools/pipeline.sh hsr <name>`, skill `.claude/skills/hsr-character-import/SKILL.md` | Sonnet |
| Storm import (Naruto Storm games; JoJo uses the same reader) | The hero's body file, animation files and a list of which clip is which move | `tools/pipeline.sh character`, then `python3 tools/storm/into_game.py <id>`; `tools/storm/export.py` reads the game files | Sonnet |
| Hand work | A model with a rig, plus real clips borrowed from other heroes | Retargeting and stitching | Sonnet. Opus only when a move must be matched to a reference by hand |

Limits from the queue: at most four imports or Blender jobs at once, and join finished hero work one at a time. Hand-typed poses are on hold for everyone outside Welt, Madara, Archer and Alice, so hand work here means borrowed real clips.

## Already running, do not start again

| Who | Folder | Mark |
|---|---|---|
| Train Heartnet, with Boothill as a skin (another look) | `helper-19` | wanted |
| Silver Wolf | `helper-17` | wanted |
| Josuke | `helper-8` | none |
| Jiraiya (Sage Mode), Mecha-Naruto, Naruto's Hokage skin | `helper-13` | none |
| Shisui (checks) | `helper-12` | none |
| Jingliu (fixes) | `helper-5` | none |
| Re-export of eight Star Rail heroes | no folder | wanted |

## Group 1: wanted by the owner

Order: the owner's own priority (Train), then quickest first. Heroes already started come first so they get finished.

**Done when** (every block): the hero is playable in a test battle with basic, light, heavy and ultimate, pictures are saved, and tests pass.

### 1. Train Heartnet (Black Cat), `train`

- Have: model of Train no (being made from the closest body; Boothill's is exportable); clips yes, Boothill's (`inbox/hsr_exports/boothill/`); weapon yes (`inbox/train heartnet/weapon/`); kit yes, Boothill's.
- Route: Star Rail import, then hand work for Train's body. Sonnet.
- Blocked by: nothing. **Running** (`helper-19`).
- Done when: as above, with Train as the default look, Hades in his hand, and Boothill as a skin.

### 2. Silver Wolf (Star Rail), `silwolf`

- Have: model yes; clips yes (110 files, `inbox/hsr_exports/silwolf/avatar_00/`); weapon not checked; kit yes (`docs/research/2026-12-31/hsr-kits/silwolf.md`).
- Route: Star Rail import. Sonnet.
- Blocked by: nothing (her full kit needs new battle rules; the plan's stand-in is enough). **Running** (`helper-17`).
- Done when: as above.

### 3. Minato, Edo Tensei (Naruto Storm), `minato_edo`

- Have: model yes; clips yes; weapon not checked; kit yes (`docs/research/2026-12-31/hero-kits/minato_edo.md`). Prepared data: `~/gameboy-work/helper-12/pipeline/minato_edo/`.
- Route: Storm import. Sonnet.
- Blocked by: nothing. Not running; use `helper-12` once the Shisui checks end.
- Note: no limit on his speed boosts; energy 22 for basic, 29 for light and heavy.
- Done when: as above.

### 4. Hashirama (Naruto Storm), `hashirama`

- Have: model yes; clips yes, but only hand-to-hand combos (no special or ultimate clip); weapon not checked; kit yes (`docs/research/2026-12-31/hero-kits/hashirama.md`). Prepared data: `~/gameboy-work/helper-12/pipeline/hashirama/`.
- Route: Storm import. Sonnet.
- Blocked by: nothing. Not running. His data is in the same folder as Minato's, so one helper does both in turn.
- Note: no limit on his slow.
- Done when: as above.

### Naruto's end-of-Shippuden look (a skin, not a new hero)

- The owner marked Naruto "wanted / yeah sure" and wants this look (both arms, start of the last fight with Sasuke) as the default. "The Last" stays as a skin.
- Have: model not checked; clips yes, Naruto's own.
- Route: Storm import. Sonnet. Give it to the Storm helper after Hashirama.
- Blocked by: the look has to be found in the Storm files. Not running.
- Done when: it is his default look in a test battle, pictures saved, tests pass.

### 5 to 11. Star Rail heroes waiting on the re-export

For all seven: have model, clips and weapon **not yet** (the 21:30 export failed; when this was written each `anim/` folder under `inbox/hsr_exports/<name>/avatar_00/` was still empty). Kit plan yes. Route: Star Rail import, Sonnet. Not running. Start one as soon as its `anim/` folder has files. Full kits need battle rules we lack, so use each plan's stand-in.

| No. | Hero | Id | Kit plan in `docs/research/2026-12-31/hsr-kits/` | Done when |
|---|---|---|---|---|
| 5 | Bronya | `bronya` | `bronya.md` | as above |
| 6 | Fu Xuan | `fuxuan` | `fuxuan.md` | as above |
| 7 | Rin Tohsaka | `tohsakarin` | `tohsakarin.md` | as above |
| 8 | Jing Yuan | `jingyuan` | `jingyuan.md` | as above |
| 9 | Himeko, Nova form | `himekonova` | `himekonova.md` | as above |
| 10 | Anaxa | `anaxa` | `anaxa.md` | as above |
| 11 | Cyrene | `cyrene` | `cyrene.md` | as above |

### 12. Silver Wolf, second version (Star Rail), `silverwolf999`

- Have: model and clips in the installed game, not exported; weapon not checked; kit no.
- Route: Star Rail import. Sonnet.
- Blocked by: needs an export and a kit plan. Check the internal name first (`silverwolf999` is the likely one). Not running.
- Done when: as above.

### 13. Lancer (Fate, body from Star Rail), `lancer`

- Have: model not yet (re-export); attack clips no (Star Rail has only walking, talking and drawing his weapon); spear no; kit yes (`docs/research/2026-12-31/hsr-kits/lancer.md`).
- Route: Star Rail import, then borrow Dan Heng's spear attacks (retargeting). Sonnet.
- Blocked by: the re-export, and Dan Heng is not in `inbox/hsr_exports/` yet. Not running.
- Done when: as above.

### 14. Jolyne with Stone Free (JoJo), `jolyne`

- Have: model yes (`inbox/Jolyne Definitive Pack-1241-1-0-1743019704/`); clips yes (`inbox/jojo_all_animations/`); weapon none needed, her Stand (fighting spirit beside her) yes; kit yes (`docs/research/2026-12-31/hero-kits/jolyne.md`).
- Route: Storm import, JoJo version. Sonnet.
- Blocked by: Josuke must prove the JoJo route first. Not running.
- Done when: as above.

### 15. DIO with The World (JoJo), `dio`

- Have: model yes (`inbox/jojo_dio/`, use these body files); clips yes (`inbox/jojo_all_animations/`); road roller prop no; kit yes (`docs/research/2026-12-31/hero-kits/dio.md`).
- Route: Storm import, JoJo version. Sonnet.
- Blocked by: Josuke. The road roller still has to be found or made. Not running.
- Done when: as above.

### 16. Raiden Shogun (Genshin Impact), `raiden_shogun`

- Have: model yes (`inbox/raiden_shogun/`, `inbox/genshin_raiden_shogun/`); clips yes, not yet usable; weapon not checked; kit yes (`docs/plans/raiden-shogun-moves.md`).
- Route: Genshin converter, a tool that turns Genshin body movement into bone turns. Its second run needs Opus; the hero import after it is Sonnet.
- Blocked by: the converter. Her body work is on hold in `helper-3`. Not running.
- Done when: as above.

### 17. The 19 wanted Genshin names

Albedo, Alhaitham, Arlecchino, Bennett, Candace, Cyno, Furina, Klee, Mavuika, Nahida, Navia, Neuvillette, Skirk, Tartaglia, Xiao, Varka, Yae Miko, Zhongli, Anastasya.

- Have: nothing exported, kit plans for all 19 are written in `docs/research/2026-12-31/genshin-kits/` (22:35). The game is installed.
- Route: Genshin converter, then one import each. Sonnet.
- Blocked by: the converter above, and a list of which names are in the game (about 85 minutes of running; Haiku can do it and it can start now). Not running.
- Done when: as above, per hero.

### 18 to 21. Jujutsu Kaisen

None has clips, so all are hand work with borrowed clips (Sonnet). Model facts: `docs/pipeline/jjk-import.md`. None is running.

| No. | Hero | Id | Model | Weapon | Kit plan in `docs/research/2026-12-31/hero-kits/` | Blocked by | Done when |
|---|---|---|---|---|---|---|---|
| 18 | Gojo | `gojo` | yes, converts (`inbox/jjk_gojo/`); hair, face and eye textures missing | none | `gojo.md` | needs a bone map (table matching bone names) | as above |
| 19 | Yuji | `yuji` | yes, not looked at | none | `yuji.md` | show the owner pictures first | as above |
| 20 | Sukuna | `sukuna` | yes, not looked at | none | `sukuna.md` | show the owner pictures first | as above |
| 21 | Toji | `toji` | yes, not looked at | maybe three, not checked | `toji.md` | model and weapons not looked at | as above |

### 22. La Signora (Genshin Impact), `lasignora`

- Have: model yes (`inbox/lasignora/`); clips no; weapon not checked; kit yes (`docs/plans/la-signora-moves.md`).
- Route: hand work. Sonnet, borrowed clips only.
- Blocked by: on hold in the roster. Not running.
- Done when: as above.

### 23. Kurama (Naruto), `kurama`

- Have: model yes, already in the game; clips no; kit yes (`content/characters/kurama.tres`, `docs/plans/kurama-moves.md`).
- Route: hand work. Opus, only if the owner lifts the hold on hand-made moves; a giant fox has no obvious clips to borrow.
- Blocked by: on hold. Not running.
- Done when: as above.

### 24 to 26. Endou, Gouenji, Berserker

None has clips. All three now have a kit plan (a hero's moves and numbers, first guesses): `docs/research/2026-12-31/hero-kits/endou.md`, `gouenji.md`, `berserker.md`. Route: hand work, Sonnet. None is running.

| No. | Hero | Id | Model | Weapon | Blocked by | Done when |
|---|---|---|---|---|---|---|
| 24 | Endou (Inazuma Eleven) | `endou` | yes, 28 bones (`inbox/endou/`) | none | no clips; texture file names differ in capitals | as above |
| 25 | Gouenji (Inazuma Eleven) | `gouenji` | yes, 35 bones, must be shrunk (`inbox/Gouenji/`) | none | no clips | as above |
| 26 | Berserker (Fate) | `berserker` | yes, 234 bones (`inbox/berserker/`) | not checked | no clips; source game of the file not noted | as above |

### 27. Sasuke (Naruto Storm), `sasuke`

- Have: model no (the pack has no body file); clips partly (punch chains); weapon not checked; kit no.
- Route: Storm import, once a body exists. Sonnet.
- Blocked by: no body. See question 1. Not running.
- Done when: as above.

### 28. Muramasa (Fate/Grand Order), `muramasa`

- Have: model poor (loose flat pieces like a paper doll, `inbox/muramasa/`); clips no; weapon not checked; kit no.
- Route: hand work, Opus.
- Blocked by: no usable model. See question 2. Not running.
- Done when: as above.

### Wanted and already playable (not in the build order)

Welt, Archer, Saber, Mydei, Phainon, Gilgamesh, Acheron, Kafka, Himeko, Madara, Jotaro, Shirou, Kiana, Raiden Mei. Kiana and Raiden Mei still have mostly stand-in moves; giving them real borrowed clips is waiting work, stopped by the owner earlier.

## Group 2: "yeah sure"

Start only after group 1. Same order rule.

| Hero | Route | What blocks it |
|---|---|---|
| Blade | Star Rail import (`ren`, exported with clips) | owner's order; kit plan written: `hsr-kits/ren.md` (22:38) |
| Blade, second version | Star Rail import (`mortenaxblade`) | not exported, no kit |
| Black Swan | Star Rail import (`blackswan`) | not exported, no kit |
| Feixiao | Star Rail import (`feixiao`) | not exported, no kit |
| Giorno | Storm import, JoJo version | Josuke test; no kit |
| Joseph (young) | Storm import, JoJo version | Josuke test; no kit |
| Diluc, Durin, Eula, Hu Tao, Kazuha, Kaveh, Lisa, Sethos, Thoma, Mitya, Nicole (11 Genshin names) | Genshin converter | converter and name list; no kits |
| Megumi | hand work | no clips, model not looked at, no kit |
| Tsunade, Kakashi (teen), Obito (teen) | Storm import | no body in the pack; a mod pack online is not downloaded |
| Hanabi | Storm import | no body and no clips |
| Durga | none yet | no model (only a saved web page) |
| Hiroto | none yet | no model (empty folder) |

Already playable and marked "yeah sure", so no new polish before the wanted ones: Alice, Mash, Gintoki, Sonic, Kenshiro.

## Group 3: not wanted or dropped

Kushina (the owner: "skip her, she's not a big/fan-favorite anyways"), Iruka, Rin (Naruto), Tobirama, Hiruzen, Kurenai, Danzo, Konohamaru.

## Questions for the owner

Each picture goes in `F:\Projects\gameboy\reports\morning\2026-12-31\hero_questions\`. None of the pictures has been made yet.

1. **Sasuke has no body in the pack; will you download the free mod pack found online?** My pick: yes. Picture: the pack's preview of his body, `sasuke_mod.png`.
2. **Muramasa's model is loose flat pieces; do we skip him until a better model turns up?** My pick: skip. Picture: the current model from the front and side, `muramasa.png`.
3. **There are three Jolyne downloads; which body do we use?** My pick: the Jolyne Definitive Pack, which the queue already names. Picture: the three side by side, `jolyne_bodies.png`.
4. **There is a Gojo model and a separate manga-outfit download; which is his normal look?** My pick: the one that already converts, with the other as a skin. Picture: both side by side, `gojo_bodies.png`.
5. **Are these the Yuji and Sukuna you want?** Yuji's may be from the later story, and Sukuna's is labelled "Gojo Vessel". My pick: use them if the pictures look right. Pictures: `yuji.png` and `sukuna.png`.
6. **Lancer: do Cu Chulainn's model and animations show at https://katboi01.github.io/FateViewer/ , and do you own the game Fate/Extella Link?** My pick: do not wait; use the Star Rail body with Dan Heng's spear attacks. Picture if it shows: `lancer_fateviewer.png` beside the Star Rail body, `lancer_hsr.png`.

## What disagrees

| About | One place says | Another says |
|---|---|---|
| Alice | `docs/roster.md` marks her "yeah sure", and `docs/queue.md` holds new polish for such heroes | Both the roster's intro and the queue list her as one of the four polish heroes |
| Kurama | `docs/roster.md`: no moves yet, stitching | `docs/research/2026-12-31/hero-kits/README.md`: a kit and numbers already exist (the roster means no animations) |
| Fu Xuan | `docs/roster.md`: no known problem | `docs/research/2026-12-31/hsr-kits/README.md`: two battle rules are missing |
| Silver Wolf | `docs/queue.md`: the row for her kit and data is "LOCKED" | The same queue has her running, and the kit plan says "ready to import" |
| Minato and Hashirama | `docs/queue.md` hero table: the Storm row is running in `helper-12` and `helper-13` | The queue's Running table shows only Shisui in `helper-12` |
| Star Rail order | `docs/queue.md`: Bronya, Jing Yuan, Fu Xuan | `hsr-kits/README.md`: Bronya, Fu Xuan, Rin (used here); `docs/roster.md` puts Fu Xuan first |
| Eight Star Rail heroes | `docs/roster.md`: ready-made, one command each | Their export folders had no animation files when this was written |
