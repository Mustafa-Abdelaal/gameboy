# Madara ultimate: the owner's notes of 28 December 2026 (word for word)

> The first lines are the owner's own words and win over everything. What follows are answers of Gemini and ChatGPT that the owner pasted in: good advice,
> not orders. Links to pictures were removed. What was checked and what we build: `README.md` in this folder.

- Madara ultimate: his facial expressions are good but his hand pose is really boring and weird (I remember him just crossing his arms in the anime, right? I don't remember it having any hand signs so I'm imagining him having like ominious line and then we see the meteor, I think the meteor should be more detailed and his descent should be heavier and more detailed and there's a panning shot to show exactly how big this meteor is where it shows the enemies then a camera panning upwards showing the meteor, I JUST WANT THE SCENE FROM THE ANIME !! ofc cut the reactions and fluff, I want both meteor's presentations. and ofc it has the goofy sounds
here's gemini feedback of it:
You’re completely right on both your gut feeling and your memory of the anime. In *Naruto Shippuden*, Madara’s whole aura during **Tengai Shinsei** comes from how *effortless* and *terrifyingly slow* it feels—he literally stands there with his arms crossed (his Susanoo is the one that actually weaves the hand signs in the background) while the sky breaks open.

Your current clip has the right voice lines (*"Tengai Shinsei"* → *"Futatsume wa dou suru?"*) and a solid facial expression, **but everything else makes it look like a fast fireball spell rather than an extinction-level meteor.**

---

### What’s Exactly Wrong in This Clip

* **The Pose (0:00–0:02 & 0:04–0:06):** His arm is held out in a stiff, awkward mid-raise that neither reads as calm/dominant nor as a dynamic jutsu pose. Crossing his arms (or keeping one hand relaxed behind his back / resting on his chest) with a slight head tilt sells his arrogance way better.
* **Zero Sense of Scale (No Reference Point):** Because the camera cuts straight to the meteor in open sky and drops it almost immediately, our brain has nothing to measure it against. It looks like a boulder, not a moon.
* **The Meteor Looks Too Smooth & Light:** Right now it reads like a simple brownish sphere with an orange glow. It’s missing jagged rock silhouettes, glowing magma fissures, and atmospheric burning clouds/debris trailing off it.
* **It Falls Way Too Fast (No Weight):** Heavy objects in animation need **slow, dread-inducing descent** at first, with the air compressing around them. Dropping it in ~1 second makes it feel weightless, like a falling prop.
* **Flat Lighting & Transitions:** The sky is a flat red gradient, and the cuts between Madara, the first meteor, the explosion, and the second meteor happen with zero anticipation, camera shake, or hitstop.

---

### How to Rebuild It (The Exact Anime Flow, No Fluff)

Here is a tight **~10–12 second** storyboard you can build directly in Godot’s `AnimationPlayer` that keeps both meteors and cuts all the side-character reaction fluff:

#### 1. The Ominous Setup (0:00 – 0:02.5)

* **Pose & Framing:** Medium close-up on Madara from a **low angle** (looking slightly up at him so he looks imposing). Cross his arms firmly across his chest, keep that smirk, and add a subtle cape/hair wind sway.
* **Environment Cue:** Before the cut, slowly darken the scene’s `WorldEnvironment` ambient light and shift the `DirectionalLight3D` tint toward dusty amber/grey as if a giant shadow is blocking the sun.
* **Audio:** Play *"Tengai Shinsei"* as the camera slowly pushes in just a tiny bit on his face.

#### 2. The Scale-Reveal Pan (0:02.5 – 0:05.5) — *The Money Shot*

* **Camera Move:** Start at **ground level right behind the enemies** looking up across the battlefield. Add a subtle handheld camera tremor as the shadow engulfs them.
* **The Pan:** Smoothly tilt/pan the camera **upward (`Tween` or `AnimationPlayer` rotation track with Ease-In-Out)** through swirling cloud layers to reveal the underside of the first meteor filling almost the entire sky.
* **How to Make the Meteor Detailed in Godot:**
* Use a displaced high-poly rock mesh (or a cratered rock `.glb` from Blender) with a **cracked triplanar rock texture**.
* Add an **emission/fresnel shader** on the bottom face so the underside glows molten orange from atmospheric entry.
* Attach a `GPUParticles3D` ring around its equator pushing white/grey cloud rings *outward* and trailing burning embers *upward*.

* **Motion:** Have it drift downward *painfully slowly* during this pan—that slowness is what tricks the brain into reading it as massive.

#### 3. First Impact (0:05.5 – 0:06.8)

* **Anticipation:** Speed up the descent only in the last ~0.4s before contact.
* **Juice:** Add a **3–4 frame hitstop** (brief freeze/white flash), expand a shockwave torus/ring along the ground, fire a vertical dust pillar (`GPUParticles3D`), and trigger a heavy low-frequency camera shake that decays smoothly.

#### 4. The Second Meteor Reveal (0:06.8 – 0:10.0)

* **Cut Back to Madara:** Same confident crossed-arms pose, tight close-up on his smirk. Line: *"Futatsume wa dou suru?"*
* **The Overhead Shot:** Hard cut to a **low-angle shot looking past the top edge of the first meteor** straight up into the dark sky—so the viewer *immediately* sees a second, even bigger meteor emerging through the shattered clouds right above the first one.
* **Final Crash:** Let it hang for half a second in eerie silence (cut the background music briefly), then slam it straight down onto the first meteor for a blinding white-to-orange full-screen flash, heavy bass drop, and sustained screen shake.

---

### Quickest Wins to Tackle First in Godot

If you want the biggest visual jump in the shortest time, do these three in order:

1. **Change the pose to crossed arms** + lock the camera at a slightly lower angle on Madara.
2. **Add the ground-to-sky pan** starting behind the enemy models so we actually *see* how gigantic the meteor is compared to them.
3. **Slow the meteor’s initial descent by 2–3x** and add a **cloud-parting ring + directional shadow darkening** over the battlefield.

If you’d like, I can write a quick Godot 4 GDScript snippet for the **ground-to-sky panning camera with decaying screen shake** or a simple **atmospheric burn Fresnel shader** for the meteor.

And here's chatGPT:
I agree with your criticism. And I think there's a much bigger problem than just the animation of Madara's hands: **the current recreation doesn't actually recreate the cinematic sequence that makes Tengai Shinsei terrifying.**

It has most of the ingredients: Madara, a meteor, another meteor, an impact. But it doesn't deliver the progression, scale, suspense, and sheer weight of the anime.

Your idea of starting with the enemies and panning upward to reveal the meteor is exactly the direction I'd take.

I would preserve Madara's facial animation, substantially change his body animation, and rebuild most of the camera choreography and meteor presentation.

Let's break it down.

# **1. First, let's establish what we're recreating**

The reference is Naruto Shippuden Episode 322, Madara's Tengai Shinsei.

One detail worth correcting: **Madara actually does use a hand seal in the anime.** But it's a compact, deliberate pose with his hands held close across his chest, not the exaggerated arm-raised gesture in this recreation. His Susanoo also participates in forming the seals.

So I wouldn't completely eliminate the hand seal. I'd reproduce the anime's actual pose rather than inventing a different one.

Naruto Wiki+1

[\[Ficha Pronta\] Uchiha Madara](https://images.openai.com/static-rsc-4/xY9X7RG4Lfak6k7zXp-tgFpSR9Af2KMQPfXCYzYq6tQUK3p3-RbUHw2SJaLwuEQVU7Op2T7QCPHFJIGsP9CuRArdnQF9GoU0A2M6zTDBjbmE1KQ0aF7DebcBAByUPtKOCFPPIC3or2qk9TvEv_Qz_0YhOnAxFSl4jGznGfMvhGg?purpose=inline)

The other absolutely essential detail is the sequence:

1. The first meteor descends toward the battlefield.
2. Ōnoki manages to stop it in midair.
3. Madara introduces the second meteor.
4. The second meteor falls onto the first, forcing both down onto the battlefield.

The second meteor isn't just another independent attack. It's the continuation that makes the first meteor's apparent defeat of Madara's opponents completely meaningless.

That's the entire punchline of the technique.

Naruto Wiki+1

And that's what the recreation needs to communicate.

# **2. What's wrong with the current recreation?**

I watched the entire 10-second clip and broke it down by timestamp.

## **A. Madara's activation and body animation (0:00–1:30)**

[fandomwire.com](https://fandomwire.com/would-you-like-these-clones-to-use-susanoo-or-not-the-biggest-uchiha-aura-famer-in-naruto-was-never-itachi/?utm_source=chatgpt.com)

**Current problems:**

At the beginning, Madara is presented from behind, then we transition into a character-introduction-style shot.

He raises one arm straight into the air with his palm open.

This is the wrong visual language for the character and the technique.

It looks like he's commanding something above him, almost like he's waving at the sky. There's no precision, no menace, and no sense that this is an effortless but devastating ability.

The hand is also poorly framed in the close-up that follows. His arm occupies a considerable part of the right side of the image, while the actual hand is outside the frame.

**What I'd change:**

- Remove the exaggerated arm-raising animation.
- Use the anime's compact hand-seal pose, with his arms close to his chest.
- Keep the activation brief. Don't animate an unnecessarily elaborate sequence of hand signs.
- Don't make Madara physically exert himself. He should look almost bored performing something this destructive.

And importantly, keep the face.

His facial expression around 2.5 seconds is genuinely good. The subtle expression, his eyes, and the way he looks upward work well.

I would preserve that facial animation almost entirely.

The problem is the body animation and how the camera frames it.

## **B. The first meteor's appearance (1:30–4:50)**

[gamek.vn](https://gamek.vn/madara-trieu-hoi-thien-thach-khong-lo-tu-dau-trong-naruto-shippuden-17823111514541479.chn?utm_source=chatgpt.com)

This is probably the biggest weakness in the entire clip.

Look at the current meteor:

- It appears almost immediately.
- Its surface is predominantly smooth and black.
- It has a very conspicuous white outline.
- It resembles a giant black orb more than an enormous mass of falling rock.
- It doesn't communicate much movement or weight.

But the bigger problem is the camera.

**We never properly discover how enormous this thing is.**

The camera simply shows the meteor already hanging over the battlefield.

That's not the same as presenting a meteor.

### **The camera movement I'd use**

Your suggestion is exactly right.

Start with the enemies.

Imagine a wide shot from relatively low on the battlefield. We can see the characters standing there, with Madara either in the foreground or outside the immediate composition.

Then something happens.

The lighting changes. A gigantic shadow begins spreading across the battlefield. The wind intensifies.

The camera starts tilting upward.

Not a random camera rotation, but a deliberate, continuous vertical movement.

As the camera travels upward, we gradually reveal the enormous meteor.

The important part is that we retain references for scale:

- The enemies at the bottom of the composition.
- The surrounding pillars and ruins.
- The battlefield.
- Finally, the gigantic meteor occupying the sky.

I want the audience to understand the relationship between the size of the meteor and the entire battlefield.

Don't immediately cut to an extreme close-up of the rock.

Let the camera show the meteor's actual dimensions.

### **The meteor itself needs work**

I wouldn't necessarily change its overall dark coloration. The dark, almost black stone appearance is appropriate.

But I'd significantly improve its geometry and surface presentation.

**Rock surface**

Irregular rock formations, geological layers, deep fractures and enormous uneven surfaces.

**Atmospheric interaction**

Disturbed clouds, atmospheric distortion, debris, smoke and a much more convincing descending mass.

I would avoid making it look like a glowing orange fireball. It should remain a massive, dark, rocky celestial object.

The white outline currently makes it resemble an energy orb. Replace that with more natural atmospheric lighting, subtle edge illumination and environmental effects.

## **C. The first meteor's descent (3:00–5:00)**

This is another major issue.

The meteor currently feels like it's simply moving down in the scene.

It doesn't feel heavy.

A meteor of this size shouldn't look like an ordinary animated sphere being translated along the Y-axis.

It needs to communicate enormous mass.

I'd add:

- Increasing downward velocity.
- Cloud displacement as it passes through the atmosphere.
- Atmospheric distortion around its silhouette.
- Small pieces of rock breaking off.
- Dust and debris being pulled or displaced below it.
- Subtle environmental reactions on the battlefield.

But there's one important distinction.

**The first meteor should not complete its impact with the battlefield.**

It needs to descend and then suddenly stop in midair.

That sudden halt is essential because it sets up the second meteor.

The camera should hold on the first meteor suspended above the battlefield. The enemies are still tiny underneath it.

Give the audience a moment to appreciate the situation.

Don't rush to the next shot.

## **D. Madara's presentation of the second meteor (4:50–7:50)**

[gamek.vn](https://gamek.vn/madara-trieu-hoi-thien-thach-khong-lo-tu-dau-trong-naruto-shippuden-17823111514541479.chn?utm_source=chatgpt.com)

This is where the current recreation misses perhaps the most iconic part of the entire sequence.

The line is already there:

"Now, what will you do about the second one?"

Good. Keep it.

The facial expression is also good.

But the current implementation has Madara holding his arm up for an extended period, then lowering it into a rather strange open-palm gesture.

It looks like he's presenting something or waving to somebody.

That's not the feeling we want.

**Madara should look completely composed.**

I'd have him maintain the compact hand-seal pose during activation, then return to a relaxed, controlled posture.

The camera should capture his face during the line, preserving the expression you already have.

No unnecessary gesture.

No exaggerated movement.

No unnecessary effects around his body.

The menace comes from how casually he introduces something that is about to destroy the entire battlefield.

### **The second meteor needs its own presentation**

This is extremely important.

I don't want the second meteor to simply appear above the first and immediately trigger an explosion.

Give it a proper reveal.

After Madara's line, the camera should transition back toward the sky.

We see the first meteor still suspended.

Then, much higher above it, we discover the second meteor.

Ideally, use a composition that communicates both objects in the same vertical arrangement.

The camera pans upward to reveal the second meteor, then follows its descent.

This gives us two separate cinematic presentations:

- First meteor: colossal object descending and being stopped.
- Second meteor: another colossal object appearing above it, descending and crushing the first.

Both deserve their own reveal.

# **3. The impact is currently very underwhelming**

What the current effect resembles.

What the impact should communicate.

At around 6 seconds, we get a bright flash, followed by a massive orange explosion.

The problem is that it feels like a generic video-game explosion.

It's predominantly an orange/red polygonal mass with some debris.

But this isn't an ordinary explosion.

It's two enormous celestial objects colliding, with the second forcing the first down onto the battlefield.

That collision should be the centerpiece.

### **What I'd change**

**First: show the collision.**

Don't transition directly from the second meteor's appearance to an explosion.

We need to actually see the second meteor hit the first.

There should be a brief but powerful moment of contact, with the first meteor visibly beginning to break apart.

**Second: show the combined mass being driven downward.**

The camera should track the descent.

The movement should be violent and heavy, with rock fragments separating from both objects.

**Third: make the actual ground impact enormous.**

I'd use several layers:

- A very brief, intense impact flash.
- An expanding ground-level shockwave.
- Massive quantities of dust.
- Large rock fragments flying away from the impact zone.
- Ground deformation and a substantial crater.
- Smaller debris continuing to rain down.
- Strong camera shake that gradually subsides.

The impact shouldn't look like a fire spell.

It should look like the battlefield has been physically crushed.

And the sound should reflect that: an enormous low-frequency impact, stone grinding against stone, and a prolonged environmental rumble.

# **4. The aftermath is too clean**

At 8 seconds, we return to the battlefield.

There are a few rocks scattered around, but the battlefield itself still looks relatively intact.

That doesn't sell the attack.

I'd retain the aftermath shot, but make it much more impressive.

Show the destruction from a wide perspective:

- A large crater.
- Collapsed pillars and ruins.
- Enormous rock formations.
- Dust obscuring parts of the battlefield.
- Residual smoke and falling debris.

No enemy reaction close-ups are necessary.

No unnecessary dialogue.

Just show the consequences of what happened.

Then return to the normal gameplay camera.

# **5. My proposed complete cinematic sequence**

This is how I'd direct the recreation. I'd aim for approximately 13–15 seconds, rather than trying to squeeze everything into the current 10 seconds.

PROPOSED SHOT LIST · TENGAI SHINSEI

**SHOT 01 — Madara's activation**

0:00–0:01.5

Medium shot transitioning into a close-up. Madara performs the compact anime hand seal. Preserve the existing facial expression and eye animation.

No long animation, no raised open palm, no elaborate energy effects.

**SHOT 02 — First meteor reveal**

0:01.5–0:04.5

Begin at enemy level. A huge shadow sweeps across the battlefield. The camera gradually tilts upward, revealing the gigantic first meteor emerging through the clouds.

Track its descent while retaining the enemies and ruins as scale references. It slows dramatically and stops suspended above the battlefield.

**SHOT 03 — Madara's announcement**

0:04.5–0:06.0

Briefly cut to Madara. Keep the facial expression you already have. He calmly delivers his line about the second meteor.

His body remains composed. No strange waving gesture.

[\[Ficha Pronta\] Uchiha Madara](https://images.openai.com/static-rsc-4/xY9X7RG4Lfak6k7zXp-tgFpSR9Af2KMQPfXCYzYq6tQUK3p3-RbUHw2SJaLwuEQVU7Op2T7QCPHFJIGsP9CuRArdnQF9GoU0A2M6zTDBjbmE1KQ0aF7DebcBAByUPtKOCFPPIC3or2qk9TvEv_Qz_0YhOnAxFSl4jGznGfMvhGg?purpose=inline)

**SHOT 04 — Second meteor reveal**

0:06.0–0:08.5

Return to the sky. The camera pans upward from the stationary first meteor, revealing the second one much higher above it.

Hold a composition where both meteors are visible. Then follow the second meteor as it accelerates downwards.

**SHOT 05 — The collision**

0:08.5–0:10.0

The second meteor slams directly into the first. Show the collision and the first meteor being driven downward.

Rock fractures, fragments separate, and both masses descend together. The camera tracks their movement.

**SHOT 06 — Battlefield destruction**

0:10.0–0:12.5

Both meteors crash into the battlefield. A brief flash, enormous shockwave, dust cloud, debris and ground deformation.

Pull back to show the scale of the destruction. Let the dust and environmental rumble settle.

**SHOT 07 — Madara's final composure**

0:12.5–0:14.5

Brief shot of Madara standing calmly. No celebration, no dramatic victory pose.

Transition back to the gameplay camera.

# **6. What should be prioritized?**

I'd rank the necessary improvements like this:

| Priority | Improvement                                                        | Importance |
| -------- | ------------------------------------------------------------------ | ---------- |
| 1        | Correct Madara's hand/body animation                               | Very high  |
| 2        | Rebuild first meteor's reveal and scale                            | Critical   |
| 3        | Give the second meteor its own reveal                              | Critical   |
| 4        | Correct the first-meteor interception and second-meteor collision  | Critical   |
| 5        | Improve meteor geometry and surface detail                         | High       |
| 6        | Improve descent physics, camera tracking and environmental effects | High       |
| 7        | Rebuild the impact and destruction                                 | High       |
| 8        | Improve sound design and aftermath                                 | High       |

One thing I'd explicitly tell the developer: don't spend hours polishing the existing explosion or adding more particles before correcting the camera choreography.

A beautifully detailed meteor won't save a poorly staged reveal.

The scene needs to work as a cinematic sequence first.

# **7. My overall verdict**

I actually like some of the work already done.

Madara's facial animation is worth keeping. The basic concept of using two meteor objects is correct. There is also already an attempt to give the meteors different appearances and to transition back into gameplay.

But I think the current implementation has fallen into the trap of recreating the *effects* of the anime rather than recreating the *scene*.

Those are very different things.

What I want to see is:

**Madara calmly performs his technique. A shadow spreads across the battlefield. The camera tilts upward, revealing an enormous meteor descending from the heavens. It stops. Madara looks at his opponents and casually asks what they'll do about the second one. The camera rises again. Another meteor appears above the first. It descends, collides with it, and drives both into the battlefield. The entire area disappears beneath an enormous cloud of destruction.**

That's Tengai Shinsei.

No unnecessary reactions. No extended hand-sign choreography. No random gestures. No filler shots.

Just Madara, the two meteors, and the destruction.

For the actual anime reference, I'd use [Crunchyroll's Madara vs Shinobi Alliance clip](https://www.youtube.com/watch?v=0UFABm1lgdI\&utm_source=chatgpt.com) and concentrate specifically on the meteor sequence in Episode 322.

**My strongest recommendation:** don't ask the developer to improve the current ultimate incrementally. Give them the shot list above and have them restructure the scene around it, preserving the existing facial animation wherever possible. That is much more likely to get you the result you're imagining.
