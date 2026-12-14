# Result 16: Enemy and creature models

> **Read this first.**
> **Answer:** Take the golden-battle enemies from the game's own monsters (Gnaw Sting as Mire Gnawer, Automaton Grizzly as Hollow Sentinel): free, same look as the heroes, made for turn-based battles. Keep the free Mesh2Motion creature rigs (tested here, play in our battle with no code change) as the fallback. Do not pay for AI 3D generation yet.
> **Confidence:** medium. The Mesh2Motion route and our clip converter on a non-human skeleton were tested; the export of a real monster from the game files was not (no game files here).
> **Next step (1 to 2 hours, on the PC):** run `16-scripts/list_monster_assets.py` for `SW_Minion01_02` and `W1_Mecha03_00`, export Gnaw Sting with AnimeStudio, open it in Godot 4.8 and check its clips (section 9).

Brief: [`docs/research/16-enemy-and-creature-models.md`](../16-enemy-and-creature-models.md). Written 2026-12-14. Repo state read at `5069d6d` to `5713478` on `main`. Godot version for every test: 4.8-stable (`6b1d9928d`), Linux headless build.

Marks: **verified** = I read the primary source or ran it myself; **reported** = a primary or secondary source says so, I did not check it; **guess** = my reasoning. `[S#]` = source list at the end, with the date read. `[T#]` = a test I ran (section 8).

## Words used here

- **Model**: the 3D shape (mesh) with its pictures (textures).
- **Skeleton / rig**: the bones inside a model that move it. **Rigging** = adding bones and saying how much each bone moves each part of the mesh (**skin weights**). **Auto-rig** = a tool that does this for you.
- **Humanoid**: two arms, two legs, a head, like a person. Most free rigging and animation tools (Mixamo) only do these.
- **Clip**: one animation (idle, attack, hit, death). **Retarget** = move a clip made for one skeleton onto another.
- **State**: a named slot in the game's animation logic (for example `StandBy`, `Skill01`, `Hit`, `Die`). HSR's battle code asks for states; each state plays a clip.
- **AnimeStudio**: the tool that opens Honkai: Star Rail (HSR) game files. **Block**: one game data file. **Container**: the original asset path stored in a block. **Asset map**: AnimeStudio's index of which block holds which asset.
- **Topology**: how the mesh's faces are laid out. AI tools make dense, messy triangles; **retopology** = rebuilding a clean, lighter mesh.
- **PBR**: realistic material pictures (colour, roughness, metal). **Toon**: flat, anime-style shading, which our heroes will use (result 06).
- **glb / FBX**: 3D file formats; Godot reads both.
- **CC0**: public domain, use anything with no credit. **CC BY**: free, but you must credit the author.

## 1. What the brief gets wrong, or what is already solved

