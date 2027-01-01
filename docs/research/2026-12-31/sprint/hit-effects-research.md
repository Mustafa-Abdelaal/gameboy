# How anime-style games build the effects of one attack (web research)

> **Read this first**
> 1. What this is: what public sources say about building an attack's effects (gather, release, land, fade), checked against our plan `docs/plans/hit-weight-effects.md`. Written in a 12-minute sprint on 31 December 2026, from web pages only. Nothing was downloaded or run.
> 2. Verdict: the plan's shape (load, fire, fly, hit, settle) matches how effects artists teach it. **But no public source gives Honkai: Star Rail's real frame counts or layers**, so the plan's times are still guesses. Two things in the plan go against the sources (what to cut first when it is slow, and how long things may linger), and four things are missing (fade by "eating away", the low-resolution checklist, a hit-stop test, and the fact that our particles are the processor kind, which can't do trails or pulls).
> 3. Next step: before step 1, count the frames of each phase in the Star Rail film of Archer's light attack that we already own. That is the only way to get real numbers.

## How to read this

Every claim has a link and one of three marks:

- **Opened**: I read the page tonight (through a tool that summarises it, so wording may be slightly off).
- **Search line only**: I saw it in a search result and did not open the page. Treat as a lead.
- **Fan guess**: not from the studio that made the game.

Words used: a **particle** is one of many tiny pictures that move on their own. **Hit-stop** is the picture freezing for a few frames when a blow lands. A **frame** is one drawn picture, 60 a second. **Bloom** (Godot calls it glow) is very bright things bleeding light over their edges. **Overdraw** is many see-through pictures stacked on the same spot of the screen, which is what makes effects slow. A **flipbook** is a small cartoon stored as a grid of pictures in one image.

## What I looked for and did not find (the honest part first)

