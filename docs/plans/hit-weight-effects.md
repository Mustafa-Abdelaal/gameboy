# Hit weight: effects that show energy loading and firing

> **Read this first**
> 1. What this is: a plan for effects that make a hit feel charged up, fired and landed. Archer's light attack gets it first.
> 2. Where things stand: planned, nothing built. We already own most of the pieces; most moves don't switch them on.
> 3. Next: step 1, energy gathering at Archer's hands plus a blue light growing on him.

Written 31 December 2026 from reading the code and data and from looking at two pictures. Nothing was run and nothing was watched moving. It belongs to queue row `LF23` (the job "hit weight: effects that show energy loading and firing").

## What did you ask for?

You compared Archer's light attack with Honkai: Star Rail (HSR from here on). HSR has many effects and particles, and they give "the feeling of energy being loaded and fired".

So a good attack tells a small story: **load, fire, fly, hit, settle.** Take away "load" and the hit comes from nowhere. Take away "settle" and it feels like a light switch.

**Bottom line:** we are good at "hit", patchy at "load" and "settle", and have no ready-made piece for "fire".

## Which words do I need?

- **Particle:** one of many tiny pictures that move on their own. Fifty bright ones together look like sparks.
- **Emitter:** the invisible spot that throws particles out.
- **Trail:** the streak left behind something that moves, such as a blade.
- **Glow, or bloom:** very bright things bleed light over their edges, as a lamp does in a photo.
- **Shader:** a small program on the graphics card that decides the colour of a surface.
- **Hit-stop:** the picture freezes for a few frames when the blow lands. It makes the blow feel solid.
- **Frame:** one drawn picture. The game draws 60 a second, so 30 frames is half a second.
- **Contact:** the frame where the blow lands. Every time below counts from it or from the start of the move.
- **Decal:** a flat picture laid on the ground, such as a crack or a scorch mark.
- **Timeline and cue:** a timeline is the script of a move. A cue is one line in it, such as "shake the camera now".
- **Effect schedule:** a second list per move. It says which effect appears, when, where and how big.
- **Preset:** a finished effect with a name. A move picks it from data and gives it a colour and a size.
- **Palette:** the small set of colours an effect is painted with.
- **Shared move:** a move with no timeline of its own. It borrows the standard one for its kind.

## What can our battle already draw?

More than it shows. There are four groups.

**1. Every hit that lands** gets these without any extra work (`game/battle/effects_player.gd`, numbers in `content/presentation/vfx.tres`):

- a star burst, a ring, a bright core and splinters flying away from the attacker
- on heavy hits and critical hits also a crossing slash and speed lines
- a white flash on the enemy, a small squash and a push backwards
- hit-stop and camera shake that grow with the hit: 3 frames for light, 6 for heavy, 8 for a critical hit, 10 for a kill (`content/presentation/feedback.tres`)

**2. An "element spark" in the hero's own colours** (`content/presentation/element_fx.tres`): halo, core, ripple, streaks, splinters and drifting dots. It only appears when the hero's skin has a palette. Only Archer, Mydei, Saber and Welt have one. Every other hero shows no element spark.

**3. Ready-made presets.** There are 49 in `content/presentation/fx_presets/`. Examples:

| Part of the story | Presets we own |
|---|---|
| Load | `charge_gather` (streaks fly into the hand, rings close, an orb grows), `mote_gather` (dots drift into the hand), `glint` (a star of light) |
| Fly | `blade_trail`, `blade_afterimage`, `slash_arc`, `dash_lines`, `bolt_small` |
| Hit | `hit_burst`, `hit_blunt`, `spark_shower`, `splinters`, `blast` |
| Floor | `shock_floor` (rings), `dust_puff`, `ground_crack`, `debris_rocks`, `ground_press` |
| Settle | `embers`, `ember_drift`, `afterglow`, `glitter`, `aftermath_smoke` |

I looked at the picture of `charge_gather` (`F:\Projects\gameboy\docs\art\fx\charge_gather.png`). It reads clearly as power loading.

