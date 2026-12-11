# Free humanoid models and animations (research 01)

> **Read this first**
> What this is: where to get free 3D heroes, enemies and animations that share one skeleton, with licenses checked on the sources' own pages (checked 2026-12-11).
> Answer: use Quaternius packs (heroes, enemies and animations are made for one shared "universal humanoid" skeleton), and fill missing clips from Mixamo.
> Next step: download the free "Standard" zips of three Quaternius packs, open them in Godot, and check which clips and models the free part really has (see "Unverified").

## Words used here

- **Rig / skeleton**: the invisible bone structure inside a model. An animation moves the bones.
- **Retargeting**: making an animation made for one skeleton play on another. In Godot 4 you do this in the import window with a **BoneMap** (a table saying "this model's bone X is the standard humanoid's bone Y"). Source: [Godot docs, retargeting 3D skeletons](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html).
- **CC0**: the author gives up all rights. You may copy, change and share it, even for money, without asking. Attribution (a credit line) is not required. Source: [CC0 1.0 deed](https://creativecommons.org/publicdomain/zero/1.0/) ("You can copy, modify, distribute and perform the work, even for commercial purposes, all without asking permission").
- **CC-BY**: you may use it commercially, but you must credit the author, link the license and say if you changed it. Source: [CC BY 4.0 deed](https://creativecommons.org/licenses/by/4.0/).
- **Raw files**: the model or animation files themselves, as opposed to your finished game that contains them.

## Candidates

| Source | Author | License (exact name) | Credit needed? | Formats | Rigged? Skeleton | Style | Includes |
|---|---|---|---|---|---|---|---|
| [Quaternius Universal Animation Library 1](https://quaternius.com/packs/universalanimationlibrary.html) | Quaternius | CC0 (page says CC0; also [itch.io page](https://quaternius.itch.io/universal-animation-library)) | No | FBX, GLB, Blend | "Universal humanoid rig", made for retargeting; itch.io page says compatible with other common rigs such as Mixamo | n/a (animations) | 120+ clips: 8-direction movement, jog, sprint, death, combat, gun, emotes. Free "Standard" has 45 clips; paid Pro $9.99+ and Source $14.99+ have all |
| [Quaternius Universal Animation Library 2](https://quaternius.com/packs/universalanimationlibrary2.html) | Quaternius | CC0 | No | FBX, GLB, Blend | Same universal humanoid rig | n/a | 110-130+ clips (page says both): melee combos, sword, parkour, zombie, idles, emotes. Free Standard has 42 clips ([itch.io](https://quaternius.itch.io/universal-animation-library-2)), including KNOCKBACK, SWORD_REGULAR_A, SWORD_DASH, OVERHAND_THROW, MELEE_HOOK, WAVE |
| [Quaternius Universal Base Characters](https://quaternius.com/packs/universalbasecharacters.html) | Quaternius | CC0 | No | FBX, glTF (+Blend in Source) | Humanoid rig; page says "Compatible with the Universal Animation Library" | Low poly, stylized | 6 base bodies (male/female, 3 proportions) and 20 hairstyles. No clips listed. Free Standard is only part of the kit |
| [Quaternius Modular Character Outfits - Fantasy](https://quaternius.com/packs/modularcharacteroutfitsfantasy.html) | Quaternius | CC0 | No | FBX, glTF (+Blend in Source) | Humanoid rig; compatible with Universal Animation Library and Universal Base Characters | Low poly fantasy | 12 outfits from 62 parts, 3 color textures each. Free Standard is only part of the kit |
| [Quaternius Characters - Fantasy Races](https://quaternius.com/packs/charactersfantasyraces.html) | Quaternius | Page label "QAL" (Quaternius Asset License, see below) | No | FBX, GLB | Humanoid rig; compatible with Universal Animation Library | Low poly fantasy | 12 player models (6 male, 6 female, 3 color variants each) in the full kit. No animations listed. Free part is partial |
| [Quaternius Bestiary - Dungeon Monsters Kit](https://quaternius.com/packs/bestiarydungeonmonsterskit.html) | Quaternius | Page label "QAL" | No | FBX, GLB (+Blend in Source) | Humanoid rig; "compatible with the Universal Animation Library" | Low poly | 7 enemy models with weapons, 3 color variants each. Free part is partial |
| [Quaternius RPG Character Pack](https://quaternius.com/packs/rpgcharacters.html) | Quaternius | CC0 | No | FBX, OBJ, Blend, glTF | Rigged, but rig type not stated | Low poly fantasy | 6 characters, marked "Animated" (clips not listed) |
| [Quaternius Ultimate Modular Men](https://quaternius.com/packs/ultimatemodularcharacters.html) | Quaternius | CC0 | No | FBX, OBJ, Blend | Rig type not stated | Low poly | 11 characters, 24 animations |
| [Quaternius license page (QAL v1.0)](https://quaternius.com/license.html) | Quaternius | Quaternius Asset License v1.0 (last updated 8/28/2026) | No ("No attribution is required") | n/a | n/a | n/a | See "Risks": you may ship the assets inside a game, but not redistribute the asset files on their own |
| [Mixamo](https://www.mixamo.com/) | Adobe | Adobe's Mixamo terms (not a Creative Commons license) | No (see Unverified) | FBX | Auto-rigs humanoids to a Mixamo skeleton; Godot's humanoid BoneMap auto-maps its bone names | Realistic / semi-realistic | Free with an Adobe ID. Thousands of clips: hit reactions, death, spells, victory poses, sword attacks. A few stock characters |
| [Kenney Animated Characters Protagonists](https://kenney.nl/assets/animated-characters-protagonists) | Kenney | CC0 | No | Not stated on page | Not stated | Stylized low poly | 10 assets, tagged "Animated" |
| [Kenney Mini Characters](https://kenney.nl/assets/mini-characters) | Kenney | CC0 | No | Not stated on page | Not stated | Chunky mini | 40 assets, tagged "Animated" |
| [Poly Pizza](https://poly.pizza/) | Many authors (including Quaternius and Kenney) | Per model: CC0 or CC-BY (not verified on the site's own pages, see Unverified) | CC0 no, CC-BY yes | GLB (not verified) | Mostly not rigged | Low poly | 10,800+ models, few rigged humanoids |
| [Sketchfab](https://sketchfab.com/) | Many authors | Per model: CC0 or CC-BY are the safe ones | CC-BY yes | glTF download | Varies, almost never matches one shared skeleton | Everything | Needs per-model checking; poor fit for "one shared skeleton" |
| [OpenGameArt](https://opengameart.org/) | Many authors | Per asset (CC0, CC-BY, CC-BY-SA, GPL and more) | Depends | Varies | Varies | Varies | Hosts a copy of Quaternius' [Universal Animation Library](https://opengameart.org/content/universal-animation-library) (CC0). Other assets mix licenses |
| [Godot Asset Library / store](https://store.godotengine.org/asset/quaternius/universal-animation-library/) | Quaternius (listing) | CC0 1.0 | No | Godot add-on | Universal humanoid rig | n/a | Free Standard version of the Universal Animation Library, 120+ clips advertised, "a portion" of the models and no Godot project. Last updated 10 June 2026 |

## Recommendation

**Pick: Quaternius for bodies and the base animation set, Mixamo only to fill gaps.**

1. **Heroes (6)**: from Universal Base Characters (6 bodies, 20 hairstyles) dressed with Modular Character Outfits - Fantasy (12 outfits). Both are CC0 and both state they work with the Universal Animation Library, so all six heroes share one skeleton. Alternative: the 12 Fantasy Races models (QAL license).
2. **Enemies (3-4)**: Bestiary - Dungeon Monsters Kit (7 monsters on the same humanoid rig, says it is compatible with the Universal Animation Library). Fallback: recolor or re-dress base characters as enemies.
3. **Animations**: Universal Animation Library 1 and 2 (CC0). Start with the free Standard zips. They have idle poses, sword attacks, a throw (a ranged-like action), a knockback (can serve as the hit reaction) and death (library 1 lists death clips).
4. **Gaps**: a magic cast, a victory pose or a proper hit reaction may be missing from the free parts. Get them from Mixamo (free with an Adobe ID), download as FBX, and retarget to the humanoid skeleton in Godot with a BoneMap. Or buy Pro ($9.99+) or Source ($14.99+) for one library; the full set is likely to contain more.

Why: one author, one rig, packs that say they work together. This avoids the biggest beginner trap, which is mixing models with different skeletons. CC0 means no legal paperwork for the CC0 packs.

Beginner steps in Godot: import the GLB, open Advanced Import, pick the Skeleton3D, make a BoneMap with `SkeletonProfileHumanoid`, check there are no red warnings, then use Rest Fixer. Save the animations once as a shared AnimationLibrary and reuse it on every character ([Godot retargeting doc](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html)).

## Risks

- **Two licenses inside one author.** Quaternius' own license page ([quaternius.com/license.html](https://quaternius.com/license.html)) is the "Quaternius Asset License v1.0". It allows personal, educational and commercial use in a game and says no credit is needed, but forbids reselling or redistributing the assets "as a standalone asset, asset pack" or similar. Some pack pages say CC0 (no such limit), others say "QAL" (Fantasy Races, Bestiary). The license page says nothing about CC0. Check the label on each pack you download and save a screenshot or copy of the page.
- **Public repo = redistribution.** If the game repo is public on GitHub, committing raw model files can count as redistributing them. For CC0 packs this is fine. For QAL and for Mixamo it is not safe (Mixamo: see next point). Keep non-CC0 raw files in a private repo, or leave them out of git. A game shared with a few friends as a built game is fine.
- **Mixamo terms.** Adobe's own FAQ page returned "403 Forbidden" to my tools, so I could not read it first-hand. Secondary quotes of it say characters and animations are royalty-free for personal, commercial and non-profit projects, including video games. An older Adobe community post says the one thing you cannot do is distribute the raw character and animation files, and that credit is not required ([Adobe community FAQ post, 2022](https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/m-p/13234775)). Read the current terms yourself before publishing.
- **Free parts are partial.** Every Quaternius free "Standard" download is a portion of the kit. The hero and enemy counts you need may need the paid "Source" tier (Patreon or direct purchase). Price of Pro and Source for the character packs was shown as an image, so I could not read it.
- **Skeleton and pose mismatches.** Even "compatible" rigs can have different rest poses. Godot's retargeting doc warns that Overwrite Axis can "produce horrible results" if the original bone rest matters, and that Fix Silhouette may not fix big differences. Test one animation on one model before importing everything.
- **Root motion.** UAL ships two versions (with and without root motion). A turn-based game that moves characters by code wants the version without root motion.
- **Style clash.** Mixamo clips are realistic and suit stylized low-poly bodies, but exaggerated poses can look stiff. Check visually.
- **No ripped assets.** Everything listed above comes from the author's own site or Adobe's own service. Do not use Sketchfab or OpenGameArt files without reading the license on that file's page.

## Unverified

- **Adobe's official Mixamo FAQ text.** `helpx.adobe.com/.../mixamo-faq.html` blocks automated fetches (403). The claims above come from a web-search snippet quoting it and an older Adobe community post. Open the page in a browser and confirm.
- **Exactly which hero and monster models are in the free Standard zips** of Universal Base Characters, Modular Outfits, Fantasy Races and Bestiary. The pages say "a portion" or "60-70%" without a list.
- **Which clips exist** for magic cast, victory pose and a dedicated hit reaction. Library 1's page lists death and "combat"; library 2's free list has KNOCKBACK, sword attacks and OVERHAND_THROW but no spell cast or victory name. Check in Godot, or in Quaternius' animation viewer (linked from the [OpenGameArt page](https://opengameart.org/content/universal-animation-library); I did not open it).
- **The skeleton of Kenney's character packs** and their file formats (the pages do not say).
- **Poly Pizza's license rules.** The site's about, FAQ and terms pages I tried returned "404", so I only have indirect evidence that models are CC0 or CC-BY per model. Check the license on each model page.
- **Sketchfab and OpenGameArt license terms.** Sketchfab's licenses page covers only its own paid license; the OpenGameArt FAQ returned 403. Check per-asset license badges.
- **Quaternius license mismatch.** The license page (QAL v1.0, dated 8/28/2026) does not mention CC0, while several pack pages and itch.io pages say CC0. I cannot tell whether CC0 packs were relicensed or whether older pages are out of date. Safest reading: treat QAL's restrictions as the minimum for everything from Quaternius.
- **Whether the free Godot Asset Library copy of UAL is the same** as the quaternius.com Standard zip (its listing is flagged "unstable", version Standard-1.0).

## Sources

- Quaternius, Universal Animation Library: https://quaternius.com/packs/universalanimationlibrary.html
- Quaternius, Universal Animation Library 2: https://quaternius.com/packs/universalanimationlibrary2.html
- Quaternius, Universal Base Characters: https://quaternius.com/packs/universalbasecharacters.html
- Quaternius, Modular Character Outfits - Fantasy: https://quaternius.com/packs/modularcharacteroutfitsfantasy.html
- Quaternius, Characters - Fantasy Races: https://quaternius.com/packs/charactersfantasyraces.html
- Quaternius, Bestiary - Dungeon Monsters Kit: https://quaternius.com/packs/bestiarydungeonmonsterskit.html
- Quaternius, RPG Character Pack: https://quaternius.com/packs/rpgcharacters.html
- Quaternius, Ultimate Modular Men: https://quaternius.com/packs/ultimatemodularcharacters.html
- Quaternius license (QAL v1.0): https://quaternius.com/license.html
- Quaternius on itch.io (UAL 1 and 2): https://quaternius.itch.io/universal-animation-library and https://quaternius.itch.io/universal-animation-library-2
- Godot store listing of UAL: https://store.godotengine.org/asset/quaternius/universal-animation-library/
- OpenGameArt copy of UAL: https://opengameart.org/content/universal-animation-library
- Kenney support page (CC0, "Attribution is not required"): https://kenney.nl/support
- Kenney packs: https://kenney.nl/assets/animated-characters-protagonists and https://kenney.nl/assets/mini-characters
- Mixamo: https://www.mixamo.com/ and Adobe FAQ https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html (blocked to my tools)
- Adobe community post on Mixamo licensing (2022): https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/m-p/13234775
- CC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/
- CC BY 4.0: https://creativecommons.org/licenses/by/4.0/
- Godot, retargeting 3D skeletons: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html
- Poly Pizza: https://poly.pizza/
- Sketchfab licenses page: https://sketchfab.com/licenses
