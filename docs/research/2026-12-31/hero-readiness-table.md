# How finished is each hero?

> **Read this first.** 18 heroes can be picked for a run, and none is fully finished.
> The commonest gap: 15 of them show the developer note "Placeholder numbers." on one move's text.
> The roughest six are Kiana, Acheron, Kafka, Raiden Mei, Sonic and Kenshiro.

This comes from reading the project's files on 31 December 2026 (main folder only). Nothing was run or filmed.

## Words used here

- A **clip** is one recorded body movement, such as a sword swing. A hero's **own** clip was taken from their own game or made for them. A **borrowed** clip belongs to another hero, and a **stock** clip comes from a free library anyone can use.
- The **four main moves** are basic attack, light attack, heavy attack and ultimate (the big move).
- A **signature move** is the extra move a hero gets from their own weapon.
- An **assist** is what a hero does from the back row. A **support** skill is what a hero does from the support zone.
- An **icon** is the small face picture.
- **Camera** means written directions for how the view moves during a move. Without them the game uses a standard view.
- **Effects** are the flashes, trails and bursts drawn on top of a move.
- A **skin** is a different look for the same hero.
- A **test** is a small program that checks part of the game still works.

## The table (most finished first)

How to read it: "4 of 4" counts the four main moves. "Voice and sounds" counts recorded sound files: voice lines, then the hero's own move sounds.