**4. Stage cues** act on the whole scene (`game/battle/stage_cue_player.gd`, numbers in `content/presentation/stage_cues.tres`):

- `light`: a coloured lamp on the fighters plus a glow on the floor. It can come, stay and go.
- `dim`: the arena gets darker for a moment.
- `gust`: wind pushes coats and hair.
- `jolt`: the floor jumps.

There is also a safety limit of three bright flashes a second. It protects players who are sensitive to flashing. Nothing in this plan goes around it.

**So why does it not feel like that?** Because each move has to switch the pieces on, and most don't:

- Only one move uses `charge_gather` (Phainon's heavy). Only one uses `mote_gather` (Alice's ultimate).
- Archer's light and heavy and all of Welt's moves use no presets at all. They have hand-made effects instead.
- A shared move has no schedule. It gets the hit from group 1 and nothing before or after.

## What does a strong HSR attack do, moment by moment?

**This part is from memory of the game, not from watching video.** Treat the times as a starting point and check them against a film before copying them.

**1. Wind-up: energy loads** (about 0.3 to 0.6 seconds)

- Small bright dots and thin streaks are pulled inward to the hand or weapon.
- A glow grows there, slowly at first and quickly at the end.
- A ring of light draws itself on the floor, or closes in around the feet.
- The character is lit in that colour from the side of the weapon. This sells it most: the energy looks real because it lights something.
- The camera pushes in a little.

**2. Release: energy fires** (about 0.05 to 0.15 seconds)

- One very bright flash at the weapon, gone in two to four frames.
- A burst in the direction of the attack: a cone of streaks, not a round ball.
- A thin ring spreads out from that spot.
- Speed lines, and often a freeze of a frame or two.

**3. Travel: energy flies** (about 0.1 to 0.5 seconds)

- The trail has two layers: a thin, nearly white core and a wide, soft, coloured glow around it.
- Sparks fall off behind it and slow down.

**4. Impact: energy lands** (about 0.1 to 0.3 seconds)

- The enemy flashes and is lit in the attack's colour.
- Sparks fly on in the direction of the blow. They don't go evenly to all sides.
- A ring runs over the floor, with dust or bits of ground.
- Hit-stop and a short shake.

**5. Settle: energy fades** (about 0.5 to 1.5 seconds)

- Sparks sink and go out one by one. Thin haze hangs in the air.
- The coloured light fades slowly, it doesn't switch off.

**Three habits run through all of it.** Sizes are mixed: one big shape, a few middle ones, many tiny ones. Each layer starts and ends at its own moment. The centre is white and small, and the colour sits around it.

## How does Archer's light attack compare?

This part is from pictures. I looked at `F:\Projects\gameboy\reports\welt_archer_compare\archer_light_v3.png`, which puts 11 moments of HSR's film next to ours. It shows stills, so I can't judge the motion.

The move takes 2 seconds. He throws two swords, the first goes through the enemy, the second makes a cross that bursts.

| Part | Time | What we have today | What is missing |
|---|---|---|---|
| Load | 0 to 0.55 s | Face close-up, swords in his hands, stars behind him | **Everything about energy.** HSR has cyan dots drifting past his face and a blue glow around the blades. Our face, hands and blades stay unlit. |
| Fire | 0.55 s | Hands open, camera shoots back, swing sound | **The flash and burst when the swords leave.** HSR fills the space around him with thick bright cyan mist. Ours has three thin torn wisps. |
| Fly | 0.55 to 1.22 s | Two readable swords with crisp thin streaks, streaks in the sky and on the floor, 55 small dots | The wide soft glow around each sword, and sparks falling off. |
| Hit 1 | 1.37 s | White cut, 46 sparks, wind on the enemy, hit-stop, shake | The enemy stays grey. In HSR it turns blue-white. |
| Hit 2 | 1.55 s | Blue-white cross, lightning, a burst, 130 sparks, flying shards | Our burst is one big solid white blob that hides the enemy. HSR has a small white middle with many cyan streaks. |
| Settle | 1.6 to 2 s | Flat shards and thin lines, thinning out by about 1.9 s | HSR's shards tumble, catch light and come in many sizes. **On the return to the arena ours are all gone at once.** Nothing hangs in the air. |

