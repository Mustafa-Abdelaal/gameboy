# Hero data audit (31 December 2026, 23:52)

> **Read this first.** A script read every hero file in `content/` (text only, no Godot) and checked each hero's numbers, moves, looks and sounds against the lists the run uses.
> **Verdict:** nothing points at a missing file and there are no duplicate ids, but Kiana's numbers are broken (attack 1100 against 150 for everyone else), three heroes have stats written in two places that disagree, and the 10 old stand-in heroes are all still on disk.
> **Next step:** fix Kiana's attack and decide which of the two copies of each hero's stats is the real one (problems 1 and 2). Both are small text edits.

Words used: a **`.tres` file** is a Godot text file holding data. A **skin** is a hero's look (its file also lists which animation, sound and voice each move plays). A **timeline** is the written script of one move: when the camera cuts, when effects and sounds fire. A **status** is a lasting effect such as "slowed". A **multiplier** is how many times the hero's attack a move deals (1.5 = 150%). "Real heroes" below means the 19 that are not marked `pending_roster = true` (that flag is how a hero is hidden from the run and the menus).

How to rerun: `python3 -I /tmp/claude-1000/s/814705318188/scratchpad/sprint/hero-data-audit/audit.py > out.md` (about 5 seconds, reads only `content/`; it checks that files named under `assets/` exist but opens none). The scratch folder can be wiped by a reboot, so copy the script into `tools/` if it should be kept.

## Ranked problems

### 1. Kiana's attack is 1100; the middle value of the other real heroes is 150
- Where: `content/characters/kiana.tres:26` `attack = 1100` (and line 25 `max_hp = 800`). Her moves are also still named "Basic (placeholder)", "Light (placeholder)", "Heavy (placeholder)", "Ultimate (placeholder)" in `content/moves/kiana_basic.tres`, `kiana_light.tres`, `kiana_heavy.tres`, `kiana_ultimate.tres`, and her heavy uses the stand-in status `placeholder_speed_up` (`content/moves/kiana_heavy.tres:22`).
- Why it matters: in any battle that reads the hero file (the test battle, the collection screen) she hits about seven times harder than anyone else. It looks like a leftover test value. The run's shop row gives her different numbers again (see problem 2), so which one the player meets depends on the mode.
- Fix: set attack to about 150 and health to about 900, or confirm she is meant to be the one expensive hero (she is the only one with price 3 and rarity 3 in the run). Give the four moves real names. Size: small. Needs Godot: only the content check.

### 2. Four numbers are written twice and the two copies disagree
The run's shop list (`content/run/run.tres`) keeps its own copy of each hero's health, attack, defense and speed next to the price. For three heroes the copy differs from the hero's own file:
- Kiana: `content/run/run.tres:95` `max_hp = 2000` and `:96` `attack = 300`, against 800 and 1100 in `content/characters/kiana.tres:25-26`.
- Mash: `content/run/run.tres:238` `max_hp = 1000`, against 1300 in `content/characters/mash.tres:26`. She is the shielder, so the run quietly removes her extra health.
- Mydei: `content/run/run.tres:128` `max_hp = 1000`, against 940 in `content/characters/mydei.tres:24` (the roster says a "takes too much damage" fix is under way; it may have landed in only one place).
- Why it matters: a balance change made in one file silently does nothing in the other mode. Not checked: which copy the run code actually reads (that needs `game/run/`).
- Fix: make the pairs equal now (small). Better: a check in `tools/validate_content.gd` that the two copies match, or remove the copy from the run rows (medium, needs Godot tests).

### 3. All 10 stand-in heroes are still on disk
- Where: `content/characters/` `ashbrand`, `brann`, `dax`, `garrow`, `liora`, `mora`, `orrin`, `tamsin`, `vexa`, `zephyra` (`.tres`), each with four moves in `content/moves/<name>_basic|light|heavy|ultimate.tres`, skins in `content/skins/` (`ashbrand_default`, `ashbrand_soot`, `liora_default`, `liora_dawn`, and one `_default` each for the rest; `garrow`, `orrin`, `vexa`, `zephyra` have no 3D model at all), and animation lists in `content/animation_map/` for all ten (`ashbrand`, `brann`, `dax`, `garrow`, `liora`, `mora`, `orrin`, `tamsin`, `vexa`, `zephyra`).
- All are `pending_roster = true`, so none is in the run's lists, the shop rows or the starting roster. The player should not meet them in the run.
- A helper is removing them now, so this is the list as seen at 23:50. Fix: finish the removal; also remove them from any test that loads them (not checked). Size: medium. Needs Godot: yes (tests and the content check).
- Stand-in statuses used by real heroes: `content/moves/welt_light.tres:27` uses `placeholder_speed_down` although `content/statuses/welt_gravity_slow.tres` exists; `content/moves/kiana_heavy.tres:22` uses `placeholder_speed_up`. Ten `content/statuses/placeholder_*.tres` files exist. Fix for Welt: point the move at `welt_gravity_slow.tres` if that is his real slow (small, check the numbers match first).

