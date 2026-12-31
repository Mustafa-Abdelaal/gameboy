# Welt ultimate: cinematography to match the demo

> **Read this first**
> 1. The owner (2026-12-22) says our ultimate still does not match the demo: effects are close, but camera angles, framing and presentation are totally different. This file is their shot-by-shot breakdown, and it wins over any earlier guess.
> 2. Clocks and beat times: `docs/plans/welt-ultimate-demo-match.md` (game time = demo video time + 0.85 s). Demo stills: `reports/hsr_ref/welt/ult_demo/t_<seconds>s.jpg`.
> 3. Owner rule: if an asset can't give the result, find another online. Match PRESENTATION and CINEMATOGRAPHY.

## What the owner said is wrong today
- Our wide shot has Welt in the centre from the front. In the demo the camera is BEHIND him, very low, and he sits at the far LEFT so the enemies on the right stay visible (the player can change target in this phase).
- Our cast shot is a straight low front view with him centred: "like falling into a hole in front of him". The demo is a Dutch angle (camera rolled 30 to 40 degrees) from low in front, he is diagonal, bottom-left to top-right, towering, cane thrust at the lens.
- The opening is a 2D splash art card, not our 3D close-up. Get a stock splash (HSR files first, otherwise online).

## Owner's breakdown (verbatim)

1. Activation Splash Overlay [00:00]
Framing & Composition: Full-screen 2D splash art centered over a blurred, darkened battle background. The character stands upright in a medium-full frontal pose with one hand raised near his glasses and the other holding his black-and-crimson cane at an angle.
VFX & Graphics: Layered anime-style visual effects frame the character: swirling cosmic blue, white, and dark-violet energy ribbons, floating character silhouette shards, and jagged black-and-red aura streaks radiating from the cane.
Lighting & Color: High-contrast cool blues and deep space blacks against crisp white highlights, with gold UI typography ("Synthetic Black Hole") fading in on the right third.

2. Pre-Cast Stance & Target Selection [00:01]
Camera Angle & Framing: Over-the-shoulder, low-angle three-quarter rear view. The character occupies the left third of the frame from the thighs up, angled slightly inward toward the right, creating strong foreground dominance while leaving the right two-thirds open so the enemy target remains clearly visible.
Pose & Motion: He stands grounded with his torso slightly twisted toward the enemy, right hand gripping his cane out in front of him, and his long white-and-black coat tails billowing dynamically backward in a simulated wind.
VFX & Environment: Bright magenta-pink energy wisps curl upward from the tip of the cane. The battle arena features dark industrial ruins and warm orange firelight in the background, creating a warm-vs.-cool contrast against the magenta energy.

3. The Cast: Extreme Dutch Low-Angle Shot [00:03]
Camera Angle & Framing: Hard cut to an extreme low-angle, steep Dutch tilt (camera pitched sharply upward from near the ground and rolled ~30-40 degrees). The character is framed diagonally across the frame from bottom-left to top-right, towering over the lens to feel imposing.
Pose & Motion: He lunges/thrusts his cane forward directly toward the camera lens. The foreshortening exaggerates the length of the cane, placing its glowing tip right in the foreground.
VFX & Lighting: The real-world arena drops out into a dark, cosmic void filled with floating red-violet dust motes. The cane's core ignites into a blinding neon-magenta beam with dark purple-red outer tendrils, casting harsh magenta rim lighting across his coat, face, and glasses.

4. Singularity Formation & Gravitational Collapse [00:04]
Camera Angle & Framing: Rapid zoom/pull-in toward the center of the screen as the camera transitions from the character to the point of impact, keeping a centered, symmetrical framing around the forming sphere.
VFX & Motion: Implosion: a pitch-black circular void (the event horizon) expands at the center, surrounded by a razor-thin, glowing white-and-magenta accretion ring. Debris & Distortion: chunky black-and-purple rock fragments and jagged energy arcs are pulled inward along curved trajectories while spatial distortion warps the background. Warp Streaks [00:05]: everything stretches into high-speed radial motion lines (chromatic aberration in cyan, magenta, and white) rushing violently into the black center, followed by a brief blackout beat.

5. The Slash / Dimensional Cleave [00:06]
Camera Angle & Framing: Static, centered wide-medium shot against a pitch-black background.
VFX & Motion: A glowing violet-black circle sits dead center. Suddenly, a razor-sharp diagonal slash of blinding neon-magenta and white energy slices cleanly across the circle from bottom-left to top-right, rippling with dark plasma turbulence along its edge before snapping shut.

6. The Glasses Adjust & Turnaround [00:07]
Camera Angle & Framing: Medium close-up at eye level, slightly off-center to the left, framing the character from the chest up in a three-quarter front profile against a dark starry backdrop.
Pose & Motion: With his back partially turned away from the lingering blast, he raises his hand to push his glasses up the bridge of his nose. His coat and scarf continue to settle with subtle secondary motion.
VFX & Lighting: Both lenses of his glasses flare with a sharp, opaque white anime glint, obscuring his eyes. Behind him, deep-space nebula clouds of crimson and violet swirl with drifting embers.

7. Reality Snap-Back & Aftermath [00:08]
Camera Angle & Framing: Smooth camera pull-back and pan to a medium three-quarter front-left view as the dark space dimension shatters/fades back into the lit 3D battle arena. The character stands on the left half of the screen while the enemies remain visible in the background on the right.
Pose & Motion: He smoothly lowers his hand from his glasses, spins/flourishes his cane back into a relaxed idle stance at his side, and turns his head slightly toward the enemies.
VFX & Finale [00:09]: A horizontal, lingering neon-magenta energy slash line hovers across the enemy lineup in the background, pulsing briefly before detonating in a sharp purple-and-white shatter burst that hits the targets as the scene fades out [00:10].

Implementation takeaways (owner's notes): hard cuts, not smooth moves, between shots 2, 3, 5 and 6. Swap to a dark void during shots 3 to 7, then cross-fade back to the arena in shot 7 so the slash line and impact happen in the real arena. Additive glow on the magenta strokes (#FF1E8A to white core), a radial pinch and chromatic aberration at about video 5 s, and a short freeze-frame as the diagonal slash cuts the sphere (about video 6 s).

## Jobs (in order)
1. Splash art: find Welt's ultimate cut-in or splash art (HSR game files via the `hsr-export` skill first, otherwise online), add it with a row in `docs/assets/welt.md`.
2. Shots 2 and 3, the void swap and dust motes (game 1.95 to 4.45 s).
3. Shots 6 and 7, the arena snap-back, the red slash line over the enemies and its burst (game 8.1 to 11.4 s).
4. Splash overlay built from the art (blurred dark battle behind, ribbons, shards, gold title on the right third).
5. Review of shots 4 and 5 against the demo, then one frame-by-frame comparison sheet of the whole move.
