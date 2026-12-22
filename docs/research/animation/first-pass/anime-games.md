# How anime-style 3D games animate their characters (first pass, 2026-12-22)

> **Read this first**
> 1. The best hard facts come from Arc System Works (Guilty Gear), CyberConnect2 (Naruto), Zenless Zone Zero and Wuthering Waves. For Honkai: Star Rail and Genshin Impact we found nothing from the developers about body animation.
> 2. The shared recipe: **pose by hand, hold the strong poses, move very fast between them, cheat the shape and the camera for that one view.**
> 3. Cheapest wins to try: held poses, hit stop, camera moves per attack, short screen flashes, swapped faces. The "how to copy" notes are our own suggestions and have not been tested.

**How sure we are**
- **verified**: we opened the page, and it is the makers or their official material. Pages were read through a summarising tool, so check the original before quoting word for word.
- **reported**: second hand (a journalist, a fan summary, an outside expert, or a search-result summary of a page we could not open).
- **guess**: our own reasoning, or an outside author who says he is guessing.

Numbers in brackets like [8] point to the source list at the bottom.

**Words used all through**
- **Frame**: one still picture. **Frame rate**: how many different pictures per second.
- **Keyframe**: a pose the animator sets by hand. **Interpolation**: the computer filling in the pictures between two keyframes.
- **Held frame** (or hold): the same pose stays on screen for several frames.
- **Hand keyed**: a person poses every movement. **Motion capture** (mocap): recording a real performer's movement.
- **Bone**: an invisible stick inside the model that moves part of it. **Rig**: the whole set of bones and controls.
- **Mesh**: the visible 3D surface of the model.
- **GDC** and **CEDEC**: large game developer conferences (GDC in the US, CEDEC in Japan).

---

## Guilty Gear Xrd (Arc System Works)

**What stands out:** a 3D game that looks like hand-drawn animation.