### 4. Heroes the player can pick that are missing sounds, voice, timelines or pictures
"Missing" here is read from the hero's default skin file and the per-hero files. Full detail is in the third table at the end.
- **Himeko, Kafka, Acheron** (`content/skins/himeko_default.tres`, `kafka_default.tres`, `acheron_default.tres`): no portrait picture, no voice, no move sounds, no hurt sound, no sounds or subtitles file, no move icons. Kafka and Acheron have a timeline for the ultimate only; Himeko has none.
- **Kenshiro, Sonic, Raiden Mei** (`content/skins/kenshiro_default.tres`, `sonic_default.tres`, `raiden_mei_default.tres`): no timelines, no move voice, no move sounds, no hurt sound. Kenshiro also has no sounds or subtitles file.
- **Kiana** (default skin `content/skins/kiana_black_dress.tres`): no timelines, no move sounds, no hurt sound.
- **Gilgamesh**: ultimate timeline only, no move sounds. **Phainon**: timelines for heavy and ultimate only. **Saber**: no basic timeline. **Shirou**: timeline for the basic only.
- **Hero icon**: only Kiana has one (`content/characters/kiana.tres:37`). The other 18 real heroes have no `icon` line; the menus fall back to the skin's portrait, which Himeko, Kafka and Acheron also lack.
- **Move icons**: only Welt, Archer, Saber and Mydei have all four; Shirou has light and ultimate.
- Why it matters: silent moves and moves with no camera are what makes a hero feel unfinished in the demo. Fix: per hero, medium each; sounds and timelines need Godot to check.

### 5. Saber's light attack is one hit
- Where: `content/moves/saber_light.tres:27` (the `effects` line; its damage effect has `hits = 1`), "Behold, the King of Knights".
- The owner's practice is that light attacks are several hits and the heavy is one. Saber is the only real hero whose light is a single hit. Fix: split it into 2 or 3 hits with `hits` or `hit_weights` and match the hit times in her timeline. Size: small in data, medium with the animation. Needs Godot: yes.
- The other way round, 8 heavies have more than one hit: Acheron 3, Archer 3, Gilgamesh 3, Kafka 3, Mydei 3, Madara 4, Gintoki 2, Kiana 2 (`content/moves/<hero>_heavy.tres`). Most copy the source game, so they read as allowed exceptions. Listed only so it is a choice.

### 6. Numbers far from the rest
- Madara's light: total multiplier 0.90 against a middle value of 1.56 (42% lower), with no status to make up for it (`content/moves/madara_light.tres:25`). Either raise it or it is meant to hit several enemies (not checked which targets it hits).
- Kiana's heavy: 0.80 against 1.68 (`content/moves/kiana_heavy.tres:22`); it also gives a speed-up, and with attack 1100 it is still the hardest hit in the game.
- Mash: health 1300 (+44%) and defense 100 (+82%) (`content/characters/mash.tres:26` and `:28`). Explained by her kit: she is the shielder. Her heavy and ultimate do no damage (shields), also by design.
- Shirou: `content/characters/shirou.tres` has no `light` and no `ultimate` line, only `changed_light` and `changed_ultimate` (lines 33 and 35), and his heavy is the "Trace On" change with no damage. This matches his kit (he must change first), but it means a fresh Shirou has two empty buttons. `content/moves/shirou_heavy.tres` is no longer used by any file. Not checked: whether the on-screen buttons show this clearly.
- No hero's speed, energy, skill-point cost or energy gain is more than 40% from the rest.

### 7. Leftover move files nothing points at
`content/moves/aml_minion02_light.tres`, `aml_minion02_ultimate.tres`, `aml_minion03_light.tres`, `aml_minion03_ultimate.tres`, `flame_reaver_ultimate.tres`, `shirou_heavy.tres`. No other `.tres` under `content/` names them. Fix: move to `trash/` with `tools/cleanup.sh` after checking no test or script loads them by path (not checked). Size: small.

### 8. The lists and the roster page
- The run's roster, the run's shop rows, the run's signature weapons and the starting roster in `content/meta/meta.tres` all hold the same 19 heroes. No disagreement, no hero listed twice, no row for a missing file.
- Every price is 1 except Kiana (3). If prices are meant to differ by hero, they don't yet (`content/run/run.tres`, the `price =` lines 94 to 292).
- Against `docs/roster.md` "In the game already" (22 heroes): Naruto (The Last) and Kurama have hero files but are hidden (`pending_roster = true` in `content/characters/naruto_last.tres:20` and `kurama.tres:23`), so they are not in the run. The roster says Naruto "plays his own moves", so he may be ready to be listed. Gilgamesh, Gintoki and the rest match.
- Body files exist for heroes with no hero file yet: `content/body_profiles/` `raiden_shogun`, `lasignora`, `star_platinum`, `kianahi`, `kianahi2`, `raidenmei2`, `raiden_mei_acheron` (skins or planned heroes; fine, listed for completeness).

### Checked and clean
- Every file path named by a hero, move, skin, status, enemy, encounter, weapon, the run and the meta list exists on disk.
- No duplicate ids in heroes, moves, skins, statuses, enemies or weapons; every hero's id equals its file name; every move sits in the slot its `kind` says.

