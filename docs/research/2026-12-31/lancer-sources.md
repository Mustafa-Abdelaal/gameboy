# Lancer (Cu Chulainn): where to get a body and moves

Searched 31 December 2026. Nothing was downloaded: every download is your click.

## Short answer

- **Body:** the Honkai: Star Rail (HSR) model in the installed game. Ready-made and free.
- **The HSR export alone is not enough.** It has no attacks, no hit or defeat animation, and I found no spear in his files.
- **Moves to use now:** borrow spear attacks from an HSR spear hero (Dan Heng).
- **His own moves:** Fate/Grand Order's are the best free lead, but getting them into our game is a hassle and I have not seen it done.

## Words used here

- **Model or body:** the 3D shape of the character.
- **Rig:** the skeleton inside a model, which lets it move.
- **Clip or animation:** one saved movement, such as one spear thrust.
- **Retargeting:** moving a clip made for one skeleton onto another. Some hand fixing is usual.
- **Rip:** files pulled out of a game by a fan.
- **FBX, PMX, VMD:** file types. FBX is the common 3D one; PMX is a model and VMD a movement for MikuMikuDance (MMD), a free fan animation program.
- **Difficulty:** "ready" means our tools already handle it, "stitching" means some hand work, "hassle" means new tools and a lot of hand work.

## What we already have: Honkai: Star Rail

- **What:** the Fate crossover (version 3.4, July 2025, from web search summaries). He is a story character, not a playable hero.
- **Holds:** body, 10 texture pictures, and 29 clips: walking, turning, standing, talking and posing. Also face expressions, including hit and stunned faces. **No attack, hit or defeat body clips, and no weapon model in his folder.**
- **How I know:** the export tool's list of files in the installed game. I searched by the name "lancer", so a clip filed under another name could be missed.
- **A lead for the spear:** the game has two effect pieces named `eff_faterin_gaebolg`. They may contain a spear shape (not checked).
- **Export folder:** `/mnt/f/Projects/gameboy/inbox/hsr_exports/lancer/avatar_00/` exists, but `anim`, `model` and `textures` were all still empty at 22:04. No export program was running then.
- **Format, price, difficulty:** FBX model and Unity clip files, free, ready (body).

## His own moves: official games

### Fate/Grand Order (mobile, free to play)