**The short version:** the hit is there. The loading and firing are not, which is what you noticed.

One thing to watch: the move opens on his face, and our own rule says no effect may cover a face. His arms are up behind his head there, so a glow can grow *behind* him. It must never pass in front.

The older note `reports/welt_archer_compare/archer_light_followup.md` says "almost nothing matches". It is out of date.

## How do other moves compare?

From the data only. I have not looked at these on screen.

**Welt's light attack: our best "loaded and fired".** A glow and a charge sit in his hand, a ball forms, then three beams fire. Each beam has a bright core inside it. The last hit freezes and shakes like a heavy one. Missing:

- a floor ring
- coloured light on the bodies
- a separate settle piece

**Madara's heavy attack: the one to copy for "hit" and "settle".** Its schedule has 32 entries. Embers rise around him first, then dust, the arena dims and the enemy braces. Each blow brings a flash, a burst, floor rings, cracks, rocks, dust and a floor jump. After it, pebbles fall and embers drift. Missing: the coloured `light` cue, which his light attack does use.

**Acheron's heavy attack: almost nothing.** She is an HSR import with only her ultimate made by hand. Her heavy borrows the standard heavy (`content/presentation/timelines/heavy_melee.tres`):

| Part | What she gets |
|---|---|
| Load | nothing |
| Fire | nothing, not even a trail on her sword |
| Hit | the standard star and splinters in default colours, plus freeze and shake, all on one frame |
| Settle | nothing |

Kafka is in the same place. So is every other hero whose attacks are all shared, such as Himeko, Cocolia or Raiden Mei. That makes one good shared recipe worth a lot.

## What should the shared kit be?

**The idea:** ten building blocks. A move picks blocks from data. The hero gives the colour and the weight of the attack gives the size. We already work this way with presets, so this adds pieces to that system and builds no second one.

**About cost:** frame time is how long the PC needs for one picture. At 60 a second it has 16.7 thousandths of a second for everything. Our effects were never measured, so these are guesses. "Cheap" is a few glowing flat pictures. "Medium" is 50 to 150 particles, which the processor moves one by one. "Dear" is large see-through mist over the whole screen, or many lamps at once.

| Block | What it does | Do we have it? | Cost |
|---|---|---|---|
| 1. Charge gather | dots and streaks pulled into the hand | Half. `charge_gather` needs 44 frames and `mote_gather` 60. Archer has about 30. A short one is missing. | medium |
| 2. Charge light | the hero is lit in the attack's colour, growing | Yes, the `light` cue. Rarely used. | cheap |
| 3. Charge ring | a ring closing in on the floor | Partly. The enemy warning has one in code. A preset is missing. | cheap |
| 4. Release burst | flash, cone of streaks and thin ring at the weapon | **No. The biggest hole.** | medium |
| 5. Two-layer trail | thin white core, wide soft glow | Mostly. The trails exist, the soft outer glow is weak. | cheap |
| 6. Trail sparks | sparks that fall off something flying | No | medium |
| 7. Impact burst | star, ring, lines and sparks on the enemy | Yes: `hit_burst`, `spark_shower` | medium |
| 8. Impact light | the enemy is lit by the hit | Yes: the `light` cue on the enemy | cheap |
| 9. Floor ring and debris | ring, dust, cracks, rocks | Yes: `shock_floor`, `dust_puff`, `ground_crack`, `debris_rocks` | medium |
| 10. Lingering embers | sparks and haze that fade after the hit | Yes: `ember_drift`, `afterglow`. Rarely used. | cheap to medium |

Freeze, shake and the camera are not blocks. Every move already has cues for them.

### Where does each piece live?