- Animators set every frame by hand and do not let the computer fill in between. **verified** [8][9]
- The rig has many bones, so a pose can be reshaped to look like a drawing. Face outlines and arm lines are changed to suit the camera angle. **verified** [8]
- Extra small model pieces are placed to draw a particular shadow or wrinkle. **verified** [8]
- In cutscenes: **bone scaling** (making a bone, and the body part with it, bigger, smaller, longer or thinner) stretches a punching arm or bends a kicking leg. Parts near the camera are made bigger, far parts thinner and longer. Body thickness, limb length and hair are adjusted frame by frame. **verified** [10]
- In cutscenes the camera slides sideways while background layers shift, instead of circling the character, because circling gives away that it is 3D. **verified** [10]
- The face has its own light so it stays bright and clean, and shading is tuned by hand. **verified** [9]
- About 500 bones per character. Some parts are swapped for separate meshes (a character's hair turning into another shape). Hit effects are flat pictures that change every frame. Smooth full-rate animation was tried and dropped because it looked too 3D. **reported** [11]
- Cutscenes run at 15 different pictures per second. **reported**, from a forum thread [12]
- We could not open the official talk handout [30]. It is the first thing to read in a deeper pass.

**A small project could copy:** held poses without interpolation on attacks, scaling a fist or foot for one or two frames, a fixed light for faces.

## Guilty Gear Strive (Arc System Works)

- Keeps the limited-animation look (**limited animation**: fewer, stronger drawings, as in TV anime), most visible in cutscenes and big attacks, with more expressive faces. **reported** [13]
- The camera now moves even during normal play, which the team had avoided before. **reported** [13]
- We found no frame-level or bone-level statements about Strive.

**A small project could copy:** a small camera move on ordinary attacks, not only on ultimates.

## Dragon Ball FighterZ (Arc System Works)

- Built on the Xrd methods. **reported** [15]
- The camera moves during some special moves, because these 3D models are hard to make look good from the normal side view. **reported** [15]
- Uses limited animation on purpose: more frames would make the models read as 3D. **reported** [16]
- Dust and smoke are a series of 3D shapes swapped one after another, like a **flipbook** (pages flipped to make movement). Because they are 3D, they still look right when the camera moves. **verified** [14]
- Raised broken ground is built in advance and only revealed where a blast lands. **verified** [14]
- Characters ignore the engine's normal lighting; each fighter gets its own light direction. **verified** [14]
- An animator's video (Daniel Floyd, about 17 minutes) breaks down this game and Xrd [31]. We could not read its transcript. Worth watching.

**A small project could copy:** flipbook smoke, pre-built ground damage, camera moves to hide bad angles.

## Granblue Fantasy Versus (Arc System Works with Cygames)

- Must run at 60 frames per second. Long hair and capes were the hardest part. **verified** [17]
- Each character's walk and defeat animation is designed to show personality (one proud character walks with his chin up). **verified** [17]
- Faces that distorted when turned were fixed by moving the eyes and nose for that particular shot. **verified** [17]
- Camera zooms are kept for certain moves only, so they do not hide the action. **verified** [17]
- An existing knocked-down animation was reused for a "fear" effect. **verified** [17]

**A small project could copy:** reuse one reaction animation for several effects; give each character one personality pose.

## Naruto Ultimate Ninja Storm (CyberConnect2)

**What stands out:** tries to look like the TV anime, including its distortions.

- Limbs are bent past what a real joint allows, and parts close to the camera are blown up out of proportion. **verified** [18]
- Faces use their own non-human bone layout for wild anime expressions. Eyes and mouths are switched between prepared versions instead of simulated. **verified** [18]
- **Smear** (a stretched or broken shape that shows fast movement): extra triangles at the ends of the limbs are moved by physics (the computer simulating weight and swing), then fixed by hand where needed. The goal is that a paused frame still looks good. **verified** [18]
- They say the strength of Japanese limited animation is timing: put the movement where it matters and ease off elsewhere. **verified** [18]
- A motion team invents each character's moves from the manga and anime, spends months per character and throws away many drafts. **verified** [19]
- Some flame effects were drawn by hand frame by frame because simulation looked too real. **reported** [20]
- Storm 2 used blur on punches and twisting camera paths. **reported** [21]
- Animators watched the TV series to match its pacing. **reported** [22]
- Storm 4 talk: damage marks are stickers attached to bones, and many effects are **billboards** (flat pictures that always face the camera). **verified** [23]

**A small project could copy:** swapped eyes and mouths, a smear shape on the fist or weapon, oversized near limbs.

**Demon Slayer: The Hinokami Chronicles** (same studio): we found nothing from the developers about how it is animated.

## Zenless Zone Zero (HoYoverse)

**What stands out:** very expressive, hand-made combat.

- Little motion capture: only some idle poses and background characters. Fighting moves are hand keyed because mocap struggles to show force and depends on the actor. **verified** [2]
- Animators act moves out themselves and film reference (one lay on the floor to copy a crouching cat). They also study a character's real skill, such as boxing or skating. **verified** [2]
- Cinematics use a richer rig built on top of the game one, with dozens of face controls and limbs that can be scaled freely. **verified** [2]
- Hair and clothes are partly simulated, but in action scenes much is fixed by hand, frame by frame. **verified** [2]
- They often make several versions of a moment and pick the best. **verified** [2]
- The animation team has sometimes proposed movement ideas first and built the character around them. **reported** [3]

**A small project could copy:** write down each character's "real skill" and personality before animating; make two or three versions of a key attack and pick one.

## Honkai: Star Rail (HoYoverse)

**Nothing found from the developers about animation.** What we have is an outside effects artist studying ultimate and skill cutscenes by eye. He marks most of it as "maybe".

- Archer's ultimate: lightning changes shape every frame; the camera jumps back almost instantly with **radial blur** (streaks pointing out from the centre); just before the explosion the screen flashes to inverted black and white; the background is swapped for a special one. **guess** (the artist's observation) [24]
- Bronya's skill: eased camera moves, a short held close-up on the boots, hair and clothes swing once and then settle, motionless copies stand in for soldiers, the background nearly whites out at the climax. **guess** (the artist's observation) [25]

**A small project could copy:** the inverted flash, the held close-up, one hair swing then stillness.

**Best next step (our suggestion):** this project can export HSR animation clips. Reading those files would show directly how often keys are placed, whether bones are scaled and how long poses are held. That beats any article.

## Genshin Impact (HoYoverse)

**Nothing found from the developers about body animation.**

- The 2021 GDC talk by the producer is about art direction, not animation. **reported** [26]
- At least one professional mocap performer has worked on the game, so some motion capture is used. We do not know how much. **reported** [27]

**A small project could copy:** nothing confirmed.

## Honkai Impact 3rd (HoYoverse)

