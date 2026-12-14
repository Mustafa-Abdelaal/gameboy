# Art target (one page, the owner fills this in, about one evening)

Why: the battle looks basic because nobody wrote down what "finished" looks like. Every field
below is `TODO (owner)`. Short answers are fine. Claude reads this page before any look work
and will not invent a look on its own.

## 1. Look
- **Palette** (3 to 5 colours or words): sleek obsidian, ice-white, cool slate, gold, crimson.

 You can use yugioh master duel as reference here
- **Lighting mood**: Lighting Mood: "Obsidian Duel Stage & Crisp Rim Contrast"

-- Dark, Clean Arena Base: Use deep charcoal/obsidian and muted slate ambient lighting so the battlefield feels like a sharp, high-budget digital stadium—less retro arcade cabinet, more modern esports arena.

-- Crisp Cold Rim & Accent Lighting: Instead of heavy neon magenta/cyan everywhere, use clean ice-white, cool steel-blue, or attribute-matched highlights to carve sharp character silhouettes out of the dark stage.

-- Theatrical Ultimate Dimming: Keep standard turns clean and readable; on heavy skills or ultimates, drop the arena into a dramatic dark spotlight with focused beam lighting, crisp bloom, and high-contrast gold/crimson highlights on the active character.

-- Controlled Particle & Floor Glow: Use clean geometric light rings, sharp energy streaks, and subtle floor reflections rather than messy visual noise—keeping character silhouettes and readouts razor-sharp.
- **Camera style**: 

-- Idle & Target Selection: Over-the-shoulder, low three-quarter angle framing the active squad member in the foreground and the enemy lineup across the arena, with subtle handheld breathing sway. Selecting a target smoothly pans and tilts the camera toward the enemy with a slight Dutch angle (5–10° roll) to create tension.

-- Basic Attacks & Skills: Fast, snappy whip-pans and tight tracking shots that follow the attacker's dash-in, punching in quickly at the exact frame of contact before snapping back to the neutral battle stance.

-- Ultimates / Signature Moves: Full theatrical takeover—the HUD vanishes, the camera cuts to a dramatic close-up face-shot with a speed-line backdrop, then sweeps into a wide, dynamic orbital swoop or low-angle hero shot as the attack detonates across the arena.

-- Impact Framing: Brief directional camera shake (micro-jolt on light hits, heavy vertical/radial rumble on finishers) paired with subtle FOV kicks (widening slightly on wind-up, snapping tight on impact).

- **UI style**: UI Style: "Sleek Modern Tactical HUD"

-- Crisp Angled & Layered Panels: Replace chunky arcade-toy bevels with sharp, clean dark-slate/obsidian frames, thin metallic/ice-blue trim, and subtle angled cuts that feel modern and deliberate rather than busy.

-- High-Contrast Command & Action Controls: Keep turn order, HP/energy bars, and action commands structured, compact, and fast to scan—using crisp gold or bright cyan/white states only for available actions, ready ultimates, or active targets.

-- Razor-Sharp Numerics: Use clean, bold, high-contrast damage and HP numbers with dark backing/outlines so hits pop clearly over effects without looking like an arcade cabinet.

-- Snappy Tactical Feedback: Keep transitions fast (around 100–150ms) with clean lock-on brackets, sharp hit flashes, and clear danger states on low HP.

- **How loud are the effects** 

Basic Attack — Level 2 (Crisp & Snappy): Clean, fast holographic weapon trails, sharp directional slash arcs, and a tight burst of cyan/gold sparks on contact. Minimal screen clutter so the combo rhythm stays readable.

Skill / Heavy Attack — Level 3.5 (Punchy & Stylized): Expanding ground shockwaves, glowing cyber-glyph rings under the target, brief 2–3 frame hit-stop (freeze-frame) on heavy blows, and high-contrast anime impact frames (brief black-and-white or inverted color flash on the exact contact frame, Naruto Storm style).

Ultimate / Finisher — Level 5 (Screen-Filling Spectacle): Full-arena holographic projection eruption—towering light pillars, shattering geometric energy barriers, aggressive bloom, and full-screen particle bursts that momentarily engulf the enemy before clearing cleanly to reveal the aftermath.

Readability Rule: Effects peak behind or around the character silhouettes on wind-up and explode outward on impact—never lingering as opaque smoke or fog that hides character poses or telegraphs.

## 2. Pace budget
- Basic attack, whole turn, start of input to control back: 1.6 – 1.8 s (Fast dash-in, single crisp strike, immediate snap-back so farming/standard turns stay snappy).

- Heavy / ultimate: Skill / Heavy: 2.5 – 3.0 s | Ultimate: 5.5 – 6.5 s (Skippable via hold/tap, or fast-forwarded at 2x speed).