- **Blocks 1, 3, 4 and 6** become new preset files in `content/presentation/fx_presets/`: `charge_snap`, `charge_ring`, `release_burst` and `trail_sparks`.
- **Block 5** gets one more soft layer in the existing trail looks.
- **Blocks 7, 9 and 10** are existing presets.
- **Blocks 2 and 8** are `light` cues in the move's timeline.

A new preset is data built from layers we have. It should need no new code.

### Which fields does a move fill in?

These exist already (`game/content_types/fx_schedule_entry.gd`):

| Field | Meaning | Example |
|---|---|---|
| `preset` | which effect | `release_burst` |
| `palette` | which colours | `azure` |
| `size` | S, M, L, XL or XXL | `M` |
| `weight` | light, heavy or finisher: makes it bigger, longer and fuller | `light` |
| `at` | when, counted from the contact | `contact-52` |
| `on`, `bone` | where | the left hand |
| `direction` | which way it flies | toward the enemy |

A `light` cue takes a palette name, a strength, a place, and three numbers for how long it comes, stays and goes.

Three traps for the builder:

- **A preset switches the shared hit off.** As soon as a schedule holds one preset, the battle stops drawing the element spark for the whole move (`brings_own_hit()` in `game/battle/cue_player.gd`). A move that gets only a gather would lose its hit. Archer's light is safe, because his spark is already off and he has his own.
- **`contact` and `contact-N` count differently.** With `contact` the effect starts early, so that it finishes on the blow. With `contact-52` it *starts* 52 frames before the blow.
- **A long gather doesn't shrink.** Weight never shortens an effect with a wind-up. In a short move it is squeezed to the start and is still loading after the throw. That is why block 1 needs its short version.

### How big is each block per weight?

My starting values, to tune by eye. They follow `docs/art/target.md`, which wants basics quiet and heavies loud.

| Block | Basic | Light | Heavy | Ultimate |
|---|---|---|---|---|
| Charge gather | none | S, 0.4 s | M, 0.7 s | L, 0.9 s |
| Charge light | none | weak | medium | strong |
| Charge ring | none | none | M | L |
| Release burst | S | M | L | XL |
| Trail sparks | none | few | some | many |
| Impact burst | S | M | L | XL |
| Floor ring and debris | none | small dust | ring, cracks, rocks | the same, XL |
| Lingering embers | none | 0.5 s, thin | 1.2 s | 1.5 s |

Two limits. Lingering bits stay thin and see-through, because the art target says "never lingering as opaque smoke". And the next turn never waits for them: a preset has a field for exactly that, `after_seconds`.

### Which pictures can feed the kit?

**Ready in the project:**

- `assets/effects/library/`: soft glows, streaks, orbs, rings, floor cracks, smoke, wisps, slashes
- `assets/effects/archer/textures/`: HSR's own glows, trails, lightning, rings and smoke from his other moves
- `assets/effects/welt/textures/` and `assets/effects/hsr_common/textures/`: more HSR glows, flashes and noise

That is enough for steps 1 to 6.

**Not ready, checked on disk tonight:**

- **HSR's effect files for this exact Archer move are missing.** The folders exist (`eff_avatar_archer_00_passiveskill_*` in `C:\Users\Mustafa\Downloads\hsr\archer\effects_dump\prefabs\`), but all of them are empty. The names tell us HSR uses one effect for each sword, one light for each sword, one background, one camera effect and one for the hit.
- Acheron's and Kafka's effect files were never exported.
- The tool that pulls them out is `tools/hsr/export_effects.py`. The game files and the export program are where it expects them. Its small list file per hero is not there for Archer, Acheron or Kafka and has to be made again first. I did not run it.

## What do we build, in which order?

Each step is one helper job. "Opus" and "Sonnet" are the AI models: Opus for shared battle code, Sonnet for data.

**Checks for every step:**

