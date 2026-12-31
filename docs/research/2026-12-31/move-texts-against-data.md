# Do the move texts match what the moves really do?

> **Read this first.** This page compares what the game says about each of the 18 run heroes with what the game actually does.
> I found 13 things you would see that are wrong or unfinished; the worst is that the team screen shows the wrong health and attack.
> Next step: give a helper the rows at the bottom, starting with TX1.

Words used here:

- The **data** is the settings files that decide what a move really does.
- A **tooltip** is the small box that appears when you point at a button.
- **Skill points** are the shared pool your heroes spend on stronger moves.
- A **status** is a lasting effect on a unit, such as a slow or a shield.
- A **signature move** is the extra move a hero gets when holding their own weapon.

All move files are in `content/moves/`, and all hero files in `content/characters/`.

The good news: the skill point cost, the energy cost and the "one enemy / all enemies, N hits" line are built from the data, so they cannot be wrong. The problems are in the hand-written sentences and in one screen.

## Things you would see, worst first

| Hero | Move | What the text says | What the data does | File and line | Smallest fix |
|---|---|---|---|---|---|
| Every hero; plainest on Kiana, Mash, Mydei | Team screen, hero panel | "Health" and "Attack" from the hero's own file. Kiana 800 and 1100, Mash health 1300, Mydei health 940 | Battles use the run's own numbers: Kiana 2000 and 300, Mash 1000, Mydei 1000. Each rank above 1 (from merging copies) also adds 30%, which the panel never shows | `game/run_ui/hub_hero_panel.gd:63`; `content/run/run.tres:93`, `94`, `126`, `236`, `389`; `game/run/run_state.gd:648` | Change the screen, not the data. The run numbers are the ones that fight, so show those with the rank bonus |
| Madara | Signature move | It is named "Great Fire Annihilation", the same name as his light attack | The light attack hits all enemies 4 times. The signature hits one enemy 3 times | `madara_signature.tres:15`; `madara_light.tres:18` | Change the text: give the signature its own name |
| Phainon | Hero description | "A filler character made with tools/make_character.sh." | A note for developers, shown to the player | `phainon.tres:22` | Change the text |
| Gilgamesh | Hero description | The same developer note | The same | `gilgamesh.tres:22` | Change the text |
| Phainon, Gilgamesh | Basic and light attack | "Plain 1-hit basic." and "2-hit, second a bit harder." | The hit counts are true, but these are developer notes | `phainon_basic.tres:18`, `phainon_light.tres:19`, `gilgamesh_basic.tres:18`, `gilgamesh_light.tres:19` | Change the text |
| Kiana | Every move and the hero description | "PLACEHOLDER, not designed yet", and move names ending in "(placeholder)" (the tooltip title keeps that ending) | The moves work and deal damage | `kiana.tres:24`; `kiana_basic.tres:14-15`, `kiana_light.tres:15-16`, `kiana_heavy.tres:16-17`, `kiana_ultimate.tres:15-16`, `kiana_assist.tres:15-16` | Change the text to say what each move does now |
| Shirou | Hero description | "His moves are borrowed until his own kit is built." | His own kit is built, including the Trace On change | `shirou.tres:24` | Change the text |
| Kenshiro | Hero description | "His moves are borrowed until his own are built." | A note for developers. His moves have their own names and texts | `kenshiro.tres:22` | Change the text: cut that sentence |
| 15 heroes: Archer, Mydei, Saber, Welt, Alice, Madara, Phainon, Raiden Mei, Gilgamesh, Gintoki, Jotaro, Kenshiro, Mash, Shirou, Sonic | Signature move | Ends with "Placeholder numbers." | The three hits are real | Line 18 of `archer_signature.tres`, `mydei_signature.tres`, `saber_signature.tres`; line 19 of `welt_signature.tres`; line 16 of the `alice`, `madara`, `phainon`, `raiden_mei`, `gilgamesh`, `gintoki`, `jotaro`, `kenshiro`, `mash`, `shirou`, `sonic` signature files | Change the text: cut those two words |
| Welt | Light attack | "Each hit lands on the picked enemy; random-target bounce is not built yet." and "Three bouncing cane hits" | All 3 hits land on the picked enemy. Nothing bounces | `welt_light.tres:21` | Change the text to "Three cane hits on one enemy that slow it." |
| Welt | Signature move | "three heavy cane hits on one enemy" | It also slows the enemy by 30% for 2 turns | `welt_signature.tres:19` (text), `:6` (the slow) | Change the text: mention the slow |
| Madara | Hero description | "three bursts of fire over every enemy" | The light attack burns four times | `madara.tres:22`; `madara_light.tres:19` | Change the text to "four". The move's own text already says four |
| Saber | Ultimate | "Three turning crescents, then a burst of silver shards" | One damage hit on every enemy | `saber_ultimate.tres:20` | Change the text if it reads like four hits to you. The crescents may only be the animation |

