# Kit plans for the next nine Star Rail heroes

A **kit** is a hero's set of moves and numbers. One file per hero is next to this one, so the person importing a hero can type the data straight in. All numbers are first guesses.

They build on `docs/research/2026-12-31/star-rail-kit-specs.md`, updated for the owner's answers of 31 December. Where the two differ, use these.

## The nine, easiest first

A **follow-up attack** is a free hit that fires by itself after some action. A **summon** is a creature that fights beside the hero. A **counter** is a hero's own points that power something when full.

| Order | Hero | Role | Missing in our rules | Ready to import |
|---|---|---|---|---|
| 1 | [Silver Wolf](silwolf.md) | weakens enemies | adding weaknesses, random effects | yes (already exported) |
| 2 | [Bronya](bronya.md) | support | acting again at once, damage-up status, stronger critical hits | yes |
| 3 | [Fu Xuan](fuxuan.md) | protector | taking allies' damage, always-on extra | yes |
| 4 | [Rin Tohsaka](tohsakarin.md) | area damage | damage-taken status, counter, follow-up | yes |
| 5 | [Jing Yuan](jingyuan.md) | area damage | summon, counter, follow-up | yes |
| 6 | [Himeko, Nova form](himekonova.md) | damage and squad boost | extra ally button, summon, counter, follow-up | yes |
| 7 | [Anaxa](anaxa.md) | damage, strips defense | adding weaknesses, bouncing hits, follow-up | yes |
| 8 | [Cyrene](cyrene.md) | support | summon, counter, firing allies' ultimates | yes, but furthest from her real kit |
| 9 | [Lancer](lancer.md) | fast single-target damage | blocking healing, surviving death | kit taken from Fate/Grand Order (31 December, 22:10); attacks must be borrowed |

"Yes" means the hero can be imported now using the stand-in written in the file.

## The same for all nine

- **Costs:** basic earns 1 skill point (a squad-shared pool) and gives 22 energy (the hero's ultimate bar); light and heavy cost 1 point and give 29.
- **Back row** (heroes waiting behind the fighters): they use a normal move from their own four. No special back-row move is planned (queue row R15, the back-row rule).
- **Support buff** (a permanent squad boost from the separate support place): only the helpers Bronya, Fu Xuan and Cyrene get one. This is my reading of "only support can have special additional moves"; change it if the owner meant otherwise.
- **No caps** (owner): if a status is meant to pile up, don't give it a low limit and don't write one in its text. None of these plans needs a piling status.
- **Follow-ups** fire straight after the action that fills the counter. No limit per turn. A follow-up can't trigger itself, also not through another hero's follow-up. Data: `docs/plans/follow-ups-and-back-row.md`.
- **Weapon and signature move** (the extra move a weapon gives): add them when the hero joins the run (the roguelike mode). Names are in the older spec file.
- **Clips:** Kafka's skin file (`content/skins/kafka_default.tres`) shows the usual pattern: `Skill01` basic, `MazeAttack01` light, `Skill02` heavy, `Skill03` ultimate.

## Where the Star Rail facts come from

The public data set <https://github.com/Mar-7th/StarRailRes> (`index_new/en/`), read on 31 December, at level 10 (basic attacks at level 6). Some heroes have an older and a newer version there; the older one is used. Not checked: whether the exports include the summoned creatures, and whether Lancer's export has attack clips.
