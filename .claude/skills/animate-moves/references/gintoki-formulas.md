# Gintoki: four moves that already work

Opened when `STOP find` says so. Each passed the checks and was looked at on 2026-12-23. Copy the JSON into the join file
as it is, then change one number at a time. The form wins over a formula: use one only for clip names and
seconds, not its `hold` values or speed 1.6 (older than today's rules). If the owner says "it looks
frozen", replace a `hold` with a slow part, see [joining](joining.md) (untested here).

## Lazy idle. Looks good

Relaxed stand, one lazy hand up to his face and brow, back down. The breathing is faint and the
arms hang a little away from the body.

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 3.0},
  {"clip": "imported/HSR_Idle_HeadScratch", "from": 0.6, "to": 4.8, "blend": 0.5},
  {"clip": "imported/Mix_Idle", "from": 6.0, "to": 8.33, "blend": 0.6}
], "loop": true}
```

## One-handed wooden sword hit (basic). Good

Crouch, stick raised high overhead, a big chop down into a deep lunge held about 0.5 s, back to the
idle (2.6 s). Passed with no problems. Weak point: after the hold he goes straight back to the idle
with no rise of its own.

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 0.1, "swap": true},
  {"clip": "imported/HSR_Phainon_Basic", "to": 0.3, "speed": 0.5, "hold": 0.1, "blend": 0.12, "swap": true},
  {"clip": "imported/HSR_Phainon_Basic", "from": 0.3, "to": 0.65, "speed": 1.2, "hold": 0.45, "blend": 0.3, "swap": true},
  {"clip": "imported/Mix_Idle", "to": 0.5, "blend": 0.4}
]}
```

## Quick-draw and pass (light). Weak, improve before using

A side-on stance with both hands on the hilt for about 0.7 s, a step into a very deep lunge held
for about 0.8 s, a short rise, a sheathe, back to the idle (3.5 s). The held lunge looks good.
Weak points: the stance is not a low crouch, the draw cut itself is hardly visible (the blade is a
thin line and his arms cover it in front view), and the sheathe is hurried. He also turns his back
in the stance and his arm crosses his face during the draw.

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 0.1, "swap": true},
  {"clip": "imported/HSR_Draw_Stand", "from": 0.6, "to": 0.9, "hold": 0.4, "blend": 0.3, "swap": true},
  {"clip": "imported/HSR_Follow_LongLunge", "from": 1.2, "to": 1.7, "hold": 0.35, "blend": 0.06},
  {"clip": "imported/HSR_Follow_LungeToStand", "from": 1.0, "to": 1.6, "speed": 1.6, "blend": 0.1},
  {"clip": "imported/Mix_Sheathe", "from": 0.9, "to": 1.4, "speed": 1.6, "blend": 0.25, "swap": true},
  {"clip": "imported/Mix_Idle", "to": 0.3, "blend": 0.3}
]}
```

## Two-sword string (heavy). Good, the best of the set

Swings, low crouch, leap with the swords crossed overhead, tumble, deep lunge, back to the idle.
The big X cut reads more as a crossed wind-up and a lunge than as a clear X. The rise from the
lunge to the idle is quick.

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 0.1, "swap": true},
  {"clip": "imported/HSR_TwoSword_String", "to": 1.5, "speed": 1.3, "blend": 0.2, "swap": true},
  {"clip": "imported/HSR_Two_CrossCut", "from": 0.1, "to": 1.6, "speed": 1.2, "hold": 0.25, "blend": 0.18, "swap": true},
  {"clip": "imported/Mix_Idle", "to": 0.5, "blend": 0.4}
]}
```

## Near misses (look better in one place, but failed a check, so not formulas)

- **Lower quick-draw stance:** in the light formula, replace the `HSR_Draw_Stand` part with
  `{"clip": "imported/HSR_Saber_LowReady", "from": 0.1, "to": 0.15, "hold": 0.8, "blend": 0.22, "swap": true}`,
  give the first idle part `"blend": 0.25`, and use follow-through `"hold": 0.5`. The crouch is
  far better, but the left hand turns 61 degrees in one frame going into it (limit 60).
- **Spread-swords finisher:** in the heavy formula, replace the `HSR_Two_CrossCut` part with
  `{"clip": "imported/HSR_Archer_Basic", "from": 0.3, "to": 1.35, "hold": 0.3, "blend": 0.3, "swap": true}`.
  The held wide pose facing us is the best finisher seen, but the right elbow bends backwards in
  the join from the string (17 to 18 degrees).
- `HSR_March_Enhanced` from 0 to 1.45 (speed 1.1, hold 0.3) in the same place **passes**: overhead
  wind-up, knee, held deep lunge. Not clearly better than the current cross cut, so not swapped in.