- Take the "before" picture first, then build, then take the "after" picture with the same frames. The command is `tools/look_set.sh <item> before` and then `after`. The files end in `_before.png` and `_after.png`.
- They land in `F:\Projects\gameboy\reports\look\<item>\`.
- Run the content check (`tools/validate_content.gd`) and the tests of what changed.
- A strip is a row of stills from one move. It shows whether something is broken. **You judge the feel by playing.**

### Step 1. Archer loads energy (Sonnet, small, data only)

**You will see:** blue light grows on Archer while bright dots stream to his hands, and it peaks when he throws.

- Add a line `light_archer` to the shot list in `tools/look_set.sh`, because it has no Archer light attack yet: arena `obsidian_duel`, move `archer:light`, 75 frames. Take the before pictures.
- Make `content/presentation/fx_presets/charge_snap.tres`: a shorter, retimed copy of `charge_gather`, about 28 frames.
- Put it on both hands in the `azure` palette, size S, starting 80 frames before contact so it ends at the throw.
- Add a `light` cue in `azure` on Archer that grows until the throw and then fades.
- Do it in `pipeline/archer/light/build.py`, never in the made files. That script writes the schedule and the timeline, so hand edits would vanish. It can't write preset entries yet; add that.

**Files:** the script, its two output files, the new preset, `tools/look_set.sh`, `tests/unit/battle/test_archer_light.gd`.

**Done when:** in the strip his face and hands turn bluer frame by frame until the throw, nothing crosses his face, and the move is not longer.

### Step 2. The release burst (Sonnet, after step 1)

**You will see:** a flash and a cone of streaks when the swords leave his hands.

- Make `release_burst.tres`: a flash of 3 frames, a cone of about 20 streaks, one thin ring, a few sparks. Under 0.3 seconds.
- Look at it alone first with `tools/fx_bench.sh release_burst azure light`.
- Switch it on for both of Archer's hands at the throw (frame 33).
- Make the mist around him thicker and brighter at that moment (`content/presentation/archer_light_fx/night.tres`).

**Done when:** the strip shows a clear bright frame at the throw, and the burst points along the throw and is no round ball.

### Step 3. Archer's hit lands and fades (Sonnet, after step 2)

**You will see:** the enemy lit blue, a burst you can see through, and dots that keep drifting when the camera is back.

- Shrink the white middle of the burst and give its streaks more sizes (`archer_light_fx/cross.tres`).
- Add an `azure` `light` cue on the enemy at both hits.
- Let the shards tumble and end at different moments.
- Add thin drifting dots after hit 2 that go on after the cut back to the arena, without making the game wait.
- Add trail sparks and a softer glow to the flying swords (`trail_sparks.tres`).

**Done when:** the enemy's outline is visible in every frame of the burst, and something still floats in the first frame back in the arena.

### Step 4. Match Archer to HSR's own files (Sonnet, after step 3)

- Make the hero list file again, then run the export for `passiveskill`. This is a heavy program: one at a time.
- Read the real numbers of particles, sizes, lifetimes and colours with `tools/hsr/decode_particles.py`, which needs the Python package UnityPy.
- Correct steps 1 to 3 where ours differ clearly.

**Done when:** a table lists HSR's layers next to ours, and the comparison picture is made again. If the export fails, stop and report. Steps 5 to 9 don't need it.

### Step 5. A recipe for every shared move (Opus, `game/battle/`)

**You will see:** heroes without hand-made attacks load, fire and settle too, in their own colours.

- Add one data file, `content/presentation/weight_recipes.tres`: for basic, light, heavy and ultimate, which blocks play and when. It gets a small class in `game/content_types/`.
- The battle uses it only when a move has no schedule of its own. Hand-made moves don't change.
- Add a field to the skin that names the hero's effect palette. The two palette kinds use different colour names today, so an existing `fx_palette` can't simply be passed on.
- A recipe must keep the normal hit effect. See the first trap above.
- Add the checks to `tools/validate_content.gd`, and tests.

**Depends on:** queue row `LF11` (trails in the shared moves) goes first. This step takes over the dust and floor light of row `LF12` (what happens after a hit). Only the coat push stays in `LF12`.

**Done when:** `heavy_acheron` in the look set shows a gather, a burst and embers, and a strip of a hand-made move looks the same as before.

### Step 6. Colours for the other heroes (Sonnet, after step 5)

- Give Acheron and Kafka an effect palette and trail settings first. Then the other heroes and enemies on shared moves, in groups of about ten.
- Reuse the ten palettes in `content/presentation/fx_palettes/` where one fits.

**Done when:** no playable hero falls back to default colours, and one still per hero shows it.

### Step 7. Fill the gaps of Welt and Madara (Sonnet, one helper per hero)

- Welt's light: light on the bodies, a floor ring on the last beam, thin embers after it.
- Madara's heavy: a fire-coloured `light` cue on each blow.
- Queue row `LF15` already covers Welt's basic attack. Don't do it twice.

**Done when:** before and after strips show the added layers and nothing else changed.

### Step 8. Measure the cost (Sonnet, with queue row `LF2`)

- Measure the frame time of the busiest moment of Archer's light, Madara's heavy and one shared heavy.

**Done when:** three numbers are written down. If one is over 16.7 ms, cut particles first, then the big mist layers.

### Step 9. Keep the lesson (Sonnet, last)

- Write "load, fire, fly, hit, settle" into `.claude/skills/animate-moves/references/effects.md`, with the size table above.
- Add a check that lists every light, heavy and ultimate that has no load, fire or settle block. It warns and does not block.
- Make one film of Archer's light for you.

**Done when:** the check prints its list, and a new hero's build starts from this chain.

### What can run side by side?

| Together | Why |
|---|---|
| Steps 1, 2 and 3 | **No, one after another.** They change the same Archer files. |
| Step 5 next to steps 1 to 4 | Yes. Shared code and Archer's data are different files. |
| Step 5 next to another `game/battle/` job | **No.** One helper at a time there (`LF4`, `LF6`, `LF7`, `LF12`, `LF14`). |
| Step 7, Welt next to Madara | Yes, different files. Welt needs step 2 first. |
| Step 6, group next to group | Yes, after step 5. |
| Step 8 | Once after step 3, and again after step 5. |

The recipe in step 5 reads better if `release_burst` from step 2 already exists. If step 5 starts earlier, it uses `glint` in that place and swaps it later.

## Which choices are still open?

None of these stops step 1. If you don't answer, my pick is built.

### Should every hero share one set of effects?

*Shared pieces are quick, but two heroes could look alike.*

- **A.** Everyone uses the kit in their own colours.
- **B.** Every hero gets effects made only for them.
- **C.** The kit for everyone, plus own pieces for the golden four (Welt, Madara, Archer and Alice).

**My pick: C.** More than 20 heroes and enemies improve at once, and the four you look at most stay special.

### Do we copy HSR's real effect files or build our own look?

*HSR's files hold the exact number, size and colour of its particles. Ours would be made by eye.*

- **A.** Export the real files first, then build.
- **B.** Build from our presets first, then correct them with the real files.

**My pick: B.** The export has to be redone and may fail. This way you see a stronger Archer first, and step 4 brings it closer.

### May a small attack leave sparks in the air while the next turn starts?

*HSR does this. It looks rich, but a new attack can begin while old sparks still float.*

- **A.** Yes, thin sparks go on for about half a second and the game doesn't wait.
- **B.** No, everything is gone before the next turn.
- **C.** The game waits until they are gone.

**My pick: A.** B is the hard stop we have now. C makes every fight slower.

## What could I not check?

- **HSR's layers and times** in the "moment by moment" part are from memory. Archer's comparison is from stills of the HSR film.
- **Nothing was seen moving.** Whether an effect feels heavy can only be judged by playing or by a film.
- **Costs are guesses** until step 8.
- **The export for Archer's `passiveskill`, Acheron and Kafka** was not tried.
- **Dust on the sand arena doesn't show up.** `dust_puff` and a lighter version both vanished there (`docs/plans/welt-archer-effects.md`). On sand, use rocks and rings.
- **Whether `charge_snap` looks good behind his head** in the close-up. Step 1's strip answers it. If it doesn't, keep the light and move the dots to the blades.