## Data that looks odd by itself

Here the text and data agree, or the player does not see it.

| What looks odd | Why it matters | File and line | Who decides |
|---|---|---|---|
| Saber's light attack has 1 hit ("One overhead chop") | Your rule: light attacks hit several times | `saber_light.tres:11`, `:21` | A helper can fix it; the text must change with it |
| Heavy attacks that hit more than once: Archer 3, Mydei 3, Gilgamesh 3, Acheron 3, Kafka 3, Kiana 2, Gintoki 2 | Your rule: a heavy attack is one big hit | `archer_heavy.tres:11`, `mydei_heavy.tres:11`, `gilgamesh_heavy.tres:10`, `acheron_heavy.tres:10`, `kafka_heavy.tres:12`, `kiana_heavy.tres:11`, `gintoki_heavy.tres:10` | You. Some may be on purpose (Gintoki's is a kick and then a punch) |
| Madara's heavy attack has 4 hits | Same rule, but you designed this one | `madara_heavy.tres:10` | You. It matches its text, so I would leave it |
| Jotaro's assist and Mash's support are both named "Stand Behind Me" | Looks like a copied name if you take both | `jotaro_assist.tres:17`, `mash_support.tres:17` | You |
| "Chip Shot" and "Battle Aura" are used as the assist and support names of several heroes | Looks generic | `alice_assist.tres:17`, `alice_support.tres:17`, `phainon_assist.tres:17`, `phainon_support.tres:17`, `gilgamesh_assist.tres:17`, `shirou_assist.tres:17`, `welt_support.tres:17` | A helper, when convenient |
| Three status names end in "(placeholder)" | No screen I checked shows status names, so you should not see it | `content/statuses/welt_gravity_slow.tres:8`, `placeholder_speed_down.tres:8`, `placeholder_speed_up.tres:8` | A helper, when convenient |
| A move file nobody uses: Shirou's "Unbending Strike" | Harmless leftover; `shirou.tres:30-35` does not list it | `shirou_heavy.tres:17` | A helper, when convenient |

I found no ultimate that costs skill points, no attack with zero damage that should deal some, and no status with no length.

## Heroes that came out clean

This is about their texts only. The team screen problem hits every hero from rank 2.

- **Fully clean:** Kafka and Acheron.
- **Clean apart from "Placeholder numbers." on the signature move:** Archer, Raiden Mei, Gintoki, Jotaro, Mash, Sonic, Alice.

(Kafka, Acheron, Archer and Gintoki still appear in the odd-data table for their heavy attacks, and Saber, Jotaro, Mash and Alice for other items there. Mash also has the worst case of the team screen problem.)

## Ready queue rows

| Item | Status | Model | Notes |
|---|---|---|---|
| TX1 Team screen shows the real health and attack | READY | Sonnet | `game/run_ui/hub_hero_panel.gd:63` reads the hero file. Show the numbers `make_combatant` in `game/run/run_state.gd` uses (run row times rank bonus). This is a code change. Done when a test shows panel numbers equal battle numbers at rank 1 and rank 2 |
| TX2 Cut "Placeholder numbers." from 15 signature texts and rename Madara's signature | READY | Sonnet | Text only, so safe for owner-designed heroes. Add the slow to Welt's signature text |
| TX3 Real texts for Kiana, Phainon and Gilgamesh | READY | Sonnet | Text and names only. Write what the data does today; change no numbers |
| TX4 Fix the Shirou, Kenshiro, Welt light, Madara and Saber sentences | READY | Sonnet | Text only. `shirou.tres:24`, `kenshiro.tres:22`, `welt_light.tres:21`, `madara.tres:22`, `saber_ultimate.tres:20` |
| TX5 Make Saber's light attack hit several times | READY | Sonnet | Same total damage split over 2 or 3 hits, new text. Check the animation has that many swings |
| TX6 Should heavy attacks be one hit everywhere? | FOR OWNER | Sonnet | Archer, Mydei, Gilgamesh, Acheron, Kafka, Kiana, Gintoki, and Madara (your design). No change until you say |

## Not checked

- Nothing was run. No game, no tests, no pictures, so I have not seen these texts on screen or checked that long ones fit.
- Whether the animations show the number of hits the text names (for example Saber's crescents, or Kenshiro's "a hundred fists", which is one damage hit and reads as flavour).
- Whether Kenshiro's animations are still borrowed from another hero.
- Weapon descriptions were only skimmed; I did not check each weapon bonus number against its text.
- The gallery screen outside the run may also show the hero file's numbers. I did not confirm what it should show.
- Himeko and Jingliu are not in the main folder, so they were skipped.