1. **There are no stock enemy models in `assets/enemies/`.** The four enemies there (`mire_gnawer.tscn`, `hollow_sentinel.tscn`, `marsh_brute.tscn`, `bog_spitter.tscn`) are boxes and spheres with a plain material, and they move by tweens (`motion_style` crawler, golem and so on), not clips. **verified** [S11]. The only real enemy model is the Time Eater boss in `assets/characters/time_eater/`, a static mesh with no clips **verified** [S10].
2. **`Ani_*` is the hero (avatar) naming, not the monster one.** Monster battle states are `StandBy`, `Skill01`..`Skill12`, `Hit`, `Die`, `Stagger`, `Stagger_Loop` and others (counts in section 2.3) **verified** [S13][S14]. The monster clip files follow `Monster_<folder>_..._Ani_<Name>`: I saw `Monster_W2_Beast01_00_Adv_Ani_MazeAlertLoop` for an overworld clip **verified** [S15]; the battle clips are most likely `Monster_<folder>_Ani_<State>` **guess**. `list_monster_assets.py` prints the real names from the asset map.
3. **"Mixamo does humanoid only" also holds for our own clip importer, but not for the battle view.** `tools/anim/import_clip.gd` refuses a skeleton without the humanoid core bones **verified** [S6], and the pipeline README says "Humanoid only" **verified** [S8]. But `combatant_view.gd` plays any clip on any `AnimationPlayer`; it never asks for a humanoid **verified** [S5]. I ran a spider with four clips through the real battle scene and all four played **verified** [T2]. So a monster needs a different import path, not a code change.
4. **The repo's clip converter already works on non-human skeletons.** `tools/anim/unity_anim_to_glb.py` matches bones by name or by a hash of the bone path, with nothing humanoid in it **verified** [S7]; I ran it on a spider skeleton with a made-up Unity clip and Godot played it **verified** [T3]. This is the half of the monster route that already exists.
5. **Our default clip names already match the free creature rigs.** `combatant_view.gd` falls back to `Idle`, `Attack`, `Hit`, `Death` when a skin names no clip **verified** [S5], and Mesh2Motion's creatures use exactly those names **verified** [S31]. A skin needs no `anim_*` fields for them [T2].
6. **The golden battle needs only two enemies now.** The build order says "Enemy models wait for the open research brief 16" **verified** [S3]; the design digest asks for Gnawer and Sentinel with four clips each, 6 to 12 hours **verified** [S4]; new enemies are frozen until phase E [S3]. So "ten enemies" in this report is the full plan, and only two are for now.
7. **A rule in the repo conflicts with what is committed.** `docs/assets.md` says "Never commit assets ripped from other games", yet it lists committed HSR heroes (Archer, Mydei, Welt's cane) **verified** [S10]. HSR monsters would add to that. The owner should settle this before monster files land (section 7).

## 2. HSR monsters from the game files

### 2.1 What exists

- HSR 4.7.0 has **665 monster templates but only 209 different models** (prefab folders); the rest are stat variants of the same model, often with "(Bug)" or "(Complete)" in the name (Simulated Universe copies) **verified** [S12][T4].
- Ranks of the templates: 279 MinionLv2, 163 Elite, 157 LittleBoss, 41 BigBoss, 25 Minion **verified** [S12].
- Each model lives at `Characters/CharacterPrefabs/Monster/<Folder>/Monster_<Folder>.prefab`, with a battle config `Config/ConfigCharacter/Monster/Monster_<Folder>_Config.json` **verified** [S12]. The container in the game files is the same path, lower case, under `assets/asbres/` **guess** (that is how the effect containers look in `tools/hsr/build_welt_effects_manifest.py`).
- `16-scripts/monster_candidates.py` prints all 209 with name, rank, prefab and attack states; `--grep` filters by words in the name or description **verified** [T4].

### 2.2 Ten candidates for marsh, ruins and cave

Matched to the roles of result 15 [S2]. "States" are the attack states from each monster's ability file [S14] and any extra states its event file names [S13]. All ten event files name `Die` and `Die_Hit`, and all but #4 name `Die_Fly` **verified** [S13]. Descriptions are quoted from the game's own text [S12].

| # | Our role (result 15) | HSR folder | HSR name, rank | Why it fits | States known |
|---|---|---|---|---|---|
| 1 | **Mire Gnawer** (grunt) | `SW_Minion01_02` | Gnaw Sting, MinionLv2 | Insect; "quantum toxins in their mandibles to corrode away the bodies of their prey". Same name idea. | Skill01, PassiveSkill01 |
| 2 | **Hollow Sentinel** (plated guard) | `W1_Mecha03_00` | Automaton Grizzly, Elite | "Reinforced with durable armor so that it could charge into battle and offer protection". Reads as plated. | Skill01 to Skill05 |
| 3 | Marsh Brute (bruiser) | `W2_Valkyrie01_02` | Black Tide's Corroded Axe, MinionLv2 | "Its charged strike can shatter even the hardest stone": built-in telegraph. | Skill01, Skill02, Hit, Confine, Hit_Fly |
| 4 | Bog Spitter (debuffer) | `W5_Snakeman_00` | Depth Crawler Protoplasm, Elite | "Scorching breath ... an inescapable haze". | Skill01 to Skill04, Hit |
| 5 | Reed Stalker (assassin) | `AML_Minion02_01` | Tide-Eroded Blade, MinionLv2 | "Moves like a specter, spreading decay and corrosion". | Skill01 |
| 6 | Bog Mender (healer) | `W2_Abomi02_00` | Internal Alchemist, MinionLv2 | "With medicine, purify the heart. With elixir, transform one's body". | Skill01 to Skill03, Skill03_Fail |
| 7 | Hollow Herald (buffer) | `W2_Mecha02_02` | Servant of Tides, MinionLv2 | "Dance and chant for the coming Dark Sun". | Skill01, Hit |
| 8 | Mire Warden (elite) | `W4_Claymore_01` | Black Tide's Champion, Elite | Same corroded family as #3 and #5. Result 15's cheaper plan (a scaled Brute) also works. | Skill01 to Skill04, Hit_H, StandBy, Appear |
| 9 | Hollow Tyrant (boss) | `AML_Boss_00` | Doomsday Beast, BigBoss | Ruins: "the weeping bones of thousands of the dead in the Warforge". Warning: hands die separately (`L_HandDie`, `R_HandDie`), so it is a multi-part boss and harder to set up. | Skill03 to Skill12, Skill_Crash, StandBy |
| 10 | Swarm boss (cave) | `SW_Boss_01` | Starcrusher Swarm King: Skaracabaz, BigBoss | King of the Sting family (#1), a natural cave or marsh boss. Has phase-change states. | Skill01 to Skill06, ChangePhaseStart/End, StandBy |

Spares that also fit: `SW_Minion01_00` Juvenile Sting (a second grunt), `XP_Elite01_02` Black Tide's Corroded Daemon ("engulfed in filth, exuding a nauseating aura of corrosion"), `W2_Abomi01_00` Mara-Struck Soldier, `W3_DeathPart_00` Sombrous Sepulcher, `W1_Soldier01_01` and `01_02` Shadewalkers, `W2_Beast01_01` Wooden Lupus **verified** (names and text) [S12]. I have not seen any of these models; pick by looking at them first (section 9 step 2).

### 2.3 Which states map to our clips

How many of the 442 monster event files name each state (as `AnimatorStateName`) [S13] **verified**:

| Our clip (skin field) | HSR state | Files that name it |
|---|---|---|
| idle (`anim_idle`) | `StandBy` | 46 |
| attack (`anim_attack`) | `Skill01` (more moves: `Skill02`..) | 14 (attack states are mostly named in the ability files instead) |
| hit (`anim_hit`) | `Hit`, heavy hit `Hit_H` | 18, 16 |
| death (`anim_defeat`) | `Die` (also `Die_Hit`, `Die_Fly`) | 248 (248, 225) |
| charge (result 15 telegraph) | `Die_Charge` exists; the charge-up itself is a per-monster skill state | 25 |
| broken (result 15 layers) | `Stagger`, `Stagger_Loop`, `Stagger_Recover` | 28, 29, 25 |
| entrance | `Appear` | 91 |

The event files only name states that carry an event (a sound, a camera move, a death trigger), so most states are not listed there. For our two picks the event files name only the three deaths **verified** [S13]. That every battle monster also has an idle and a hit clip, and some a stagger loop, is a **guess** from how the battle works; `list_monster_assets.py` settles it from the real clip names. If a monster has a stagger loop, it gives result 15's "broken" state for free, which no free pack or AI tool does.

### 2.4 How to export one (route, partly untested)

1. **List its assets.** `python3 -I docs/research/results/16-scripts/list_monster_assets.py <hsr_map.map> ~/.claude/skills/hsr-export/hsr_scan.py SW_Minion01_02` prints every map entry whose container has `/monster/sw_minion01_02/` or whose name starts with `Monster_SW_Minion01_02`, the battle clip names, the blocks they sit in, and two AnimeStudio commands **untested** (written from the map layout in `tools/hsr/build_asset_id_index.py` [S17]).
2. **Export the model with `--types Animator Texture2D Shader:None`.** When Animator is exported, AnimeStudio also turns on GameObject and Texture2D and runs its model converter, which adds every clip of the Animator's controller that is loaded **verified in code** [S16] (Program.cs lines 97 to 113, Exporter.cs lines 455 to 473). `Shader:None` skips shader parsing, which hangs on some blocks (result 01). `Material` is only exported when the `exportMaterials` setting is on [S16].
3. **Expect the clips to be missing from that FBX.** With an asset map, the CLI loads **one block at a time** and clears it before the next, and does not resolve links to other blocks (`ResolveDependencies` stays off unless a CAB map is loaded) **verified in code** [S16] (Program.cs lines 174 to 192, AssetsManager.cs). Heroes' clips sit in other blocks than their models, which is why the hero route exports `.anim` files separately [S9]. Monsters are likely the same **guess**.
4. **So export the clips as Unity `.anim` text files** (`--types AnimationClip --names "^Monster_<folder>_Ani_" --export_type Convert`; Convert writes YAML for clips **verified in code** [S16] Exporter.cs line 443), then put them on the model with the existing converter: `python3 -I tools/anim/unity_anim_to_glb.py <model.glb> <out.glb> Monster_*_Ani_*.anim --fps 60 --strip-prefix '^Monster_[A-Za-z0-9]+_\d+_'`. The default prefix filter only strips `Avatar_..._`, so pass `--strip-prefix` for monsters **verified** [S7][T3].
5. **Then import the glb in Godot directly**, not through `import_clip.gd` (humanoid only). Point the skin at the scene and set `anim_idle = "Ani_StandBy"`, `anim_attack = "Ani_Skill01"`, `anim_hit = "Ani_Hit"`, `anim_defeat = "Ani_Die"` (names after the prefix strip) **guess** for the names, **verified** that the view uses skin names first [S5].
6. **Check axes and scale with `tools/anim/sheet.sh`.** The converter's axis flip and its dropping of the `Main` bone were tuned on Welt [S7]; a monster's top bone may have another name (`--skip-bones`) **guess**.
7. **Materials.** Monsters use the same toon textures as heroes (light map, ramp) **guess**; they need the result 06 shader like the heroes, which is not in the repo yet (no `.gdshader` for characters) **verified** [repo search].

Cost: free. Time: first monster 4 to 8 hours (most of it steps 3 to 6 the first time), later ones 1.5 to 3 hours **guess**.

## 3. AI 3D generation (December 2026)

| Tool | Input | What comes out | Rigging | Price | Free tier | Licence of output |
|---|---|---|---|---|---|---|
| **Meshy** (Meshy 6 / 7.1) | text or picture | textured mesh; remesh to quads or lower count is free (0 credits) | **biped and quadruped only**; "not suitable" for other shapes; 5 credits per rig; output FBX, glb **verified** [S21] | Pro $20/month, Premium $40, Ultra $100 **verified** [S19]; picture to 3D 20 to 25 credits [S18] | 100 credits/month; downloads only for Meshy 6 Lite models, 10 per month **verified** [S20] | free plan CC BY 4.0 (credit Meshy); paid plans private, you own it **verified** [S18] |
| **Tripo** (Studio, v2.5/3.0 rig) | text or picture | textured mesh, "smart low poly" | **8 body types**: biped, quadruped, hexapod, octopod, avian, serpentine, aquatic, others **verified** [S24] | Pro $20/month (3,000 credits), Max $90 **verified** [S23]; a rig task showed 25 credits [S24] | 200 credits/month, 15 exports, "Public Models, Non-Commercial Use" **verified** [S23] | paid plans private and commercial [S23] |
| **Rodin** (Hyper3D) | text or pictures | textured mesh, "Smart Low-Poly" on Creator, "High-Poly Quads" on Business | not mentioned on the pricing page **verified** [S26] | Creator $30/month (about 60 models), Business $120 **verified** [S26] | a limited free tier; extra credits $1.50 each [S26] | free-plan rights not stated [S26] |
| **Hunyuan 3D** (Tencent, cloud, v3.0/3.1) | text, picture, sketch | textured mesh, PBR option, face count choice, "Smart Topology" | **Auto Rigging, 10 credits, "character or animal"** **verified** (API page) [S30] | API $0.02 per credit; a textured model 25 credits (about $0.50) **verified** [S30]; web Plus $19.9/month and global launch on 2025-11-26 **reported** [S29] | 20 free generations a day on the web **reported** [S29]; 200 API credits for a year **verified** [S30] | not stated in what I read |
| **Hunyuan3D 2.1** (local, open weights) | picture | mesh plus PBR textures | none | free | runs on Windows, Linux, macOS; about 10 GB GPU memory for shape, 21 GB for texture, 29 GB both **verified** [S28] | Tencent community licence **reported**; I could not read its text this session |
| **TRELLIS.2** (Microsoft, local) | one picture | mesh plus PBR, glb | none | free, MIT licence **verified** [S27] | needs an NVIDIA card with at least 24 GB; tested on Linux only; meshes "may contain small holes" **verified** [S27] | MIT [S27] |

What matters for our enemies:

- **No AI tool gives non-human attack, hit and death clips.** Tripo rigs eight body types, but its preset list has only walk or march for non-humans (`preset:quadruped:walk`, `hexapod:walk`, `serpentine:march` ...) and the fight presets (`slash`, `hurt`) are humanoid **verified** [S25]. Meshy's animation library has hit and death clips only for bipeds in what I could read (466 entries, all biped) **verified** [S22]; it says quadruped clips exist (dog, horse) but I saw none listed **reported** [S22]. So an AI creature still needs its four clips from somewhere else (section 4).
- **Humanoid enemies are the easy AI case.** Meshy rigs bipeds and has 466 biped clips with hit reactions (`Hit_Reaction`, `BeHit_FlyUp`) and deaths (`dying_backwards`, `Knock_Down`) **verified** [S22]. Our pipeline already handles humanoids with Mixamo [S8].
- **Look.** All of these produce PBR materials with lighting painted in by the picture they start from **verified** for PBR [S27][S28][S30]; that is far from the HSR toon look **guess**. The toon shader of result 06 expects HSR's own light map and ramp pictures, which an AI model lacks **guess**. Expect to repaint or flatten colours by hand.
- **Running locally** is out unless the PC has a 24 GB card (TRELLIS.2) or at least 10 GB for a Hunyuan3D 2.1 shape-only mesh [S27][S28]. I do not know the PC's graphics card.
- **Cheapest useful setup** if AI is wanted later: Tripo Pro for one month, $20, about 200 models and private commercial use [S23] **verified** price; or Hunyuan's API at about $0.50 per textured model with no subscription [S30].

## 4. Rigging non-human creatures

| Tool | Body types | Clips included | Cost | Notes |
|---|---|---|---|---|
| **Mesh2Motion** (web app, open source) | human, fox, horse, bird, dragon, kaiju, shark, snake, spider **verified** [S31] | per rig, see below; **all CC0** **verified** [S31] | free; code MIT, models, rigs and clips CC0 **verified** [S31] | import a glb, pick a skeleton, move the joints to fit, test clips, export glb with the clips you pick **verified** (README) [S31]. Runs in a browser or locally with Node.js (the author uses version 24) **verified** [S31]. Last commit 2026-11-29. |
| **Tripo auto-rig** | 8 types (above) | walk/march only for non-humans | in paid plan | **verified** [S24][S25] |
| **Meshy auto-rig** | biped, quadruped | biped library; quadruped list not seen | 5 credits | **verified** [S21] |
| **Hunyuan 3D auto-rig** | "character or animal" | none stated | 10 credits (about $0.20) | **verified** [S30] |
| **AccuRIG 2** (Reallusion) | humanoids, including "beastmen, minotaurs, goatmen, and even birds" (hind legs); no quadrupeds stated | ActorCore library (humanoid) | free | **verified** (page) [S33] |
| **UniRig** (research code, MIT) | any shape (predicts a skeleton) | none | free, needs a GPU and Python | licence **verified** [S32]; quality not checked |
| **Blender Rigify** | ships animal starting rigs (horse, cat, wolf, bird, shark) | none | free | from memory, **guess**: the manual page refused my reader |
| **Auto-Rig Pro** (Blender add-on) | humanoids and quadrupeds | none | $50 Full (result 13) | price **reported** [S39]; quadruped support from memory, **guess** |
| **Anything World** | quadrupeds and others | its own | not checked | I found no primary pricing page; skipped |
| **Cascadeur 2026.3** | added creature animation | you author clips | Indie $19/month (result 14) | **reported** [S39] |

**Mesh2Motion clips per creature** (from the repo's preview files) **verified** [S31]:

| Rig | idle | attack | hit | death | extras |
|---|---|---|---|---|---|
| spider | Idle | Attack, Bite | Hit | Death, Death 2 | Threat, Jump, Eating, Walk |
| kaiju (two-legged monster) | Idle | Attack, Tail Attack | Hit | Death | Roar, Walk, Swim |
| dragon | Idle | Attack, Fire_Breath | Hurt | Death | Roar, Fly, Take_Off, Land |
| snake | Idle | Bite | Hit | Death | Coiled, Side winding |
| shark | Idle | Bite | Hit | Dead Floating | Swim |
| fox (wolf or dog) | Idle, Idle Alert | Bite | none | Death | Howl, Bark, Sneak, Run |
| horse | Idle | Kick, Head_But | none | Death | Rear, Run |
| bird | Idle | none | none | Death | Flap, Glide, Hop |

Spider, kaiju, dragon, snake and shark have the full four-clip set result 15 asks for. No charge loop or stagger loop: those would be made in Blender or Cascadeur, or faked with the existing tween motion **guess**.

## 5. Free monster packs

| Pack | What | Clips | Licence | Fit |
|---|---|---|---|---|
| **Mesh2Motion stock creatures** | 9 low-poly animals and monsters (palette colours) | as above | CC0 [S31] | look is plain, fine as a stand-in; tested in our battle [T2] |
| **Quaternius Easy Enemy Pack** | frog, rat, snake, spider, wasp | movement, attack, jump, death (no hit) | CC0, pay what you want **verified** [S35] | the frog and spider suit a marsh; chibi style |
| **Quaternius LowPoly Animated Monsters** | bat, dragon, skeleton, slime | "punch, attack, jump, flying, walk and other" | CC0 **verified** [S36] | users report clips missing in Unity [S36] |
| **Quaternius Ultimate Monsters** | 50 monsters | "attack, death, running, walking ..." | Sketchfab says CC BY 4.0 and the text says CC0: unclear **verified** (the conflict) [S37] | cute style |
| **Quaternius Bestiary, Dungeon Monsters Kit** | humanoid-rig monsters | retargetable | Quaternius' own licence, partly paid (earlier repo research) [S40] | humanoid rig, so our pipeline can use it |
| **KayKit Skeletons** | 4 skeletons free, Skeleton Golem in the $7.95 tier | basic movement | CC0 **verified** [S38] | humanoid |
| Sketchfab "CC0" filter, itch.io | anything | varies | per model | check every licence by hand; style mixed |

All of these are rounded, low-poly, flat-colour or palette art **verified** (pack pictures and Mesh2Motion files) [S31][S34]. Next to HSR heroes they will look like a different game. A toon material with outlines narrows the gap but does not close it **guess**. Use them as stand-ins and for testing, not as final art, unless the owner moves the whole game to that style.

## 6. Decision table

Time per enemy is for one enemy with four clips, after the first one is working. All **guess** unless a test says otherwise.

| Option | What it gives | Money | Time per enemy | Look next to HSR heroes | Risk |
|---|---|---|---|---|---|
| **A. HSR monsters** (section 2) | real game monsters with every state (idle, skills, hit, death, stagger, appear) | free | 1.5 to 3 h (first: 4 to 8 h) | **same game, same style** | export route untested; clips likely in other blocks; can't be published if the repo goes public |
| **B. Mesh2Motion stock creature** | CC0 spider, kaiju, dragon, snake with four clips | free | **0.5 to 1 h** (tested: [T1][T2]) | plain low-poly, clearly different | style only; safe to publish |
| **C. Own or AI mesh + Mesh2Motion rig** | your own look on a CC0 rig with four clips | $0 to $20 | 3 to 6 h (fit joints, fix weights, colours) | depends on the mesh; needs restyling | skin weight quality on a dense AI mesh unknown |
| **D. AI generation + AI rig** (Tripo, Meshy, Hunyuan) | textured mesh with a rig | $20/month (Tripo or Meshy) or about $0.70 per model on Hunyuan's API | 4 to 10 h (clips must still be made, section 3) | PBR look, must be restyled | no non-human fight clips; free tiers are public or credit-only |
| **E. Quaternius and other free packs** | animated cute monsters | free | 1 h | cute low-poly | some lack hit clips; licence check per pack |
| **F. Author clips in Cascadeur** for any rig | custom clips, charge loops | $19/month | 2 to 4 h per clip set | as good as the hand that makes it | the slowest option |

## 7. Recommendation

**Do A for the two golden-battle enemies, with B as the tested fallback. Leave AI generation (D) until the toon shader exists and a gap appears that HSR cannot fill.**

Why: our heroes are HSR models, so HSR monsters are the only source that matches them without repainting. They are made for a turn-based battle like ours, so they should carry idle, attack, hit and death clips, and many have stagger states for result 15's "broken" look (28 of 442 event files name `Stagger`) **verified** for the count [S13], **guess** for our two picks. Two monsters fit the plan by name and role: Gnaw Sting for the Mire Gnawer and Automaton Grizzly for the plated Hollow Sentinel [S12]. The cost is hours, not money.

If the export route fails (step 3 of section 2.4 can't find the clips, or the axes are wrong after two tries), switch the Gnawer to the Mesh2Motion spider. I ran that in the real battle scene and it played idle, attack, hit and death with no change to game code or skin clip fields [T2].

Two things only the owner can decide:
1. **Publishing.** HSR monsters, like the heroes, are HoYoverse's files from his own install [S10]. If the repo goes public they must stay out of git, and `docs/assets.md` already says not to commit ripped assets [S10]. Mesh2Motion (CC0) has no such problem [S31].
2. **Doomsday Beast as boss** (#9) is a multi-part model (separate hand deaths) **verified** [S13]; Skaracabaz (#10) is likely simpler **guess**. Pick by looking at both.

For all ten enemies later: A for every slot in the table of section 2.2, B or C for any creature HSR lacks, D only if the owner wants new designs.

## 8. What I tested (scratch only, nothing in the game changed)

| # | Test | Result |
|---|---|---|
| T1 | Mesh2Motion kaiju and spider: model glb plus the four clip glbs (Idle, Attack, Hit, Death) merged into one scene by `16-scripts/merge_creature_clips.gd`, Godot 4.8 headless | Every clip track found its bone (0 unmatched). 26 to 33 bones move in each clip. Clip lengths: spider Attack 1.21 s, Hit 0.67 s, Death 1.46 s; kaiju Attack 1.03 s, Hit 0.97 s, Death 4.53 s. **verified** |
| T1 gotchas | The clip files in Mesh2Motion's repo are compressed with `EXT_meshopt_compression`, which Godot 4.8 refuses ("required extension ... is not supported"). `npx @gltf-transform/cli@4 copy in.glb out.glb` (4.5.1) decodes them. After a failed import, Godot kept `valid=false` in the `.import` file even after the fix; delete the `.import` file. Files exported from the Mesh2Motion web app may not be compressed **guess**. | **verified** |
| T2 | A scratch copy of the repo (`git archive` of `5069d6d`), Mire Gnawer skin pointed at the merged spider scene, real `battle.tscn` with autoplay | The view found the `AnimationPlayer`, resolved idle=`Idle`, attack=`Attack`, hit=`Hit`, defeat=`Death`, ultimate=`Attack` through the built-in name list, and played Idle, Attack and Hit in battle; `play_defeat()` played `Death` (1.46 s). No skin clip fields set, no code changed. **verified** |
| T3 | `tools/anim/unity_anim_to_glb.py` on the spider skeleton with a made-up Unity clip: 8 bones named by path, 8 by `path_<CRC32>` | 16 tracks written, clip renamed `Skill01` with `--strip-prefix`, Godot 4.8 imported it and all 16 bones moved. **verified** for the converter on a non-human skeleton; real HSR monster clips **not tested** |
| T4 | `16-scripts/monster_candidates.py` on TurnBasedGameData 4.7.0 | 209 model folders, names, ranks, attack states. **verified** |

**Not tested:** any export from the HSR game files (not available here); `list_monster_assets.py`; how HSR monsters look in Godot; the toon shader on any enemy; any AI generator (each needs an account, which is the owner's to open); Mesh2Motion fitting a rig to our own mesh; the Windows `Godot.exe`.

## 9. What to try first

1. **(10 min)** On the PC: `python3 -I docs/research/results/16-scripts/list_monster_assets.py <map> ~/.claude/skills/hsr-export/hsr_scan.py SW_Minion01_02 W1_Mecha03_00 --tsv monsters.tsv`. Note the battle clip names and blocks.
2. **(20 min)** Export both models with the printed Animator command and look at them in Blender or the Godot import dock. Keep them only if they read well at battle distance.
3. **(30 to 60 min)** Export the Gnaw Sting clips as `.anim`, convert with `unity_anim_to_glb.py --fps 60 --strip-prefix '^Monster_[A-Za-z0-9]+_\d+_'` (section 2.4), import the glb, check a sheet with `tools/anim/sheet.sh`.
4. **(15 min)** In a scratch branch, point `content/skins/mire_gnawer_default.tres` at the scene and set the four `anim_*` names; run a battle.
5. **Stop rule:** if step 3 finds no clips or the body is mirrored after two fixes, use the Mesh2Motion spider instead (30 to 60 min, the T1 and T2 steps), and file the HSR route as a later build item.

## 10. Where I disagree with earlier results

- **Result 15** says "Model work is brief 16" and assumes four clips per enemy plus charge and broken loops [S2]. Agreed. Some HSR monsters have a stagger loop for the broken look; no free or AI source has one.
- **Result 14** points to Cascadeur 2026.3 for creature animation [S39]. Fine for gaps, but buy it only after A and B have been tried: both give clips for free.
- **The pipeline README** "Humanoid only" [S8] reads as a limit of the game. It is a limit of `pipeline.sh` and `import_clip.gd`, not of the battle view [T2]. A short note there would save the next person this search.
- **Wayfinder research 01** [S40] lists Quaternius packs as the free source. Mesh2Motion, newer and CC0, is the better free source for non-human enemies because it has hit clips and many body types [S31].

## Sources

All read 2026-12-14 unless noted. Repo files are at `5069d6d` to `5713478` on `main`.

- [S1] Brief: `docs/research/16-enemy-and-creature-models.md`.
- [S2] `docs/research/results/15-enemy-design.md`.
- [S3] `docs/research/BUILD-ORDER.md` (line 144 "Enemy models wait for the open research brief 16"; line 150 freeze).
- [S4] `docs/research/digest/tooling-design.md` item 4.
- [S5] `game/battle/combatant_view.gd` (CLIP_ALIASES lines 46 to 52, `_setup_model` lines 99 to 138, `_resolve_clip` lines 141 to 157, `play_defeat`).
- [S6] `tools/anim/import_clip.gd` (humanoid core bone list).
- [S7] `tools/anim/unity_anim_to_glb.py` (docstring, `find_bone`, `--strip-prefix`).
- [S8] `docs/pipeline/README.md` (Limits).
- [S9] `.claude/skills/hsr-character-import/SKILL.md` (Part 2, the battle clips).
- [S10] `docs/assets.md`.
- [S11] `assets/enemies/*.tscn`, `content/skins/mire_gnawer_default.tres`, `game/content_types/skin_data.gd`.
- [S12] TurnBasedGameData, commit `957e082a26122ad5a9f41d7b7746a363c7fcef25` (HSR 4.7.0): `ExcelOutput/MonsterTemplateConfig.json`, `ExcelOutput/MonsterConfig.json`, `TextMap/TextMapEN.json`. https://gitlab.com/Dimbreath/turnbasedgamedata
- [S13] Same repo: `Config/ConfigAnimEvents/Monster/Designer/*.json` (442 files).
- [S14] Same repo: `Config/ConfigAbility/Monster/Monster_<folder>_Ability.json` for the ten candidates.
- [S15] Same repo: `Config/ConfigFreeStyle/AnimDesignerEventBakedInfoConfig/Monster/Monster_W2_Beast01_00_FreeStyle_AnimDesignerEventBakedInfo.json`.
- [S16] AnimeStudio, commit `76234e9f6f5a839504f41f9612719529fe2309a5`: `AnimeStudio.CLI/Program.cs`, `AnimeStudio.CLI/Exporter.cs`, `AnimeStudio.CLI/Components/CommandLine.cs`, `AnimeStudio/TypeFlags.cs`, `AnimeStudio/AssetsManager.cs`. https://github.com/Escartem/AnimeStudio
- [S17] `tools/hsr/build_asset_id_index.py`, `tools/hsr/export_welt_effects.py`, `tools/hsr/build_welt_effects_manifest.py`.
- [S18] Meshy, Pricing and credits. https://docs.meshy.ai/en/webapp/pricing (served from a copy dated 2026-10-27)
- [S19] Meshy help, pricing plans. https://help.meshy.ai/en/articles/12062933-meshy-pricing-plans-free-pro-studio-enterprise
- [S20] Meshy help, what is included on the free plan. https://intercom.help/meshy/en/articles/15696428-what-is-included-on-the-free-plan
- [S21] Meshy API, rigging and animation. https://docs.meshy.ai/en/api/rigging-and-animation
- [S22] Meshy API, animation library. https://docs.meshy.ai/en/api/animation-library and https://docs.meshy.ai/api/animation-library.md (copy dated 2026-10-27)
- [S23] Tripo pricing. https://tripo3d.ai/pricing
- [S24] Tripo API, auto rigging. https://developers.tripo3d.com/en/docs/animations-rig.md
- [S25] `tripo-api` 0.1.4 crate, enums (rig types and animation presets). https://docs.rs/crate/tripo-api/0.1.4/source/src/enums.rs (copy dated 2026-11-30)
- [S26] Hyper3D Rodin pricing. https://hyper3d.ai/pricing?lang=en
- [S27] TRELLIS.2-4B model card. https://huggingface.co/microsoft/TRELLIS.2-4B/blob/main/README.md
- [S28] Hunyuan3D-2.1 README. https://raw.githubusercontent.com/Tencent-Hunyuan/Hunyuan3D-2.1/main/README.md
- [S29] CGWORLD, Hunyuan 3D Engine global launch news. https://cgworld.jp/flashnews/01-202512-Hunyuan3DEngine.html
- [S30] Tencent Cloud, HY 3D Global billing. https://www.tencentcloud.com/document/product/1284/75281
- [S31] Mesh2Motion, commit `342da14956893dab0d2a4687588c2ce09f423e01` (2026-11-29): `README.md`, `LICENSE-CC0.MD`, `LICENSE-MIT.MD`, `static/assets/manifest.json`, `static/assets/*`, `static/animpreviews/*`. https://github.com/mesh2motion/mesh2motion-app
- [S32] UniRig, commit `6793c6640ff01c8fb389f3993434124bb43d2933`, `LICENSE` (MIT). https://github.com/VAST-AI-Research/UniRig
- [S33] Reallusion AccuRIG. https://reallusion.com/auto-rig/accurig
- [S34] Quaternius packs list. https://quaternius.com/
- [S35] Quaternius, Animated Easy Enemies. https://quaternius.itch.io/animated-easy-enemies
- [S36] Quaternius, LowPoly Animated Monsters. https://quaternius.itch.io/lowpoly-animated-monsters
- [S37] Quaternius, Ultimate Monsters Pack on Sketchfab. https://sketchfab.com/3d-models/ultimate-monsters-pack-fd72e114d119488da71fe3a16f216c4f
- [S38] KayKit Skeletons. https://kaylousberg.itch.io/kaykit-skeletons
- [S39] `docs/research/results/14-animation-sources-and-motion-generation.md` (its S34, Cascadeur 2026.3) and `13-animation-quality-and-retargeting.md` (Auto-Rig Pro price).
- [S40] `docs/wayfinder/research/01-free-models-and-animations.md`.
- Tools used for tests: Godot 4.8-stable Linux (`6b1d9928d`), `@gltf-transform/cli` 4.5.1, Python 3.13.

## What I could not check

- Anything inside the HSR game files: real clip names, which blocks hold them, skeleton names, axes and materials of monsters.
- The Hunyuan 3D licence text (territory limits) and the Rigify manual (the site refused my reader).
- Quality of AI meshes and of their rigs: every generator needs an account.
- The owner's graphics card, which decides whether local AI generation is possible.
