# Jotaro's basic, "Jotaro's Punch": shot table

**The chain in one line:** he runs in with an even stride, his left foot plants and the coat swings past him, he pulls the right fist
back and *waits*, the enemy sees it and leans away, hips then shoulder drive one straight right into its chest, everything stops for a
blink, the enemy's chest gives and it slides back a little on its feet while his arm stays out, and he stands at home again as if nothing happened.

**Is it hard for him? No.** A calm man who knows one punch is enough. No shaking, no recoil, no shout, no pose. The weight is the waiting fist,
the hips and shoulder behind it, the short freeze, the camera and the enemy.

Design: `docs/handoffs/2026-12-26-owner-review/jotaro-output.md` section 2. Form: `pipeline/jotaro/forms/Jotaro_Basic_Punch.form.md`.
One shot, no cut (the design forbids cuts). Seconds from the hit; "pic" = one picture at 60 a second.

| Time | Body | Camera | Effect and light | Two of three | Enemy | Sound |
|---|---|---|---|---|---|---|
| -2.33 to -0.80 run in | even run, arms loose, last stride lands on the left foot | glides to his side, then runs along | none | body + camera | idle; sees him at -1.30 | steps |
| -0.80 to -0.55 draw back | weight on the rear foot, right shoulder and elbow back, other arm close to the body | goes on closing in, slowly | none; the coat swings on past him and falls back | body + camera | guard up | sleeve, quiet |
| -0.55 to -0.12 **the held fist** | still, wound up, eyes on the enemy | last bit of the push, then stops | none (the design forbids particles here) | camera + coat; the held picture is the reason of the move: it says "now" | leans away | nothing |
| -0.12 to 0 the blow | rear foot pushes, short step, hip, shoulder, arm, in that order | shifts sideways a little with the fist | none | body + camera | braced | sleeve cuts the air |
| 0 the hit | arm straight, shoulder behind it | 2-pic shake | white star 0.6 m, dark outline; white light on both, 5 pics | all three | freeze 3 pics, then the chest gives at once | one deep punch |
| 0.02 to 0.27 **the arm stays out** | still | still | gone after 0.15 | enemy moves instead of him | small slide back on both feet, not thrown | its tail |
| 0.27 to 0.33 | blinks home | eases back | none | camera | sways | none |
| 0.33 to 0.60 | stands as in idle, coat settles, no gesture | battle view | none | coat + camera | upright again at 0.60 | none |

**Weight chain:** load -0.80 to -0.12, release -0.12, answer at once: coat and camera, contact 0 (freeze, 2-pic shake), enemy from 0.03,
light on both 0 to 0.08, aftermath: the slide until 0.27. No dust, no ring, no crater: the design asks for a plain physical punch.

## What the references show

| Sheet | What we take |
|---|---|
| `b1` anime, a single punch (2:28 to 2:33) | side view, arm fully out and level with the shoulder, head up and calm, **held** for seconds, the other arm hangs low, elbow bent |
| `b2` anime, a punch as time resumes (1:59.75 to 2:00.75) | from the side: fists drawn in close to the body, then the arm is suddenly out; no picture in between. The body hardly leans |
| `b3` game All-Star, single punch (0:48.75 to 0:51) | the burst is a hard-edged star with spikes and one thin ring, gone in half a second; the picture freezes on it. Jotaro himself stands upright before and after |

All three show the stand punching, because no still of Jotaro's own fist was collected. The timing, the level arm and the calm afterwards are what counts.

## What was built in run 1 (29 December)

- In the film the hit shows at 2.35 s; he is back in his place at 2.7 s and in his idle at 2.93 s. The arm stays straight about 0.3 s after the hit.
- The freeze is 2 timeline frames (0.07 s). The shake is only the camera's knock. There are no step sounds: he has none.
- The body is two clips joined on the held pose, with three small recipes on top: `Arms_HangLoose` (landing), `Arms_LeftAtChest` (the rest) and
  `Jotaro_Basic_Punch_weight` (hips and trunk).
- The burst sits on the enemy's chest point, 0.22 m higher, so it touches both the fist and a crouched enemy.

## What changed in run 2 (29 December)

- **The hit:** the enemy's body gives first (0.03 s: he drops out of his lean and is 0.2 m back), then the picture freezes on that for 0.1 s, then he slides on and
  stops. In run 1 the freeze came first and held an enemy who had not been hit yet. He slides about as far as in run 1 (0.9 m).
- **The blow:** hips and shoulders wind back about 15 degrees further, slowly, so the wait is not a still picture, and turn about 30 degrees further through (`Jotaro_Basic_Punch_weight`). His hips also drop 3 cm more.
- **The arm:** straight, 25 to 35 degrees downward (`Arms_StraightRight`). It meets a crouched enemy (`aml_minion02`) at the head and chest and a tall one (`hollow_sentinel`) at the chest.
- **The distance:** he waits 0.3 m further away (1.5 m) and his last step is 0.38 m instead of 0.3 m, so no sword crosses his hip while he waits.
- **The run:** the same clip, but his trunk leans about 20 degrees instead of 40 and his arms hang low instead of pumping. His hips catch the stop.
- The camera's knock on the hit is 1.6 times as strong and gone in 0.1 s (`amount` on the `shake` cue). In run 1 nobody could see it: 3 pixels.
- The burst sits 0.1 m above the enemy's chest point (0.22 m in run 1), because the fist is lower.
