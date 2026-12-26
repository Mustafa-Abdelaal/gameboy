# **Mash Kyrielight — Final Character Kit & Animation Direction**

FINAL DESIGN · READY FOR IMPLEMENTATION

**Character:** Mash Kyrielight\
**Form:** Base Shielder (not Ortinax)\
**Game:** 3D turn-based RPG, Godot 4.8\
**Visual target:** Honkai: Star Rail quality\
**Battle formation:** Four heroes on the left, enemies on the right, approximately 11.5 m apart.\
**Frame rate:** 60 FPS. All animation timings below use 60 frames per second.

# **Part 1 — Final character concept**

## **1.1 Design philosophy**

Mash is a dedicated Shielder. Her gameplay and animation must communicate one central idea:

**Mash fights to protect her companions. Attacking is something she does when protection does not require her immediate attention.**

Her kit has two defensive levels:

- **Guardian's Protection:** Her regular defensive ability. She establishes a party-wide shield that lasts three turns. It is quick enough to fit into ordinary combat.
- **Lord Camelot:** Her Noble Phantasm. She manifests her legendary fortress and grants the entire party exceptional protection.

Her two offensive actions remain useful, but neither should make her look like a conventional damage dealer.

The distinction between her four moves must be immediately apparent:

| Move                  | Identity                 | What the player should feel            |
| --------------------- | ------------------------ | -------------------------------------- |
| Shield Bash           | Physical shield attack   | Reliable, straightforward strength     |
| Combat Technique      | Swordsmanship            | Trained, efficient, controlled         |
| Guardian's Protection | Defensive formation      | Dependable protection and reassurance  |
| Lord Camelot          | Legendary Noble Phantasm | Monumental, almost absolute protection |

**Critical distinction:** Guardian's Protection must never resemble a smaller version of Lord Camelot. The former is a routine battlefield technique. The latter is the manifestation of a legendary fortress.

## **1.2 Canonical character identity**