A 2018 Unite talk (Unite is the Unity engine's conference) is mostly about drawing style. The animation-related points, all **verified** [1]:

- Faces use **blend shapes** (saved alternative versions of the mesh that can be faded in), with separate sets for eyes, brows and mouth.
- Bad-looking bent joints are fixed with blend shapes that fade in by joint angle, sometimes with extra bones.
- Fluids and destruction are recorded in other software and played back.

Nothing found about how body moves are made.

**A small project could copy:** separate eye, brow and mouth sets, so a few pieces make many faces.

## Wuthering Waves (Kuro Games)

From developer conversation videos, written up on TapTap, all **verified** [4]:

- Used more motion capture than before. In some scenes the voice was recorded first and the performer moved to its rhythm.
- A puppet character's first capture looked like a zombie and needed several rounds of revision.
- A wooden-puppet enemy gets its jerky feel from deliberate held frames.
- Faces are designed as flat drawings first, then built in 3D, then fixed frame by frame for low and high camera angles.
- A mech's (giant fighting robot's) flying moves felt floaty on a human, so jets were added to justify them.

Other points:
- Nearly all character moves start as motion capture and are then reworked by animators; some are invented by hand. **reported** [5]
- An outside technical artist thinks faces are mostly hand keyed, notes a very solid planted foot in one kick combo, and says hair likely uses a physics add-on called KawaiiPhysics. **reported** / **guess** [6]
- One character's moves mix lion dance with a southern Chinese kung fu style. **reported** [7]

**A small project could copy:** check each face from the actual battle camera; time gestures to the voice line.

## Punishing: Gray Raven (Kuro Games)

**Nothing found from the developers about animation method.** A community question-and-answer only lists animation as one production stage [28]. Many of its developers moved on to Wuthering Waves [29]. Both **reported**.

---

## Tricks to copy, cheapest first

The last column is our suggestion for Godot 4.8 (**guess**, untested). A **shader** is a small program that changes how things are drawn.

| Trick | Which games | What it does for the eye | How to copy it cheaply in Godot |
|---|---|---|---|
| Held poses | Xrd, Naruto, Wuthering Waves | Gives weight and a clear silhouette (outline shape) | Put two identical keys a few frames apart |
| Stepped playback (no filling in) | Xrd, FighterZ | Looks drawn, snappy | Set track interpolation to "Nearest" on attack clips only; needs a key for every pose you want seen |
| Camera move or zoom per move | Strive, FighterZ, Granblue, Naruto | Sells impact, hides weak angles | Animate the Camera3D position and field of view (how wide the lens is) per attack |
| Screen flash or inverted frame | Star Rail | Marks the moment of the hit | Full-screen shader shown for 2 to 3 frames |
| Radial blur on a fast pull-back | Star Rail, Naruto | Feels like sudden speed | Full-screen shader, faded out quickly |
| Swapped eyes and mouths | Naruto, Honkai Impact 3rd | Strong anime expressions | Blend shape tracks, or swap the face texture by key |
| Bone scaling on fists and feet | Xrd, Naruto, Zenless | Punch feels bigger and closer | Scale tracks on the hand or foot bone for a few frames; children scale too |
| Smear shape | Naruto | Fills the gap in a very fast swing | Show a stretched mesh on the weapon or fist for 1 to 2 frames |
| Swapped meshes | Xrd | Shapes that bones cannot make | Show and hide a second mesh from the animation |
| Flipbook smoke and hit sparks | Xrd, FighterZ | Drawn-looking effects | Particles with a sprite sheet (many frames in one picture) |
| Own light for the face | Xrd, FighterZ | Face stays clean and readable | Pass a light direction into the character's shader |
| Camera-specific face and body fixes | Xrd, Granblue, Wuthering Waves | No ugly shapes from the fixed camera | Check captures from the battle camera; nudge bones or blend shapes for that shot |
| Hair swing then settle | Star Rail | Follow-through (loose parts arriving late) | Godot's SpringBoneSimulator3D, or a few hand keys |
| Extra drafts, pick the best | Zenless, Naruto | Better poses without new tech | Make 2 or 3 timing variants in data and compare captures |

**Two warnings** (our reading of the sources)
- Held frames are a style choice made on purpose, pose by pose. Simply lowering the frame rate of a smooth motion capture clip will probably look like lag. **guess**
- These studios spend months per character. Copy the timing and camera tricks first; they cost the least.

**Still missing for a deeper pass:** the Guilty Gear talk handout [30], the Daniel Floyd video [31], anything first hand on Star Rail or Genshin animation, and frame counts for holds and hit stop (**hit stop**: freezing for a few frames on impact; none of the sources gave numbers).

---

## Sources