## Not checked
- Whether the run reads a hero's stats from the shop row or the hero file (code under `game/run/`).
- Sound and voice names: that each name used in a skin exists in `content/audio/sounds/<hero>.tres`.
- Animation names: that each clip a skin names exists in its model. Timeline contents (hit times against damage hits).
- Enemies, encounters, weapons and upgrades beyond "does the file it names exist".
- Skins other than each hero's default one. Tests and scripts that load stand-in heroes by path.
- Nothing was run in Godot; `tools/validate_content.gd` was not read or run.

# Raw script output

## Problems found by the script (severity 1 = breaks or misleads, 4 = just check)

- [1] `content/characters/shirou.tres` hero `shirou` has no light move
- [1] `content/characters/shirou.tres` hero `shirou` has no ultimate move
- [1] `content/run/run.tres:128` `mydei` max_hp is 1000 in the run's shop row but 940 in content/characters/mydei.tres:24 (two copies of one number)
- [1] `content/run/run.tres:238` `mash` max_hp is 1000 in the run's shop row but 1300 in content/characters/mash.tres:26 (two copies of one number)
- [1] `content/run/run.tres:95` `kiana` max_hp is 2000 in the run's shop row but 800 in content/characters/kiana.tres:25 (two copies of one number)
- [1] `content/run/run.tres:96` `kiana` attack is 300 in the run's shop row but 1100 in content/characters/kiana.tres:26 (two copies of one number)
- [2] `content/characters/ashbrand.tres` stand-in hero `ashbrand` ("Kael Ashbrand") still has a file; moves: content/moves/ashbrand_basic.tres, content/moves/ashbrand_heavy.tres, content/moves/ashbrand_light.tres, content/moves/ashbrand_ultimate.tres
- [2] `content/characters/brann.tres` stand-in hero `brann` ("Brann Oakhollow") still has a file; moves: content/moves/brann_basic.tres, content/moves/brann_heavy.tres, content/moves/brann_light.tres, content/moves/brann_ultimate.tres
- [2] `content/characters/dax.tres` stand-in hero `dax` ("Dax Ravel") still has a file; moves: content/moves/dax_basic.tres, content/moves/dax_heavy.tres, content/moves/dax_light.tres, content/moves/dax_ultimate.tres
- [2] `content/characters/garrow.tres` stand-in hero `garrow` ("Garrow Thane") still has a file; moves: content/moves/garrow_basic.tres, content/moves/garrow_heavy.tres, content/moves/garrow_light.tres, content/moves/garrow_ultimate.tres
- [2] `content/characters/liora.tres` stand-in hero `liora` ("Liora Fen") still has a file; moves: content/moves/liora_basic.tres, content/moves/liora_heavy.tres, content/moves/liora_light.tres, content/moves/liora_ultimate.tres
- [2] `content/characters/mora.tres` stand-in hero `mora` ("Mora Thistle") still has a file; moves: content/moves/mora_basic.tres, content/moves/mora_heavy.tres, content/moves/mora_light.tres, content/moves/mora_ultimate.tres
- [2] `content/characters/orrin.tres` stand-in hero `orrin` ("Orrin Vale") still has a file; moves: content/moves/orrin_basic.tres, content/moves/orrin_heavy.tres, content/moves/orrin_light.tres, content/moves/orrin_ultimate.tres
- [2] `content/characters/tamsin.tres` stand-in hero `tamsin` ("Tamsin Vale") still has a file; moves: content/moves/tamsin_basic.tres, content/moves/tamsin_heavy.tres, content/moves/tamsin_light.tres, content/moves/tamsin_ultimate.tres
- [2] `content/characters/vexa.tres` stand-in hero `vexa` ("Vexa Ro") still has a file; moves: content/moves/vexa_basic.tres, content/moves/vexa_heavy.tres, content/moves/vexa_light.tres, content/moves/vexa_ultimate.tres
- [2] `content/characters/zephyra.tres` stand-in hero `zephyra` ("Zephyra Quill") still has a file; moves: content/moves/zephyra_basic.tres, content/moves/zephyra_heavy.tres, content/moves/zephyra_light.tres, content/moves/zephyra_ultimate.tres
- [2] `content/moves/saber_light.tres:27` `saber` light attack "Behold, the King of Knights" is one hit (owner's practice: lights are multi-hit)
- [2] `content/skins/acheron_default.tres` `acheron` is missing: portrait picture; timelines (has U of BLHU); move voice lines; move sounds (swing and hit); hurt sound; hero icon; move icons for basic/light/heavy/ultimate; content/audio/sounds/acheron.tres; content/audio/subtitles/acheron.tres
- [2] `content/skins/alice_default.tres` `alice` is missing: hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/archer_default.tres` `archer` is missing: hero icon
- [2] `content/skins/gilgamesh_default.tres` `gilgamesh` is missing: timelines (has U of BLHU); move sounds (swing and hit); hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/gintoki_default.tres` `gintoki` is missing: hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/himeko_default.tres` `himeko` is missing: portrait picture; timelines (has - of BLHU); move voice lines; move sounds (swing and hit); hurt sound; hero icon; move icons for basic/light/heavy/ultimate; content/audio/sounds/himeko.tres; content/audio/subtitles/himeko.tres
- [2] `content/skins/jotaro_default.tres` `jotaro` is missing: hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/kafka_default.tres` `kafka` is missing: portrait picture; timelines (has U of BLHU); move voice lines; move sounds (swing and hit); hurt sound; hero icon; move icons for basic/light/heavy/ultimate; content/audio/sounds/kafka.tres; content/audio/subtitles/kafka.tres
- [2] `content/skins/kenshiro_default.tres` `kenshiro` is missing: timelines (has - of BLHU); move voice lines; move sounds (swing and hit); hurt sound; hero icon; move icons for basic/light/heavy/ultimate; content/audio/sounds/kenshiro.tres; content/audio/subtitles/kenshiro.tres
- [2] `content/skins/kiana_black_dress.tres` `kiana` is missing: timelines (has - of BLHU); move sounds (swing and hit); hurt sound; move icons for basic/light/heavy/ultimate
- [2] `content/skins/madara_default.tres` `madara` is missing: hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/mash_default.tres` `mash` is missing: hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/mydei_default.tres` `mydei` is missing: hero icon
- [2] `content/skins/phainon_default.tres` `phainon` is missing: timelines (has HU of BLHU); hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/raiden_mei_default.tres` `raiden_mei` is missing: timelines (has - of BLHU); move sounds (swing and hit); hurt sound; hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/saber_default.tres` `saber` is missing: timelines (has LHU of BLHU); hero icon
- [2] `content/skins/shirou_default.tres` `shirou` is missing: timelines (has B of BLHU); hero icon; move icons for basic/heavy
- [2] `content/skins/sonic_default.tres` `sonic` is missing: timelines (has - of BLHU); move voice lines; move sounds (swing and hit); hurt sound; hero icon; move icons for basic/light/heavy/ultimate
- [2] `content/skins/welt_default.tres` `welt` is missing: hero icon
- [3] `content/characters/kiana.tres:26` `kiana` attack = 1100, the middle value of the real heroes is 150 (+633%)
- [3] `content/characters/mash.tres:26` `mash` max_hp = 1300, the middle value of the real heroes is 900 (+44%)
- [3] `content/characters/mash.tres:28` `mash` defense = 100, the middle value of the real heroes is 55 (+82%)
- [3] `content/moves/kiana_basic.tres` `kiana` basic text mentions placeholder: "Basic (placeholder)"
- [3] `content/moves/kiana_heavy.tres` `kiana` heavy text mentions placeholder: "Heavy (placeholder)"
- [3] `content/moves/kiana_heavy.tres:22` `kiana` heavy total damage multiplier 0.80, middle value 1.68 (-52%); other effects: placeholder_speed_up
- [3] `content/moves/kiana_heavy.tres:22` real hero `kiana` heavy uses stand-in status `placeholder_speed_up`
- [3] `content/moves/kiana_light.tres` `kiana` light text mentions placeholder: "Light (placeholder)"
- [3] `content/moves/kiana_ultimate.tres` `kiana` ultimate text mentions placeholder: "Ultimate (placeholder)"
- [3] `content/moves/madara_light.tres:25` `madara` light total damage multiplier 0.90, middle value 1.56 (-42%); other effects: none
- [3] `content/moves/welt_light.tres:27` real hero `welt` light uses stand-in status `placeholder_speed_down`
- [3] `content/skins/garrow_default.tres` looks like a stand-in (no 3D model): ""Garrow Thane (Default)""
- [3] `content/skins/orrin_default.tres` looks like a stand-in (no 3D model): ""Orrin Vale (Default)""
- [3] `content/skins/vexa_default.tres` looks like a stand-in (no 3D model): ""Vexa Ro (Default)""
- [3] `content/skins/zephyra_default.tres` looks like a stand-in (no 3D model): ""Zephyra Quill (Default)""
- [4] `content/moves/acheron_heavy.tres:25` `acheron` heavy "Octobolt Flash" has 3 hits (practice: heavy is one big blow; exceptions allowed)
- [4] `content/moves/archer_heavy.tres:27` `archer` heavy "Caladbolg II: Fake Spiral Sword" has 3 hits (practice: heavy is one big blow; exceptions allowed)
- [4] `content/moves/gilgamesh_heavy.tres:24` `gilgamesh` heavy "Triple Smash" has 3 hits (practice: heavy is one big blow; exceptions allowed)
- [4] `content/moves/gintoki_heavy.tres:25` `gintoki` heavy "Kick and Send" has 2 hits (practice: heavy is one big blow; exceptions allowed)
- [4] `content/moves/kafka_heavy.tres:26` `kafka` heavy "Caressing Moonlight" has 3 hits (practice: heavy is one big blow; exceptions allowed)
- [4] `content/moves/kiana_heavy.tres:22` `kiana` heavy "Heavy (placeholder)" has 2 hits (practice: heavy is one big blow; exceptions allowed)
- [4] `content/moves/madara_heavy.tres:25` `madara` heavy "Susanoo: Four-Armed Blade Sweep" has 4 hits (practice: heavy is one big blow; exceptions allowed)
- [4] `content/moves/mash_heavy.tres:17` `mash` heavy does no damage (effects: mash_guard_shield), check it is meant
- [4] `content/moves/mash_ultimate.tres:17` `mash` ultimate does no damage (effects: mash_shield), check it is meant
- [4] `content/moves/mydei_heavy.tres:27` `mydei` heavy "Deaths are Legion, Regrets are None" has 3 hits (practice: heavy is one big blow; exceptions allowed)
- [4] `content/moves/shirou_trace_on.tres:22` `shirou` heavy does no damage (effects: transform), check it is meant

## Move files no other content file points at (6)

aml_minion02_light, aml_minion02_ultimate, aml_minion03_light, aml_minion03_ultimate, flame_reaver_ultimate, shirou_heavy

## Lists

- run roster: archer, kiana, mydei, saber, welt, alice, madara, phainon, raiden_mei, gilgamesh, gintoki, jotaro, kenshiro, mash, shirou, sonic, acheron, kafka, himeko
- run shop rows: archer (price 1, {'rarity': '1'}), kiana (price 3, {'rarity': '3'}), mydei (price 1, {'rarity': '1'}), saber (price 1, {'rarity': '1'}), welt (price 1, {'rarity': '1'}), alice (price 1, {'rarity': '1'}), madara (price 1, {'rarity': '1'}), phainon (price 1, {'rarity': '1'}), raiden_mei (price 1, {'rarity': '1'}), gilgamesh (price 1, {'rarity': '1'}), gintoki (price 1, {'rarity': '1'}), jotaro (price 1, {'rarity': '1'}), kenshiro (price 1, {'rarity': '1'}), mash (price 1, {'rarity': '1'}), shirou (price 1, {'rarity': '1'}), sonic (price 1, {'rarity': '1'}), acheron (price 1, {'rarity': '1'}), kafka (price 1, {'rarity': '1'}), himeko (price 1, {'rarity': '1'})
- meta starting roster: welt, madara, archer, alice, kiana, mydei, saber, phainon, raiden_mei, gilgamesh, gintoki, jotaro, kenshiro, mash, shirou, sonic, acheron, kafka, himeko
- run signature weapons: archer, kiana, mydei, saber, welt, alice, madara, phainon, raiden_mei, gilgamesh, gintoki, jotaro, kenshiro, mash, shirou, sonic, acheron, kafka, himeko

## Full table: stats

| id | name | health | attack | defense | speed | max energy | run price | hidden (pending_roster) | in run / shop / meta / weapon | skins | extra moves |
|---|---|---|---|---|---|---|---|---|---|---|---|
| acheron | Acheron | 900 | 150 | 50 | 101 | 120 | 1 | no | yes/yes/yes/yes | acheron_default | assist, support_skill |
| alice | Alice | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | alice_default | assist, support_skill |
| archer | Archer | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | archer_default | assist, support_skill |
| ashbrand | Kael Ashbrand | 950 | 150 | 60 | 105 | 120 | - | yes | no/no/no/no | ashbrand_default, ashbrand_soot | assist, support_skill |
| brann | Brann Oakhollow | 1500 | 120 | 120 | 80 | 140 | - | yes | no/no/no/no | brann_default | assist |
| dax | Dax Ravel | 700 | 160 | 40 | 110 | 100 | - | yes | no/no/no/no | dax_default | assist |
| garrow | Garrow Thane | 1400 | 90 | 110 | 85 | 120 | - | yes | no/no/no/no | garrow_default | assist |
| gilgamesh | Gilgamesh | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | gilgamesh_default | assist, support_skill |
| gintoki | Gintoki | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | gintoki_default | - |
| himeko | Himeko | 880 | 150 | 50 | 101 | 120 | 1 | no | yes/yes/yes/yes | himeko_default | assist, support_skill |
| jotaro | Jotaro | 920 | 150 | 60 | 99 | 120 | 1 | no | yes/yes/yes/yes | jotaro_default | assist, support_skill |
| kafka | Kafka | 900 | 150 | 50 | 106 | 120 | 1 | no | yes/yes/yes/yes | kafka_default | assist, support_skill |
| kenshiro | Kenshiro | 940 | 145 | 60 | 100 | 120 | 1 | no | yes/yes/yes/yes | kenshiro_default | assist, support_skill |
| kiana | Kiana | 800 | 1100 | 45 | 130 | 100 | 3 | no | yes/yes/yes/yes | kiana_black_dress, kiana_armour, kiana_default | assist |
| kurama | Kurama | 900 | 150 | 55 | 100 | 120 | - | yes | no/no/no/no | kurama_default | - |
| liora | Liora Fen | 1050 | 100 | 70 | 100 | 100 | - | yes | no/no/no/no | liora_default, liora_dawn | assist, support_skill |
| madara | Madara | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | madara_default | assist, support_skill |
| mash | Mash | 1300 | 105 | 100 | 95 | 120 | 1 | no | yes/yes/yes/yes | mash_default, mash_gauntlets, mash_full_armour, mash_ringmaster | assist, support_skill |
| mora | Mora Thistle | 1000 | 130 | 65 | 98 | 110 | - | yes | no/no/no/no | mora_default | assist |
| mydei | Mydei | 940 | 140 | 65 | 98 | 120 | 1 | no | yes/yes/yes/yes | mydei_default, mydei_midnight | assist, support_skill |
| naruto_last | Naruto (The Last) | 940 | 145 | 60 | 100 | 120 | - | yes | no/no/no/no | naruto_last_default | assist, support_skill |
| orrin | Orrin Vale | 850 | 100 | 60 | 100 | 119 | - | yes | no/no/no/no | orrin_default | support_skill |
| phainon | Phainon | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | phainon_default | assist, support_skill |
| raiden_mei | Raiden Mei | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | raiden_mei_default, raiden_mei_thunder, raiden_mei_acheron | - |
| saber | Saber | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | saber_default | assist, support_skill |
| shirou | Shirou | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | shirou_default | assist, support_skill, changed_basic, changed_light, changed_heavy, changed_ultimate |
| sonic | Sonic | 800 | 150 | 45 | 130 | 120 | 1 | no | yes/yes/yes/yes | sonic_default, sonic_supersonic | - |
| tamsin | Tamsin Vale | 800 | 110 | 45 | 130 | 100 | - | yes | no/no/no/no | tamsin_default | assist, support_skill |
| vexa | Vexa Ro | 900 | 140 | 55 | 108 | 108 | - | yes | no/no/no/no | vexa_default | assist, support_skill |
| welt | Welt | 900 | 150 | 55 | 100 | 120 | 1 | no | yes/yes/yes/yes | welt_default | assist, support_skill |
| zephyra | Zephyra Quill | 620 | 175 | 30 | 125 | 130 | - | yes | no/no/no/no | zephyra_default | assist |

## Full table: moves

Each cell: total damage multiplier x hits; skill points; energy gained (energy cost for ultimates); statuses and other effects.

| id | basic | light | heavy | ultimate |
|---|---|---|---|---|
| acheron | `acheron_basic` 1.00 x1; SP +1; energy +24 | `acheron_light` 1.50 x2; SP -1; energy +34; acheron_knot | `acheron_heavy` 2.10 x3; SP -1; energy +36 | `acheron_ultimate` 2.40 x2; SP +0; energy +5 (costs 115); acheron_knot_all |
| alice | `alice_basic` 0.95 x1; SP +1; energy +24 | `alice_light` 1.68 x3; SP -1; energy +29 | `alice_heavy` 1.68 x1; SP -1; energy +29 | `alice_ultimate` 2.11 x1; SP +0; energy +5 (costs 101) |
| archer | `archer_basic` 1.00 x1; SP +1; energy +22 | `archer_light` 1.56 x2; SP -1; energy +28 | `archer_heavy` 1.56 x3; SP -1; energy +28 | `archer_ultimate` 2.34 x2; SP +0; energy +5 (costs 108) |
| ashbrand | `ashbrand_basic` 3.25 x1; SP +1; energy +20 | `ashbrand_light` 1.60 x4; SP -1; energy +30 | `ashbrand_heavy` 1.60 x2; SP -1; energy +30 | `ashbrand_ultimate` 1.80 x3; SP +0; energy +5 (costs 120) |
| brann | `brann_basic` 1.00 x1; SP +1; energy +20 | `brann_light` 0.90 x3; SP -1; energy +30 | `brann_heavy` 2.40 x2; SP -2; energy +30 | `brann_ultimate` 2.00 x2; SP +0; energy +5 (costs 140) |
| dax | `dax_basic` 1.00 x1; SP +1; energy +20 | `dax_light` 1.50 x5; SP -1; energy +30 | `dax_heavy` 1.80 x1; SP -1; energy +30 | `dax_ultimate` 3.00 x3; SP +0; energy +5 (costs 100) |
| garrow | `garrow_basic` 1.08 x2; SP +1; energy +22 | `garrow_light` 1.35 x2; SP -1; energy +31 | `garrow_heavy` 1.35 x3; SP -1; energy +31 | `garrow_ultimate` 3.31 x3; SP +0; energy +5 (costs 120) |
| gilgamesh | `gilgamesh_basic` 0.95 x1; SP +1; energy +24 | `gilgamesh_light` 1.68 x2; SP -1; energy +29 | `gilgamesh_heavy` 1.68 x3; SP -1; energy +29 | `gilgamesh_ultimate` 2.11 x1; SP +0; energy +5 (costs 101) |
| gintoki | `gintoki_basic` 0.95 x1; SP +1; energy +24 | `gintoki_light` 1.68 x3; SP -1; energy +29 | `gintoki_heavy` 1.68 x2; SP -1; energy +29 | `gintoki_ultimate` 2.11 x1; SP +0; energy +5 (costs 101) |
| himeko | `himeko_basic` 1.00 x1; SP +1; energy +22 | `himeko_light` 1.30 x4; SP -1; energy +29; himeko_burn | `himeko_heavy` 1.30 x1+1; SP -1; energy +29 | `himeko_ultimate` 2.20 x2; SP +0; energy +5 (costs 108) |
| jotaro | `jotaro_basic` 0.95 x1; SP +1; energy +24 | `jotaro_light` 1.68 x5; SP -1; energy +29 | `jotaro_heavy` 1.68 x1; SP -1; energy +29 | `jotaro_ultimate` 2.11 x9; SP +0; energy +5 (costs 101) |
| kafka | `kafka_basic` 0.95 x1; SP +1; energy +22 | `kafka_light` 1.30 x2; SP -1; energy +28; kafka_shock | `kafka_heavy` 1.60 x3; SP -1; energy +30; kafka_shock | `kafka_ultimate` 1.70 x2; SP +0; energy +5 (costs 108); kafka_shock_all |
| kenshiro | `kenshiro_basic` 0.95 x1; SP +1; energy +24 | `kenshiro_light` 1.68 x3; SP -1; energy +29 | `kenshiro_heavy` 1.68 x1; SP -1; energy +29 | `kenshiro_ultimate` 2.11 x1; SP +0; energy +5 (costs 101) |
| kiana | `kiana_basic` 0.90 x1; SP +1; energy +20 | `kiana_light` 1.40 x5; SP -1; energy +30 | `kiana_heavy` 0.80 x2; SP -1; energy +30; placeholder_speed_up | `kiana_ultimate` 2.50 x10; SP +0; energy +5 (costs 100) |
| kurama | `kurama_basic` 0.95 x1; SP +1; energy +22 | `kurama_light` 1.68 x5; SP -1; energy +29 | `kurama_heavy` 1.68 x1; SP -1; energy +29 | `kurama_ultimate` 2.11 x3; SP +0; energy +5 (costs 101) |
| liora | `liora_basic` 1.00 x1; SP +1; energy +20 | `liora_light` 0.80 x3; SP -1; energy +30; placeholder_heal_over_time, heal | `liora_heavy` 0.00 x0; SP -1; energy +30; placeholder_cleanse, heal | `liora_ultimate` 0.00 x0; SP +0; energy +5 (costs 100); heal |
| madara | `madara_basic` 0.95 x1; SP +1; energy +24 | `madara_light` 0.90 x4; SP -1; energy +29 | `madara_heavy` 1.68 x4; SP -1; energy +29 | `madara_ultimate` 2.11 x2; SP +0; energy +5 (costs 101) |
| mash | `mash_basic` 1.00 x1; SP +1; energy +22 | `mash_light` 1.56 x2; SP -1; energy +28; mash_guard_up | `mash_heavy` 0.00 x0; SP -1; energy +28; mash_guard_shield | `mash_ultimate` 0.00 x0; SP +0; energy +5 (costs 108); mash_shield |
| mora | `mora_basic` 1.00 x1; SP +1; energy +20; heal_from_damage | `mora_light` 1.40 x4; SP -1; energy +30; heal_from_damage | `mora_heavy` 1.40 x2; SP -1; energy +30; heal_from_damage | `mora_ultimate` 2.20 x3; SP +0; energy +5 (costs 110); heal_from_damage |
| mydei | `mydei_basic` 1.00 x1; SP +1; energy +22 | `mydei_light` 1.56 x2; SP -1; energy +28 | `mydei_heavy` 1.56 x3; SP -1; energy +28 | `mydei_ultimate` 1.56 x3; SP +0; energy +5 (costs 108) |
| naruto_last | `naruto_last_basic` 0.95 x1; SP +1; energy +24 | `naruto_last_light` 1.68 x3; SP -1; energy +29 | `naruto_last_heavy` 1.68 x1; SP -1; energy +29 | `naruto_last_ultimate` 2.11 x1; SP +0; energy +5 (costs 101) |
| orrin | `orrin_basic` 1.02 x2; SP +1; energy +23 | `orrin_light` 1.52 x3; SP -1; energy +32 | `orrin_heavy` 1.52 x1; SP -1; energy +32 | `orrin_ultimate` 1.99 x2; SP +0; energy +5 (costs 119) |
| phainon | `phainon_basic` 0.95 x1; SP +1; energy +24 | `phainon_light` 1.68 x2; SP -1; energy +29 | `phainon_heavy` 1.68 x1; SP -1; energy +29 | `phainon_ultimate` 2.11 x2; SP +0; energy +5 (costs 101) |
| raiden_mei | `raiden_mei_basic` 0.95 x1; SP +1; energy +22 | `raiden_mei_light` 1.68 x5; SP -1; energy +29 | `raiden_mei_heavy` 1.68 x1; SP -1; energy +29 | `raiden_mei_ultimate` 2.11 x4; SP +0; energy +5 (costs 101) |
| saber | `saber_basic` 1.00 x1; SP +1; energy +22 | `saber_light` 1.56 x1; SP -1; energy +28 | `saber_heavy` 1.56 x1; SP -1; energy +28 | `saber_ultimate` 2.34 x1; SP +0; energy +5 (costs 108) |
| shirou | `shirou_basic` 0.95 x1; SP +1; energy +24 | MISSING | `shirou_trace_on` 0.00 x0; SP -1; energy +29; transform | MISSING |
| sonic | `sonic_basic` 0.95 x1; SP +1; energy +24 | `sonic_light` 1.68 x3; SP -1; energy +29 | `sonic_heavy` 1.68 x1; SP -1; energy +29 | `sonic_ultimate` 2.11 x2; SP +0; energy +5 (costs 101) |
| tamsin | `tamsin_basic` 0.90 x1; SP +1; energy +20 | `tamsin_light` 1.40 x7; SP -1; energy +30 | `tamsin_heavy` 0.80 x2; SP -1; energy +30 | `tamsin_ultimate` 2.50 x10; SP +0; energy +5 (costs 100) |
| vexa | `vexa_basic` 1.00 x1; SP +1; energy +22 | `vexa_light` 1.56 x3; SP -1; energy +28 | `vexa_heavy` 1.56 x1; SP -1; energy +28 | `vexa_ultimate` 2.34 x2; SP +0; energy +5 (costs 108) |
| welt | `welt_basic` 1.00 x1; SP +1; energy +22 | `welt_light` 1.56 x3; SP -1; energy +28; placeholder_speed_down | `welt_heavy` 2.00 x1; SP -1; energy +30 | `welt_ultimate` 2.34 x2; SP +0; energy +5 (costs 108); welt_gravity_slow |
| zephyra | `zephyra_basic` 0.96 x1; SP +1; energy +22 | `zephyra_light` 1.31 x8; SP -1; energy +28 | `zephyra_heavy` 1.31 x2; SP -1; energy +28 | `zephyra_ultimate` 3.15 x3; SP +0; energy +5 (costs 128) |

## Full table: what each hero's default skin and files have

Letters: B basic, L light, H heavy, U ultimate. A dash means none.

| id | 3D model | portrait | hero icon | move icons | own animation per move | timeline | move voice | other voice lines | swing sound | hit sound | hurt sound | sounds file | subtitles file | face file | body profile |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| acheron | yes | no | no | - | BLHU | U | - | no | - | - | no | no | no | no | yes |
| alice | yes | yes | no | - | BLHU | BLHU | - | yes | BLU | BLHU | yes | yes | yes | yes | yes |
| archer | yes | yes | no | BLHU | BLHU | BLHU | BLHU | yes | - | BLHU | yes | yes | yes | yes | yes |
| ashbrand | yes | yes | yes | - | - | - | - | no | - | - | no | no | no | no | no |
| brann | yes | yes | yes | - | - | - | - | no | - | - | no | no | no | no | no |
| dax | yes | yes | yes | - | - | - | - | no | - | - | no | no | no | no | no |
| garrow | no | no | no | - | - | - | - | no | - | - | no | no | no | no | no |
| gilgamesh | yes | yes | no | - | BLHU | U | BLHU | yes | - | - | yes | yes | yes | yes | yes |
| gintoki | yes | yes | no | - | BLHU | BLHU | - | yes | BH | BLHU | yes | yes | yes | yes | yes |
| himeko | yes | no | no | - | BLHU | - | - | no | - | - | no | no | no | no | yes |
| jotaro | yes | yes | no | - | BLHU | BLHU | - | yes | - | BLH | yes | yes | yes | yes | yes |
| kafka | yes | no | no | - | BLHU | U | - | no | - | - | no | no | no | no | yes |
| kenshiro | yes | yes | no | - | BLHU | - | - | no | - | - | no | no | no | yes | yes |
| kiana | yes | yes | yes | - | BLH | - | U | yes | - | - | no | yes | yes | no | yes |
| kurama | yes | yes | no | - | - | - | - | yes | - | - | no | yes | yes | no | no |
| liora | yes | yes | yes | - | - | - | - | no | - | - | no | no | no | no | no |
| madara | yes | yes | no | - | BLHU | BLHU | - | yes | - | BLHU | yes | yes | yes | yes | yes |
| mash | yes | yes | no | - | BLHU | BLHU | - | yes | - | BL | yes | yes | yes | yes | yes |
| mora | yes | yes | yes | - | - | - | - | no | - | - | no | no | no | no | no |
| mydei | yes | yes | no | BLHU | BLHU | BLHU | LHU | yes | - | BLHU | yes | yes | yes | yes | yes |
| naruto_last | yes | yes | no | - | BLHU | - | - | no | - | - | no | no | no | no | yes |
| orrin | no | no | no | - | - | - | - | no | - | - | no | no | no | no | no |
| phainon | yes | yes | no | - | BLHU | HU | BLHU | yes | H | H | yes | yes | yes | yes | yes |
| raiden_mei | yes | yes | no | - | BLHU | - | - | yes | - | - | no | yes | yes | no | yes |
| saber | yes | yes | no | BLHU | BLHU | LHU | BLHU | yes | - | LHU | yes | yes | yes | yes | yes |
| shirou | yes | yes | no | - | BH | B | H | yes | - | B | yes | yes | yes | yes | yes |
| sonic | yes | yes | no | - | BLHU | - | - | no | - | - | no | yes | yes | no | yes |
| tamsin | yes | yes | yes | - | - | - | - | no | - | - | no | no | no | no | no |
| vexa | no | no | no | - | - | - | - | no | - | - | no | no | no | no | no |
| welt | yes | yes | no | BLHU | BLHU | BLHU | BLHU | yes | BLHU | BLHU | yes | yes | yes | yes | yes |
| zephyra | no | no | no | - | - | - | - | no | - | - | no | no | no | no | no |
