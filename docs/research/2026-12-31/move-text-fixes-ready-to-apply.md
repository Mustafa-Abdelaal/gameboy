# Move text fixes, ready to apply

> **Read this first.** 44 text fixes are ready to paste; no number or move effect changes.
> You are needed for one pick (Madara's signature name) and, whenever you like, the questions under "The text is right to disagree".
> No test quotes any of the old words, so no test should break.

Words used here:

- The **data** is the settings files that decide what a move really does.
- A **field** is one line in a file, such as `description = "..."`.
- A **signature move** is the extra move a hero gets when holding their own weapon.
- A **branch** is a separate copy of the work that has not joined the main folder yet.

How to apply: search for the text in the "Now" column and paste the "New" column between the quote marks. File names are inside `content/`. The number after the colon is the line.

## General fixes (25, apply now)

| File and line | Field | Now | New | Why |
|---|---|---|---|---|
| `characters/phainon.tres:22` | description | "A filler character made with tools/make_character.sh." | "A great sword fighter: a two-hit light, one great overhead slam and a two-hit ultimate on every enemy." | Developer note on screen |
| `characters/gilgamesh.tres:22` | description | "A filler character made with tools/make_character.sh." | "A king who carries the sword Ea: a two-hit light, a three-hit heavy and one great strike on every enemy." | Developer note on screen |
| `characters/kenshiro.tres:22` | description | "The heir of Hokuto Shinken. Bare hands, a quiet voice, and one touch on a hidden point: the fight is over before the enemy knows it. His moves are borrowed until his own are built." | "The heir of Hokuto Shinken. Bare hands, a quiet voice, and one touch on a hidden point: the fight is over before the enemy knows it." | Last sentence is a developer note |
| `characters/naruto_last.tres:22` | description | "Naruto Uzumaki as he is in the film The Last, wrapped in the Nine-Tails' golden chakra. His numbers and move names are stand-ins until the owner writes his kit." | "Naruto Uzumaki as he is in the film The Last, wrapped in the Nine-Tails' golden chakra." | Last sentence is a developer note |
| `moves/phainon_basic.tres:18` | description | "Plain 1-hit basic." | "A single cut on one enemy. Earns 1 skill point." | Developer note |
| `moves/phainon_light.tres:19` | description | "2-hit, second a bit harder." | "Two quick cuts on one enemy, the second harder." | Developer note |
| `moves/phainon_ultimate.tres:18` | description | "2 hits on every enemy." | "Two hits on every enemy." | Same wording as Archer's ultimate |
| `moves/gilgamesh_basic.tres:18` | description | "Plain 1-hit basic." | "A single strike on one enemy. Earns 1 skill point." | Developer note |
| `moves/gilgamesh_light.tres:19` | description | "2-hit, second a bit harder." | "Two quick strikes on one enemy, the second harder." | Developer note |
| `moves/gilgamesh_heavy.tres:18` | description | "3 solid hits." | "Three solid hits on one enemy." | Reads as a note; does not say who is hit |
| `moves/gilgamesh_ultimate.tres:18` | description | "1 hit on every enemy." | "One hit on every enemy." | Reads as a note |
| `moves/archer_signature.tres:18` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note |
| `moves/mydei_signature.tres:18` | description | "Signature: three crushing hits on one enemy. Placeholder numbers." | "Signature: three crushing hits on one enemy." | Developer note |
| `moves/saber_signature.tres:18` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note |
| `moves/phainon_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note |
| `moves/raiden_mei_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note |
| `moves/gilgamesh_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note |
| `moves/gintoki_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note |
| `moves/kenshiro_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note |
| `moves/sonic_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note |
| `moves/welt_signature.tres:19` | description | "Signature: three heavy cane hits on one enemy. Placeholder numbers." | "Signature: three heavy cane hits on one enemy that slow it." | Developer note; the move also slows (speed down 30%) |
| `moves/welt_light.tres:21` | description | "Three bouncing cane hits that slow the enemy. Each hit lands on the picked enemy; random-target bounce is not built yet." | "Three cane hits on one enemy that slow it." | Developer note; nothing bounces |
| `moves/time_eater_swipe.tres:14` | display_name | "Chrono Swipe (placeholder)" | "Chrono Swipe" | Enemy move names show in the banner during a fight |
| `moves/time_eater_lash.tres:15` | display_name | "Time Lash (placeholder)" | "Time Lash" | Same |
| `moves/time_eater_stop.tres:14` | display_name | "Stopped Clock (placeholder)" | "Stopped Clock" | Same; also shows in the boss warning |

## The owner's own heroes (8, text only)

| File and line | Field | Now | New | Why | Note |
|---|---|---|---|---|---|
| `characters/shirou.tres:24` | description | "Emiya Shirou in his school uniform. His moves are borrowed until his own kit is built." | "Emiya Shirou in his school uniform. Trace On switches him to traced weapons: the twin blades, the Rho Aias shield and Unlimited Blade Works." | His kit is built | owner's design: text only, kit untouched |
| `moves/shirou_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note | owner's design: text only, kit untouched |
| `characters/mash.tres:25` | description | "A shield bearer who takes the hits and keeps the squad behind her safe." | "A shield bearer who shields the squad and keeps those behind her safe." | No move of hers makes enemies hit her | owner's design: text only, kit untouched |
| `moves/mash_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note | owner's design: text only, kit untouched |
| `moves/jotaro_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note | owner's design: text only, kit untouched |
| `characters/madara.tres:22` | description | "An Uchiha with a war fan: an effortless sweep, three bursts of fire over every enemy, a four-armed ember guardian and two falling meteors." | "An Uchiha with a war fan: an effortless sweep, four bursts of fire over every enemy, a four-armed ember guardian and two falling meteors." | The light attack hits four times | owner's design: text only, kit untouched |
| `moves/madara_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note | owner's design: text only, kit untouched |
| `moves/alice_signature.tres:16` | description | "Signature: three heavy hits on one enemy. Placeholder numbers." | "Signature: three heavy hits on one enemy." | Developer note | owner's design: text only, kit untouched |

### Madara's signature name (for the owner to pick)

`moves/madara_signature.tres:15`, `display_name = "Great Fire Annihilation"`, is the same name as his light attack. It hits one enemy three times. All three ideas are Naruto techniques Madara uses; the name adds no new effect.

1. "Limbo: Border Jail" (his unseen shadow copy that strikes people)
2. "Great Fireball" (the Uchiha clan's best-known fire technique)
3. "Deep Forest Emergence" (the wood technique he raises on the battlefield)

**For the owner to pick.** Until then the old name stays.

## Kiana (11, apply after the placeholder-removal branch joins)

That branch (`work/helper-11`) takes out the placeholder heroes. These lines are read from its copy. Today it changes only Kiana's pistol in her look file, so her move and hero lines are the same as in the main folder. Her planned kit (`docs/plans/kiana-moves.md`) is not built, so these names and texts describe what she does **today**.

| File and line | Field | Now | New | Why |
|---|---|---|---|---|
| `characters/kiana.tres:24` | description | "Placeholder stats and moves: not designed yet." | "A girl with a pistol and a great sword: a five-hit light, a two-hit heavy that speeds her up and a ten-hit ultimate on one enemy." | Developer note |
| `moves/kiana_basic.tres:14` | display_name | "Basic (placeholder)" | "Sword Cut" | Developer note |
| `moves/kiana_basic.tres:15` | description | "PLACEHOLDER, not designed yet." | "A single strike on one enemy. Earns 1 skill point." | Developer note |
| `moves/kiana_light.tres:15` | display_name | "Light (placeholder)" | "Pistol Flurry" | Developer note |
| `moves/kiana_light.tres:16` | description | "PLACEHOLDER, not designed yet." | "Five quick shots at one enemy." | Developer note |
| `moves/kiana_heavy.tres:16` | display_name | "Heavy (placeholder)" | "Double Shot" | Developer note |
| `moves/kiana_heavy.tres:17` | description | "PLACEHOLDER, not designed yet. PLACEHOLDER status: also speeds up the user." | "Two shots at one enemy, then Kiana speeds up." | Developer note |
| `moves/kiana_ultimate.tres:15` | display_name | "Ultimate (placeholder)" | "All Out" | Developer note |
| `moves/kiana_ultimate.tres:16` | description | "PLACEHOLDER, not designed yet." | "Ten hits on one enemy." | Developer note |
| `moves/kiana_assist.tres:15` | display_name | "Assist (placeholder)" | "Cover Cut" | Developer note |
| `moves/kiana_assist.tres:16` | description | "PLACEHOLDER, not designed yet: a small hit on the enemy the squad attacked last." | "A small hit on one enemy." | Developer note; same words as other assists |

## The text is right to disagree; the data needs the owner's answer

Do not change these in text. Each text matches its data; the data may be what is wrong.

| What | Question | Where |
|---|---|---|
| Heavy attacks with more than one hit: Archer 3, Mydei 3, Gilgamesh 3, Acheron 3, Kafka 3, Kiana 2, Gintoki 2 (a kick, then a punch) | Your rule is one big hit. Make them one hit? | the `_heavy` file of each hero in `content/moves/` |
| Madara's heavy attack has 4 hits (your design) | Keep it? My pick: keep | `moves/madara_heavy.tres` |
| Saber's light attack has 1 hit | Your rule is that a light attack hits several times. Split it? | `moves/saber_light.tres` |
| Mash: nothing makes enemies attack her | Should a move draw enemy attacks? An unused effect for it already exists. If yes, keep "takes the hits" and skip that row above | `statuses/mash_taunt.tres` |

## Seen and left alone

- Enemy move descriptions that start "PLACEHOLDER enemy move": no screen shows them.
- Status names ending "(placeholder)" (the names of lasting effects, such as Welt's slow): no screen shows them; the short word that pops up over a unit is clean.
- Test battle names such as "Five enemies (HUD stress test)" and the animation workshop's "placeholder capsule" line: tools for building the game, not for the player.
- The ten heroes the other branch deletes (including Vexa's "filler" description), and Himeko and Jingliu (not in the main folder yet).
- Saber's ultimate ("Three turning crescents...") and Kenshiro's ("A hundred fists...") are one hit each. The words describe the picture, not a hit count.

## Found beyond the first comparison page

Seven: Naruto's description, the three Time Eater move names, Gilgamesh's heavy and ultimate, and Phainon's ultimate. Mash's "takes the hits" is also new.

## Tests

None of the files under `tests/` quote any of the old texts, so there are no expected texts to update. I searched for the old words; I did not run the tests. One code comment, `tests/unit/combat/test_welt_slow.gd:2`, still calls Welt's light attack "bouncing"; it cannot fail.

## Row for the work list

| Item | Status | Model | Notes |
|---|---|---|---|
| TX7 apply the prepared text fixes | READY | Sonnet | `docs/research/2026-12-31/move-text-fixes-ready-to-apply.md`. Text only. Apply the 25 general and 8 owner-hero rows now, Kiana's 11 after `work/helper-11` joins. Leave Madara's signature name until the owner picks. Replaces the text parts of TX2 to TX4 |