[文件:玛修模型2（新）.png - Mooncell - 玩家共同构筑的FGO中文Wiki](https://images.openai.com/static-rsc-4/hAUZlifGy0SIYUHbZoWUq8Ey6QbTcQ1hHIoTIoD4v1gMDlumJjAofJME-3ml_1OZS5sdhgV3qMRnFGYW479fvbZ2YNy24llmI__00tK_RzGb29edeedtIQlfwZQXLJTpuEZjB_hNHM4sGK5oNMArEVR9ohH3uUj7BLHERMtJEEM?purpose=inline)

[Top 10 Servants in "Fate/Grand Order" - HubPages](https://images.openai.com/static-rsc-4/COV_4cfgDh0FCMjZrd0i6VeEYxLIpp3o0Tlo9MdzlFP2drkAQfmKiBYPuZryeZODHSYPqbaehMnSNROVkit2oqXGrGraW907FdBR5OfbQjnFXbCHQw2zDLnbXY_-j-P3vMJGJ7rrqsrxL-ITvEioi1-27z-8keZQ9uqC-SwHdjI?purpose=inline)

[Shielder in Action - Fate/Grand Order HD Wallpaper](https://images.openai.com/static-rsc-4/2xnYohlDos_nLZgm11B7q8zKEuRXRU8D7iOY0TRu4F7ixVNohp_o2sLZd4TFdP3Sm8bD6DyRtHG4IdxIBXKNBEFhxu8p12rgzRJxD7a-jwUFqimCwddBDCZahSiLGREhyLURbgfQEZwDADaDuG6R8zbqw8DfUCOMj-iK555qgJg?purpose=inline)

Use the original FGO Shielder design.

| Feature    | Required appearance                                                                |
| ---------- | ---------------------------------------------------------------------------------- |
| Height     | 158 cm                                                                             |
| Hair       | Short, pale pink/lavender hair                                                     |
| Eyes       | Violet                                                                             |
| Armour     | Original black and dark graphite Shielder armour                                   |
| Accents    | Restrained purple and violet                                                       |
| Fabric     | Original purple fabric elements                                                    |
| Shield     | Her distinctive oversized, cross-shaped silhouette with a circular central section |
| Sword      | Her original slender combat sword                                                  |
| Expression | Reserved, earnest and determined                                                   |

Mash's canonical height is 158 cm. Do not enlarge her proportions to match the game's approximate average character height.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://typemoon.wiki.cre.jp\&sz=32)

TYPE-MOON Wiki+1



### **Strict visual restrictions**

This is base Mash, not Ortinax Mash.

Do not use:

- The Ortinax exoskeleton.
- Black Barrel.
- Ortinax thrusters or mechanical attachments.
- A visor.
- A rifle or cannon.
- A newly invented greatsword.
- Generic knight armour.
- Generic blue or gold magic that replaces her established visual identity.

This is particularly important for the previous Heavy attack. Black Barrel is explicitly presented by Aniplex as equipment belonging to the Ortinax version. It is not part of the base Shielder design.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://store.aniplexusa.com\&sz=32)

store.aniplexusa.com+1



### **Idle stance**

Mash stands upright, facing the enemy.

- Her left arm holds the shield in front of her body.
- Her right arm holds the sword in a relaxed, low position.
- Her forward foot is slightly ahead of the other.
- Her weight is balanced.
- Her shoulders remain relaxed.
- Her shield is always close enough to suggest that she is ready to defend.

Idle habits:

1. Gentle breathing.
2. Slight adjustment of her shield.
3. Small shifts in her weight.
4. Natural hair and fabric movement.
5. Occasional attentive movement of her eyes.

Her face should communicate concentration and sincerity. Avoid aggressive smirks, exaggerated anger or unnecessary shouting.

### **Visual language**

Use the following palette consistently:

| Colour            | Usage                                       |
| ----------------- | ------------------------------------------- |
| Dark graphite     | Armour and equipment                        |
| Black             | Armour shadows and structural details       |
| Violet            | Character accents and magical details       |
| Pale lavender     | Protective magic                            |
| White             | Shield activation and Noble Phantasm energy |
| Restrained silver | Shield highlights and fortress architecture |
| Muted gold        | Lord Camelot architectural details only     |

# **Part 2 — Final gameplay specification**

## **2.1 Complete kit**

**Basic — Shield Bash**

Offensive

Single-target Physical damage. Generates one team skill point under the normal basic-attack rules and grants Mash a small amount of ultimate energy.

**Light — Combat Technique**

Offensive / Self-buff

Exactly two quick sword strikes. Moderate Physical damage. Grants Mash a small DEF increase.

**Heavy — Guardian's Protection**

Defensive

No damage. Grants every party member a shield lasting three complete party rounds. Uses the normal heavy-attack skill point cost.

**Ultimate — Lord Camelot**

Noble Phantasm

Manifests the legendary fortress. Grants every party member a substantially larger shield and damage reduction while that shield remains active.

## **2.2 Definitive mechanics**

The following rules are part of the final specification. The implementation agent must not leave them ambiguous.

**Guardian's Protection**

- Targets all living party members, including Mash.
- Grants a separate shield pool to each recipient.
- Duration: three complete party rounds.
- Absorbs incoming damage before HP is reduced.
- Does not deal damage.
- Does not deal Toughness damage.
- Does not apply DEF or RES.
- Does not create damage reduction.
- Does not create an enemy reaction.
- Does not stack multiple copies of itself.
- Recasting refreshes the duration to three rounds and renews its own shield pool. It never creates a second overlapping copy.

The duration is counted in complete party rounds, not individual character actions and not enemy actions. A round is complete when every living party member has completed one action after the ability was activated.

The activation itself does not immediately consume one of the three rounds.

This makes the ability predictable even when characters have different Speed values and enemies act between them.

If a recipient's shield is depleted early, that recipient loses the protection, even though the remaining duration counter can still be displayed until the status expires.

**Lord Camelot**

- Targets all living party members.
- Applies a much larger shield than Guardian's Protection.
- Applies damage reduction while its own shield is active.
- Damage reduction is removed immediately when the shield is depleted.
- No additional DEF or RES buff in this version.
- No damage to enemies.

The ultimate's shield amount and damage-reduction percentage must be configurable gameplay values. Use the game's existing shield and mitigation systems rather than hard-coding new damage calculations into the animation.

**Why there are two defensive abilities**

Guardian's Protection should cover ordinary incoming damage and let Mash maintain protection during normal combat.

Lord Camelot should be saved for dangerous boss attacks and major damage windows.

The difference is mechanical and visual:

|                   | Guardian's Protection | Lord Camelot                     |
| ----------------- | --------------------- | -------------------------------- |
| Action            | Heavy                 | Ultimate                         |
| Activation        | Quick                 | Cinematic                        |
| Duration          | 3 party rounds        | Until its shield is depleted     |
| Shield strength   | Moderate              | Substantially larger             |
| Damage reduction  | No                    | Yes, while shield remains        |
| Visual            | Small protective wave | Monumental fortress              |
| Battle background | Unchanged             | Cinematic environment transition |
| Camera cuts       | None                  | 6 cinematic shots                |

## **2.3 Intended combat loop**

The kit should naturally encourage this sequence:

1. Mash activates Guardian's Protection when the party needs defensive coverage.
2. She uses Shield Bash to maintain offensive contribution and generate resources.
3. She uses Combat Technique when she has an opportunity to attack while improving her own DEF.
4. She refreshes Guardian's Protection when necessary.
5. She uses Lord Camelot when the enemy is preparing a dangerous attack or the party needs exceptional protection.

She must not be forced to wait until her Ultimate is charged before she can protect the team.

# **Part 3 — Global animation and cinematography rules**

These rules apply to all four moves.

## **3.1 Timing**

| Move                  | Duration    | Camera                          |
| --------------------- | ----------- | ------------------------------- |
| Shield Bash           | 1.8 seconds | One continuous move             |
| Combat Technique      | 2.5 seconds | One continuous move             |
| Guardian's Protection | 2.6 seconds | One continuous move             |
| Lord Camelot          | 6.8 seconds | Splash card + 6 cinematic shots |

One frame equals 1/60 of a second.

For attacks, frame 0 is the main impact. For Guardian's Protection, frame 0 is the shield activation. For Lord Camelot, frame 0 is the fortress manifestation.

Negative frames are preparation. Positive frames are aftermath and recovery.

Frame ranges are inclusive.

## **3.2 Camera rules**

The camera must remain on the same side of the battle.

- Mash and her companions always appear on the left.
- Enemies always appear on the right.
- Never cross behind the enemy line during an ultimate.
- Never reverse the battlefield orientation.
- Never frame an attack so tightly that the player cannot identify what is being hit.

Use focal lengths as artistic references. They do not need to match a physical camera exactly.

| Lens reference | Purpose               |
| -------------- | --------------------- |
| 24–28 mm       | Wide cinematic shots  |
| 35 mm          | Ordinary combat shots |
| 50 mm          | Medium shots          |
| 75 mm          | Character close-ups   |

A camera shake is a brief movement of the camera at impact. It must be short and controlled.

A camera push is a gradual movement toward the subject. A pullback is the opposite.

## **3.3 Animation rules**

Mash's movements should be assembled from simple, recognisable body poses.

Prioritise:

- Shoulder movement.
- Upper-body rotation.
- Clear shield positioning.
- Simple forward steps.
- Short sword movements.
- Stable feet.
- Natural recovery.

Avoid:

- Complicated acrobatics.
- Spinning around herself.
- Elaborate finger animation.
- Precise hand-to-enemy interaction.
- Wrestling or grabbing.
- Unnecessary full-body flailing.

Her attacks must feel physically connected to her shield and sword.

## **3.4 Enemy reaction rules**

Small enemies and bosses must use separate reaction intensities.

A small enemy can visibly stagger or skid.

A large boss should communicate impact through its upper body, head or shoulders, without necessarily moving its feet.

Do not make the same animation force a large boss into an unrealistic backward launch.

## **3.5 Effect and sound safety**

- Maximum three screen flashes per second.
- No large regions of intense red.
- No repeated white-screen flashes.
- Use particles and shaders rather than simulated destruction.
- Do not require unavailable motion-blur streaks or eye reflections.
- Do not require the unavailable complete music-cut feature.
- Music should continue naturally through ordinary attacks.

# **Part 4 — Basic attack: Shield Bash**

BASIC · SINGLE-TARGET PHYSICAL DAMAGE

[Shielder in Action - Fate/Grand Order HD Wallpaper](https://images.openai.com/static-rsc-4/2xnYohlDos_nLZgm11B7q8zKEuRXRU8D7iOY0TRu4F7ixVNohp_o2sLZd4TFdP3Sm8bD6DyRtHG4IdxIBXKNBEFhxu8p12rgzRJxD7a-jwUFqimCwddBDCZahSiLGREhyLURbgfQEZwDADaDuG6R8zbqw8DfUCOMj-iK555qgJg?purpose=inline)

## **4.1 Concept**

**Mash advances and strikes the enemy once with the face of her shield, using her entire body to deliver a compact, heavy impact.**

Feeling: dependable physical strength.

The player must read:

1. The distinctive oversized shield.
2. The short forward movement.
3. The single, solid impact.

It must not resemble a tackle, a magical projectile or a multi-hit attack.

**Reference:** FGO base Shielder's shield-based attack animations. Use the original shield silhouette and contact presentation.

**Duration:** 108 frames / 1.8 seconds.

**Hit count:** Exactly one.

**Main hit:** Frame 0.

## **4.2 Timeline**

Mash begins at her normal position. Her target is approximately 11.5 m away, but she only needs to move into an appropriate attack position. Do not force her to travel the entire distance.

| Frames     | Hero, effects, enemy and camera                                                                                                                                                     |
| ---------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| -48 to -33 | Mash starts transitioning out of idle. Her left shoulder moves forward. She brings the shield closer to her body. Her sword remains lowered in her right hand. Her feet are stable. |
| -32 to -23 | She pushes off her rear foot. Her left shoulder leads. Her torso leans forward approximately 10 degrees. The shield faces the enemy.                                                |
| -22 to -15 | The forward movement accelerates. Her right arm remains controlled. Her eyes stay locked on the target. Her hair and fabric trail naturally.                                        |
| -14 to -7  | She plants her forward foot and brakes. Her body moves behind the shield. The shield briefly draws back approximately 10 cm.                                                        |
| -6 to -3   | Her left shoulder rotates forward. The shield aligns with the target's centre of mass. The enemy begins a subtle anticipation reaction.                                             |
| -2         | Shield is nearly at contact distance. Mash's feet are planted. Her upper body remains behind the shield.                                                                            |
| -1         | Final approach. Her expression is focused. The shield's central section is visible.                                                                                                 |
| **0**      | **MAIN HIT.** The shield connects. One compact white-violet impact ring appears at the point of contact. The hero's shoulder, torso and shield move together.                       |
| +1         | Very short impact freeze. The enemy's torso bends backwards.                                                                                                                        |
| +2 to +5   | Small silver sparks appear around the shield edge. A short impact ring expands.                                                                                                     |
| +6 to +12  | Mash holds the completed strike briefly. The enemy completes its main flinch.                                                                                                       |
| +13 to +23 | She retracts the shield. Her body straightens. Her right arm remains low.                                                                                                           |
| +24 to +39 | Mash turns away from the target and begins returning to her original position.                                                                                                      |
| +40 to +51 | She decelerates and plants her feet at the original location.                                                                                                                       |
| +52 to +59 | Her shield settles into its idle position. Hair and fabric return to their normal movement.                                                                                         |

## **4.3 Effects**

| Effect          | Specification                  |
| --------------- | ------------------------------ |
| Contact ring    | 0.75 m diameter                |
| Sparks          | Approximately 0.35 m radius    |
| Ground dust     | Approximately 0.5 m radius     |
| Energy particle | 0.15 m                         |
| Main colour     | White with subtle violet edges |

**Timing:**

- Contact ring: 0 to +7.
- Sparks: 0 to +5.
- Dust: +1 to +12.
- Energy particle: +6 to +16.

The energy particle is a small visual indication of resource generation. It is not another attack.

No lingering aura.

## **4.4 Enemy reaction**

**Small enemy**

- Clear upper-body flinch.
- Backward skid of approximately 0.4 m.
- Returns to standing.

**Large boss**

- Head or upper torso moves backwards.
- Shoulders visibly react.
- Feet stay planted.
- No launch or fall.

## **4.5 Camera**

One continuous camera move. No cuts.

- Lens: 35 mm.
- Height: approximately 2.2 m.
- Start: medium-wide battlefield framing.
- Mash: left third of the frame.
- Target: right third.
- During dash: camera pushes forward approximately 0.7 m.
- Frame 0: small, controlled camera shake.
- After +7: smooth pullback to the original camera position.

Keep the complete shield visible during the impact.

## **4.6 Light and background**

Use normal battlefield lighting.

A brief white-violet reflection appears at the contact point. A small reflection travels across the shield surface.

Do not darken or replace the environment.

## **4.7 Sound and voice**

**Sound sequence:**

1. Shield movement through the air.
2. Heavy metallic impact.
3. Short armour rattle.
4. Small crystalline energy-generation sound.

The impact must sound like a large metal shield connecting with something solid.

**Japanese voice:**

「はっ！」

*Translation: Hah!*

Use Mash's short FGO attack vocalisation. Keep the delivery controlled rather than aggressive. [FGO Mash combat voice reference](https://kamigame.jp/fgo/%E3%82%B5%E3%83%BC%E3%83%B4%E3%82%A1%E3%83%B3%E3%83%88%E3%83%9C%E3%82%A4%E3%82%B9/%E3%83%9E%E3%82%B7%E3%83%A5%E3%83%BB%E3%82%AD%E3%83%AA%E3%82%A8%E3%83%A9%E3%82%A4%E3%83%88.html?utm_source=chatgpt.com)

## **4.8 Start and end**

Start directly from idle.

End at the original idle position, with the original shield and sword positioning.

No lingering pose and no residual magical effect.

## **4.9 Risk and cheaper alternatives**

| Risk                          | Cheaper implementation                                                                     |
| ----------------------------- | ------------------------------------------------------------------------------------------ |
| Exact shield-to-enemy contact | Stop the shield slightly before the enemy and synchronise the impact effect.               |
| Dash alignment against bosses | Use an adjustable target-height and target-distance parameter.                             |
| Complex return movement       | Reverse the same simple movement path.                                                     |
| Shield collision clipping     | Use a fixed attack animation and contact effect rather than physical collision simulation. |

# **Part 5 — Light attack: Combat Technique**

LIGHT · TWO PHYSICAL HITS · PERSONAL DEF BUFF

[【FGO】マシュの性能と評価 - 神ゲー攻略](https://images.openai.com/static-rsc-4/x0dB3adr36KJQ_m8jyAk9R0PCyYFwNLaXh7zTR8NG2HBT2czacm1mGY-q6aEKqm_k2YOPE_5r77lZLrIxb0zWmJm2SyQaZmrGDYw4GUcZFH9zTwRpqb6c1TKw00sz54JsBhz7-n13XTEGJRc1f0EMF4UHYuPfsOIw5Vjb1s9JJI?purpose=inline)

## **5.1 Concept**

**Mash performs two quick, controlled sword cuts while keeping her shield close to her body, finishing in a defensive stance.**

Feeling: trained swordsmanship, efficiency and composure.

The player must read:

1. Two separate sword attacks.
2. The stronger second hit.
3. Mash maintaining a defensive posture throughout.

It must not resemble a long combo, a spinning attack or an aggressive DPS character's flurry.

**Reference:** FGO base Shielder attack animations and Mash's sword-and-shield combat in *Fate/Grand Order: Absolute Demonic Front — Babylonia*. Use her real combat expressions and sword proportions.

**Duration:** 150 frames / 2.5 seconds.

**Hit count:** Exactly two.

**Hit intervals:** 18 frames.

**Main hit:** Frame 0. The first hit occurs at -18.

## **5.2 Animation timeline**

| Frames     | Hero, effects, enemy and camera                                                                                                  |
| ---------- | -------------------------------------------------------------------------------------------------------------------------------- |
| -90 to -73 | Mash leaves idle. She prepares her sword. Her shield remains forward and protects her left side. Her expression becomes focused. |
| -72 to -55 | She makes one short advance. Her forward foot plants. Her upper body stays controlled.                                           |
| -54 to -37 | She stabilises her stance. Her right elbow remains close to her body. The sword is positioned for a compact horizontal cut.      |
| -36 to -25 | First cut wind-up. Right shoulder moves before the elbow. The sword draws back without excessive arm movement.                   |
| -24 to -20 | The sword begins moving forward. Her eyes remain fixed on the enemy.                                                             |
| -19        | The blade enters its contact path.                                                                                               |
| **-18**    | **HIT 1.** First sword cut. A narrow white-violet slash crosses the target.                                                      |
| -17        | The blade continues through its path. Small sparks appear.                                                                       |
| -16 to -10 | Mash follows through. The enemy flinches. No extra hit events.                                                                   |
| -9 to -5   | Her right shoulder turns back. The sword begins the reverse motion. Shield remains stable.                                       |
| -4 to -2   | Her stance is still planted. The second cut builds.                                                                              |
| -1         | Blade reaches its final striking position.                                                                                       |
| **0**      | **HIT 2.** Second sword cut. This strike is stronger, wider and brighter.                                                        |
| +1         | Brief impact freeze.                                                                                                             |
| +2 to +7   | A brighter slash effect completes. The enemy receives its stronger reaction.                                                     |
| +8         | Mash begins recovering the sword.                                                                                                |
| +9 to +18  | The defensive buff activates. A small protective pattern appears around her upper body and shield-side arm.                      |
| +19 to +35 | Her body returns to its ordinary orientation. She moves back to her starting position.                                           |
| +36 to +51 | She completes the return movement.                                                                                               |
| +52 to +59 | Her sword and shield return to idle. The DEF buff remains active.                                                                |

## **5.3 Sword animation**

The two attacks must be separate movements.

**First strike**

- A compact horizontal cut.
- Right arm leads.
- Shield stays close to her left side.
- Limited torso rotation.
- No exaggerated follow-through.

**Second strike**

- Reverse horizontal cut.
- A little more shoulder rotation.
- Slightly stronger body commitment.
- Faster completion.
- Ends with the sword controlled rather than thrown outwards.

Do not add extra sword strikes or additional damage events.

## **5.4 Effects**

| Effect         | First hit | Second hit |
| -------------- | --------- | ---------- |
| Slash width    | 1.0 m     | 1.5 m      |
| Slash length   | 1.4 m     | 1.8 m      |
| Brightness     | Moderate  | Stronger   |
| Contact sparks | Small     | Medium     |
| Duration       | 6 frames  | 8 frames   |

Colour: white with a pale violet edge.

The effect should follow the blade's actual movement. Do not create long independent energy beams.

### **DEF activation**

The DEF buff appears at +9.

- Thin white-violet geometric pattern around Mash.
- Approximately 0.9 m radius.
- Completes by +18.
- Leaves a faint indication while active.
- Use the normal DEF status icon on the HUD.

Do not give Mash a large protective bubble. Guardian's Protection and Lord Camelot are responsible for the party-wide shields.

## **5.5 Enemy reaction**

**Small enemy**

- First hit: light flinch.
- Second hit: stronger stagger.
- Backward skid of approximately 0.45 m.

**Large boss**

- First hit: slight upper-body reaction.
- Second hit: noticeable stagger.
- Feet remain planted.

The enemy must react separately to both hits.

## **5.6 Camera**

One continuous camera move. No cuts.

- Lens: 35 mm.
- Camera starts at ordinary battlefield framing.
- During the advance: slight camera push.
- During the first strike: follow Mash's sword movement.
- At frame 0: slightly stronger camera shake.
- After +8: pull back smoothly.
- Finish at normal battlefield framing.

Mash remains on the left and the enemy on the right.

Do not end on a close-up. The player should be able to select the next action immediately after the animation.

## **5.7 Light and background**

Normal battlefield lighting.

The first slash produces a brief white reflection on Mash's armour.

The second slash produces a slightly stronger reflection.

No stage transformation.

## **5.8 Sound and voice**

**First strike:**

- Short sword swish.
- Light metallic impact.
- Small spark sound.

**Second strike:**

- Sharper sword swish.
- Stronger metallic contact.
- Deeper impact.

**DEF activation:**

- Small crystalline sound.
- Soft harmonic resonance.

Music continues normally.

**Japanese voice:**

First strike: 「ふっ！」

Second strike: 「やああっ！」

*Translation: Short exertion sounds, approximately "Hmph!" and "Hyaa!"*

Use Mash's established FGO attack delivery rather than introducing a new dramatic speech. [FGO Mash attack voice reference](https://kamigame.jp/fgo/%E3%82%B5%E3%83%BC%E3%83%B4%E3%82%A1%E3%83%B3%E3%83%88%E3%83%9C%E3%82%A4%E3%82%B9/%E3%83%9E%E3%82%B7%E3%83%A5%E3%83%BB%E3%82%AD%E3%83%AA%E3%82%A8%E3%83%A9%E3%82%A4%E3%83%88.html?utm_source=chatgpt.com)

## **5.9 Start and end**

Start from standard idle.

End with the sword in the original resting position.

Her personal DEF buff remains active independently of the animation.

## **5.10 Risk and cheaper alternatives**

| Risk                              | Cheaper implementation                                                      |
| --------------------------------- | --------------------------------------------------------------------------- |
| Precise sword grip                | Maintain one consistent sword-hand pose.                                    |
| Two separate collision animations | Use two timed slash effects and two enemy flinch triggers.                  |
| Sword clipping                    | Keep the sword path away from complex body poses.                           |
| Persistent DEF visual             | Use a small shader overlay rather than a complicated animated model effect. |

# **Part 6 — Heavy attack: Guardian's Protection**

HEAVY · PARTY-WIDE SHIELD · THREE COMPLETE ROUNDS

[Mash Kyrielight Fate Grand Order Giand Shield 4K & 5K Wallpaper](https://images.openai.com/static-rsc-4/CNFW4dvPNnoTUHosW63HbEY0A5HWA44JvhxusQ9T4D0KJ5iAbY0Ve8pdnJnUUt33sLcYb9i8BkmRlGt97WXHK32zYfaqoLMtf7jXR9bIjaHa-Ovj1lOgjpW4mY6qfREbPu7pVwKraXskAqqxSlG6YxZ5kqCt-WrH8cOYLNucneA?purpose=inline)

## **6.1 Concept**

**Mash raises and presents her shield, gathers a small amount of defensive energy, and sends a protective wave through her party, granting every ally a three-round shield.**

Feeling: reassurance, dependable protection and calm authority.

The player must read:

1. Mash deliberately raising her shield.
2. Protection originating from her shield.
3. The protective effect reaching all four party members.

It must not look like:

- An offensive attack.
- A projectile.
- A large explosion.
- A fortress manifestation.
- An ultimate animation.
- A generic spherical dome surrounding the team.

This move should look like an ordinary, repeatable defensive technique that Mash can confidently use throughout a battle.

**Name:** Guardian's Protection.

**Duration:** 156 frames / 2.6 seconds.

**Damage:** None.

**Enemy reaction:** None.

**Main activation:** Frame 0.

**Gameplay target:** Entire party.

## **6.2 Visual design**

The visual starts with Mash's actual shield.

Do not modify the shield model.

A small white-violet geometric pattern appears around its central circular section. It expands into a shallow circular wave.

The wave travels along the party's side of the battlefield.

When the wave reaches each ally, a small protective symbol forms around that character.

The visual must communicate that Mash is distributing protection to her companions.

### **Effect design**

**Central shield pattern**

- Approximately 0.6 m diameter.
- Thin circular geometric lines.
- White centre.
- Pale violet outer markings.
- No mechanical rotation of the physical shield.

**Floor wave**

- Expands to cover the party's formation.
- Approximately 4–5 m maximum radius, adjusted to actual ally spacing.
- White-violet.
- Thin, clearly defined edge.
- Does not travel toward the enemies.

**Individual ally protection**

- A thin, translucent protective outline around the upper torso.
- Approximately 1.8 m maximum diameter.
- No opaque sphere.
- No separate wall in front of each character.
- A small matching protective symbol appears briefly near the chest.

The symbols should be identical for all four allies.

### **Persistent visual while the shield is active**

The initial wave disappears.

Each protected character retains:

- A very faint white-violet edge around their upper body.
- A small, occasional shield shimmer.
- The normal shield status icon and remaining shield value in the battle UI.

The persistent effect must be subtle enough that it does not clutter the battle scene.

### **When an enemy hits a protected ally**

Show a brief, localised shield reaction:

1. A white-violet ripple appears at the point of contact.
2. The ripple spreads approximately 0.4–0.6 m.
3. A short defensive sound plays.
4. The ripple fades.

This effect happens only when damage is absorbed. It must not trigger as an idle looping animation.

It must not produce a large flash.

## **6.3 Animation timeline**

The full animation begins at -72 and ends at +83.

Mash stays in her original battlefield position. She does not advance toward the enemies.

| Frames     | Hero, effects, enemy and camera                                                                                                                                                    |
| ---------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| -72 to -55 | Mash transitions out of idle. Her forward foot plants more firmly. Knees bend slightly. Her upper body straightens.                                                                |
| -54 to -37 | She raises her shield to a stable defensive position in front of her upper body. Her left arm leads. Her right arm and sword remain lowered. Her eyes remain focused on the enemy. |
| -36 to -19 | She holds the completed shield pose. This gives the player time to read the action. A small white-violet pattern forms over the shield's central section over these 36 frames.     |
| -18 to -13 | The pattern becomes brighter. Several thin geometric lines form around the centre.                                                                                                 |
| -12 to -7  | A faint circular outline appears on the ground under Mash.                                                                                                                         |
| -6 to -3   | The floor pattern expands gently toward the positions of her allies.                                                                                                               |
| -2         | Mash reaches the final defensive pose. Her expression is determined but calm.                                                                                                      |
| -1         | The shield pattern is completely formed.                                                                                                                                           |
| **0**      | **MAIN ACTIVATION.** A white-violet pulse travels outward from the shield and reaches the floor pattern. Guardian's Protection activates for the party.                            |
| +1         | Brief, subtle screen-space light response. No large flash.                                                                                                                         |
| +2 to +6   | A thin protective wave begins travelling along the party formation.                                                                                                                |
| +7 to +18  | The wave reaches the other allies. Small symbols begin appearing around them.                                                                                                      |
| +19 to +30 | The protective outline forms around each ally. All four heroes should be visibly included.                                                                                         |
| +31 to +42 | The symbols finish forming. The final outlines become stable and readable.                                                                                                         |
| +43 to +59 | Mash holds her protective stance. Keep the complete party visible long enough for the effect to register.                                                                          |
| +60 to +71 | She gradually lowers her shield. Her shoulders relax.                                                                                                                              |
| +72 to +83 | She returns to her usual idle stance. The party's protection indicators remain active.                                                                                             |

## **6.4 Hero pose and expression**

This move should not require complex body animation.

**Preparation**

- Left arm raises the shield.
- Right arm remains low.
- Feet become slightly wider.
- Back remains upright.
- Chin lowers slightly.
- Eyes remain focused.

**Activation**

- Left shoulder pushes the shield forward slightly.
- Torso remains stable.
- No violent arm swing.
- No dramatic knee drop.
- No unnecessary movement of the sword.

**Recovery**

- Shield lowers naturally.
- Feet return to the idle positions.
- Face returns to the normal attentive expression.

The important detail is that Mash looks confident. She is not struggling to maintain the shield.

## **6.5 Enemy behaviour**

There is no enemy interaction.

Enemies continue their existing battle idle animations.

Do not make them flinch, stagger or take damage.

## **6.6 Camera**

One continuous camera movement. Absolutely no cuts.

**Start:**

- Lens: 28–35 mm wide-medium.
- Camera height: approximately 2.3 m.
- Mash appears in the left third.
- The entire party occupies the left half.
- Enemies remain visible on the right.

**During activation:**

- Camera moves slightly toward Mash, approximately 0.3 m.
- It gradually widens and shifts enough to keep all four party members visible.
- At frame 0, a very small camera response may be used.
- No heavy shake.

**After activation:**

- Camera smoothly moves back to its normal battle position.
- All four allies should still be visible during the protection formation.

The camera must prioritise showing the protection spreading through the team rather than creating a dramatic close-up of Mash.

## **6.7 Light and background**

Normal battlefield environment.

No environment replacement.

At frame 0, the shield briefly illuminates Mash's armour.

As the protection moves to allies, each character receives a small pale reflection.

Do not darken the entire scene.

The effect must be visible in bright and dark battle environments.

## **6.8 Sound and music**

**Preparation:**

- Soft metallic shield movement.
- Faint low magical hum.
- Gradually rising harmonic tone.

**Activation:**

- Gentle resonant pulse.
- Clear but restrained magical sound.
- A soft expanding sound as the wave travels.

**Ally protection:**

- Four small crystalline tones.
- The tones should be consistent but slightly separated in timing.

**Recovery:**

- The hum fades naturally.
- Normal battle music continues without interruption.

Do not make the activation sound like a powerful offensive explosion.

**Japanese voice:**

「シールドエフェクト、発揮します！」

*Translation: Shield effect, activate!*

This is an established FGO Mash skill line and is especially appropriate for this defensive action. [Mash's original FGO skill voice lines](https://kamigame.jp/fgo/%E3%82%B5%E3%83%BC%E3%83%B4%E3%82%A1%E3%83%B3%E3%83%88%E3%83%9C%E3%82%A4%E3%82%B9/%E3%83%9E%E3%82%B7%E3%83%A5%E3%83%BB%E3%82%AD%E3%83%AA%E3%82%A8%E3%83%A9%E3%82%A4%E3%83%88.html?utm_source=chatgpt.com)

Direction: confident and clear. She is announcing a defensive technique, not shouting in distress.

## **6.9 Start and end**

**Start:** Exact normal idle position.

**End:** Mash returns to exact idle positioning. The shield effect remains on all living party members, with its status timer controlled by the gameplay system.

There must be no lingering floor sigil or large protective wave.

## **6.10 Risk and cheaper alternatives**

| Risk                                                 | Cheaper implementation                                                                            |
| ---------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| Four different allies receiving simultaneous effects | Use one shared activation controller with four target positions.                                  |
| Complex floor pattern                                | One circular mesh with an animated shader.                                                        |
| Individual protective outlines                       | Use one reusable shader or particle effect attached to each ally.                                 |
| Precise hand positioning                             | Keep the right hand on the sword and animate only the shield arm.                                 |
| Persistent effect affecting performance              | Use a low-cost material with occasional shader pulses.                                            |
| Ally spacing varies                                  | Calculate the wave's destination from actual party positions rather than fixed world coordinates. |

**Important:** Do not build Guardian's Protection as a smaller fortress or a large dome. Its presentation should remain understated. The effect is supposed to be functional, reliable and repeatable.

# **Part 7 — Ultimate: Lord Camelot**

ULTIMATE · NOBLE PHANTASM · PARTY-WIDE PROTECTION

[FGO：能够毁灭宇宙的宝具！名字听起来像风景区，战力匹敌龙珠_新浪新闻](https://images.openai.com/static-rsc-4/1sDAsJr0k_kQ-yVoC4ABOomYVTvEU_HJS-lf7UgaQ2_AGh7zEkd2OOh-2QHqnaF8O60B-D8FbcJGMC0_lOD3KYEOoCD0O3ErT8HlfiAlQqfZbfitV8ROaw_vAV3QopuxkMjHNsvp2qaYcFe00WdNa-KhUnJ1OwniMkVi7i779Lc?purpose=inline)

[CHARACTER | 「Fate/Grand Order -神聖円卓領域キャメロット-」公式サイト](https://images.openai.com/static-rsc-4/nlKv7XSq8Rw-WUqNffLlPdlFboxi_G7gM6G1PgJ6Aos2yyhPLsnFKD_-Y2rltnAgUi4Pp7NfXwh7c_50VGwL0eYA_rOY_EGqTuDs7c7SK8Rv5b6VrubNXH0dgDJPF7PEueB1jPok0SMiw2zBpVByNfK99YZqMSU1ZMWwDcIbbB4?purpose=inline)

## **7.1 Concept**

**Mash invokes Galahad's Noble Phantasm and manifests Lord Camelot, a monumental white fortress that stands between her party and their enemies, granting every ally an exceptional shield and damage reduction.**

Feeling: absolute determination, safety and the power of an ancient legendary defence.

The player must read:

1. Mash's determination and the invocation of her Noble Phantasm.
2. The manifestation of a monumental white fortress.
3. The entire party receiving the strongest defensive protection in her kit.

It must not look like:

- A generic magical dome.
- A conventional shield spell.
- An offensive explosion.
- A projectile attack.
- A generic fantasy castle unrelated to Mash.
- An upgraded version of Guardian's Protection with only larger particles.

**Reference:** Mash's original Lord Camelot presentation in *Fate/Grand Order* and *Fate/Grand Order: Absolute Demonic Front — Babylonia*.

Lord Camelot is Galahad's Noble Phantasm. Its central symbolism is the white castle of Camelot and the Round Table used as the ultimate defence. The manifestation should respect that identity.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://typemoon.wiki.cre.jp\&sz=32)

TYPE-MOON Wiki+2



**Total duration:** 408 frames / 6.8 seconds, including the splash screen.

**Main event:** Frame 0, when the fortress manifests.

**Damage:** None.

**Targets:** All living party members.

**Effects:** Substantially larger party-wide shield and damage reduction while the shield remains active.

## **7.2 Splash screen — Illustrated Noble Phantasm title card**

[FGO：能够毁灭宇宙的宝具！名字听起来像风景区，战力匹敌龙珠_新浪新闻](https://images.openai.com/static-rsc-4/1sDAsJr0k_kQ-yVoC4ABOomYVTvEU_HJS-lf7UgaQ2_AGh7zEkd2OOh-2QHqnaF8O60B-D8FbcJGMC0_lOD3KYEOoCD0O3ErT8HlfiAlQqfZbfitV8ROaw_vAV3QopuxkMjHNsvp2qaYcFe00WdNa-KhUnJ1OwniMkVi7i779Lc?purpose=inline)

[k.sina.com.cn](https://k.sina.com.cn/article_6611564331_18a14772b001013rv2.html?utm_source=chatgpt.com)

**Duration:** 48 frames / 0.8 seconds.

**Resolution:** 1920 × 1080.

This should be a proper illustrated title card, not a screenshot of the battle scene with text placed over it.

### **Composition**

Mash occupies the left half of the screen.

She stands at a three-quarter angle, holding her shield vertically in front of her.

Her face is visible and recognisable.

The shield occupies a substantial part of the composition.

The right half contains the title.

Behind her is the silhouette of Lord Camelot. Its white architecture should be visible without overpowering Mash.

### **Mash's pose**

- Body facing slightly toward the right.
- Head turned toward the viewer.
- Shield raised vertically.
- Left arm supporting the shield.
- Right arm and sword kept in a natural resting position.
- Calm, determined expression.
- Violet eyes clearly visible.
- Hair and purple fabric moving slightly as though affected by a light magical wind.

Do not make her pose aggressively or introduce Ortinax equipment.

### **Background**

- White stone architecture.
- Silver-white sky.
- Faint violet light.
- Restrained gold reflections.
- Large circular geometric symbol behind the shield, referencing the Round Table.

The background should feel ancient, sacred and monumental.

### **Typography**

NOBLE PHANTASM

# LORD CAMELOT

いまは遥か理想の城

THE DISTANT CASTLE OF IDEALS

Use an elegant serif font.

Title colour: white or pale silver, with a restrained violet outline.

The typography should feel ceremonial, not like an ordinary action-game attack name.

### **Splash screen animation**

The illustration itself remains still for all 48 frames.

Only very subtle background particles may move.

The title should be completely readable.

Do not animate the illustration into a different pose during these 48 frames.

## **7.3 Cinematic shot list**

The cinematic contains six shots after the splash screen.

All shots maintain the original battlefield side. Mash and her party remain left. Enemies remain right.

| Shot                    | Frames       | Duration  | Camera behaviour           | Purpose                                                |
| ----------------------- | ------------ | --------- | -------------------------- | ------------------------------------------------------ |
| 1. The Shielder         | -156 to -97  | 60 frames | Slow push-in               | Establish the battlefield and Mash                     |
| 2. Her resolve          | -96 to -55   | 42 frames | Static close-up            | Show her expression                                    |
| 3. The invocation       | -54 to -19   | 36 frames | Static, low angle          | Show her shield and the beginning of the manifestation |
| 4. Lord Camelot         | -18 to +47   | 66 frames | Controlled upward movement | Main fortress manifestation                            |
| 5. The protected party  | +48 to +131  | 84 frames | Static wide shot           | Clearly show the party receiving protection            |
| 6. The fortress remains | +132 to +203 | 72 frames | Static medium-wide         | Complete the cinematic and transition back             |

There are six shots and no more than two moving shots in succession.

Shots 2, 3, 5 and 6 remain stationary. This gives the cinematic sufficient visual stability.

Every main shot lasts at least 36 frames.

The cinematic has 203 frames after the main event, exceeding the required 90-frame aftermath.

### **Shot 1 — The Shielder**

**Frames: -156 to -97. Duration: 60 frames.**

[Top 10 Servants in "Fate/Grand Order" - HubPages](https://images.openai.com/static-rsc-4/COV_4cfgDh0FCMjZrd0i6VeEYxLIpp3o0Tlo9MdzlFP2drkAQfmKiBYPuZryeZODHSYPqbaehMnSNROVkit2oqXGrGraW907FdBR5OfbQjnFXbCHQw2zDLnbXY_-j-P3vMJGJ7rrqsrxL-ITvEioi1-27z-8keZQ9uqC-SwHdjI?purpose=inline)

**Camera**

- Lens: 28 mm.
- Position: approximately 2.5 m above ground.
- Wide battlefield framing.
- Mash occupies the left third.
- Her three party members are visible behind and beside her.
- Enemies remain on the right.
- Slow movement toward Mash, approximately 0.4 m.

The camera must establish that this is a whole-party defensive ability.

### **Hero animation**

Mash stops moving.

Her shield slowly rises.

Her left arm leads. Her upper body stays upright.

Her right arm remains lowered.

Her expression becomes more focused.

She does not make an aggressive movement toward the enemy.

### **Lighting**

Normal battlefield lighting begins transitioning into a cooler white-violet tone.

No fortress is visible yet.

### **Sound and music**

The music starts becoming more solemn.

A low orchestral tone appears.

The environment sounds gradually become quieter.

The Noble Phantasm voice line begins during this part of the cinematic.

### **Shot 2 — Her resolve**

**Frames: -96 to -55. Duration: 42 frames.**

[STORY | Fate/Grand Order Final Singularity Grand Temple of Time: Solomon Official USA Website](https://images.openai.com/static-rsc-4/c-uzkiekjFA3o8Luk-ZOh43edqt-c2R0zNzWIyQKkhioR0a1DZq0xDVNh0mbGPYFq-F_O0B3J29Fn2YhMjEtwEGl7zW5x25wMryHQiqjtM8RzLpWrU28ar5uMDnVdCVz7LA4ImP5zdoHdOWJRpnamAfJTfcYSf_VO-Hk8BeUk_A?purpose=inline)

**Camera**

- Lens: 75 mm.
- Static close-up.
- Focus on Mash's face and upper shield.
- Violet eyes clearly visible.
- Her face occupies the central region of the shot.

### **Hero animation**

Mash looks forward.

Her expression is calm but unwavering.

Her eyes narrow very slightly.

Her lips close firmly.

Her hair moves naturally.

No large head movement.

This is the emotional centre of the ultimate before the visual spectacle begins.

### **Lighting**

A thin white reflection appears across the visible eye and upper cheek.

The background remains out of focus and pale.

### **Sound**

The voice line continues.

The background orchestral tone becomes slightly stronger.

No additional impact effects.

### **Shot 3 — The invocation**

**Frames: -54 to -19. Duration: 36 frames.**

[Photo du film Fate/Grand Order Camelot Paladin; Agateram - Photo 47 sur 53 - AlloCiné](https://images.openai.com/static-rsc-4/ZUCD6qkwnlEGFr0RMaiU6txgT8lmHWoZGRn3lXpsePz4ByPAZuF3UTxQENgT7FTYfY7chu7L7FYz8uG80sL0s0W64HALzZ9IL8C0jFzktQDi6KqnjhTH3X05iqdpbIQvR3G3H07gfgCvWezJ1Cj0bG7bdvVohSJQvFEk2SJEvOo?purpose=inline)

**Camera**

- Lens: 35 mm.
- Low angle, approximately 1.2 m above the floor.
- Mash and her complete shield are visible.
- Static camera.
- Her shield occupies a large part of the foreground.

### **Hero animation**

Mash moves the lower portion of her shield forward and slightly downward.

This is a controlled movement, not a violent slam.

Her left shoulder leads.

Her right arm remains low.

She plants her feet.

Her expression is now fully determined.

### **Effect formation**

A circular magical pattern forms beneath her feet.

It should reference the Round Table.

**Shape:**

- Circular.
- Symmetrical.
- White and silver.
- Thin violet ornamental lines.
- Small geometric divisions.

**Size:**

- Starts at approximately 0.8 m radius.
- Expands to approximately 2.5 m radius by frame -19.

The circular symbol is projected on the floor rather than physically carved into it.

### **Sound**

A deep metallic resonance builds.

The music becomes more solemn.

The voice line reaches its final declaration during this shot.

By frame -28, the complete voice line must have finished.

**Frames -27 to -1 are silent of speech and transient effects.**

Keep a sustained musical tone only.

This quiet moment is important. The player should feel the anticipation immediately before the fortress appears.

### **Shot 4 — Lord Camelot manifests**

FRAME 0 — MAIN EVENT

**Frames: -18 to +47. Duration: 66 frames.**

[Fate/Grand Order The Movie Divine Realm Of The Round Table: Camelot Paladin; Agateram (2021) Screencap | Fancaps](https://images.openai.com/static-rsc-4/52tvo0s6WmDJOmfDU1D7UTR8uEuC691dls3xWirOkfVO32BnQ6uXbcgJgCOt7v7Ze1f2PCgVg7pGViEazTDLriVlAxocrjy3NP_0ufA_3SroPpZvYaLm_76BYRex2UjjGAzNGcQ4vrr1KkQbyTYuKzA4GQUwfv2aIxOlT34RxyU?purpose=inline)

This is the largest visual moment in Mash's entire kit.

**Camera**

- Lens: 24 mm.
- Low starting position.
- Approximately 1.2 m above ground.
- Mash stays on the left.
- The fortress occupies the centre.
- Enemies remain on the right.
- Camera rises gradually as the structure manifests.

Do not cross the battlefield's centre line.

### **Pre-manifestation**

| Frame      | Event                                                                 |
| ---------- | --------------------------------------------------------------------- |
| -18        | Floor pattern is completely formed. Mash holds the final shield pose. |
| -17 to -12 | The circular symbol begins glowing.                                   |
| -11 to -8  | A pale white outline appears behind the party.                        |
| -7 to -4   | The outline becomes the architectural silhouette of the fortress.     |
| -3 to -2   | The camera begins its gentle upward movement.                         |
| -1         | The battlefield becomes briefly still.                                |

### **Main event — Frame-by-frame**

| Frame      | Event                                                                                               |
| ---------- | --------------------------------------------------------------------------------------------------- |
| **0**      | **LORD CAMELOT MANIFESTS.** A monumental white fortress wall appears between the party and enemies. |
| +1         | Very short impact freeze.                                                                           |
| +2         | Main wall rises into its completed position.                                                        |
| +3         | Central architectural crest becomes visible.                                                        |
| +4         | Outer wall sections become visible.                                                                 |
| +5         | Pale light spreads along the fortress structure.                                                    |
| +6         | The circular Round Table motif becomes visible.                                                     |
| +7         | The main white flash fades.                                                                         |
| +8         | The fortress begins stabilising.                                                                    |
| +9         | A thin magical wave moves along the front of the wall.                                              |
| +10        | The wave reaches the first outer section.                                                           |
| +11 to +14 | Architectural details settle.                                                                       |
| +15 to +20 | The structure reaches its final appearance.                                                         |
| +21 to +30 | The protective field extends across the party's full formation.                                     |
| +31 to +40 | Small protective symbols begin appearing around the allies.                                         |
| +41 to +47 | Camera movement finishes. The fortress remains stable.                                              |

### **Fortress construction**

Do not build an entire city.

The required visual is a massive, defensive white rampart and gate structure.

**Main wall:**

- Approximately 13–14 m wide.
- Approximately 7.5 m tall.
- White stone appearance.
- Large central section.
- Repeating architectural details.
- Silver-white highlights.
- Restrained gold ornamental details.

**Central feature:**

A large circular motif inspired by the Round Table.

- Approximately 2.5 m diameter.
- White and silver.
- Subtle violet details.
- Prominent enough to identify the centre of the fortress.

**Side sections:**

A few large architectural extensions to make the structure feel monumental.

Do not build dozens of separate towers or unique structures.

### **Defensive field**

The wall should have a protective translucent energy surface.

Its stone architectural edges remain visible.

The enemies should still be recognisable behind it.

The wall must not completely block the battlefield or obscure the boss.

The fortress is a defensive structure, not a visual screen that hides the fight.

### **Lighting**

The area receives a broad white light from the fortress.

Mash and her party receive a pale reflection.

The enemy side receives a subtle reflected light.

Do not use a full-screen white flash.

Do not use large areas of saturated red.

### **Sound**

At frame 0:

- Deep architectural impact.
- Powerful low-frequency resonance.
- Strong but controlled orchestral rise.

At +2 to +12:

- Layered stone-like movement.
- Magical resonance.
- A broad, smooth energy expansion.

At +13 to +47:

\- The sound settles into a stable, majestic tone.

The sound must communicate monumental defensive power, not a damaging explosion.

### **Shot 5 — The protected party**

**Frames: +48 to +131. Duration: 84 frames.**

[End of the World Archer chega ao Fate/Grand Order com trailer da CloverWorks — Culpa do Lag](https://images.openai.com/static-rsc-4/mD8BAKyCL3mn7DyGcFO1MtkaZgEiwLOIt9KLKliLGmWj-edF3FPwLgZnO716IZTtEftWAXSs16nt52Uv-A8AzVRpv9pSoqeeZz_pSJOm98hDZZitPrfq26cY-o9hRE6WFT3RMob3l8MInV3FQnGbz-iFKaLaDYf_KJuKisT0g60?purpose=inline)

**Camera**

- Lens: 24–28 mm.
- Fully stationary.
- All four party members visible.
- Mash remains in front of her companions.
- Fortress occupies the centre.
- Enemies remain on the right.

This shot is extremely important.

The player must see that Lord Camelot protects the whole party.

Do not sacrifice the party's visibility to create another Mash close-up.

### **Hero animation**

Mash remains in front of the others.

Her shield is upright.

Her left arm supports it.

Her right arm rests naturally.

Her posture is completely stable.

She does not launch another attack.

Her expression remains determined, but she is no longer straining or charging the effect.

The fortress is now doing the protecting.

### **Party-wide protection**

Each ally receives the same protective visual.

**Effect appearance:**

- Thin white-violet circular pattern.
- Translucent protective outline.
- Small shield symbol.
- Restrained pale glow.

The activation proceeds across the formation.

| Frames       | Party event                              |
| ------------ | ---------------------------------------- |
| +48 to +59   | Mash's protection becomes fully visible. |
| +60 to +71   | Second ally's protective symbol appears. |
| +72 to +83   | Third ally's protective symbol appears.  |
| +84 to +95   | Fourth ally's protective symbol appears. |
| +96 to +111  | All four protections stabilise.          |
| +112 to +131 | Hold the full-party composition.         |

The sequential activation is a visual presentation. The gameplay shield is applied to everyone together at frame 0, not one ally at a time.

This is important because gameplay must not allow enemies to damage unprotected allies while the cinematic is playing.

### **Sound and music**

Each protective symbol produces a gentle crystalline sound.

The sounds should be spaced slightly apart.

The orchestral music reaches its strongest sustained point here.

No additional explosions or impacts.

### **Shot 6 — The fortress remains**

**Frames: +132 to +203. Duration: 72 frames.**

[わたしは……先輩のサーヴァントですから！胸が熱くなったり、泣いたりした「FGO」のシーンを厳選して紹介【現役プレイヤーが振り返る、FGO10周年】 | Gamer](https://images.openai.com/static-rsc-4/gAHXiuNUrGMMDkZ-jo5adcZ6Eqq1Wpj3l_Fw1pIDRbn-wJbg3_xJ4H8EEQipBBDO7sGbabJ_4KvhFi7UuWDqtJT1XSco1-cPzpnb7--fwS85MA-b9ZQqBknSN5EBfWBSVx4oV2NTpsnfhc7ixy4spC6WYHYQ3-3Xp4-LXNPZv6I?purpose=inline)

**Camera**

- Lens: 35 mm.
- Medium-wide framing.
- Static.
- Mash is visible on the left.
- Her party remains visible.
- Enemies remain visible on the right.

### **Hero animation**

Mash gradually lowers her shield.

Her posture relaxes slightly.

Her face becomes calm again.

Her feet remain stable.

She returns toward her ordinary battle stance.

### **Fortress visual**

The large fortress remains visible initially.

From +132 onward, its architectural structure slowly fades into small white particles.

The central Round Table motif remains the last visible feature.

The remaining light travels toward the party's protective effects.

By +203, the large architecture has disappeared.

The party's shield effects remain active.

The normal battle background is restored.

### **Sound and music**

The fortress resonance slowly fades.

A final low metallic note remains.

The ordinary battle music returns to its normal mix.

Do not suddenly cut the audio or slam the music back in.

### **End of cinematic**

At +203:

- Normal battle camera restored.
- Fortress environment removed.
- Mash returned to idle.
- All four shields remain active.
- Damage reduction remains active while each recipient's Lord Camelot shield is present.
- The player can continue battle immediately.

## **7.4 Ultimate voice line**

Use Mash's established FGO Noble Phantasm declaration.

**Japanese:**

「真名、開帳──わたしは、災厄の席に立つ──

それは全ての疵、全ての怨恨を癒す我らが故郷。

顕現せよ！『いまは遥か理想の城（ロード・キャメロット）』！」

**English translation:**

"True Name, revealed — I stand at the seat of calamity.

It is our homeland, which heals all wounds and all resentment.

Manifest! Lord Camelot, the Distant Castle of Ideals!"

This is the canonical declaration associated with Mash's Lord Camelot.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://typemoon.wiki.cre.jp\&sz=32)

TYPE-MOON Wiki+1



### **Voice direction**

The performance should progress through three emotional stages.

**First phrase:**

「真名、開帳──わたしは、災厄の席に立つ──」

Quiet, serious and ceremonial.

**Second phrase:**

「それは全ての疵、全ての怨恨を癒す我らが故郷。」

Sincere, warm and emotionally certain.

**Final declaration:**

「顕現せよ！『いまは遥か理想の城（ロード・キャメロット）』！」

Powerful and resolute.

The final name should feel like the release of a legendary Noble Phantasm.

Do not turn the entire line into shouting.

Use the original Japanese FGO recording where available. The animation and voice must be timed around the original performance rather than accelerating the voice unnaturally to fit arbitrary frame boundaries.

The voice begins on the splash screen and continues through the opening shots. The final declaration finishes at least 28 frames before frame 0. Preserve the quiet anticipation before the fortress manifests.

## **7.5 Start and end**

**Start:** Mash's normal idle transitions into a stationary shield-bearing pose. The splash card appears.

**End:** The fortress disappears, and Mash returns to ordinary idle. Her protective effects remain active.

Do not change Mash's character model, equipment or armour.

## **7.6 Risks and cheaper alternatives**

| Risk                          | Cheaper implementation                                                             |
| ----------------------------- | ---------------------------------------------------------------------------------- |
| Detailed fortress modelling   | Three or four modular wall sections with high-quality textures.                    |
| Entire background replacement | Use a simple environment blend and lighting transition.                            |
| Complex fortress emergence    | Animate the wall's vertical position, scale and shader opacity.                    |
| Round Table geometry          | Use one detailed circular mesh with a shader animation.                            |
| Protecting four characters    | Reuse one shield effect on four character attachment points.                       |
| Fortress obscures enemies     | Use translucent protective field material and carefully position the architecture. |
| Too many particles            | Use a few larger, slower particles instead of hundreds of small ones.              |
| Complex music transition      | Use a sustained orchestral layer and gradual volume adjustment.                    |
| Exact mouth movement          | No lip sync required. Use the normal open-and-close speech animation if needed.    |

**The visual priority is the fortress silhouette.** It is better to have three highly polished architectural sections than an entire poorly constructed castle.

# **Part 8 — Shared implementation and gameplay requirements**

This section is especially important for the implementation agent. It defines how the animations connect to the actual combat system.

## **8.1 Gameplay and animation synchronisation**

The game must never wait for an animation to finish before applying a gameplay effect.

The correct order is:

1. Player selects an action.
2. The gameplay system validates its cost and targets.
3. The effect is applied at the appropriate event.
4. The animation plays and visually represents the already-resolved action.
5. Control returns to the battle system.

For Guardian's Protection, apply the shield to all allies at frame 0.

For Lord Camelot, apply the large shields and damage reduction at frame 0, when the fortress manifests.

This avoids enemies dealing damage to allies during the cinematic before the protection becomes active.

For attacks, damage and enemy reactions must be synchronised with the corresponding hit frames.

## **8.2 Shield implementation**

Use one shared shield implementation for both defensive abilities.

Each ally receives an independent shield pool.

For example, damage to one character must not consume another character's shield.

The shield system must support:

- Shield HP.
- Damage absorption.
- Shield expiration.
- Shield depletion.
- Damage reduction.
- Multiple shield sources without duplicate stacking.
- Visual status updates.

**Guardian's Protection**

One independent shield per living ally. Three-round duration. No damage reduction.

**Lord Camelot**

One independent, larger shield per living ally. Damage reduction applies while that character's Lord Camelot shield remains above zero.

When an individual shield is depleted:

- Remove its visible protective outline.
- Remove its active shield indicator.
- Stop applying its associated damage reduction.
- Do not keep displaying a fully protective visual around an unprotected character.

The remaining duration and shield-source information can be maintained internally for status management.

## **8.3 Recasting Guardian's Protection**

Recasting must not stack a second copy of the same shield.

When Mash recasts it:

- Refresh the duration to three complete party rounds.
- Renew the Guardian's Protection shield pool to its normal base amount.
- Do not add a second copy of its shield HP.
- Do not erase unrelated shield sources.

Use the existing shield-priority rules if the game already has them.

## **8.4 DEF from Combat Technique**

The DEF increase belongs to Mash alone.

It must not be distributed to other allies.

Use a configurable DEF bonus and a configurable duration. For the first balancing pass, use:

- DEF increase: 10%.
- Duration: two complete party rounds.
- Repeated application: refresh duration, not stack the percentage.

These are starting balance values, not visual requirements. Keep both values configurable.

The animation should not change based on the actual buff percentage.

## **8.5 Ultimate shield configuration**

The actual shield strength and damage reduction need to be balanced against the existing game's character stats, enemy damage and normal shield mechanics.

The implementation agent should inspect the existing combat system and expose these as configurable values:

- `guardian_shield_amount`
- `guardian_shield_duration`
- `mash_light_def_bonus`
- `mash_light_def_duration`
- `lord_camelot_shield_amount`
- `lord_camelot_damage_reduction`

Do not invent a separate damage calculation for Mash.

The heavy and ultimate must use the same underlying shield resolution system, with different values and visual presentations.

# **Part 9 — Technical implementation priorities**

The technical goal is to achieve the intended presentation without making the project unnecessarily complicated.

## **9.1 Recommended reusable assets**

| Asset                               | Reuse                                  |
| ----------------------------------- | -------------------------------------- |
| Shield bash impact ring             | Shield Bash                            |
| Sword slash effect                  | Both Combat Technique hits             |
| DEF status pattern                  | Combat Technique                       |
| Shield activation pattern           | Guardian's Protection                  |
| Party protection outline            | Guardian's Protection and Lord Camelot |
| Shield absorption ripple            | Both defensive abilities               |
| Round Table floor pattern           | Lord Camelot                           |
| Modular white fortress wall         | Lord Camelot                           |
| White architectural particle effect | Lord Camelot                           |

The same party shield outline can be reused for both defensive skills, with different intensity and scale.

Guardian's Protection uses a simple, restrained version.

Lord Camelot uses a much brighter and more elaborate version.

## **9.2 Animation architecture**

Use reusable animation events rather than duplicating complete animation implementations.

Recommended event structure:

| Event                     | Trigger                            |
| ------------------------- | ---------------------------------- |
| `attack_start`            | Move begins                        |
| `hit_1`                   | First damage event                 |
| `hit_2`                   | Second damage event                |
| `shield_charge_start`     | Guardian pattern begins forming    |
| `shield_activate`         | Guardian shield applies at frame 0 |
| `fortress_manifest`       | Lord Camelot activates at frame 0  |
| `party_protection_visual` | Individual ally effects appear     |
| `animation_recovery`      | Return-to-idle begins              |
| `animation_finished`      | Control returns to normal battle   |

Use the actual character positions and party formation rather than assuming every character always occupies a fixed coordinate.

The camera should also use actual target positions so the attacks work against both small enemies and bosses.

## **9.3 Performance priorities**

Avoid:

- Numerous independent particles for every ally.
- Physically simulated stone and destruction.
- Complex real-time fluid effects.
- Large numbers of dynamic lights.
- High-cost transparent materials layered on top of one another.
- A separate custom material for every shielded character.

Use instanced reusable effects.

The fortress should be modular.

The party protection effect should be shared.

The shield effects should be driven by a small number of parameters.

# **Part 10 — Final quality assurance checklist**

The character is not finished simply because all four moves can be played.

Each move must pass the following checks.

## **Character identity**

- Correct base Mash model.
- Original Shielder armour and proportions.
- Original shield and sword.
- Correct 158 cm character proportions.
- No Ortinax exoskeleton.
- No Black Barrel.
- No invented weapon transformations.
- Idle stance remains recognisable.
- Body movements remain controlled and deliberate.

## **Shield Bash**

- One single shield impact.
- Short, readable forward movement.
- Shield is fully visible during contact.
- One damage event only.
- Correct Physical damage.
- Normal basic-attack skill point generation.
- Small ultimate energy generation.
- Small enemies react visibly.
- Large bosses react without being unrealistically launched.
- Returns to idle without lingering.

## **Combat Technique**

- Exactly two sword strikes.
- First hit at -18.
- Second hit at 0.
- Exactly 18 frames between hits.
- Second hit is visually stronger.
- Both hit events register separately.
- Moderate Physical damage.
- Personal DEF buff activates at +9.
- No team-wide DEF effect.
- Shield remains protective throughout.
- No unnecessary close-up at the end.

## **Guardian's Protection**

- No damage to enemies.
- No Toughness damage.
- All living allies receive the shield.
- Mash receives the shield too.
- Shield duration is three complete party rounds.
- Shield applies at frame 0.
- Recasting refreshes rather than stacks.
- Individual shield pools are independent.
- Shield absorption works correctly.
- Shield break removes the corresponding visual.
- Wave visibly reaches all party members.
- No fortress or huge barrier.
- No cinematic camera cuts.
- Animation ends in normal idle.

## **Lord Camelot**

- Correct Noble Phantasm identity.
- Correct Japanese declaration.
- Original base Mash appearance.
- Dedicated illustrated title card.
- Six cinematic shots.
- Correct left-to-right battlefield orientation.
- Frame 0 is the fortress manifestation.
- Monumental white architectural appearance.
- Round Table symbolism.
- All four party members receive protection.
- Stronger shield than Guardian's Protection.
- Damage reduction operates only while the corresponding shield remains active.
- No enemy damage.
- No unnecessary destruction.
- At least 90 frames of aftermath.
- Ends with the normal battle camera.
- Normal battle music resumes smoothly.

## **Normal-speed readability**

Test the moves at normal speed, not just in slow motion.

| Requirement              | Acceptance test                                                                        |
| ------------------------ | -------------------------------------------------------------------------------------- |
| Readable shield bash     | Player can identify the single shield hit on first viewing.                            |
| Readable light attack    | Player can count exactly two sword hits.                                               |
| Readable defensive heavy | Player can understand that the team received a shield without reading the combat text. |
| Readable ultimate        | Player can identify the fortress and understand that the entire party is protected.    |

## **Enemy-size verification**

Every move must be tested against:

1. A normal-sized enemy.
2. A considerably larger boss.

The camera and animations must adapt to target size without clipping, disappearing inside the boss, or breaking the battle composition.

# **Part 11 — Reference library for the implementation agent**

These references are intended to communicate the original character and her established presentation. They are not instructions to copy unrelated equipment or redesign her animations.

| Reference                                                                                                                                                                                                                                                | Implementation purpose                                       |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------ |
| [Official base Mash Shielder figure](https://store.aniplexusa.com/fgo/conofig-shielder-mash-kyrielight/?utm_source=chatgpt.com)                                                                                                                          | Original armour and shield design                            |
| [Aniplex Shielder reference](https://store.aniplexusa.com/fgo/shielder-mash-kyrielight/?utm_source=chatgpt.com)                                                                                                                                          | Official character appearance                                |
| [Lord Camelot in FGO: Babylonia](https://www.youtube.com/watch?v=-K6NMuV5NK8\&utm_source=chatgpt.com)                                                                                                                                                    | Fortress presentation, character emotion and defensive scale |
| [Original FGO Noble Phantasm](https://www.youtube.com/watch?v=DF2mRqahA1g\&utm_source=chatgpt.com)                                                                                                                                                       | Original Noble Phantasm presentation                         |
| [TYPE-MOON character and Noble Phantasm reference](https://typemoon.wiki.cre.jp/wiki/%E3%83%9E%E3%82%B7%E3%83%A5%E3%83%BB%E3%82%AD%E3%83%AA%E3%82%A8%E3%83%A9%E3%82%A4%E3%83%88?utm_source=chatgpt.com)                                                  | Lord Camelot's lore and declaration                          |
| [FGO Mash voice lines](https://kamigame.jp/fgo/%E3%82%B5%E3%83%BC%E3%83%B4%E3%82%A1%E3%83%B3%E3%83%88%E3%83%9C%E3%82%A4%E3%82%B9/%E3%83%9E%E3%82%B7%E3%83%A5%E3%83%BB%E3%82%AD%E3%83%AA%E3%82%A8%E3%83%A9%E3%82%A4%E3%83%88.html?utm_source=chatgpt.com) | Japanese combat voice, skill and Noble Phantasm lines        |
| [Official Ortinax + Black Barrel reference](https://store.aniplexusa.com/fgo/conofig-mash-ortinax-black-barrel/?utm_source=chatgpt.com)                                                                                                                  | Distinguishing equipment that must not be used for base Mash |

# **Part 12 — Final director's instructions**

The most important thing to get right is the difference between Mash's three levels of defensive commitment.

**Combat Technique** shows that she can fight. She is trained, controlled and capable of using her sword when necessary.

**Guardian's Protection** shows what makes her a Shielder. She chooses to raise her shield and protect everyone. It should be a practical action that fits comfortably into normal battle rhythm. It should not demand an elaborate cinematic every time the player needs protection.

**Lord Camelot** shows what makes her special. It is no longer just Mash defending herself or distributing a shield. It is the manifestation of the legendary ideal she carries. The visual scale, camera work, voice performance and fortress architecture must make it feel like an entirely different level of power.

The heavy attack is now deliberately non-offensive. This is important. Do not add a shield bash at the end, a damaging wave, an enemy stagger or any other offensive component to make it feel more like a conventional heavy attack.

The four moves must retain their defined gameplay effects and hit counts.

**The final result should communicate one unmistakable character identity: Mash is a knight who can fight, but her greatest strength is making sure her companions survive.**

END OF IMPLEMENTATION SPECIFICATION