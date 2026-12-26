# Session 1: Madara

> **Read this first.** Rebuild Madara's light, heavy and ultimate so they match the owner's spec and the reference pictures, then fix his basic and add his idles. Read `README.md` in this folder before anything else. Nothing in the spec is known to be impossible; two points need the owner's word and have a default below.

**Prompt to paste:** `Read docs/handoffs/2026-12-26-owner-review/README.md and session-1-madara.md in full and do session 1. Work in ~/gameboy-work/helper-1. Show me the still pictures of the Susanoo and the meteor next to the reference before you animate them.`

## Read and look at

- `pipeline/madara/briefs/Madara_design.md`, the whole spec. It's the owner's file, don't edit it.
- `inbox/madara/spec_pictures/`: 37 pictures from the spec, in the spec's order. `overview_susanoo.jpg` and `overview_fire_and_meteors.jpg` show them together. `compare_heavy.jpg`, `compare_light.jpg` and `compare_ultimate.jpg` put the reference beside what was built.
- Footage: find his scenes from the anime and the Ultimate Ninja Storm games for the hand signs, the fire, the four-armed Susanoo and the two meteors. Save stills to `inbox/madara/footage/`. Pictures alone don't show weight and timing.
- `docs/handoffs/2026-12-26-mega/madara.md` for tool traps. Ignore its open questions; the owner has answered them by rejecting the results.

## What the references show

**Susanoo.** A giant made of see-through blue energy with bright cyan edge lines and darker blue inside. Wild upswept hair, a long-nosed demon mask with small red eyes and a pale gem on the forehead. Armour plates on the shoulders, wide skirt armour, baggy trousers, curled-up shoes. Long curved swords that glow almost white. Madara is a small dark figure at its feet.

**Fire.** A thin bright jet leaves his mouth and opens into a wall that fills the whole picture, yellow-white inside and orange outside, taller than any building. The enemies are specks in front of it. His hair and coat stream back.

**Meteor.** One huge round body of dark grey rock with fine surface detail. White streaks of torn air wrap around its underside and the clouds open in a ring around it. It covers half the sky while the landscape below is tiny. Ours is small, blocky, brown and covered in lava cracks.

## Jobs, in order

### 1. The three big things, as still pictures first
Make or find the Susanoo, the wall of fire and the meteor before touching any animation.

- **Susanoo:** two quick searches on 26 December found no free four-armed Madara Susanoo that is ready for a game. The hits were paid models, 3D-print statues and Sasuke's version. Search deeper first (Storm 4 model sites, Sketchfab, game mods). If nothing good turns up, model it in Blender from the pictures. This is the job with the most risk: nobody has shown yet how close our own model can get.
- **Meteor:** fine rock detail, dark grey, with the torn-air streaks. No visible flat faces, even when it fills the screen.
- **Done when:** a still of each, taken in the real battle scene, sits beside its reference with a list of what still differs, and the owner has the picture's full `F:\` path.

### 2. Light: Great Fire Annihilation
1. Fast hand signs with both hands in front of his chest. His model has finger bones, so this can be animated. An orange glow grows on his face and armour.
2. He breathes in and his chest expands. Then he **throws his head back and blows the fire forward**. The spec only says the head tilts forward; the owner's newer words win. His feet stay planted.
3. One gigantic advancing wall of fire over all enemies, in place of the three bursts.
4. The camera pulls back to show the size, then pans along with the wall.
5. It ends wide on a burning battlefield with Madara in front, and a tiny smirk.

Change the move from three hits to one or to a steady burn, and keep the total damage the same.

### 3. Heavy: the four-armed Susanoo
1. He raises one hand a little. One blue skeleton arm appears behind his shoulder, then the body, the four arms one after another, the armour in layers, and the four swords.
2. A held picture: Madara small in front, the Susanoo towering behind, four swords aimed at the enemy.
3. Four different blows, one per sword, each heavier than the last: onto the head, diagonal with a blue shockwave, overhead with cracking ground, then the final one with a short slow-down, the strongest shake and a blue burst.
4. Madara conducts: shoulders on the first, head on the second, chin on the third, a small hand gesture on the fourth.
5. It holds, then dissolves into blue particles from the feet up.

**Weight** comes from a slow lift before each blow, a fast drop, a short freeze on contact, the ground breaking, and the enemy being driven down. The owner's main complaint was that these blows have none. Remove the Ashen Warden from the move, its name and its voice cues.

### 4. Ultimate: Tengai Shinsei
1. He raises one hand calmly. The light darkens, a deep rumble starts and the music drops out.
2. The camera climbs past his hand and past the ruins to the sky. The meteor pushes the clouds apart. The enemies are tiny below.
3. Close-up: his eyes go from the meteor to the enemies, a very small smile, and the line about the second one.
4. A very wide shot of the first impact. Hold it; don't cut away. The sound is slightly muffled.
5. The camera tilts up again: the second meteor's shadow. Madara hasn't moved.
6. The second impact is bigger, with full sound, while the camera pulls far back over the destruction.
7. Dust settles on a battlefield you can hardly recognise. He lowers his hand, smirks faintly and stands as before. No voice after the second impact.

**The line needs a real recording.** Search the anime scene and the Storm games for him asking about the second meteor. Use the voice model only if no clean recording exists, and tell the owner if so.

### 5. Basic and idles
- Basic: the eyes move first, one swing, a tiny one-sided smirk, "Hmph." Fix the foot that slides 16 cm.
- Idle 1: arms crossed, one eye opens. Idle 2: he shifts the fan, a small chuckle, "How disappointing."

## Can everything in the spec be done?

| Point in the spec | Answer |
|---|---|
| Light, basic, idles, camera moves, faces | Yes. His face has shapes for this; a one-sided smirk has to be added |
| Music dropping out, a muffled impact, shake before the hit | Yes, but the game can't do these yet. Small additions to the battle's sound and camera code are needed |
| His eyes reflecting the explosion | Yes, as a painted glow in the eyes. A true mirror image isn't worth its cost |
| A battlefield you can hardly recognise | Yes, during the ultimate. When play continues the arena goes back to normal so you can see the fight |
| A heavy in 2 to 4 seconds | Tight. The summon, four weighty blows and the dissolve need about 4 to 4.5 seconds |
| A Susanoo that looks like the pictures | Expected to work, not proven. That is why its still picture comes first |

## Defaults where the owner hasn't answered

1. **Meteor colour.** The spec's text says it glows orange; its pictures show dark grey rock. Default: rock as in the pictures, with orange heat only on the underside and in the light on the ground.
2. **Heavy length.** Default: up to 4.5 seconds, so the blows keep their weight.