- **Holds:** a 3D battle body for each version. From memory, with a full set of attacks including his Noble Phantasm (big special move).
- **Watch them:** [FateViewer](https://katboi01.github.io/FateViewer/), a web page that shows FGO models and animations ([its source](https://github.com/katboi01/FateViewer)). I could not run it, so open it and check that Cu Chulainn's attacks play. Good as a reference even if we never export them.
- **Get them out:** [a fan viewer and extractor](https://github.com/StableSteady/FATE) that takes servant files listed by Atlas Academy (a public FGO database) and needs a special build of AssetStudio (a free program that opens Unity game files). No ready-made download; it has to be built from code.
- **Format, price, difficulty:** Unity game files, free, hassle. The bodies are low-detail and would look different from our HSR heroes, so take the clips, not the body.

### Fate/Extella Link (PC, PS4, Vita, Switch; he is playable)

- **Holds:** body, motions and textures, according to [a ripping guide](http://mechanicalsaviour.blogspot.com/2019/04/fate-extella-link-model-rip.html). His combos, ending in a spear throw, are described in this [play-through](https://lparchive.org/Fate-extella/Update%2073) ([part 2](https://lparchive.org/Fate-extella/Update%2074)).
- **Tools:** the guide points to a plugin for Noesis (a free model converter). It said its download links were being set up again, so they may not work.
- **Format, price, difficulty:** the game's own files. **The game costs money** unless you already own it. Hassle.
- **Ready-made fan packs:** two Steam Workshop items ([one](https://steamcommunity.com/sharedfiles/filedetails/?id=1849499458), [two](https://steamcommunity.com/sharedfiles/filedetails/?id=1849505741)). Steam's public data service answers "not found" for both, so treat them as gone.

### Fate/unlimited codes (fighting game: arcade 2008, PS2, PSP)

- **Holds:** a full one-on-one fighting moveset, which is the closest match to what we need. That he is playable is partly from memory.
- **Bodies:** [The Models Resource, PSP page](https://models.spriters-resource.com/psp/fateunlimitedcodes/). A search result says it lists Lancer. The site refused my visit, so open it yourself. From memory it has bodies only.
- **Moves:** I found no tool that pulls his animations out ([a rebuild project](https://github.com/elprogramadorloco-arch/fuc-recomp) exists, but it is not an extractor).
- **Price, difficulty:** old paid game, hassle. Use videos of it as a reference.

### Other games

| Game | What it holds | Difficulty |
|---|---|---|
| Fate/Extella (the first one) | He appears (from memory); no rip found | Hassle |
| [Fate/Samurai Remnant](https://gematsu.com/2023/07/fate-samurai-remnant-seven-minutes-of-gameplay-tamamo-aria-and-cu-chulaain-to-appear) (2023, paid) | He appears, the most detailed recent model; no rip or mod of him found | Hassle |
| Fate/Extra and Extra CCC (PSP) | He appears as Lancer (from memory); old low-detail models | Hassle |
| FGO Arcade | 3D (from memory); no rip of him found | Hassle |

## Fan-made bodies

These are bodies for posing. I found none that come with his own attacks.

| Find | What it holds | Format, price | Difficulty |
|---|---|---|---|
| [MMD Lancer by 望月人見](https://3d.nicovideo.jp/works/td79185) | Body, normal outfit and a casual one | PMX (likely), free; the site may need an account | Stitching |
| [MMD Alter](https://bowlroll.net/file/160009) | Alter version body | PMX (likely), free; may need an account | Stitching |
| [MMD model on DeviantArt](https://www.deviantart.com/bak09/art/Cu-Chulainn-1-MMD-PMX-1000301337) | Body | PMX, paid (Patreon only) | Skip |
| [VRChat model on VRCMods](https://vrcmods.com/download/814) | Body | Unity package, about 2 MB, free, has a "prove you are human" check | Stitching |
| [VRChat share on DeviantArt](https://www.deviantart.com/isuraerujpw/art/Cu-Chulainn-Knuckles-VrChat-724404399) | A joke mix with another character (by its title) | FBX, free, 2018, link may be dead | Skip |

- **Nexus Mods** (a game mod site, searched through its official interface): no character model of him, only spear mods.
- **Sketchfab** (a 3D model site): no downloadable Cu Chulainn character.

## The spear (Gae Bolg), if HSR has none

Free on Sketchfab under a "credit the author" licence (downloading needs a free account, from memory):

- [Low-poly, game-ready](https://sketchfab.com/3d-models/none-4e44d16cb86a486d8cb78abe6a08436b) by Indianarmourer, about 2,000 faces (small and light). **My pick.**
- [Another](https://sketchfab.com/3d-models/none-87b453c2ad5c4c638b6606e2b4cc6f0c) by TomasPeralta, about 18,000 faces.
- [A very detailed one](https://sketchfab.com/3d-models/none-b92555eef0b2433d81e72ef8dd038c3d) by nikkomatreo01, about 520,000 faces (too heavy).

## Borrowed moves (the quick way)

- **HSR spear heroes**, such as Dan Heng (from memory; I have not listed his clips). Same export tool and the same kind of skeleton as Lancer's, so they should fit with the least work. Free, ready to stitching.
- Our game also has a "shield and spear" weapon group used by three heroes (Mash, Garrow, Tamsin). I did not look at what its moves show.

## Japanese voice lines

His FGO voice is Nobutoshi Canna. Use the Japanese recordings, with these English texts as subtitles (they are the English release's own translation).

- **Listen:** [his voice page](https://apps.atlasacademy.io/db/JP/servant/17/voice-lines) (the page answers, but I could not see its contents).
- **Direct links:** `https://static.atlasacademy.io/JP/Audio/Servants_300100/0_B010.mp3` (I checked this one exists). Change the file name for the other lines; the two Noble Phantasm files are under `NoblePhantasm_300100`.
- **Full list with links:** [his data](https://api.atlasacademy.io/nice/NA/servant/300100?lore=true) (these links are the English release's copy of the same recordings).

| Moment | File | English text |
|---|---|---|
| Attack | `0_B010`, `0_B020`, `0_B030` | Sh! / Hmph! / Here! |
| Extra attack | `0_B040` | There we go! |
| Skill | `0_B080`, `0_B090` | Okay, let it rip! / This red thorn is just the wild rose. |
| Battle start | `0_B100`, `0_B110` | Yeah, come at me. / You might entertain me a little. |
| Victory | `0_B120`, `0_B130` | What, over already? / Huh? Is that all you got? |
| Hurt | `0_B140`, `0_B150` | Tch! / That hurts! |
| Defeated | `0_B160`, `0_B170` | I messed... up... / Wait, time out. |
| Picking an attack | `0_B180`, `0_B190`, `0_B200` | Hey! / Let's go! / Leave it to me! |
| Before the big move | `0_B210` | You asked for a cursed, red spear? |
| Big move | `0_B050`, `0_B051` | Your heart is mine! / Gae Bolg! |

## Skipped or not checked

- **Skipped, they refused automated visits:** the Fandom wikis, The Models Resource, StrategyWiki, and the Japanese Fate MMD model index (atwiki), [which you can open yourself](https://w.atwiki.jp/fatemmd/pages/12.html).
- **Not checked:** whether any download link above still works, what is inside the fan files, MMD spear movements, and FGO Arcade and Fate/Extra files.

## My pick

1. **Body:** HSR `lancer`.
2. **Spear:** try the HSR `gaebolg` effect pieces first; if they hold no spear, the low-poly Sketchfab one.
3. **Moves now:** borrow from Dan Heng, shaped by watching FGO's versions.
4. **His own moves later:** open FateViewer. If his attacks look worth it, try getting the clips out of FGO. Go the Fate/Extella Link way only if you already own that game.

## Your clicks

1. Open [FateViewer](https://katboi01.github.io/FateViewer/) and look for Cu Chulainn.
2. Say whether you own Fate/Extella Link.

## Update, 31 December, late evening: Extella Link and FGO

You said Cu Chulainn's attacks play in FateViewer, and that you own Fate/Extella Link but it is not downloaded. Nothing was downloaded for this update either.

### Short answer

- **Best find:** FGO's Lancer is one public 5.6 MB file that very likely holds his body and his animation clips. A ready-made free program turns it into an FBX file that Blender opens. This corrects the earlier part of this page, which said the tool had to be built from code.
- **Extella Link:** I found his body and spear online, but **no ripped animations for him**.
- **Not tested:** nobody here has opened the FGO file yet.

A few more words used below:

- **glb:** a single-file 3D format that Godot reads well. A helper can turn an FBX into a glb.
- **XPS (XNALara):** a free fan program for posing models, with its own model file type that Blender can open with an add-on (a small plug-in).
- **Noesis:** a free program that opens many games' model files and saves them as other types.
- **AnimeStudio:** the export program already on your PC, the one we use for Star Rail.

### What I found

| Find | What it holds | Account? | How sure |
|---|---|---|---|
| [FGO Lancer file](https://static.atlasacademy.io/JP/Servants/300100/300100) (Atlas Academy, a public FGO database) and [its texture picture](https://static.atlasacademy.io/JP/Servants/300100/textures/300100.png) | 3D body with skeleton and clips, in the game engine's own packed file (Unity) | No | File exists (checked). Contents: fairly sure, not opened |
| [Ready-made FGO extractor](https://github.com/StableSteady/AssetStudio/releases/tag/v1.0), `AssetStudioCLI.zip`, 23 MB | Turns that file into `chr.fbx` with every clip in it, plus textures | No | Read its code; not run |
| [Extella Link Cu Chulainn on DeviantArt](https://www.deviantart.com/kaiserraiser/art/F-EL-Cu-Chulainn-793694256) by kaiserraiser | Body and Gae Bolg spear, XPS type, can be posed, **no animations** | Yes, to download. Free | Sure (read the page) |
| [Partial copy of Extella Link's files on GitHub](https://github.com/1234uiojkm/fate-extella-link-extract) | Models and textures (`.mdl`, needs Noesis and a plug-in). **No movement data** in its file list | No | Sure about no movement data. I did not work out which numbered model is him |
| [Extella Link rip post](http://mechanicalsaviour.blogspot.com/2019/04/fate-extella-link-model-rip.html) by Mechanical Saviour | Tools package; the post also lists models and "motion" | No (likely) | Low: the post says its links are still being redone |
| [Guilty Gear mod using Samurai Remnant's Lancer](https://gamebanana.com/mods/514742) on GameBanana | His newest, most detailed body, fitted to another character. No animations mentioned | No (likely) | Read its listing only. Much hand work to get him out |

Other games: I found no ripped animations of him from Fate/Extella (the [first game's rip post](http://mechanicalsaviour.blogspot.com/2018/01/fate-extella-3d-model-rip.html) has FBX packs but does not list characters, and its links may be dead), Samurai Remnant, unlimited codes or FGO Arcade. From memory, the Melty Blood games are flat drawings and he is not in them. The two Steam Workshop packs are gone.

### FGO: is it 3D, and can the clips come out?

**It is 3D with a skeleton, not flat drawings moved around.** The evidence: the extractor saves a model with bones and clips to FBX, a [second fan viewer](https://github.com/StableSteady/FATE) loads bones from that file, and FateViewer has a 3D camera. I have not seen the file myself. The models are low-detail with painted textures, and there may be spare face or hand pieces stacked on top of each other that we have to hide.

**How FateViewer gets them:** its [source page](https://git.japari.cafe/katboi01/FateViewer) is a Unity project whose short readme does not say where the files come from. It has no save or export button that I know of. The other viewer downloads from Atlas Academy at the address in the table, so we can use that same file.

**Saving it out:**

1. You download the file (one click).
2. A helper tries to export it with AnimeStudio, which is already on the PC and can save a model with clips as FBX. Untested on FGO.
3. If that fails, we use the ready-made extractor. You download the zip, unzip it, and drag the `300100` file onto `AssetStudioCLI.exe`. It writes `chr.fbx` next to the file. It is made for .NET 6 (a free Microsoft runtime, the support files a program needs to start) and your PC has .NET 10 only, so Windows may ask you to install .NET 6. It is a small program by an unknown author, so scan it first.
4. Blender opens the FBX. A helper moves the clips onto the Star Rail body (retargeting). The two skeletons differ, so expect hand fixing.

His big move (Noble Phantasm) may or may not be in the same file, and the spear may need the Sketchfab one.

### Recommendation

Easiest route to his own attacks on a 3D body:

1. **FGO clips on the Star Rail body.** Your clicks:
   - Make the folder `F:\Projects\gameboy\inbox\lancer_fgo`.
   - Click [the Lancer file](https://static.atlasacademy.io/JP/Servants/300100/300100) and save it there. It is named `300100`, with no file ending.
   - Tell a helper it is there. Only if AnimeStudio fails: download [the extractor zip](https://github.com/StableSteady/AssetStudio/releases/download/v1.0/AssetStudioCLI.zip) and do step 3 above.
2. **Your own copy of Extella Link.** Better-looking moves, much more work. Your click: install the game. Whether any free tool reads its movement files is not confirmed.
3. **Everything else** (unlimited codes, Samurai Remnant): not worth it now. No clicks.

**Meanwhile, do not wait:** build him with the Star Rail body and Dan Heng's spear clips as planned (no clicks), and swap in FGO's moves if the file works out.

### Not opened or not checked

- **Nothing was downloaded or run.** I only asked the Atlas Academy server whether the file exists and read its small contents list.
- **Refused or failed:** Reddit is closed to the search tool; The Models Resource refused earlier; a Steam page answered "too many requests"; Atlas Academy's servant data page gave a server error. I did not try to get round any of these.
- **Not searched properly:** VG-Resource forums (my searches found nothing there). Open3DLab: one search, no Cu Chulainn. Sketchfab and Nexus were covered earlier.
- **Not opened:** the DeviantArt pack, the Google Drive tools package, the GitHub model files and the GameBanana zip.