| Hero | Moves with own clips | Icon | Voice and sounds | Camera | Text faults | Overall |
|---|---|---|---|---|---|---|
| Welt | 4 of 4 | yes | 13 and 15 | 4 of 4 | 2 | small gaps |
| Archer (being worked on) | 4 of 4 | yes | 14 and 18 | 4 of 4 | 1 | small gaps |
| Mydei | 4 of 4 | yes | 13 and 13 | 4 of 4 | 1 | small gaps |
| Mash | 4 of 4 | yes | 16 and 19 | 4 of 4 | 1 | small gaps |
| Alice | 4 of 4 | yes | 16 and 4 | 4 of 4 | 1 | small gaps |
| Madara (being worked on) | 4 of 4 | yes | 12 and 25 | 4 of 4 | 3 | small gaps |
| Saber | 4 of 4 | yes | 13 and 14 | 3 of 4 | 2 | small gaps |
| Gintoki | 4 of 4 | yes | 14 and none | 4 of 4 | 1 | small gaps |
| Jotaro | 4 of 4 | yes | 11 and 10, voice on the ultimate only | 4 of 4 | 1 | small gaps |
| Shirou | all his moves | yes | 8 and 12 | all attacks | 2 | small gaps |
| Phainon | 4 of 4 | yes | 14 and none | 2 of 4 | 4 | small gaps |
| Gilgamesh | 4 of 4 | yes | 14 and none | 1 of 4 | 4 | small gaps |
| Acheron | 4 of 4 | **missing** | **none** | 1 of 4 | none | rough |
| Kafka | 4 of 4 | **missing** | **none** | 1 of 4 | none | rough |
| Kiana (being worked on) | 4 of 4, very simple ones | yes | 7 and none | 0 of 4 | every move | rough |
| Raiden Mei | 1 of 4 | yes | 12 and none | 0 of 4 | 1 | rough |
| Sonic | 0 of 4 (Shadow's) | yes | 16 and 26, **none plays from his files** | 0 of 4 | 1 | rough |
| Kenshiro | 0 of 4 (Mydei's) | yes | **none** | 0 of 4 | 2 | rough |

True for all 18:

- Each has an asset list (`docs/assets/<hero>.md`, the record of where every downloaded file came from).
- Each is named in at least one test. Acheron and Kafka appear only in one test that checks a list of heroes, so little about them is checked.
- No hero has camera directions for the signature move, the assist or the support skill.
- Pictures on the move buttons exist only for Archer, Mydei, Saber and Welt.
- Skins: Mash has 4. Kiana and Raiden Mei have 3. Mydei and Sonic have 2. Everyone else has 1.

## What is missing, hero by hero

- **Welt:** the light attack text promises bouncing hits that do not happen, and the signature text ends "Placeholder numbers." (and does not mention its slow).
- **Archer:** signature text note. Basic and light attack use the same clip.
- **Mydei:** signature text note.
- **Mash:** signature text note. No clip listed for the assist or support.
- **Alice:** signature text note. No clip listed for the assist or support.
- **Madara:** the signature has the same name as the light attack, its text has the note, and the description says three fire bursts where there are four. No clip listed for the assist or support.
- **Saber:** the basic attack has no camera directions or own effects. Signature text note, and the ultimate text reads like several hits.
- **Gintoki:** no sound files of his own for his moves (they use shared ones). He has no assist or support skill, so he cannot stand in the back row or support zone.
- **Jotaro:** only the ultimate has a spoken line. No clip listed for the assist or support.
- **Shirou:** basic and light attacks have no spoken line. The description says his moves are borrowed, which is out of date. No clip listed for the assist or support.
- **Phainon:** the description and two move texts are developer notes, plus the signature note. No camera directions for basic or light. No move sound files of his own. Effects only on heavy and ultimate.
- **Gilgamesh:** the same text faults as Phainon. Basic and light use one clip. Camera and effects directions on the ultimate only. No move sound files of his own.
- **Acheron:** no icon, no voice, no sounds, no own effects beyond the ultimate. The work list says the project's own hero check also fails her on body parts.
- **Kafka:** the same as Acheron. The signature also reuses the heavy attack's clip (Acheron's does too).
- **Kiana:** every move is labelled placeholder. Her clips are simple ones built by a script. Effects are shared ones. Only the ultimate has a spoken line, and she has no support skill.
- **Raiden Mei:** basic, light, ultimate and signature use stock clips. No camera directions, one shared effect look, no move sounds, and no spoken line on any move. She has no assist or support skill. A half-done set of better moves sits in a helper's folder, not in the game.
- **Sonic:** his four main moves are Shadow's clips (Shadow is one of his skins). His recordings exist but his files do not connect them to anything. No camera directions, no own effects, no assist or support skill.
- **Kenshiro:** all moves are Mydei's clips. No voice, sounds, camera or effects. His description is a developer note.

## Not in the table

- **Being added, hidden from players:** Naruto (The Last) has his own clips and an icon, but no voice, sounds or camera (being worked on). Kurama has a body and some voice lines but no move clips (on hold in the work list).
- **Going away:** Ashbrand, Brann, Dax, Garrow, Liora, Mora, Orrin, Tamsin, Vexa and Zephyra (placeholder heroes, deleted on the branch `work/helper-11`).
- **Not in the main folder yet:** Himeko, Jingliu, Shisui, Minato, Hashirama, Kushina, Iruka, Jiraiya and Mecha-Naruto.

## Ready rows for the work list

The text faults and several sound gaps already have rows in `docs/queue.md`. Do those first and do not add them twice:

- Fixing every text fault: the four text rows (`TX1` to `TX4`).
- Icons for Acheron and Kafka (`SV1`), then their voices and sounds (`SV3` to `SV5`).
- Connecting Sonic's recordings (`SV2`).
- Move sounds for Gilgamesh and Phainon (`SV7`).
- Better moves for Raiden Mei and Kenshiro (`H40`).
- Letting every hero stand in the back row (`R15`, waits for the owner).

New rows:

| Item | Status | Model | Notes |
|---|---|---|---|
| HR1 Connect voice lines that are recorded but unused | READY | Sonnet | Raiden Mei and Kiana: compare the hero's sound list with the skin files and connect what is left. You listen afterwards |
| HR2 Spoken lines on Jotaro's and Shirou's normal moves | READY | Sonnet | Jotaro: basic, light, heavy. Shirou: basic, light. Use lines already cut; if none fits, say so |
| HR3 Own move sounds for Gintoki, Raiden Mei and Kiana | READY | Sonnet | Sounds from the real games only, none made by a script. You listen afterwards |
| HR4 Kenshiro's voice | READY | Sonnet | Japanese recordings are already picked (see `docs/assets/kenshiro.md`) but not in the game. Nobody has listened to them yet |
| HR5 Camera directions for moves on the standard view | READY | Sonnet | Saber basic; Phainon basic and light; Gilgamesh, Acheron and Kafka basic, light and heavy. Reuse existing camera directions; check with small films |
| HR6 Pictures on the move buttons | READY | Haiku | Start with the Star Rail heroes: Phainon, Gilgamesh, Acheron, Kafka. Check what the button shows without one first |

## What the files cannot tell

- Whether any move looks or feels right. That needs a film or playing it.
- Whether a voice line or sound is the right one, loud enough or on time. Several were never listened to.
- Whether a clip really fits the body (feet on the floor, weapon in the hand).
- Whether the camera directions give a good view. "4 of 4" only means they exist.
- What actually plays for an assist or support skill with no clip listed.
- Whether the tests pass today. They were not run.
- "Own clips" comes from the clip names and asset records. Some clips made for a hero may be stitched together from other heroes' movements.