1. Unite Tokyo 2018, Honkai Impact 3rd slides: https://www.docswell.com/s/UnityJapan/KWLQP5-unite-tokyo-20183rd
2. Zenless Zone Zero animation team interview (Game*Spark, from Animedia magazine): https://www.gamespark.jp/article/2024/12/11/147674.html
3. Automaton, Zenless Zone Zero character creation (search summary): https://automaton-media.com/en/news/zenless-zone-zeros-flashy-character-designs-are-a-result-of-the-dev-team-not-wanting-to-settle-on-just-one-character-creation-method-it-would-only-limit-our-ability-to-create-intere/
4. TapTap, Wuthering Waves developer talks written up: https://www.taptap.cn/moment/813736610259534358
5. 17173 column on Wuthering Waves animation: https://news.17173.com/content/10202025/223610149.shtml
6. Automaton Japan, outside technical artist on Wuthering Waves: https://automaton-media.com/articles/columnjp/wuwa-20260406-434901/
7. Unreal Engine interview with Kuro Games (search summary): https://www.unrealengine.com/developer-interviews/exploring-the-post-apocalyptic-charm-of-asg-open-worlds-in-wuthering-waves
8. CGWorld, Arc System Works feature: https://cgworld.jp/special-feature/202508-asw.html
9. Game Watch report on Guilty Gear Xrd (March 2015): https://game.watch.impress.co.jp/docs/news/20150307_691725.html
10. Famitsu report on an Arc System Works talk (August 2015): https://www.famitsu.com/news/201508/27087024.html
11. Fan-site summary of the GDC 2015 Xrd talk: https://videohighlight.com/v/yhGjCzxJV3E
12. ResetEra forum thread on that talk: https://www.resetera.com/threads/how-arc-system-works-dbfz-xrd-devs-does-its-3d-modeling-animation-gdc2015.17198/
13. Unreal Engine interview on Guilty Gear Strive (search summary): https://www.unrealengine.com/developer-interviews/how-guilty-gear--strive--hits-an-ultra-combo-with-groundbreaking-visuals-and-gameplay
14. Famitsu report, Dragon Ball FighterZ talk at Unreal Fest West 2018 (given by Logical Beat, a partner studio): https://www.famitsu.com/serial/nakamura_game_industry/201805/11157135.html
15. Interview with the FighterZ director and producer, as relayed by a fan site: https://www.dbzgames.org/news/dragon-ball-fighterz-arcsys-director-and-game-producer-talk-about-technical-aspects/
16. GameStar on FighterZ, German (search summary): https://www.gamestar.de/artikel/dragon-ball-fighterz,3325366.html
17. Famitsu interview, Granblue Fantasy Versus staff: https://www.famitsu.com/news/202002/10191907.html
18. 4Gamer, CyberConnect2 president on Ultimate Ninja Storm (2010): https://www.4gamer.net/games/074/G007477/20100215011/
19. CyberConnect2 official Naruto site, staff notes: https://www.cc2.co.jp/naruto_impact/?paged=12
20. CyberConnect2 official site, motion notes (search summary): https://www.cc2.co.jp/naruto_generation/?tag=%E3%82%AD%E3%83%A3%E3%83%A9%E3%82%AF%E3%82%BF%E3%83%BC%E3%83%A2%E3%83%BC%E3%82%B7%E3%83%A7%E3%83%B3
21. Siliconera on Naruto Storm visuals (search summary): https://www.siliconera.com/behind-naruto-ultimate-ninja-storms-visuals/
22. PlayStation Blog, 2008 (search summary): https://blog.playstation.com/2008/11/03/naruto-ultimate-ninja-storms-ps3-tomorrow
23. GameBusiness, Ultimate Ninja Storm 4 talk (2015): https://www.gamebusiness.jp/article/2015/11/03/11586.html
24. Zenn, effects study of Archer's ultimate: https://zenn.dev/kurie/articles/92d28d010313b5
25. Zenn, effects study of Bronya's skill: https://zenn.dev/kurie/articles/930717cf688b86
26. GDC Vault listing, Genshin Impact talk: https://www.gdcvault.com/play/1027538/contactUs
27. Sina article on a motion capture actor: https://k.sina.com.cn/article_7732457677_1cce3f0cd00101c43w.html
28. GamerBraves, Punishing: Gray Raven question-and-answer (search summary): https://gamerbraves.com/?p=109631
29. Epic Games Store interview with Kuro Games (search summary): https://store.epicgames.com/news/wuthering-waves-interview-kuro-games-launch-struggles-future-plans
30. Guilty Gear Xrd talk handout (would not load): https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf
31. Daniel Floyd video listing (not watched): https://amara.org/videos/bDmpkclvfB5I/info/the-animation-of-guilty-gear-xrd-dragon-ball-fighterz
