# Kit plans for the wanted heroes from outside Star Rail

> **Read this first.** Eight plans below; Kurama, Raiden Shogun and La Signora already had one, so they got no new one.
> All numbers are first guesses, and nobody has watched any of the animations.
> Minato and Hashirama already have written data in a helper's work folder; their plans only carry it over.

A **kit** is a hero's set of moves and numbers. One file per hero, in the same shape as `../hsr-kits/`.

## The eight, easiest to build first

A **Stand** is a JoJo character's fighting spirit that appears beside them. A **clip** is one named animation.

| Order | Hero | Role | Why it sits here |
|---|---|---|---|
| 1 | [Minato](minato_edo.md) | fastest hero | Kit data, model and clips are ready; only small number changes. |
| 2 | [Hashirama](hashirama.md) | wall and healer | Same, but he has no technique or ultimate clips of his own. |
| 3 | [Jolyne](jolyne.md) | ties enemies up | Has her own clips and Stand; waits for the Josuke test (our first JoJo import). |
| 4 | [DIO](dio.md) | damage and time stop | Same route, but his body must come from a second download and he needs a road roller. |
| 5 | [Gojo](gojo.md) | group damage | The model already converts, but every move must be borrowed or hand-made. |
| 6 | [Yuji](yuji.md) | sturdy brawler | Model not looked at; punches and kicks are easy to borrow. |
| 7 | [Sukuna](sukuna.md) | cuts and burns | Model not looked at; needs heavy slash, fire and shrine effects. |
| 8 | [Toji](toji.md) | single-target killer | Model not looked at, and he may need three weapon models. |

## Already had a kit (not rewritten)

| Hero | Where the kit is |
|---|---|
| Kurama | `docs/plans/kurama-moves.md`; his numbers are already in `content/characters/kurama.tres`. The roster's "no moves yet" means no animations. |
| Raiden Shogun | `docs/plans/raiden-shogun-moves.md` |
| La Signora | `docs/plans/la-signora-moves.md` |

## The same for all eight

- **Costs:** basic earns 1 skill point (a squad-shared pool) and gives 22 energy (the hero's ultimate bar); light and heavy cost 1 point and give 29. The ultimate gives 5 back.
- **Back row** (heroes waiting behind the fighters): they use a normal move from their own four. No new special back-row move is planned.
- **Support place** (the separate slot that boosts the whole squad): only Minato and Hashirama have a move for it, the one their helper already wrote. It did not truly fit any of the other six.
- **No caps** (owner): statuses that pile up (slows, bleeds, burns, defense cuts, boosts) get `max_stacks = 99`, because the game has no "unlimited" setting. Stuns and shields don't pile.
- **Follow-ups** (free hits that fire by themselves): none of these plans needs one. If one is added later, it needs a trigger, fires straight after it, has no once-per-turn limit and can't trigger itself.
- **Missing rules** are listed at the bottom of each plan under "Needs a new rule", each with a stand-in that works today. So every hero can be built without new code.
- **Weapon and signature move** (the extra move a weapon gives): add them when the hero joins the run (the roguelike mode). Minato's and Hashirama's are already written.