| Wanted | Found? |
|---|---|
| A talk or write-up by a miHoYo effects artist on how a Star Rail or Genshin attack is built | **No.** The only miHoYo source I could open is a 2018 talk about drawing Honkai Impact 3rd (a different, older game): [Unite Tokyo 2018 slides](https://www.docswell.com/s/UnityJapan/KWLQP5-unite-tokyo-20183rd) (opened). It covers glow and character shading, not attack timing. |
| Frame counts per phase for Star Rail light and heavy attacks | **No.** Nothing sourced. |
| Guilty Gear effects numbers | **No.** The talk's handout would not load ([Motomura's GDC 2015 PDF](https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf), connection refused). The search line only confirms the team holds poses for several frames on purpose ("limited animation"). |
| Naruto Storm effects numbers | **No.** Only talk titles exist: a GDC 2011 talk on Storm 2 ([Game Watch report](https://game.watch.impress.co.jp/docs/news/431431.html), search line only) and a CEDEC 2008 talk. |
| Sizes of effects relative to the character, camera push-in amounts | **No** sourced numbers. |
| How Star Rail lights the character from the effect | **No** web source. Our own evidence is better: the plan (line 238) says HSR's file names show "one light for each sword". |

Fan material on Star Rail exists but carries no numbers: a paid Unity effects pack "inspired by Acheron's Ultimate" by the artist DoubleCats ([80.lv](https://80.lv/articles/get-these-honkai-star-rail-inspired-hit-impact-unity-made-vfx), opened, **fan work**, the article gives no technique), and a Japanese write-up guessing how Jingliu's ultimate is built ([zenn.dev](https://zenn.dev/kurie/articles/2f3fc9e7879e58), **fan guess**, would not open).

## What the sources do say, ranked by how much it helps us

### 1. Every effect has three parts, and the middle one comes early

- An effects school (VFX Apprentice, run by former Riot artists) names the parts **wind-up, climax, fall-off**: "Wind-up is what happens before the most high-intensity moment", "Climax is what happens when the effect pops", "Fall off is how your effect fades away". A hit with no build-up is allowed: "we skip the anticipation and start with the action of high intensity". [Source](https://www.vfxapprentice.com/blog/the-soul-of-effects-what-is-timing-in-vfx) (opened). It gives **no frame counts**.
- The same school's summary of Riot's League of Legends effects rulebook says the pop must be "fully activating within the first quarter of the effect's lifespan", and "linear timing curves ruin gameplay immersion" (things must speed up or slow down, never move at an even pace). [Source](https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips) (opened; it is a summary, the original Riot PDF link is dead and redirects).
- An artist on a mobile duel game describes each part: climax is "Biggest Contrast, High Saturation" with the most pieces on screen; fade-out is "Low Contrast, Low Opacity" and must not hold the eye. His wind-up for a big spell runs 0.5 to 2 seconds. [80.lv interview with Stefan Jevremović](https://80.lv/articles/vfx-staples-shape-color-and-motion/) (opened).
- Attack effects should beat faster than a heartbeat: under 60 beats a minute feels calm (heals), faster feels aggressive. Same VFX Apprentice timing article.

**For us:** the plan's five-part story is the same idea with "fly" added. The "first quarter" rule is a usable test for each preset: in a burst of 18 frames the brightest moment belongs in frames 1 to 4.

### 2. Brightest white is for one instant and one small spot

- Riot's rulebook, as summarised: "Save the highest value spikes strictly for the instantaneous primary flash" and avoid pure white and pure black elsewhere. The main shape gets "high color values, clear silhouettes, high opacity, and a sharp focal point"; everything around it gets "lower color values, decreased opacity, simpler blurred shapes, and subtle movement". The leading tip of something flying "must contain the highest brightness value and the sharpest contrast". [Source](https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips) (opened, summary).
- Colour: "One color must drive the theme", a second colour stays "desaturated and confined to small highlights". Same source.
- Anime "impact frames" (the one or two drawings where the whole picture flashes) last 1 to 3 frames ([tutorial](https://yelzkizi.org/anime-fx-blender-after-effects-tutorial/), search line only). One artist's My Hero Academia style hit used seven full-screen flash pictures, each "appearing for one frame over a span of 12 frames" ([80.lv](https://80.lv/articles/my-hero-academia-style-attack-vfx-in-unreal-engine-5/), opened, **fan work**).

**For us:** this confirms the plan's "the centre is white and small, and the colour sits around it", and its complaint that Archer's second hit is "one big solid white blob that hides the enemy" (plan line 125).

### 3. Why effects look low resolution, and the fix for each

This is your complaint, so it gets its own list. Sources are engine documents and a shared effects handbook; none is about Star Rail.

| Cause | Fix | Source |
|---|---|---|
| The glow around bright things is drawn small and blown up, so it looks blocky | Godot setting "Rendering > Environment > Glow > Upscale Mode": "The bicubic scaling filter results in higher quality with a less blocky appearance". Desktop default is already bicubic; check ours was not changed | [Godot: environment and post-processing](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html) (opened) |
| Effects fade by turning evenly see-through, so they end as grey fog | Fade by "eating away" (artists call it alpha erosion): a second picture decides which bits vanish first, so the shape breaks up with crisp edges. "all the pixels do not fade equally but instead are eroded progressively". Use a soft threshold (`smoothstep`), because a hard one gives jagged edges ("subject to Aliasing"). The eating-away picture must be imported with the sRGB colour switch off | [VFX doc: alpha erosion](https://vfxdoc.readthedocs.io/en/latest/shaders/alpha-erosion/) (opened) |
| Flipbooks stutter | Godot: "Animation FPS = Number of images / Lifetime". Eight pictures over one second is 8 a second, which looks choppy. Shorter life or more pictures; set the particle node's Fixed FPS to 0 | [Godot: process material properties](https://docs.godotengine.org/en/stable/tutorials/3d/particles/process_material_properties.html) (opened) |
| A hard line where a see-through picture cuts into the floor or a body | Switch on Proximity Fade in the material: "useful for effects such as soft particles" | [Godot: Standard Material 3D](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html) (opened) |
| Too many see-through layers on one spot turn to mush | "Don't stack or layer too many alpha shapes, as over-layering creates messy, illegible shapes" | [Riot rulebook summary](https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips) (opened) |
| Noisy computer-made detail or photo textures | "always hand-draw and paint your shapes"; avoid "superfluous, noisy procedural details" | same |
| Smoke made of very many tiny particles | Fewer, larger ones give the same cloud | [Azur Games lead artist on PocketGamer.biz](https://www.pocketgamer.biz/vfx-optimisation-in-midcore-games-commonly-overlooked-techniques-and-advanced-methods/) (search line only) |

Not sourced, from general engine knowledge: a small picture stretched to size XL or XXL is the most common cause of blur. I found no page giving a pixels-per-metre rule.

### 4. The soft wide glow comes from the screen, not from a bigger soft picture

- miHoYo's own 2018 slides for Honkai Impact 3rd show glow built from four shrunken copies of the screen ("1/4 size", "1/8 size", "1/16 size", "1/32 size") added back onto the picture, then a heat-haze pass ("Bloom + Scene", then "Scene + Distortion"), plus star-shaped streaks on bright points ("Glare"). [Slides 8, 9 and 48](https://www.docswell.com/s/UnityJapan/KWLQP5-unite-tokyo-20183rd) (opened; older game, same studio).
- Godot does the same: glow appears when "The light in a pixel surpasses the HDR Threshold" (default 1.0). Small glow levels give tight halos, large levels give haze across the screen. [Godot docs](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html) (opened).

**For us:** the plan's block 5 ("two-layer trail... the soft outer glow is weak") wants "one more soft layer". A cheaper first try is to make the thin core brighter than the glow threshold and switch on one or two larger glow levels. It costs no overdraw. Needs Godot to check. Whether our arenas have glow on, and at which levels: not checked.

### 5. Hit-stop: fighting games freeze about three times longer than we do

- "In most games, light attacks freeze around 9 frames, medium attacks around 11, hard attacks around 13." Old Street Fighter 2 used about 14 for everything. [Sonic Hurricane, a fighting-game writer's blog](https://sonichurricane.com/?p=1043) (opened; the author's own measurements, **not a studio source**).
- A Capcom column uses 8, 12 and 16 frames as a teaching example ([Capcom](https://game.capcom.com/cfn/sfv/column/131545?lang=en), search line only; the page refused to open).
- Ours: 3 for light, 6 for heavy, 8 for a critical hit, 10 for a kill (plan line 44, from `content/presentation/feedback.tres`).
- Caution: the blog says fighting games freeze partly for button timing ("it stabilizes cancel timing"), not only for looks. Star Rail's own freeze lengths are not sourced anywhere I found.

**For us:** worth one try at about double (6, 10, 12, 14) on Archer's light, judged by you playing. It is one data file.

### 6. Stronger attacks must look bigger, and things must not linger

- Riot's lead effects artist: stronger spells should be "bigger, brighter, and more threatening", and "if everything is important, nothing is important". [Real-Time VFX forum, "Anatomy of a League of Legends missile, part 2"](https://realtimevfx.com/t/anatomy-of-a-league-of-legends-missile-part-2-what-are-we-communicating-with-our-vfx/13062) (opened).
- Named mistakes in the rulebook summary: a weak attack drawn "the same scale and size as their ultimate"; fade-out that "drags on even a few frames past its mechanical usefulness"; "Lingering particles cause severe Overdraw Costs".
- "Overdraw will kill the performance" and use particles "only when you must" (a flat shape with a moving picture on it is cheaper). [80.lv, Jevremović](https://80.lv/articles/vfx-staples-shape-color-and-motion/) (opened).

Caution: these come from fast competitive games where a leftover spark can hide the next attack. Ours is turn-based and meant to be watched. So read "don't linger" as "linger thin and dim", not "never".

## What this means for the plan's nine steps

**Confirmed by sources:** the load, fire, hit, settle order; white only in a small hot centre; sizes growing from basic to ultimate (plan's table at line 213); the flash-rate safety limit fits "highest brightness only for an instant".

**Still unverified:** every time in "What does a strong HSR attack do, moment by moment?" (plan lines 79 to 109), the camera push-in, and "the character is lit in that colour... this sells it most". No source confirms or denies them.

Exact changes:

| Step in the plan | Change | Why | Size | Needs Godot? |
|---|---|---|---|---|
| New, before step 1 | Count frames per phase (load, fire, fly, hit, settle) in the Star Rail film behind `reports/welt_archer_compare/archer_light_v3.png`, and write them into the plan in place of the "from memory" times | No public source has these numbers | small | no |
| 1. Archer loads energy | Say how the pull inward is made: our hit effects are processor particles (`CPUParticles3D`, `game/battle/effects_player.gd:392`, `:701`, `:1650`). A pull to the centre works there with a negative "radial accel" (Godot: "Negative values make particles move towards the center"). Make the glow grow slowly then fast, never evenly | "linear timing curves ruin" the feel; and the builder must not reach for attractors, which processor particles don't have | small | yes |
| 2. Release burst | Keep the 3-frame flash. Add the test "the brightest frame is in the first quarter of the burst" and "pure white covers only the small centre" | first-quarter rule; brightest value only for the instant flash | small | yes |
| 3. Hit lands and fades | Add: shards and the burst end by being eaten away (alpha erosion), not by a plain fade. For the soft glow around the swords, try brighter core plus screen glow first, before adding a soft layer | crisp endings fix the "low resolution" look; glow from the screen costs no overdraw | medium (needs a small shader if our materials can't do it; not checked) | yes |
| 4. Match HSR's own files | Raise its importance in the text: it and the frame count above are the **only** sources of real Star Rail numbers | web search found none | none | no |
| 5. Recipe for shared moves | Write the two rules into the recipe file's checks: peak in the first quarter; a basic is never the size of a heavy | Riot rulebook summary | small | no |
| 6. Colours for other heroes | Each palette: one main colour, the second colour pale and small, white only at the centre | "One color must drive the theme" | small | no |
| 7. Welt and Madara | no change | | | |
| 8. Measure the cost | **Reverse the cutting order.** The plan says "cut particles first, then the big mist layers". Sources say stacked see-through layers are the cost ("Overdraw will kill the performance"). Cut the big mist and overlapping soft layers first, then particle counts | contradicts the plan | small (text) | yes, to measure |
| 9. Keep the lesson | Add to `.claude/skills/animate-moves/references/effects.md`: the low-resolution table from section 3 above, the first-quarter rule, and a hit-stop try (about double today's values) for you to judge | missing from the plan | small | hit-stop: yes |

Two more notes on the plan:

- **Open choice "may a small attack leave sparks in the air"** (plan line 377): the plan picks "yes, for half a second". Sources warn against lingering, but for competitive games. The pick can stand if the leftovers are few, thin and dim; the 1.2 and 1.5 second embers for heavies and ultimates (plan line 222) are the ones to watch for overdraw in step 8.
- **"A new preset is data built from layers we have. It should need no new code"** (plan line 185): true for dots pulled inward and sparks dropped by a flying sword. Not true if someone wants each spark to drag its own streak, or sparks that burst into smaller sparks: those need the graphics-card particle node (next section), which is new code.

## How these are built with Godot 4 particles

Godot has two particle nodes. `CPUParticles3D` is moved by the processor; our hit effects use it. `GPUParticles3D` is moved by the graphics card and has the extra features below. That processor particles lack trails, sub-emitters and attractors is from my knowledge of the engine. [Its class page](https://docs.godotengine.org/en/stable/classes/class_cpuparticles3d.html) (opened) does not say so in words: it mentions none of the three, and it does list `radial_accel_min` and `radial_accel_max`, the pull-inward setting step 1 needs. Have the builder confirm in Godot before relying on it.

| Effect layer | Godot feature | Key facts | Link (all opened) |
|---|---|---|---|
| Dots and streaks pulled into the hand | Negative Radial Accel (this page describes the graphics-card node's settings; the processor node has the same setting by name), with an emission shape of Ring or Sphere Surface so they start around the hand | "Negative values make particles move towards the center"; "all particles spawn on the sphere's surface" | [process material properties](https://docs.godotengine.org/en/stable/tutorials/3d/particles/process_material_properties.html) |
| The same, pulled to a point that moves (a sword tip) | Attractor node `GPUParticlesAttractorSphere3D`: positive strength pulls to its centre | graphics-card particles only; each particle system must switch on "Attractor Interaction"; can be attached to a moving bone | [attractors](https://docs.godotengine.org/en/stable/tutorials/3d/particles/attractors.html) |
| Each spark dragging a streak | Trails on `GPUParticles3D` with a `RibbonTrailMesh` | the material needs "Use Particle Trails" on; works in Forward+ (our renderer); total length is sections times section length | [trails](https://docs.godotengine.org/en/stable/tutorials/3d/particles/trails.html) |
| Sparks that burst into smaller sparks, or dust where a rock lands | Sub-emitters: a second particle system fired "At End", "At Collision" or at a steady rate | the child's Amount caps how many exist; the child stops emitting on its own; its Explosiveness is ignored | [sub-emitters](https://docs.godotengine.org/en/stable/tutorials/3d/particles/subemitters.html) |
| White-hot then the hero's colour | Color Ramp on the particle: "changes a particle's color over the course of its lifetime" | start white, go to the palette colour, end dark and see-through | [process material properties](https://docs.godotengine.org/en/stable/tutorials/3d/particles/process_material_properties.html) |
| Sparks that shoot out and then hang | Damping: "gradually stops all movement" | high start speed plus damping gives the fast-then-slow feel | same |
| Glowing, additive layers | Material blend mode Add ("nice for flares or some fire-like effects") and Unshaded | unshaded things look brighter than lit ones | [Standard Material 3D](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html) |
| A picture that slides along a shape (energy flowing down a beam), or eating-away | A custom shader; per-particle values travel from the particle shader's `CUSTOM` to the drawing shader's `INSTANCE_CUSTOM` | particle colour reaches a standard material only with "vertex color use as albedo" on | [particle shader reference](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/particle_shader.html) |
| Glow around bright things | Environment glow: HDR Threshold, levels, blend mode | "Additive" is the strongest and "usually too strong"; "Screen" is the general choice | [environment and post-processing](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html) |

## Not checked

- The original Riot effects rulebook PDF (link dead); I relied on a school's summary of it.
- Guilty Gear and Naruto Storm talks: could not open either; nothing usable found.
- Any video. No YouTube breakdown was watched, so there are no timestamps.
- Chinese-language sources (Bilibili talks by miHoYo staff), which is where a real Star Rail effects talk is most likely to be.
- ArtStation breakdowns and Real-Time VFX forum threads on Genshin-style slashes: seen in search, not opened.
- Whether our arenas have glow switched on, which glow levels, and our glow upscale setting.
- Whether our effect materials can already do eating-away fades and proximity fade.
- The sizes of our effect pictures in `assets/effects/` (the most likely cause of blur; the brief said not to touch that folder).
- Camera and character-relative size numbers: no source found.
- The hit-stop values in `content/presentation/feedback.tres` were taken from the plan, not re-read.
