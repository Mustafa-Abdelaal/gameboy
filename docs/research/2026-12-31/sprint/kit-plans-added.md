# Kit plans added in the sprint

> **Read this first.** Every hero you marked "want" already had a kit plan, so these eleven are for "yeah sure" heroes that had none.
> All numbers are first guesses matched to heroes of the same role; source facts are from memory and were not looked up tonight.
> Next step: when a "yeah sure" hero's turn comes, build from its plan below.

A **kit** is a hero's four moves (basic, light, heavy, ultimate) and their numbers. All files are new, in `docs/research/2026-12-31/hero-kits/`. No existing file was changed.

## The eleven new plans, roughly easiest to build first

| Hero | From | File | Role | Rules it waits for (a stand-in is written for each) |
|---|---|---|---|---|
| Black Swan | Honkai: Star Rail | `blackswan.md` | damage over time on everyone | "takes more damage", hit neighbours |
| Feixiao | Honkai: Star Rail | `feixiao.md` | one-target killer | follow-up attack, her own counter, "deals more damage" |
| Giorno | JoJo | `giorno.md` | damage plus a heal | cancel an enemy action (stun stands in) |
| Joseph (young) | JoJo | `joseph.md` | trickster with a stun | dodge a hit |
| Megumi | Jujutsu Kaisen | `megumi.md` | summoner, hits the whole line | summon, lasting field |
| Tsunade | Naruto Storm | `tsunade.md` | squad healer who hits hard | summon, heals from her own health |
| Kakashi (teen) | Naruto Storm | `kakashi_teen.md` | fast one-target killer | raise critical hits, dodge |
| Hu Tao | Genshin Impact | `hutao.md` | fire damage, stronger near death | pay health, scales from health, "only if", elements |
| Diluc | Genshin Impact | `diluc.md` | plain fire damage | none that matter (elements only) |
| Kazuha | Genshin Impact | `kazuha.md` | fast support, boosts the squad | lasting field, elements |
| Eula | Genshin Impact | `eula.md` | slow build-up, one enormous hit | her own counter, "takes more damage" |

Nothing that piles up has a cap: each plan says `max_stacks = 99`, the same way the earlier plans do.

## How the list was made

- `docs/roster.md` was read for the marks. `docs/research/2026-12-31/hero-kits/MISSING.md` already says every "want" hero is covered, and the three kit folders agree with it.
- Skipped on purpose: Shirou, Mash, Jotaro, Madara and Alice (the owner designed those), Kushina (dropped), Blade (has `hsr-kits/ren.md`), and Gintoki, Sonic and Kenshiro (they have plans in `docs/plans/`).

## "Yeah sure" heroes that still have no kit plan

- Honkai: Star Rail: none left.
- Naruto Storm: Hanabi, Obito (teen). Neither has a body file yet.
- Genshin Impact: Durin, Kaveh, Lisa, Sethos, Thoma, Mitya, Nicole.
- Others: Durga (Fate/Grand Order) and Hiroto (Inazuma Eleven), both with no model.

## Not checked

- No web pages were read; there was no time. Every "real kit" section is from memory and says so in its own "Not checked" list.
- Class, element and weapon-class names were not matched against the lists in `game/content_types/`; each plan says "use the closest existing".
- Whether many marks of one damage-over-time status add their damage together (Black Swan and Hu Tao rely on it).
- Whether one move can hit an enemy and heal all allies at once (Tsunade's ultimate relies on it).
- Kiana and Raiden Mei (both "want", both with placeholder moves): their plans in `docs/plans/kiana-moves.md` and `docs/plans/raiden-mei-moves.md` were seen by name only, not opened.
