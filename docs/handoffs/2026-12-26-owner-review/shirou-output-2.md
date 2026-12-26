# **EMIYA Shirou — Complete Character Animation, Cinematography, VFX and Audio Direction**

**Character:** Emiya Shirou\
**Source:** *Fate/stay night: Unlimited Blade Works* — late UBW route, after his confrontation with Archer and before the final confrontation with Gilgamesh.

**Design target:** Honkai: Star Rail-level presentation, adapted to the technical limits of a one-person Godot 4.8 project.

This specification treats Shirou as the late-UBW version of the character. He is no longer the inexperienced boy from the beginning of the story, but he is not Archer either. He has accepted his ideals and become more capable, but he has not acquired Archer's decades of experience.

The most important distinction is:

- **Archer is controlled, experienced and tactical.**
- **Shirou is determined, direct and aggressive.** He commits to an attack, closes the distance and personally engages the enemy.

Do not animate Shirou as Archer with a younger model. His movements, timing, posture and attack choices must communicate that difference.

## **1. Character visual identity**

[Аниме «Судьба: Ночь Схватки — Бесконечный мир клинков: Продолжение» / Fate/stay night: Unlimited Blade Works (2015) — трейлеры, дата выхода | КГ-Портал](https://images.openai.com/static-rsc-4/36u9AdAu6lukllYFdIsAZDWUnHJqtEKwKmSbiU4WHIbV9BbG7TuKWsXJpAwlGLdVDwTHuODDVnE-3gPd-atPvljqNEOgJ4lZpV9e6OfwZ3hmR60WdnFndHkaRs3jTOQmFGJm0z5k-8KcDudBBU4e5NiPJfTSXoyyNezkOiAM6UA?purpose=inline)

[Impressões finais: Fate Stay Night UBW #24 e #25 - IntoxiAnime](https://images.openai.com/static-rsc-4/9boiUhxNF70BmZmreN8TOE1J2r4BPnFyfBG_HVJKmp_iYWahwb9AawbCtP2a1wwhtPy5S9WGMoOWsnwNDJu-2bLU4Yw_8jKKOvx0X_gKFHfmf9-2AEQedGxXuF6ymRfRfTPMbQwYSg8uQESBBpkMO20Xshxn1a1zatvt1cK0rv4?purpose=inline)

[Las 10 mejores batallas finales del anime | Cultture](https://images.openai.com/static-rsc-4/2GsQWN12u42-ruZ6RElHZsb9HdgTVBe0avKqKh-UXJUD40J7ChAIWLIQijvtkxMF-4XVN2aOcIFiO5M7giu6DTTsuGGsHsv0FToWzTCq4vs162loJcAIdAfgHXmI0o-2DF6YelgYVQW7HmZgvzHyL1MYnnIMu4pG3K0I3pnPoGc?purpose=inline)

[Safebooru - 1boy char command spell dual wielding emiya shirou fate/stay night fate (series) kanshou & bakuya redhead solo squatting sword weapon | 1339077](https://images.openai.com/static-rsc-4/LDwva-G_4GuLghoROs8JohFUUKS0Yrvc8UbTvep5ngkn6Pb22iIEToEFcMezgqWPDJTdxxG_7515frF9Eql-K4rkq7e19uoqEAhOsGL1hvshsxwUpa6Alo-ne-eyYl6fmVtOGtprDxP4O8Saq71fWFFSTRL-tKLJSIYkapgrEBY?purpose=inline)

12

### **Appearance**

Use Shirou's late-UBW appearance:

- Red outer jacket.
- White shirt underneath.
- Dark trousers.
- His recognizable reddish-brown hair and youthful facial features.
- Human proportions. Do not make him taller, broader or more physically mature to resemble Archer.
- Keep his clothes recognizable during every move. Do not add unnecessary armour, accessories or invented costume details.

### **Idle stance**

**Normal idle:**

- Stand upright, but not rigidly.
- Weight distributed naturally, with a slight preference toward one leg.
- Arms relaxed. One hand may rest closer to his side while the other remains ready.
- His shoulders are not exaggeratedly tense.
- His eyes remain attentive, occasionally shifting toward the enemy.
- Use subtle breathing and small clothing movements.
- He should look like a young person who is prepared to fight, not a professional soldier waiting for orders.

**Trace On idle:**

- Widen his stance slightly.
- Lower his centre of gravity.
- Keep his shoulders and arms more engaged.
- Make his gaze more focused.
- Reduce the relaxed quality of the normal idle.
- Use subtle breathing and small weight shifts. Do not create a completely new elaborate idle animation.

### **Colour palette and signature shapes**

| Element               | Direction                                                                                    |
| --------------------- | -------------------------------------------------------------------------------------------- |
| Main clothing         | Red, white and dark charcoal                                                                 |
| Magic circuits        | Restrained warm red-orange or reddish-white                                                  |
| Projected swords      | Metallic silver, dark steel and recognizable weapon details                                  |
| Rho Aias              | Translucent, luminous seven-petal shield                                                     |
| Unlimited Blade Works | Cool blue-white daylight, pale sky, distant mechanical structures and a vast field of swords |
| Overall contrast      | Warm circuits against the cooler UBW environment                                             |

### **Temperament and animation language**

Shirou should feel:

- Determined rather than arrogant.
- Direct rather than calculating.
- Aggressive without becoming uncontrolled.
- Physically committed to his attacks.
- Less polished than Archer, but increasingly confident.

Keep his body movements clear and economical. Avoid excessive arm movement, unnecessary flourishes and elaborate swordsmanship that would make him look like Archer.

### **Reference direction**

Use these source references as the authority for character identity and visual interpretation:

- [Fate/stay night: Unlimited Blade Works — official anime site](https://www.fate-sn.com/ubw/?utm_source=chatgpt.com).
- [Fate/stay night anime official site](https://www.fate-sn.com/?utm_source=chatgpt.com).

Use the UBW anime for Shirou's appearance, Kanshou and Bakuya, Rho Aias, projection effects and the visual design of his Reality Marble. Use the game's Archer ultimate only as a reference for the general presentation of the sword shower, not as a template for Shirou's choreography.

## **2. Kit and progression**

Shirou begins the battle without his full projected arsenal. His Heavy Attack is his transformation.

| Move     | Before Trace On | After Trace On                 |
| -------- | --------------- | ------------------------------ |
| Basic    | Pipe strike     | Reinforced pipe strike         |
| Light    | Locked          | Kanshou and Bakuya combination |
| Heavy    | Trace On        | Rho Aias — team shield         |
| Ultimate | Locked          | Unlimited Blade Works          |

### **Trace On rules**

- Trace On is permanent until the battle ends.
- It has no countdown.
- It cannot be activated again.
- It unlocks Light Attack and Ultimate.
- It changes the Heavy Attack into Rho Aias.
- It changes the Basic Attack visually, but keeps the same pipe choreography.
- Magic circuits become visible on Shirou's model.
- His idle becomes more combat-ready.
- His battle music changes to the original EMIYA composition.
- If Shirou is swapped out or knocked out, the music stops.
- If he returns while Trace On is active, EMIYA resumes.
- Trace On remains active while he is off-field or knocked out.
- Returning to the field must not replay the transformation.

Do not change the environment during Trace On. Its visual transformation is limited to Shirou.

# **3. Basic Attack — Pipe Strike**

[Gekijouban Fate/Stay Night: Unlimited Blade Works (2010) - IMDb](https://images.openai.com/static-rsc-4/e1yZyYElmDlxOmrUNWtXtw-S1fDCaqa1KAH6vAyS3aaxmZpXcyDPMSWf5vxz_0PY1URaSX1ZLI4fG0k9et8-ldwMEgIT-eKFExmQ1Ay-qJPG2K0VaSmrRupN8CX_3QsQmW9DbHFw3pPwkE6WyKwr28IlNKe1ag_VpAeuEI5ceE8?purpose=inline)

[imdb.com](https://www.imdb.com/title/tt1587156/?utm_source=chatgpt.com)

**Source reference:** Shirou's improvised fighting and use of ordinary objects in *Fate/stay night: Unlimited Blade Works*. The pipe is the kit's chosen weapon; do not replace it with a projected sword.

**Purpose:** A straightforward physical attack. It should feel improvised, practical and slightly desperate, not like a trained martial artist's signature technique.

**Duration:** Approximately 1.5–1.7 seconds.

**Camera:** One continuous camera move. No cuts.

### **Timeline**

The following timings use 60 frames per second. Frame 0 is the impact.

| Frame      | Direction                                                                                                                  |
| ---------- | -------------------------------------------------------------------------------------------------------------------------- |
| -90 to -65 | Shirou shifts his weight toward the enemy. His lead foot moves forward slightly. The pipe remains close to his body.       |
| -64 to -35 | He rotates his torso and draws the pipe back. His elbow stays reasonably close to his body. His eyes remain on the target. |
| -34 to -12 | He commits forward. The rear foot pushes against the ground, his shoulders rotate and the pipe begins accelerating.        |
| -11 to -2  | The pipe approaches the target. Keep the weapon visible and readable.                                                      |
| **0**      | The pipe connects. A short impact freeze and a small metallic spark or impact flash reinforce the hit.                     |
| +1 to +8   | The enemy performs a brief flinch. The pipe follows through naturally.                                                     |
| +9 to +25  | Shirou's upper body settles. His feet regain balance.                                                                      |
| +26 to +45 | He returns the pipe to a ready position. Camera returns to the normal battle framing.                                      |

### **Hero, face and clothing**

- The attack is led by the arm holding the pipe.
- His torso rotation provides most of the force.
- His head follows the target.
- His expression is focused, not angry or theatrical.
- His hair and jacket react to the acceleration and stop naturally afterward.
- Avoid complex hand animation. The pipe should remain firmly attached to the hand through the animation.

### **Weapon and effects**

- Keep the pipe at a believable length, approximately 0.8–1.0 metres.
- No transformation or projection effect.
- Use a small, brief metallic impact effect.
- The effect should be visible without obscuring the pipe or target.
- Do not use a large magical explosion.

### **Camera**

- Begin with the standard battle camera.
- Push in slightly as Shirou winds up.
- Follow the attack forward without crossing the side of the fight.
- Keep Shirou on the left and the enemy on the right.
- Use a small camera impulse at frame 0.
- Return smoothly to the normal camera.

### **Sound and voice**

- Foot movement and clothing movement during the wind-up.
- A short pipe swing.
- A sharp metallic impact at frame 0.
- A brief enemy reaction sound.

No required voice line. A short exertion sound is sufficient.

### **Start and end**

Start from normal idle. The wind-up should be a natural extension of his relaxed stance.

End with the pipe in a ready position and his weight returned to a stable stance. Do not leave him leaning forward.

### **Risks and cheaper alternatives**

- **Risk:** The pipe may clip through the hand or body.
  - **Cheaper version:** Keep the pipe in one fixed hand pose and animate only the arm, torso and weapon transform.
- **Risk:** The attack may look too much like a sword swing.
  - **Cheaper version:** Use a blunt, direct striking arc rather than a clean fencing slash.

# **4. Heavy Attack — Trace On**

[Prime Video: Fate/stay night](https://images.openai.com/static-rsc-4/0NeAmLPB85-A_KUcvhN7NYedeaVYPwl2QGgRpG7BXcqnmGduBHoQbDqsxLocelgOJ1IeLargI2-45ImphI2QTOdhj3nBnOhU_PCwshMOxk20swijS4Ji9_j9fo8Fm-FPdsh4IQQobSLKqLaVSmeeUDwtlIV4co-92TilfNhYxDQ?purpose=inline)

[Emiya Shirou VS Gilgamesh Fate_Stay Night Unlimited Blade Works (2015) - Epic Moment! - Bstation](https://images.openai.com/static-rsc-4/Ykazy_oqxhqJ3h9WZysSIY2DjsdJiec_1zgRDLQLxy8xdjiKUsYT4XLVdkYgK5lUvcrpfNbdoOo4zC-1aZL5jzHdlp1RL_5umHceln1nezxknunRWtR4xfq7SkT2rjyAc1ES3x0WZWEwVsNTg45yAjMDulAkq8WQZYjZMrAgZvY?purpose=inline)

[『フェイト/ステイナイト \[UBW\]』♯24より場面カット到着 | アニメイトタイムズ](https://images.openai.com/static-rsc-4/BtP4UXOfDyW8ACNveEGQUV7Y5VMdWKdIR4-5u66E3M4dENB6-WlYSTkOZXKGYF_EXooROG5rXlyTnK9QRy4cWJs_EBEosaiEIdQhie6HwGdAeJ417XTVP3lm_08SWka4u5RdxA_dtsNyP_Hsp_nLkMKtzIMQDxxzcIi4JlfFizQ?purpose=inline)

6

**Source reference:** Shirou's projection activation and magic-circuit imagery in *Fate/stay night: Unlimited Blade Works*.

**Purpose:** Shirou activates his projection abilities. The player should clearly read his raised hand, his declaration and the illumination of his magic circuits. It must not look like a generic power-up explosion or Archer's transformation.

**Duration:** Approximately 4 seconds (240 frames).

**Camera:** One continuous camera move. A deliberate turn toward Shirou is allowed, but no unnecessary cuts.

### **Timeline**

| Frame        | Direction                                                                                                                        |
| ------------ | -------------------------------------------------------------------------------------------------------------------------------- |
| -240 to -205 | Shirou stops moving and settles into a stable stance. His gaze lowers slightly, then returns toward the enemy.                   |
| -204 to -165 | Camera begins a smooth move toward a frontal three-quarter angle. Shirou raises one hand. Keep the hand clearly visible.         |
| -164 to -120 | He holds the raised-hand pose. His face is determined and calm. The magic circuits begin to illuminate faintly beneath the skin. |
| -119 to -80  | Shirou declares **"Trace On."** The circuits brighten along the visible arm.                                                     |
| -79 to -35   | The light travels through the visible circuit paths. Use a restrained pulse, not a large aura.                                   |
| -34 to -1    | He lowers his hand and shifts into his more combat-ready stance.                                                                 |
| **0**        | Transformation completes. The circuits settle into a low, stable glow.                                                           |
| +1 to +35    | Camera begins returning toward the normal battle view.                                                                           |
| +36 to +60   | Shirou reaches his traced idle. The transformation is complete.                                                                  |

### **Hero, face and clothing**

- Raise one hand in a clear, deliberate movement.
- Do not require detailed finger choreography. A simple open-hand pose is sufficient.
- His expression is serious and resolute.
- His eyes remain focused.
- His jacket and hair move subtly as he raises and lowers his arm.
- The transformation should feel controlled. He is not screaming or struggling to activate it.

### **Magic circuits and effects**

- Magic circuits should appear embedded beneath the skin, not painted on top.
- Use the forearm and visible arm as the main readable areas.
- The glow begins faintly, then becomes brighter during the declaration.
- After activation, circuits remain visible at a restrained intensity.
- They brighten during projection, Rho Aias and the Ultimate.
- Avoid a huge aura, ground explosion, magic circle or environmental transformation.

### **Camera**

- Start from the normal battle view.
- Move toward a frontal three-quarter view of Shirou.
- Give the raised hand and his face enough screen space.
- Keep the enemy visible where practical, but Shirou is the focus during the declaration.
- Return to the standard camera after the transformation.

### **Music and sound**

- Begin a smooth crossfade from the normal battle music into the original EMIYA composition.
- The crossfade should feel continuous, not like a sudden sting.
- Target approximately 0.8–1.2 seconds for the crossfade, ideally aligned with a musical phrase.
- Add a subtle circuit activation sound as the glow spreads.
- Keep the voice clear over the music.

**Voice line:**

- Japanese: 「トレース・オン。」
- English: “Trace On.”

Delivery should be calm and determined. Do not make it a loud battle cry.

### **Start and end**

Start from normal idle. Stop the character's idle movement before the hand raise.

End in the traced idle. The music and model state must now reflect Trace On permanently for the rest of the battle.

### **Risks and cheaper alternatives**

- **Risk:** Fine circuit patterns may be difficult to animate.
  - **Cheaper version:** Use a fixed circuit texture or shader mask with an animated emission value.
- **Risk:** The hand pose may require fine finger animation.
  - **Cheaper version:** Use a simple open-hand pose with limited finger detail.
- **Risk:** Music transition may be difficult to synchronize.
  - **Cheaper version:** Crossfade two music tracks over a fixed duration, with no beat detection.

# **5. Enhanced Basic Attack — Reinforced Pipe Strike**

**Source reference:** Shirou's projection and reinforcement abilities in *Fate/stay night: Unlimited Blade Works*. This is the same physical pipe attack, now reinforced by his activated magic circuits.

**Purpose:** The player should immediately recognize the original Basic Attack, but see and hear that Shirou is now using his abilities to strengthen it. It must not become a sword attack or a completely new animation.

**Duration:** Approximately 1.5–1.7 seconds.

### **Timeline**

Reuse the original Pipe Strike animation.

| Frame      | Direction                                                                                               |
| ---------- | ------------------------------------------------------------------------------------------------------- |
| -90 to -65 | Same weight shift and initial preparation. Circuits remain faintly visible.                             |
| -64 to -35 | Same torso rotation and pipe draw-back. The circuits brighten slightly.                                 |
| -34 to -12 | He commits forward. A restrained glow gathers around the pipe and his striking arm.                     |
| -11 to -1  | The pipe accelerates toward the enemy.                                                                  |
| **0**      | Impact. The reinforced strike produces a stronger visual and audio response than the original pipe hit. |
| +1 to +8   | Enemy flinch. The glow briefly intensifies.                                                             |
| +9 to +25  | The pipe follows through. The glow fades quickly.                                                       |
| +26 to +45 | Shirou returns to the traced idle.                                                                      |

### **Effects**

- Keep the same pipe.
- Keep the same striking arc.
- Use a restrained magical glow around the pipe and arm.
- At impact, add a small, sharp energy pulse around the contact point.
- Do not create a large projectile, beam or explosion.

### **Camera**

Use the original Basic Attack camera. Do not make the enhanced version longer or more cinematic.

### **Sound**

- Retain the original pipe swing and metallic impact.
- Add a short, low magical reinforcement layer.
- The physical impact must remain audible.
- Do not let the magical sound replace the sound of metal hitting the target.

### **Start and end**

Use the same transitions as the original Basic Attack. Only the traced visual state, effects and impact sound should change.

### **Risks and cheaper alternatives**

The reinforced version should be almost entirely an animation and VFX reuse. If it requires a second complete animation, the implementation is unnecessarily expensive.

# **6. Light Attack — Kanshou and Bakuya Combination**

[Shirō Emiya | AnimeClick.it](https://images.openai.com/static-rsc-4/QPPCxVk9ycxD-lDyJRJOM3jWXw9i9XL0uvWNS3TD_EFCf5jwERMnQX8bwH7dYHExSBeCAFCx7jvA6B8tFNAGoQfKlOFl3FZ5RkJBjtyF93WGrC4iXlN18dsC4m59Q6By7GS5gObJJYWNwdvYP7eydZsCF_-IN_RR7v467p26GZw?purpose=inline)

[Safebooru - 1boy archer bakuya dual wielding emiya shirou fate/stay night fate (series) highres kanshou kanshou & bakuya male focus raglan sleeves solo sword weapon | 2101479](https://images.openai.com/static-rsc-4/GmnOxXubVdJyqlTIFl7YfTlg5Bel2NARXV-Soa2kT4AbU_qgHINnafy3jldnUPvzD9lwyvv9bwLRjFnAy0KQIa9hRFODClVe84ZuXKO1vsp-kl_MmcpV4niSAIVkL7-EultwHZmfTsUz7mkKxQ-ILGvZhmMQtsnnw5PundALt5U?purpose=inline)

[Emiya Shirou  - Fate/stay night - Image by optimus81524821 #3653434 - Zerochan Anime Image Board](https://images.openai.com/static-rsc-4/alS7SaRpb-I3uWCypX3MC8ED94g2-SJq8ScZw9BQEBTcR9d6rgeaSqR2w6Cm8wiNuD84YT1e-QkpnA0T0HB-tyD4ePXZ7XCcZdAdyfSUaT00OqMfbeztKs2cmyTockh3XOPlu6BcNlVrth0cHhZPxyf0E_7fybk_Gh9Qvx2dh2E?purpose=inline)

4

**Source reference:** Shirou projecting and using Kanshou and Bakuya in *Fate/stay night: Unlimited Blade Works*.

**Purpose:** Shirou projects both swords and rushes toward the enemy for a short combination of alternating attacks. It must look fast, direct and readable, not like Archer performing a polished multi-step sword routine.

**Duration:** Approximately 2.2–2.5 seconds.

**Hits:** Three clear hits. The last hit is strongest.

### **Timeline**

Frame 0 is the first hit. Each hit should be separated enough to read at normal speed.

| Frame        | Direction                                                                                                                                               |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| -48 to -30   | Shirou lowers his centre of gravity and leans forward. His gaze locks onto the target.                                                                  |
| -29 to -1    | Kanshou and Bakuya materialize directly into his hands. Use a short projection effect around each sword. Both weapons must be readable before he moves. |
| **0**        | First hit. Shirou rushes forward and delivers a fast slash with the leading sword.                                                                      |
| +1 to +12    | The first impact registers. The enemy flinches briefly.                                                                                                 |
| +13 to +26   | Shirou transitions directly into the second slash with the other sword.                                                                                 |
| **+27**      | Second hit. A quick alternating strike connects.                                                                                                        |
| +28 to +39   | Short enemy reaction. Shirou's torso rotates into the final attack.                                                                                     |
| +40 to +53   | He crosses the two blades into the finishing motion.                                                                                                    |
| **+54**      | Third hit. A stronger cross-slash lands.                                                                                                                |
| +55 to +72   | Strongest hit reaction. A short hit-stop and restrained slash effect reinforce the impact.                                                              |
| +73 to +100  | Shirou decelerates and returns to his original side of the battlefield.                                                                                 |
| +101 to +135 | He releases or dismisses the projected swords and returns to his traced idle.                                                                           |

### **Hero, face and clothing**

- The first movement is a clear forward commitment.
- His upper body leans toward the enemy.
- The arms alternate naturally.
- Do not add spins, flips or complicated sword choreography.
- His expression remains focused.
- His jacket and hair react to the forward rush and stop naturally afterward.

### **Weapons**

- Kanshou and Bakuya must be recognizable.
- Project both directly into his hands.
- Do not have them appear in the air and float toward him.
- Use the correct contrasting visual identities of the two weapons.
- They should be approximately the length of short swords, around 0.7–0.9 metres each.
- Dismiss them after the attack. They do not remain in his hands.

### **Effects**

- Projection: brief, localized materialization around each hand.
- First hit: narrow slash trail.
- Second hit: another narrow slash trail, with a different direction.
- Final hit: slightly larger crossed slash effect.
- Keep the trails thin and brief. They should clarify the sword movement rather than hide it.

### **Camera**

- Start from the normal battle camera.
- Track Shirou's short forward rush.
- Keep him on the left and the enemy on the right.
- Use small camera impulses on each hit.
- Make the final hit slightly more forceful.
- Return immediately to the standard framing. No lingering close-up.

### **Sound and voice**

- Two distinct projection sounds.
- Three separate sword swing and impact sounds.
- The final impact should be the strongest.
- Retain the normal battle music and keep it underneath the effects.

Possible short exertion sounds are sufficient. Do not add a long spoken line to a frequently used Light Attack.

### **Start and end**

Start from traced idle. Shirou must not need to reposition excessively.

End on the same side of the battlefield where he began. Dismiss the swords and return to traced idle.

### **Risks and cheaper alternatives**

- **Risk:** Three separate weapon animations may be expensive.
  - **Cheaper version:** Reuse two sword-swing clips with different timing and mirrored arm poses.
- **Risk:** The forward rush may cause position or collision problems.
  - **Cheaper version:** Use a short root-motion-style movement controlled by code, then return him to his original position.
- **Risk:** Dual-sword handling may require fine hand animation.
  - **Cheaper version:** Use fixed weapon attachment points and simple wrist poses.

# **7. Heavy Attack — Rho Aias**

[fate stay night - Why could Shirou use Rho Aias? - Anime & Manga Stack Exchange](https://images.openai.com/static-rsc-4/m2QEQpLInOe1z7YGOoqYx8Kzjc9hM2FooyCkl6RAI2IHDQw5APEzV6MDdJxC_3HHarNfgKz8X-E7G9appHkYjA9RdukOb5AQNUyKroDvM1AuZuaOa5F2OqJEu0eRbnAXt7GMBS3MJCLBq1MXjQLuYPNCUUTg5bHsg9-Qv-BX3ZQ?purpose=inline)

[figma「アーチャー」がかっこよすぎるので、3Dプリンターでロー・アイアスを作った件 - East Music Works's blog](https://images.openai.com/static-rsc-4/cfJHivbI8UXC3K0S57Gs3CS5Ou_OCRy4IhUBDmxjEoCWQUxUh74kvciH4k2NfytoyRARVRM47pJblhetjMyQ8Jo1d_tarkXoXnGHF0jyxisaka-Cw7wOTDXPQCW6E4habUd78jmkaD3zBvkuYPV5P_4kp3Jl2MoFqVyTi_VW45s?purpose=inline)

**Source reference:** Shirou's Rho Aias projection in *Fate/stay night: Unlimited Blade Works*. Preserve the iconic seven-petal shield design.

**Purpose:** Shirou projects Rho Aias in front of himself. Its seven petals expand outward and form a shield that protects the entire team. It must read as a team-wide defensive action, not a personal shield.

**Duration:** Approximately 4 seconds (240 frames).

### **Timeline**

| Frame        | Direction                                                                                                                                              |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| -240 to -205 | Shirou plants his feet and turns slightly toward the enemy. His posture becomes stable and defensive.                                                  |
| -204 to -165 | He raises one arm toward the enemy. Keep the arm and hand clearly visible.                                                                             |
| -164 to -120 | The centre of Rho Aias begins to materialize in front of him. The initial form is compact.                                                             |
| -119 to -75  | The seven petals expand outward rapidly. They should deploy together or in a tightly synchronized sequence, not one by one.                            |
| -74 to -35   | The petals reach their full size and form a clear flower-like shield.                                                                                  |
| -34 to -1    | The shield stabilizes. Its surface emits a restrained pulse.                                                                                           |
| **0**        | The team shield becomes active. Shield indicators appear for all party members.                                                                        |
| +1 to +35    | The shield remains visible long enough to be understood. Camera begins returning to the normal battle view.                                            |
| +36 to +60   | Shirou lowers his arm and returns to traced idle. The shield remains as a gameplay status effect, not as a permanent giant prop in front of the party. |

### **Hero, face and clothing**

- Feet planted firmly.
- Torso slightly turned toward the enemy.
- One arm extended.
- The other arm remains close to the body.
- Expression serious and focused.
- Do not use a complicated defensive martial-arts pose.
- Keep the pose stable while the shield expands.

### **Shield design**

- Seven distinct petals.
- A central point close to Shirou.
- Petals expand outward into a broad, layered shield.
- Use translucent surfaces with clear luminous edges.
- The seven-petal silhouette must remain recognizable.
- The shield should feel substantial and protective.

The visual must communicate that the entire party is protected. The petals should be large enough to read as a team-wide barrier, not a small shield attached to Shirou.

### **Effects**

- A localized projection effect at the centre.
- Seven petals expand outward.
- A brief energy pulse marks the completed shield.
- Avoid excessive particles or a large explosion.
- Keep the effect readable against both the battlefield and enemy models.

### **Camera**

- Start from the normal battle camera.
- Move slightly closer to Shirou as he raises his arm.
- Widen the framing as the petals expand, so the player can see the shield's full size.
- Keep all four heroes readable where practical.
- Do not cut to seven separate close-ups or show the petals individually.

### **Sound and voice**

- A restrained projection sound as the centre appears.
- Seven synchronized or tightly layered energy sounds during deployment.
- A low, resonant pulse when the shield completes.
- The normal battle music continues.

Possible voice line:

- Japanese: 「守る……！」
- English: “I'll protect them!”

Use a firm, controlled delivery. The voice should communicate determination rather than panic.

### **Start and end**

Start from traced idle. The raised-arm motion should be the beginning of the shield projection.

End with Shirou back in traced idle. The shield's gameplay duration is independent of the animation duration.

### **Risks and cheaper alternatives**

- **Risk:** Seven separate animated petals may be expensive.
  - **Cheaper version:** Build one seven-petal mesh and animate its scale, rotation and shader opacity.
- **Risk:** A shield covering four heroes may be difficult to position correctly.
  - **Cheaper version:** Use a large frontal shield effect that visually represents the party-wide buff, while the actual gameplay shield is applied through the team status system.
- **Risk:** A giant shield may obscure enemies.
  - **Cheaper version:** Use partial transparency and a strong outline.

# **8. Ultimate — Unlimited Blade Works**

[Download Anime Characters Fate Stay Night Wallpaper | Wallpapers.com](https://images.openai.com/static-rsc-4/29h17hqA6rD4ozBsYR9GOFmV6J272cvmyHwq1iXQru739gZAg6jokx3ccrWF4wlf6TQWKJGG6GfANbkTuxouKplAgjZD3VuYgsbqjpYg3N4v1Y8dgInPt8psNEpsFu3PSrDctg70RMFpoUt7vy4osgHj9zijcXaTT6FN1cHJMEM?purpose=inline)

[無限劍制(《Fate》中衛宮士郎的魔術):能力介紹,基本介紹,相關資料,心象風景,\_中文百科全書](https://images.openai.com/static-rsc-4/S1ZufuEG7rWB1eNh7clMA107wIgfSZGH85cZbIOQAYmihbLDFoP7vuJbOLY9NTYQKVzAOWMxUYsLtAccXYoR4bOFjUobcU0QwFE9zPpQQqryu_LNMO7m0nGOOCMJI1Uf3dJYyFWnZVH4rzWfplaLlfimCvTbicKlLdO5KTEcCzQ?purpose=inline)

[Anime Club: Fate/Stay Night Unlimited Blade Works - Modern Neon Media](https://images.openai.com/static-rsc-4/3MyO6XkpMo3O74zGjJiroKzG8jznvHu8FLE0xka_IlbZSOuuVMR-9hOfAbQUZC8kVhx-_6S9nYMwklXvCWrYcOsPdjJnWjbFoh9Nsx2q8FGGw-j6NfXkjvQDMZv5CD9m5WIv9eNyJERx-w8X3Nb2c4oynfUWjZ_iwHoHhVonUp0?purpose=inline)

8

**Source reference:** Shirou's Reality Marble and Unlimited Blade Works sequence in *Fate/stay night: Unlimited Blade Works*. Use the HSR Archer Ultimate as a reference for the presentation and density of the sword shower only. Shirou's movement and attack choreography must remain distinct.

**Purpose:** Shirou activates Unlimited Blade Works, enters his own Reality Marble and personally attacks the enemy before calling down a large formation of swords. The player must feel that Shirou is fighting directly and committing himself to the attack.

**Duration:** Target approximately 10–11 seconds after the player confirms the target. The target-selection chant happens before this cinematic and is not included in that duration.

**Main visual distinction:** Shirou's UBW has a clear sky. Archer's version is darker, with a more oppressive sky and prominent mechanical structures. Shirou's world should feel vast and surreal, not cheerful or peaceful.

## **8.1 Ultimate activation and target selection**

The Ultimate is available when Shirou's energy is full.

Use the same activation model as HSR Archer:

1. The player activates the Ultimate.
2. The game enters target selection.
3. Shirou begins or continues his chant while the player chooses enemies.
4. The player confirms the target.
5. The cinematic begins.
6. Shirou completes the chant as UBW materializes.

The player must be allowed to choose the target before the cinematic commits to an enemy.

### **Target-selection presentation**

- Shirou remains in his traced idle, but his attention shifts toward the enemy.
- His expression becomes more serious.
- The magic circuits brighten slightly.
- The camera may push in very slightly, but do not start the full cinematic.
- The chant continues while the player selects a target.
- Do not replay the entire chant after confirmation.
- If the player cancels target selection, return to the normal traced idle without consuming the Ultimate.

### **Voice direction**

Use Shirou's younger, more direct voice. Do not imitate Archer's calm, experienced delivery.

The chant should communicate conviction. It should not sound like a detached ritual.

Use the UBW incantation associated with Shirou's UBW scene. Begin it during target selection and reserve its final words for the transition into the Reality Marble. Avoid repeating the full chant.

A short, recognizable line that can be used as an audible anchor is:

- Japanese: 「体は剣で出来ている。」
- English: “My body is made of swords.”

The final declaration should align with the moment UBW appears:

- Japanese: 「無限の剣製。」
- English: “Unlimited Blade Works.”

Do not add several new spoken lines around these phrases. The chant is the vocal centre of the Ultimate.

## **8.2 Splash screen**

[HDデスクトップ 壁紙: Fate/stay Night: Unlimited Blade Works, 衛宮士郎, フェイトシリーズ, アニメダウンロード無料画像 #394733](https://images.openai.com/static-rsc-4/KiYigXBiCMMEqyqKxFHrg1NRRgWq9Vy4k2PPCQnEGCKOUSepvT0G1l5-ui49a9WCpxO3d8TVJGgs9PEKX_E3DW5zRA3jvlsGx7vYaCoq8lDRESYHRHFWcwJGJdRAhB_S7WzdcAMM_LUVk9umIeLFyi1F2MpeJqizzaXDYHDSP9M?purpose=inline)

[wallpaper.mob.gr.jp](https://wallpaper.mob.gr.jp/pc/image/anime-fate_stay_night_unlimited_blade_works-shirou_emiya-394733.html?utm_source=chatgpt.com)

The Ultimate begins with a full-screen illustrated title card.

**Composition:**

- Shirou occupies the central-left area.
- Show him from approximately the knees or waist upward.
- His face is serious and determined.
- His red jacket is clearly visible.
- One arm is raised or positioned in a way that suggests projection.
- Several swords appear behind him, with the field extending into the distance.
- The sky is clear and pale blue-white.
- Distant mechanical structures should be visible but not dominate the composition.

**Title treatment:**

- Main title: **UNLIMITED BLADE WORKS**
- Use a clean, sharp typeface.
- Keep the title readable against the sky.
- Do not cover Shirou's face or the most important sword silhouettes.
- Avoid excessive decoration, particles or glowing borders.

The splash screen should feel like an anime/game Ultimate title card, not a separate poster that interrupts the action for too long.

**Duration:** Approximately 36–48 frames (0.6–0.8 seconds).

Use a brief fade or sharp transition into the cinematic. Do not hold the card for several seconds.

## **8.3 Cinematic shot list**

The cinematic has eight shots. Keep the camera on the same side of the battlefield throughout. Shirou remains visually on the left and the enemy on the right.

| Shot                         | Duration   | What happens                                                                    |
| ---------------------------- | ---------- | ------------------------------------------------------------------------------- |
| 1. Reality Marble transition | 60 frames  | The battlefield changes into UBW as Shirou completes the chant.                 |
| 2. Establishing shot         | 48 frames  | A wide view shows the new arena, its clear sky and endless sword field.         |
| 3. Sword pickup and charge   | 96 frames  | Shirou takes a sword from the ground and rushes the enemy.                      |
| 4. Slash and retreat         | 84 frames  | Shirou jumps into one slash, then jumps backward to create distance.            |
| 5. Aerial sword formation    | 96 frames  | Swords materialize in the air around the enemy while Shirou retreats and lands. |
| 6. Shirou raises his hand    | 60 frames  | He raises his hand; the completed sword formation is shown clearly.             |
| 7. Sword shower              | 120 frames | The swords fall in multiple waves. The final wave contains the main impact.     |
| 8. Return to battlefield     | 48 frames  | UBW disappears and the normal battlefield returns.                              |

Total target: approximately 612 frames, or 10.2 seconds.

The exact duration can be adjusted during production, but the full sequence should remain within the 11-second ceiling.

## **8.4 Frame timeline**

Frame 0 is the main impact of the sword shower. Preparatory actions use negative frames. This makes the strongest hit the central timing reference.

### **Shot 1 — Reality Marble transition**

[Fate/Stay Night: Unlimited Blade Works, recensione dell'anime ora su Netflix](https://images.openai.com/static-rsc-4/-GaABKc6A5IXPohOWuTMvFaXcSMlb58DirI8WZAlN6MO07N29-OfQPefranK7bdcky42Mz9oJuXxa2sVdswS-Qb3bV0Xptxh2CbYNvRGoqJy7zosgxE9tNfczv9ZAzXg9mabpvjPhoUROuu4mBGBL-zKE9yYp_qBBf50EYzo37I?purpose=inline)

[anime.everyeye.it](https://anime.everyeye.it/articoli/recensione-fate-stay-night-unlimited-blade-works-dell-anime-ora-netflix-37843.html?utm_source=chatgpt.com)

| Frame        | Direction                                                                                                       |
| ------------ | --------------------------------------------------------------------------------------------------------------- |
| -612 to -583 | Shirou finishes the final part of his chant. He stands firmly, with his gaze fixed on the target.               |
| -582 to -553 | The environment begins to change. The normal battlefield fades or dissolves into the Reality Marble.            |
| -552 to -523 | The ground and distant structures of UBW become visible. Swords begin appearing in the environment.             |
| -522 to -493 | The sky becomes clear and pale. The transformation completes.                                                   |
| -492 to -553 | Reserved transition overlap if needed during implementation; do not create a second independent transformation. |

**Hero and face**

- Shirou remains upright.
- His posture is determined and committed.
- His raised or partially extended hand should remain readable.
- His magic circuits brighten during the final words.
- Do not add a dramatic full-body power-up pose.

**Environment**

- Replace the normal battlefield with UBW.
- Show the endless sword field.
- Swords should have irregular orientations and spacing. Avoid a perfectly arranged grid.
- Distant mechanical structures and gears should be visible, but should not take over the sky.
- The sky is clear, contrasting with Archer's darker visual treatment.
- Use cool daylight, slight atmospheric haze and a sense of enormous distance.

**Camera**

- Begin from the normal battle camera.
- Use a controlled transition, not a chaotic camera shake.
- Keep the same left-right orientation.
- The camera should not cross to the opposite side of the fight.

**Sound**

- The chant reaches its final words.
- Add a low, expanding Reality Marble sound.
- Let the music build into the Ultimate's climax.
- Do not silence the normal battle effects by turning the transition into an excessively loud audio blast.

### **Shot 2 — Establishing shot**

[HD Wallpaper: Emiya FSN Unlimited Blade Works Anime Fate Stay Night](https://images.openai.com/static-rsc-4/VXHunmM_J42hqT279qviN8HAOFDptuk15iEIn5S3bAF0QmZhUWZfMephB2mSELS5z-gDQ9fNqf643rhtphjSQ6WAaH4XMBU3rdGgVSrI-fxW7ZEtbc6JdNty8C9WfvyknTnPKEVJNQhlEm0zYvAbuxsbbpgilG_1S__FHR0N3vc?purpose=inline)

[fr.pinterest.com](https://fr.pinterest.com/pin/673921531733464320/?utm_source=chatgpt.com)

**Duration:** 48 frames.

This shot is mandatory. The player must briefly understand that the battlefield has become an entirely different world.

**Composition:**

- Wide shot.
- Show the ground extending into the distance.
- Show the clear sky.
- Show the sword field.
- Include distant mechanical structures.
- Shirou and the target should be small enough in frame to communicate the scale of the arena.

**Camera**

- Use a wide lens.
- Hold the camera still for most of the shot.
- A very small forward drift is acceptable.
- Do not orbit around the world or use a long aerial fly-through.
- Keep Shirou on the left and the enemy on the right.

**Lighting**

- Cool, clear daylight.
- Slight atmospheric haze.
- No sunset or dark storm sky.
- Do not make the environment cheerful. It should feel surreal, vast and unnatural.

**Sound**

- The Reality Marble ambience becomes audible.
- Let the music continue building.
- Keep the environmental sound restrained so the next action is clearly heard.

### **Shot 3 — Sword pickup and charge**

[√100以上 衛宮士郎 セリフ 293819-衛宮士郎 ギルガメッシュ セリフ](https://images.openai.com/static-rsc-4/20BX81gblWUqYAfZ1lnqDxIvIHrMl4k6C7vpBQ42K0K1G3TzxY340MUzwZGtBoCNY7zt-TB3gNCeSvCkjmziKLpsVrIKW06TRdaTnsK5OEokOVJKmdVNlMJmEcB-yQgwEMWW4MUnJ_HbLHB6ilev3JyFGZC06XFEeMPKBmgVrMw?purpose=inline)

[wwwgustavcolombia.blogspot.com](https://wwwgustavcolombia.blogspot.com/2021/05/100-293819.html?utm_source=chatgpt.com)

**Duration:** 96 frames.

Shirou chooses a sword from the ground and attacks directly.

**Important:** The sword should be a suitable random sword from the field. Do not force Kanshou or Bakuya into this moment. The weapon is selected from the swords already embedded in UBW.

| Frame        | Direction                                                                                                |
| ------------ | -------------------------------------------------------------------------------------------------------- |
| -444 to -421 | Shirou turns toward a nearby sword and lowers his body.                                                  |
| -420 to -397 | He reaches toward the sword. Use a simple hand-to-weapon attachment rather than complex finger handling. |
| -396 to -373 | The sword is pulled free. It remains visible and stable in his hand.                                     |
| -372 to -337 | Shirou turns his body toward the enemy and establishes his footing.                                      |
| -336 to -301 | He begins accelerating forward. His rear foot pushes off and his upper body leans toward the target.     |
| -300 to -265 | He rushes toward the enemy. His sword is held in a clear attacking position.                             |
| -264 to -253 | He closes the final distance and prepares to jump.                                                       |

**Hero**

- Direct, aggressive movement.
- No unnecessary flourish when taking the sword.
- The sword is held firmly.
- His gaze remains on the target.
- His jacket and hair trail naturally behind the rush.
- The movement should feel less polished than Archer's. Shirou is committing to the attack, not performing a demonstration.

**Weapon**

- One sword.
- Approximately 0.8–1.0 metres long, depending on the selected prop.
- It comes from the ground and remains in his hand.
- Do not create a new weapon from particles here.

**Camera**

- Start with a medium-wide shot.
- Move with Shirou as he picks up the sword and charges.
- Keep the enemy visible on the right.
- Do not use a long close-up of the sword.

**Sound**

- A short metallic sound as the sword leaves the ground.
- Footsteps or a short rush sound during acceleration.
- A restrained weapon movement sound.
- Music continues building.

### **Shot 4 — Jumping slash and backward jump**

[Fate/stay night\[UBW\] 第２４話 無限の剣製（士郎SIDE） | ゆめの ラブラブDream Diary♪](https://images.openai.com/static-rsc-4/CgxG7wFQ_GuS-uo6NRSqVxgkFJ46k3msfgOg9unD_DRcMlPS9JcgYeQerObBvl3kQSUWgjpVjCF-NpJEJ-CdWyUhxclRNSJa5WdM_uaetXHokXNAwNmpIq2vapi0rBbUhSBKZQSAtYbpEjRSCMrgg3RWUgbqiTc4PDpfu-GWhXw?purpose=inline)

[ameblo.jp](https://ameblo.jp/freedom9809/entry-12041958600.html?utm_source=chatgpt.com)

**Duration:** 84 frames.

Shirou jumps toward the enemy, performs one slash and immediately jumps backward to create distance.

The slash must work against humanoid enemies, large bosses and flying enemies. Do not design it around a sword-to-sword clash or a specific body part.

| Frame        | Direction                                                                  |
| ------------ | -------------------------------------------------------------------------- |
| -252 to -229 | Shirou compresses his stance and jumps toward the enemy.                   |
| -228 to -205 | He rises into the attack, sword held in a clear striking position.         |
| -204 to -181 | His body rotates into the slash. The weapon moves through one clean arc.   |
| -180         | The slash connects. Use a brief hit-stop and a clear slash effect.         |
| -179 to -168 | The enemy reacts with a simple flinch or stagger.                          |
| -167 to -145 | Shirou immediately pushes away from the target and begins a backward jump. |
| -144 to -121 | He moves backward through the air, creating visible distance.              |
| -120 to -97  | He continues the backward jump and prepares to land.                       |
| -96 to -85   | His feet approach the ground. His body remains balanced.                   |

**Hero**

- The forward jump should be decisive.
- The slash is one clear action, not a multi-hit combo.
- His body should rotate enough to make the attack readable.
- After the slash, he deliberately jumps backward.
- He is not thrown backward by the enemy.
- Do not make him tumble, spin several times or perform a complex acrobatic retreat.

**Enemy**

- A simple flinch, stagger or brief recoil is enough.
- The slash should not require the enemy to hold a sword or perform a specific reaction.
- Do not cut, dismember or deform the target.
- The effect should be anchored to the target's position, not a hardcoded body part.

**Effects**

- One strong but narrow sword trail.
- A brief impact flash at the contact point.
- A small impact pulse.
- Avoid a large explosion. The sword shower is the Ultimate's main spectacle.

**Camera**

- Use a medium shot that captures both the forward jump and the backward retreat.
- Track the movement smoothly.
- Do not cross the fight's left-right orientation.
- Use a small camera impulse at the slash.
- Avoid a long slow-motion moment.

**Sound**

- Jump and air movement.
- One distinct sword swing.
- One strong slash impact.
- A short landing or retreat sound.
- The music continues building.

### **Shot 5 — Aerial sword formation**

[Unlimited Blade Works HD Wallpaper - Fate/Stay Night | 1920x1080 | Wallpaper Abyss](https://images.openai.com/static-rsc-4/2kaUzaIEuUSMqQUTq5FMzt0GGcBaGlkpaF8U0maejGQEBauqtN2aJt1JwHuZ8S_PFvQqpee2xjdOK3JURr24EpzIguw7rISqPmxn8U8pumz-SBLHNdOc2UARx_B4awTmKIkM0J7ABY_oI_BSNXtRBbjs5jAo43HrEoAeM06hxTA?purpose=inline)

[wall.alphacoders.com](https://wall.alphacoders.com/big.php?i=461734\&utm_source=chatgpt.com)

**Duration:** 96 frames.

While Shirou jumps backward, swords begin materializing in the air around the enemy.

This is important: the swords must begin appearing during the backward jump, not after Shirou has already landed.

| Frame      | Direction                                                                                  |
| ---------- | ------------------------------------------------------------------------------------------ |
| -96 to -85 | Shirou continues his backward movement. The first swords begin to appear around the enemy. |
| -84 to -61 | More swords materialize in the air. They should appear progressively, not all at once.     |
| -60 to -37 | The sword formation grows around the target. Swords appear at varied heights and angles.   |
| -36 to -13 | The formation becomes dense enough to read as a surrounding array.                         |
| -12 to -1  | The final swords appear. Shirou completes his backward jump and prepares to land.          |

**Swords**

- Use multiple sword props.
- Their arrangement should surround the target, not form a perfectly flat wall.
- Use varied orientations.
- Keep enough separation between swords that the formation reads clearly.
- The swords should remain suspended and stable.
- Use a projection effect when each sword appears. Do not use a generic pop-in.

**Target compatibility**

The formation must be target-relative:

- For a small enemy, swords can surround the enemy at a compact radius.
- For a large boss, scale the formation and increase its radius.
- For a flying enemy, anchor the formation around the target's current combat position.
- Do not assume the enemy is standing on the ground.
- Do not require the enemy to have a particular body shape.

**Camera**

- Keep Shirou visible in the frame as he retreats.
- Keep the enemy and the growing formation visible.
- Use a medium-wide composition.
- The camera can hold relatively still while the swords appear.
- Do not cut to a close-up for every sword.

**Sound**

- Each sword should have a short, distinct projection sound.
- Layer the sounds carefully. Do not make every sword produce a loud identical impact.
- Let the music continue rising toward the sword shower.

### **Shot 6 — Landing and hand raise**

[Eu sou o osso da minha espada. Uma breve review da minha experiência… | by vnbells | Medium](https://images.openai.com/static-rsc-4/_SophowcqBEr_MT2sQYAe93TzB3kYe4GssnZ3-Qb8NsNVNXlJbLM3jch8h2WUzU44dVBURDedL7oueNoWW0WtO5qBQYQ85_rLY79wtVadwYgG8SWLfhU_pPyhQ-GeyCt2ZMkEekdn2VG0IxzgnIdZ6mhbvdg90N20AoIeUUv1U4?purpose=inline)

[medium.com](https://medium.com/%40drbellsbr/eu-sou-o-osso-da-minha-espada-06f9a5601d20?utm_source=chatgpt.com)

**Duration:** 60 frames.

Shirou lands and raises his hand. The formation is now complete.

| Frame      | Direction                                                                 |
| ---------- | ------------------------------------------------------------------------- |
| -60 to -43 | Shirou lands from the backward jump. His knees absorb the landing.        |
| -42 to -25 | He straightens into a stable stance. His gaze remains fixed on the enemy. |
| -24 to -7  | He raises one hand toward the target. The magic circuits brighten.        |
| -6 to -1   | He holds the pose. All swords are now fully materialized.                 |

**Hero**

- Feet planted.
- Body balanced.
- One hand raised.
- Expression determined and focused.
- Do not add an elaborate hand gesture or a long victory pose.
- The raised hand should remain visible for long enough to be understood.

**Formation**

At the end of this shot, every sword must be fully visible and in its final position.

Show a brief, clear view of the complete formation before it falls. This is one of the Ultimate's key visual reads.

**Camera**

- Position the camera behind Shirou, slightly over his shoulder.
- Shirou should remain visible in the foreground.
- The enemy and the sword formation should be the main focus.
- Use a stable shot.
- Do not hide the formation behind Shirou's body.

**Sound**

- A clear landing sound.
- A short cloth movement sound.
- The music reaches its highest tension.
- Allow a brief pause before the main sword shower. The pause should be approximately 18–30 frames, not a long silence.

### **Shot 7 — Sword shower**

[all male archer fate (series) fate/stay night male polychromatic rain sky sword water weapon | konachan.com - Konachan.com Anime Wallpapers](https://images.openai.com/static-rsc-4/Fl9JwThVTR8JaGoOmiKaKQBvYdH2jvd2lphVzjOr9bZVy-G-6aeqJiC0CzegpGpbHq8u-BHdEQbok3ZCdj-xES5iQ970Obp__V3DQpCqRxWZuZxB2eiQklalulP1SbJ0XjJv8uMFFQMQoVVy4ca-jFuDvLysuX1fK4CFMn-c9Qg?purpose=inline)

[konachan.com](https://konachan.com/post/show/83753?utm_source=chatgpt.com)

**Duration:** Approximately 120 frames, including the strongest impact and aftermath.

This is the main damage sequence and the Ultimate's largest visual moment.

The swords fall in multiple waves. Do not drop every sword at exactly the same time. Use staggered impacts to create density and a sense of overwhelming force.

| Frame      | Direction                                                                                                         |
| ---------- | ----------------------------------------------------------------------------------------------------------------- |
| -95 to -73 | The first swords begin falling. Use a small initial wave to establish movement.                                   |
| -72 to -49 | A larger wave follows. The enemy begins reacting to repeated impacts.                                             |
| -48 to -25 | The sword shower becomes denser. Multiple swords hit in quick succession.                                         |
| -24 to -1  | The final wave accelerates toward the main impact. The camera remains focused on the enemy.                       |
| **0**      | Main impact. The strongest sword wave lands. Use the largest impact effect and the strongest enemy reaction.      |
| +1 to +18  | The enemy reacts to the strongest impact. Use a brief hit-stop, then resume motion.                               |
| +19 to +48 | Remaining swords finish their impact sequence. Dust, small flashes and ground effects settle.                     |
| +49 to +90 | The enemy completes its reaction. Shirou remains visible in the foreground, holding the raised-hand pose briefly. |

**Sword motion**

- Swords should travel from their suspended positions toward the target.
- Use simple 3D objects with scripted movement.
- Give each sword a short, readable travel path.
- Stagger the waves.
- Avoid complex physics or collision simulation.
- Use animation events or explicit timing markers to synchronize impact effects and sound.

**Enemy reaction**

The sequence must work against the game's supported reaction types:

- Small enemy: flinch, stagger or skid.
- Large boss: brace, stagger or a stronger body recoil.
- Flying enemy: brief aerial recoil or hit reaction.

Do not require a unique animation for every sword. The repeated hits can use the enemy's existing simple reaction clips, with carefully timed hit impulses.

**Effects**

- Individual sword impacts should have short, localized flashes.
- The main impact should have a stronger, broader effect.
- Dust and ground effects may appear on the floor, but do not use real destruction.
- Avoid large red effects.
- Keep the swords and enemy visible. Do not hide the entire sequence behind white flashes.

**Camera**

- Stay behind Shirou, slightly over his shoulder.
- Keep Shirou visible in the foreground.
- Keep the enemy as the focal point.
- Use a stable camera for most of the shower.
- Add small, controlled impulses on impact.
- The strongest camera shake occurs at frame 0.
- Do not cut away from the enemy during the main impact.
- Do not cross the left-right orientation of the fight.

**Sound and music**

- Each sword impact has a clear, short sound.
- Layer impacts in waves.
- The final wave has the strongest low-frequency impact.
- The music reaches its climax at or just after frame 0.
- Do not mute the normal impact sounds.
- The music should remain underneath the attack effects rather than replacing them.

### **Shot 8 — Return to the normal battlefield**

**Duration:** 48 frames.

The Reality Marble disappears quickly after the Ultimate's attack.

| Frame        | Direction                                                                                  |
| ------------ | ------------------------------------------------------------------------------------------ |
| +91 to +102  | The remaining UBW effects begin fading.                                                    |
| +103 to +114 | The sword field and distant structures dissolve.                                           |
| +115 to +126 | The normal battlefield becomes visible again.                                              |
| +127 to +138 | Shirou's pose relaxes into traced idle. The camera returns to the standard battle framing. |

**Hero**

- Shirou lowers his hand.
- He does not perform a long victory pose.
- His body returns to a stable stance.
- His circuits return to their normal traced-idle brightness.

**Environment**

- UBW disappears rapidly.
- The normal battle environment returns.
- Do not leave the sword field or mechanical structures behind.
- No permanent environmental damage.

**Camera**

- Return to the standard battle camera.
- Keep the transition smooth.
- No additional cinematic close-up.

**Sound and music**

- The UBW ambience fades.
- The music returns to the ordinary EMIYA battle loop.
- Do not abruptly cut the music.
- Let the final impact decay naturally.

### **Ultimate start and end**

**Start:** The player activates the Ultimate, selects the target and confirms. Shirou's chant completes as the Reality Marble appears.

**End:** The sword shower finishes, UBW disappears and Shirou returns to traced idle. The music returns to the normal EMIYA loop.

The Ultimate must not reset Trace On or cause the transformation to replay.

### **Ultimate risks and cheaper alternatives**

| Risk                                    | Cheaper version                                                                                             |
| --------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| Building a complete new UBW environment | Use one reusable UBW arena scene with a simple ground mesh, sword props, sky and distant silhouettes.       |
| Making many unique swords               | Reuse a small number of sword meshes with different rotations, scales and materials.                        |
| Complex sword flight paths              | Use scripted interpolation along simple paths. Avoid physics simulation.                                    |
| Enemy-specific sword placement          | Use a target-relative anchor and scale the formation based on the target's bounds.                          |
| Complex jump and slash animation        | Reuse a jump clip, a slash clip and a backward-jump clip with simple code-controlled positioning.           |
| Large number of individual impacts      | Use a few impact effect variants with staggered timing.                                                     |
| Heavy camera choreography               | Use stable shots and a small number of controlled camera movements.                                         |
| Too many particles obscuring the action | Keep projection and impact effects localized. Let the swords themselves provide most of the visual density. |

# **9. Music and audio direction**

## **Normal battle music**

Before Trace On, use the normal battle music.

After Trace On, use the original **EMIYA composition** as Shirou's battle theme.

The transformation should trigger a smooth crossfade:

- Normal music gradually decreases.
- EMIYA gradually increases.
- The transition should take approximately 0.8–1.2 seconds.
- Avoid a sudden music sting.
- Do not stretch, pitch-shift or splice an existing recording to manufacture a climax.

Use a suitable licensed or original arrangement of the composition. Preserve its musical identity.

## **Ultimate music**

The Ultimate should feel like a natural escalation of EMIYA, not a completely unrelated track.

Recommended musical progression:

1. **Target selection:** The chant begins over the normal EMIYA loop.
2. **Reality Marble:** The music begins building.
3. **Establishing shot:** Let the atmosphere breathe. Do not immediately reach maximum intensity.
4. **Charge and slash:** Add rhythmic momentum.
5. **Sword formation:** Build tension and increase intensity.
6. **Hand raise:** Create a short moment of anticipation.
7. **Sword shower:** The music reaches its climax.
8. **Final impact:** Place the strongest musical accent at or just after the main impact.
9. **Return:** Transition back into the normal EMIYA loop.

The highest musical note or strongest melodic moment should support the sword shower's climax. It should not happen during the initial world transition, because the attack itself needs to feel like the payoff.

## **Sound priority**

Do not let the music drown out the combat.

The player should still hear:

- Shirou's voice.
- Pipe swings and impacts.
- Projection sounds.
- Sword swings.
- Rho Aias deployment.
- Individual sword impacts.
- The main Ultimate impact.
- Enemy reactions.

Use the music as the emotional foundation, not as a replacement for the sound effects.

# **10. Character state and animation transitions**

The character has two persistent visual states.

| State  | Model            | Idle              | Basic           | Light          | Heavy    | Music               |
| ------ | ---------------- | ----------------- | --------------- | -------------- | -------- | ------------------- |
| Normal | Original Shirou  | Normal idle       | Pipe            | Locked         | Trace On | Normal battle theme |
| Traced | Circuits visible | Combat-ready idle | Reinforced pipe | Kanshou/Bakuya | Rho Aias | EMIYA               |

### **State transition requirements**

- Trace On can happen only once.
- Trace On persists until the battle ends.
- The character must retain the traced state when swapped out.
- The character must retain the traced state when knocked out.
- Returning to the field must not replay Trace On.
- If Shirou returns to the field while traced, EMIYA resumes.
- If Shirou is knocked out, the music stops.
- If another character takes the field, Shirou's music stops.
- The Ultimate does not reset any state.
- The Ultimate's temporary environment must not alter the permanent character state.

### **Animation transition requirements**

Every move must return to the correct idle:

- Normal Basic returns to normal idle.
- Trace On ends in traced idle.
- Reinforced Basic returns to traced idle.
- Light Attack returns to traced idle.
- Rho Aias returns to traced idle.
- Ultimate returns to traced idle.

Do not let an animation finish in a pose that requires a sudden snap to the idle animation. Blend the final pose into the idle or use a short recovery section.

# **11. Technical implementation direction**

The goal is a premium-looking result without requiring a dedicated animator, motion-capture data or complex simulation.

## **Animation structure**

Use reusable animation clips and combine them where possible.

| Animation or sequence     | Implementation                                 |
| ------------------------- | ---------------------------------------------- |
| Normal idle               | One reusable idle                              |
| Traced idle               | One modified combat-ready idle                 |
| Pipe Basic                | One attack animation                           |
| Reinforced Basic          | Reuse Pipe Basic with different VFX and audio  |
| Trace On                  | One transformation animation                   |
| Kanshou/Bakuya projection | Simple weapon attachment and projection VFX    |
| Light Attack              | Reuse a small set of slash and movement clips  |
| Rho Aias                  | One arm pose and shield VFX                    |
| Ultimate chant            | Target-selection state and final chant section |
| Ultimate pickup           | One simple pickup pose                         |
| Ultimate charge           | Reuse a forward movement clip                  |
| Ultimate slash            | One sword slash                                |
| Ultimate retreat          | One backward-jump clip                         |
| Ultimate landing          | Reuse a landing pose or short clip             |
| Ultimate sword formation  | Scripted sword spawning and positioning        |
| Ultimate sword shower     | Scripted sword movement and timed impacts      |
| Ultimate ending           | Short recovery into traced idle                |

Not every section needs a separate animation file. The Ultimate can be assembled from a small number of clips, scripted transforms and effects.

## **Animation events**

Use animation events or explicit timing markers for important actions.

Examples:

- Pipe impact.
- Kanshou materialization.
- Bakuya materialization.
- First Light Attack hit.
- Second Light Attack hit.
- Final Light Attack hit.
- Rho Aias activation.
- Trace On circuit illumination.
- Ultimate sword pickup.
- Ultimate slash impact.
- Sword formation start.
- Sword shower waves.
- Main Ultimate impact.
- Reality Marble removal.

Avoid relying on unrelated timers scattered across scripts. Keep the animation and its VFX/audio timing synchronized.

## **Target-relative placement**

The Ultimate must not assume every enemy has the same size or height.

Use the target's position and approximate bounds to place the sword formation.

- Small enemies receive a compact formation.
- Large bosses receive a wider formation.
- Flying enemies receive a formation around their current combat position.
- Do not anchor every sword to a fixed world coordinate.
- Do not require a particular enemy skeleton or body part.

The initial slash also needs to work against all enemy types. It must not depend on a sword clash or a specific enemy animation.

## **Reusable VFX**

Prefer reusable effects:

- Projection effect.
- Sword trail.
- Small impact flash.
- Heavy impact pulse.
- Circuit glow.
- Rho Aias petal mesh.
- Sword materialization.
- Sword fall.
- Dust and ground impact.

A small number of well-designed effects used consistently will look better than many unrelated effects.

## **Performance**

The Ultimate temporarily creates many swords. Keep the implementation controlled:

- Reuse sword meshes.
- Avoid unnecessarily complex materials.
- Avoid expensive real-time physics.
- Avoid excessive transparent overlapping particles.
- Use simple scripted movement.
- Remove temporary sword objects after the Ultimate.
- Avoid leaving inactive effects in the scene.

The Ultimate should be tested with the actual maximum expected enemy and particle load, not just in an empty test scene.

# **12. Quality assurance and verification**

The implementation is not finished when the animation plays once. It must work with the actual turn-based combat system.

## **Character foundation**

- Shirou looks like late-UBW Shirou, not Archer.
- Normal idle matches his younger, less experienced character.
- Traced idle looks more combat-ready.
- Magic circuits are visible but restrained.
- Clothing and hair move naturally.
- All animations return to the correct idle.

## **Basic attacks**

- Normal pipe attack is readable at normal speed.
- Reinforced pipe attack uses the same choreography.
- Reinforced impact is visually and audibly stronger.
- The pipe never clips through Shirou's hand or body.
- Both versions work against small enemies and bosses.

## **Trace On**

- Hand raise is clearly visible.
- The declaration is audible.
- Circuit illumination is readable.
- No environmental transformation occurs.
- Music crossfade works.
- Light and Ultimate unlock correctly.
- Trace On cannot be activated twice.
- State persists through swaps and knockouts.

## **Light Attack**

- Kanshou and Bakuya appear directly in Shirou's hands.
- Both weapons are recognizable.
- The rush is short and direct.
- All three hits are readable.
- The final hit is strongest.
- Swords disappear after the attack.
- Shirou returns to his original position.

## **Rho Aias**

- The shield has seven recognizable petals.
- Petals deploy together or in a tightly synchronized sequence.
- The complete shield is visible long enough to understand.
- The visual clearly communicates team-wide protection.
- Gameplay shield status applies to all intended allies.
- Shirou returns to traced idle.

## **Ultimate**

- Target selection works.
- The chant continues during target selection.
- Cancelling selection does not consume the Ultimate.
- The chant is not repeated after confirmation.
- UBW has a clear sky and an endless sword field.
- The establishing shot shows the new arena.
- Shirou picks up a sword from the ground.
- The sword can be any suitable sword from the field.
- Shirou performs one direct slash.
- The slash works against small, large and flying enemies.
- Shirou jumps backward under his own control.
- Swords begin materializing during the backward jump.
- The complete formation is shown before the shower.
- The camera remains behind Shirou during the sword shower.
- Shirou remains visible in the foreground.
- The enemy remains the focal point.
- Sword impacts happen in multiple waves.
- The final impact is the strongest.
- UBW disappears and the normal battlefield returns.
- Shirou returns to traced idle.
- EMIYA resumes its normal battle loop.

## **Test environments**

Test at least these situations:

1. Four heroes against two small enemies.
2. Four heroes against one large boss.
3. Ultimate against a flying enemy.
4. Ultimate against an enemy with a very large hitbox.
5. Shirou swapped out before and after Trace On.
6. Shirou knocked out before and after Trace On.
7. Shirou revived after being knocked out.
8. Ultimate target selection cancelled.
9. Ultimate target selection confirmed.
10. Multiple consecutive attacks at normal speed.

# **13. Production order**

Build the character in stages. Do not attempt to complete the Ultimate before the basic character state and combat animations work.

1. **Stage 1 — Character foundation**
   - Finalize Shirou's model and proportions.
   - Implement normal and traced idle.
   - Implement the circuit visual state.
   - Verify state persistence.
2. **Stage 2 — Ordinary combat**
   - Implement normal pipe Basic.
   - Reuse it for reinforced Basic.
   - Implement Kanshou/Bakuya projection and Light Attack.
   - Implement Rho Aias.
   - Verify all transitions and hit timing.
3. **Stage 3 — UBW environment**
   - Build the reusable Reality Marble scene.
   - Establish the clear sky and sword field.
   - Add distant mechanical structures.
   - Add reusable sword props.
   - Verify the scene works at the game's normal camera scale.
4. **Stage 4 — Ultimate choreography**
   - Implement target-selection chant.
   - Implement the Reality Marble transition.
   - Implement establishing shot.
   - Implement sword pickup and charge.
   - Implement slash and backward jump.
   - Implement target-relative sword formation.
   - Implement sword shower.
   - Implement environment return.
5. **Stage 5 — Cinematography and audio**
   - Refine camera positioning and easing.
   - Add impact timing and hit-stop.
   - Add projection and sword impact sounds.
   - Implement EMIYA crossfade.
   - Implement Ultimate music climax.
6. **Stage 6 — Integration and polish**
   - Test against small enemies, bosses and flying enemies.
   - Test swapping, knockout and revival.
   - Test Ultimate cancellation.
   - Check performance.
   - Fix clipping, timing and state-transition issues.

# **14. Final director's summary**

Shirou's kit should tell a progression story through its presentation.

At the beginning, he is fighting with an ordinary pipe. He is determined, but his abilities are not yet fully active.

Trace On is the turning point. He raises his hand, declares the activation and reveals his magic circuits. The transformation is controlled and personal. It does not change the battlefield.

Afterward, his pipe becomes reinforced. He can project Kanshou and Bakuya, rush the enemy and attack directly. When the team needs protection, he projects Rho Aias, whose seven petals expand to cover the party.

His Ultimate is the full expression of his identity. The world becomes Unlimited Blade Works, with a clear sky and an endless field of swords. Unlike Archer, Shirou does not stand back and calmly bombard the enemy. He picks up a sword, charges, attacks personally, retreats and then commands the surrounding swords to fall.

**The central direction is simple:**

- Normal Shirou is resourceful and determined.
- Traced Shirou is more capable and combat-ready.
- His Light Attack shows direct, aggressive sword combat.
- His Heavy Attack shows that he can protect the entire team.
- His Ultimate shows the scale of his projection ability without losing his personal, aggressive fighting style.

Keep the presentation readable at normal speed. Make every important pose visible. Make the final impact unmistakable. Avoid complexity that does not improve the player's understanding or emotional experience.

The result should look like Shirou Emiya from *Unlimited Blade Works*, not a generic sword user and not Archer with a different model.