- Enemy turn: 1.2 – 1.5 s per standard enemy (Short telegraph flash, fast lunge/projectile, simultaneous hit reactions if hitting multiple allies so enemy waves don't stall the flow).

## 3. References (private, 5 to 10 stills)
Put the images in `docs/art/reference/` and describe each one here in a line. Say what to copy
from it, not just what it shows.
| File | What to copy from it |
|---|---|
| ref-01-hsr-idle-cam.png | HSR Battle Idle: Over-the-shoulder low angle, 5° Dutch roll tilt, and how the active hero sits in the bottom-left foreground without blocking the enemy lineup. |
| ref-02-hsr-ult-cutin.png, ref-02-hsr-ult-cutin-2.png, ref-02-hsr-ult-cutin-3.png | HSR Ultimate Cut-in: Full HUD hide, background exposure crushed to near-black, and tight face framing right before the camera sweeps out. |
| ref-03-dl-hologram-ring.png, ref-03-dl-hologram-ring-2.png | Master Duel Arena: Dark obsidian/slate stage lighting, clean floor glow, and crisp rim contrast separating the model from the background. |
| ref-04-md-hud-style.png, ref-04-md-hud-style-2.png | Master Duel HUD: Sleek dark-slate/metallic framing, clean angled borders, and high-contrast status/damage readability without arcade clutter. |
| ref-05-storm-impact-frame.png, ref-05-storm-impact-frame-6-examples.png | Naruto Storm Hit Contact (impact frames): High-contrast black-and-white / inverted color flash on the exact frame of impact, paired with radial speed lines around the screen edges. |

Next section is all examples of target reaction/knockback looks like
| File | What to copy from it |
| --- | --- |
| ref-06-light-hit-quick-recoil.png, ref-06-light-hit-quick-recoil-2.png | - Body: Enemy's upper body snaps backward slightly, head tilts back. - Squash-and-stretch: Brief torso compression followed by a quick backward stretch. - Material flash: Entire enemy flashes bright white for 1–2 frames. - Ground effect: Small circular dust puff beneath their feet. - Recovery: Immediately returns to fighting stance. |
| ref-07-heavy-punch-exaggerated-knockback.png | - Body: Enemy bends backward dramatically, arms flung outward. - Squash-and-stretch: Chest compresses, then the entire body stretches backward. - Material flash: Strong white silhouette flash, followed by a quick fade. - Ground effect: Expanding circular dust ring with small debris particles. - Recovery: Enemy stumbles backward before regaining balance. |
| ref-08-uppercut-launch-reaction.png | - Body: Enemy's feet leave the ground; torso bends backward. - Squash-and-stretch: Body compresses at impact, then stretches vertically during launch. - Material flash: Full-body white flash on contact. - Ground effect: Dust and energy ring expand outward from the attacker's feet. - Recovery: Enemy follows a smooth airborne trajectory. |
| ref-09-electric-hit-cyber-spark-reaction.png, ref-09-electric-hit-cyber-spark-reaction-2.png | - Body: Enemy jerks sharply, with a brief frozen-frame reaction. - Squash-and-stretch: Arms and torso snap away from the hit direction. - Material flash: White flash with a slight blue tint. - Ground effect: Expanding blue electrical ring with sparks shooting outward. - Extra: Small lightning arcs briefly travel across the enemy's body. |
| ref-10-critical-hit-maximum-impact.png, ref-10-critical-hit-maximum-impact-2.png, ref-10-critical-hit-maximum-impact-3.png | - Body: Dramatic full-body recoil, almost folding around the impact. - Squash-and-stretch: Aggressive compression followed by exaggerated deformation. - Material flash: Near-instant pure white silhouette. - Ground effect: Large expanding dust ring, debris, and energy sparks. - Extra: Brief hit-stop, camera shake, and impact distortion. |

## 4. Beat sheet for ONE attack (copy this block for each new attack)
Fill in frames at 30 per second (30 frames = 1 second). One line per beat: what happens.
| Beat | Frames | What the player sees |
|---|---|---|
| Wind-up — Anticipation | 0-6 | The character prepares to attack. Weight shifts, weapon moves, clothing reacts, energy gathers, and the camera builds tension. This is where HoYoverse-style animation quality matters most. Example: ref-11-wind-up.png|
| Travel — Movement | 6–12 | The character moves toward the target. Describe the movement path, speed, animation, trails, and camera tracking. Don't just write "character dashes." |
| Contact — The hit | 12 | The exact moment the attack connects. Weapon contact, impact flash, damage number, sparks, and camera punch.This should be one of the most visually satisfying moments. Example: ref-12-contact.png & ref-12-contact-2.png|
| Hold (hit-stop) | 12-15 | A very brief freeze at the point of impact. The characters hold their poses while the impact effects continue or expand. The player needs to feel the weight of the hit. Example: ref-13-hold.png|
| Target reaction — Consequence | 15-27 | The enemy physically reacts. Their body deforms, limbs move, they stumble or fly backward, and the environment responds. Naruto Storm is your primary reference here. Example: ref-14-target-reaction.png|
| Return — Resolution | 27-48 | The attacker returns to their original position. Describe the landing, recovery animation, weapon repositioning, and camera transition. Example: ref-15-return.png|
| Camera move — Cinematography | - | Describe the camera throughout the entire attack, including transitions, framing, tracking, zoom, shake, and final position. This is a separate track, not necessarily a seventh consecutive animation beat. Example: ref-16-camera-move.png|

## **Example: Basic sword slash**

Example beat sheet

| Beat            | Frames | What the player sees                                                                                                                                                                                                                                            |
| --------------- | ------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Wind-up         | 0–6    | Swordsman shifts weight onto the back foot, lowers their center of gravity, and draws the sword diagonally behind their body. Coat and hair follow the movement with slight secondary motion.                                                                   |
| Travel          | 6–12   | Swordsman launches forward in a fast low dash. A thin ice-white sword trail follows the blade, with subtle speed streaks behind the character.                                                                                                                  |
| Contact         | 12     | Sword connects with the target in a powerful horizontal slash. Brief white impact flash, sharp gold sparks, damage number appears, and the camera punches in.                                                                                                   |
| Hold (hit-stop) | 12–15  | Attacker and target freeze momentarily. A thin geometric shockwave begins expanding from the point of contact. Camera performs a sharp directional micro-jolt.                                                                                                  |
| Target reaction | 15–27  | Target's torso compresses around the impact before snapping backward in an exaggerated recoil pose. Full-body ice-white flash, followed by an expanding ground dust ring with scattered gold sparks. Target slides backward slightly before recovering balance. |
| Return          | 27–48  | Swordsman performs a short pivot, retracts the sword, and returns to the original position. Coat and hair settle naturally. Camera smoothly pulls back into the battle overview.   