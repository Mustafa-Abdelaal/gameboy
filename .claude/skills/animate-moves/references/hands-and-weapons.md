# Hands and weapons: put the hand at a spot, point the blade

Use this whenever a hand has to be at a particular place (a sword grip, a sheath, the clothes,
a guard). Do not guess arm angles for that. Full format: `docs/pipeline/authoring-animations.md`,
"Placing the hands".

## Words (once)

- **Channel**: one line under `"keys"`, for one body part.
- **Anchor**: a named spot on the body. It moves when the body moves.
- **Offset**: metres away from the anchor, as `x, y, z`: x = the character's left (its **right is
  minus**), y = up, z = forward.
- `R_HandPos`, `L_HandPos`: where the fist is. Key `[time, "anchor", x, y, z, "ease"]`.
- `R_Blade`, `L_Blade`: which way the weapon points, grip to tip. Key `[time, x, y, z, "ease"]`.
- `"free"` instead of numbers (`[time, "free"]`): from this time, stop placing the hand. The arm goes
  back to what its `UpperArm` / `LowerArm` lines say; with no such lines it hangs at the side as in the
  standing pose. Use it as the last key to let go. Every recipe starts and ends "free" by itself.
- **Weapons block**: the `"weapons"` part of a recipe. It says where each sword is:
  `[time, "place", metres the blade is slid out of the sheath]`.

## Anchors

| Anchor | Where (at offset 0) | Moves with |
|---|---|---|
| `chest` | just in front of the breastbone | chest |
| `front` | a forearm ahead of the lower chest | chest |
| `head` | just in front of the face | head |
| `hip_l` | in front of the left hip, where a sword grip sits | hips |
| `hip_r` | the same on the right | hips |
| `over_r_shoulder` | above the right shoulder | chest |
| `over_l_shoulder` | above the left shoulder | chest |
| `low_front` | hip height, ahead of the belly | hips |

## How to use the blocks

- Written for a right-handed sword worn at the left hip (Gintoki: `bokuto` wooden sword,
  `katana` real sword). Sword names and places come from `pipeline/<id>/weapons.json`.
  No such file: the character has no movable swords, so leave out `"weapons"`.
- Copy the lines under `"keys"` into your recipe's `"keys"`. To move a block in time, add the
  same number to every time in it, weapons block too.
- Two blocks use the same channel: join the lists, times going up, one key per time.
- For an arm with `HandPos`, delete that arm's `UpperArm`, `LowerArm` and `Hand` lines.
- To adjust, change an offset by 0.05 at a time.
- Only blocks 1 and 7 were measured on a built model. The others pass the linter and are within
  arm's reach, but are starting points: **always look at the strip**.
- The linter does not check the weapons block, and skips strike speed and wind-up checks when a
  recipe has `HandPos`. Judge those in the strip.

## Blocks

### 1. Right hand to the wooden sword's grip at the left hip (tested)

The hand arrives at 0.35 and the sword is in the hand from 0.6.

```json
{
  "keys": {
    "Spine": [[0.35, 10, 24, 0, "out"], [0.6, 10, 24, 0]],
    "R_Shoulder": [[0.35, 0, 22, 5, "out"], [0.6, 0, 22, 5]],
    "R_curl": [[0.3, 1.0]],
    "R_HandPos": [[0.35, "hip_l", 0.03, -0.045, 0.05, "out"], [0.6, "hip_l", 0.03, -0.045, 0.05]],
    "R_Blade": [[0.35, 0.035, -0.43, -0.9, "out"], [0.6, 0.035, -0.43, -0.9]]
  },
  "weapons": {"bokuto": [[0.0, "hip"], [0.6, "right_hand"]]}
}
```

### 2. Left hand holds the sheath at the left hip

```json
{
  "keys": {
    "L_curl": [[0.2, 1.0], [1.0, 1.0]],
    "L_HandPos": [[0.3, "hip_l", 0.0, 0.0, -0.05, "out"], [1.0, "hip_l", 0.0, 0.0, -0.05]]
  },
  "weapons": {"katana": [[0.0, "hip"]]}
}
```

### 3. Thumb pushes the guard, right hand waits over the grip

Use with block 2. A little blade shows from 0.6.

```json
{
  "keys": {
    "Spine": [[0.35, 10, 20, 0, "out"], [1.2, 10, 20, 0]],
    "R_Shoulder": [[0.35, 0, 22, 5, "out"], [1.2, 0, 22, 5]],
    "R_curl": [[0.35, 0.4], [1.2, 0.4]],
    "R_HandPos": [[0.4, "hip_l", 0.0, 0.08, 0.08, "out"], [1.2, "hip_l", 0.0, 0.08, 0.08]]
  },
  "weapons": {"katana": [[0.0, "hip"], [0.45, "hip"], [0.6, "hip", 0.04]]}
}
```

### 4. Draw the katana (from the grip to out in front)

```json
{
  "keys": {
    "Spine": [[0.3, 10, 24, 0, "out"], [0.42, 6, 0, 0, "in"], [0.52, 4, -18, 0, "out"]],
    "R_Shoulder": [[0.3, 0, 22, 5, "out"], [0.52, 0, 0, 5, "out"]],
    "R_curl": [[0.25, 1.0], [0.9, 1.0]],
    "R_HandPos": [[0.3, "hip_l", 0.02, 0.03, 0.06, "out"], [0.42, "front", 0.05, -0.15, -0.1, "in"], [0.52, "front", -0.3, 0.0, -0.1, "out"], [0.9, "front", -0.3, 0.0, -0.1]],
    "R_Blade": [[0.3, 0.035, -0.36, -0.93, "out"], [0.42, 0.9, -0.2, -0.2, "in"], [0.52, -0.3, 0.1, 0.95, "out"], [0.9, -0.3, 0.1, 0.95]]
  },
  "weapons": {"katana": [[0.0, "hip"], [0.3, "hip", 0.07], [0.42, "right_hand"]]}
}
```

### 5. Raise over the right shoulder (wind-up)

```json
{
  "keys": {
    "Spine": [[0.3, -5, -20, 0, "out"], [0.45, -6, -22, 0]],
    "R_curl": [[0.3, 1.0], [0.45, 1.0]],
    "R_HandPos": [[0.3, "over_r_shoulder", -0.05, 0.02, 0.08, "out"], [0.45, "over_r_shoulder", -0.05, 0.02, 0.08]],
    "R_Blade": [[0.3, -0.1, 0.5, -0.85, "out"], [0.45, -0.1, 0.5, -0.85]]
  },
  "weapons": {"bokuto": [[0.0, "right_hand"]]}
}
```

### 6. Strike down across, to low on the left

Put block 5 before it. The strike lands at 0.57 and holds.

```json
{
  "keys": {
    "Spine": [[0.45, -6, -22, 0], [0.57, 20, 24, 0, "in"], [0.9, 20, 24, 0]],
    "R_Shoulder": [[0.45, 0, 0, 5], [0.57, 0, 22, 5, "in"], [0.9, 0, 22, 5]],
    "R_curl": [[0.45, 1.0], [0.9, 1.0]],
    "R_HandPos": [[0.45, "over_r_shoulder", -0.05, 0.02, 0.08], [0.51, "front", -0.1, 0.1, -0.05, "in"], [0.57, "low_front", 0.1, 0.1, -0.05, "out"], [0.9, "low_front", 0.1, 0.1, -0.05]],
    "R_Blade": [[0.45, -0.1, 0.5, -0.85], [0.51, 0.0, 0.6, 0.8, "in"], [0.57, 0.6, -0.4, 0.7, "out"], [0.9, 0.6, -0.4, 0.7]]
  },
  "weapons": {"bokuto": [[0.0, "right_hand"]]}
}
```

### 7. Blade held straight out to the side (tested)

```json
{
  "keys": {
    "R_curl": [[0.2, 1.0], [0.9, 1.0]],
    "R_HandPos": [[0.3, "chest", -0.3, -0.12, 0.2, "out"], [0.9, "chest", -0.3, -0.12, 0.2]],
    "R_Blade": [[0.3, -1, 0, 0, "out"], [0.9, -1, 0, 0]]
  },
  "weapons": {"katana": [[0.0, "right_hand"]]}
}
```

### 8. Sheathe the katana slowly

The blade goes in from 0.9 to 1.7; the click is at 1.7. Use block 2 for the left hand.

```json
{
  "keys": {
    "Spine": [[0.3, 4, 0, 0], [0.8, 8, 20, 0, "inout"], [1.8, 8, 20, 0]],
    "R_Shoulder": [[0.3, 0, 0, 5], [0.8, 0, 22, 5, "inout"], [1.8, 0, 22, 5]],
    "R_curl": [[0.3, 1.0], [1.8, 1.0]],
    "R_HandPos": [[0.3, "front", -0.2, -0.1, -0.05, "out"], [0.6, "front", 0.05, -0.15, -0.1], [0.9, "hip_l", 0.02, 0.06, 0.12, "out"], [1.7, "hip_l", 0.02, 0.03, 0.06, "inout"], [1.8, "hip_l", 0.02, 0.03, 0.06]],
    "R_Blade": [[0.3, -0.5, -0.1, 0.85, "out"], [0.6, 0.9, -0.2, -0.2], [0.9, 0.035, -0.36, -0.93, "out"], [1.8, 0.035, -0.36, -0.93]]
  },
  "weapons": {"katana": [[0.0, "right_hand"], [0.9, "hip", 0.07], [1.7, "hip"]]}
}
```

### 9. Left hand resting inside the kimono (idle)

Use in a 3 second looping recipe: the first key is at 0 and the last at the length, the same.

```json
{
  "keys": {
    "L_curl": [[0.0, 0.3], [3.0, 0.3]],
    "L_HandPos": [[0.0, "chest", 0.05, -0.1, -0.05], [3.0, "chest", 0.05, -0.1, -0.05]]
  },
  "weapons": {"bokuto": [[0.0, "hip"]], "katana": [[0.0, "hip"]]}
}
```

### 10. Two swords crossed low

```json
{
  "keys": {
    "Spine": [[0.3, 14, 0, 0, "out"], [0.8, 14, 0, 0]],
    "R_curl": [[0.3, 1.0], [0.8, 1.0]],
    "L_curl": [[0.3, 1.0], [0.8, 1.0]],
    "R_HandPos": [[0.3, "low_front", -0.1, 0.08, -0.08, "out"], [0.8, "low_front", -0.1, 0.08, -0.08]],
    "L_HandPos": [[0.3, "low_front", 0.1, 0.08, -0.02, "out"], [0.8, "low_front", 0.1, 0.08, -0.02]],
    "R_Blade": [[0.3, 0.6, -0.4, 0.7, "out"], [0.8, 0.6, -0.4, 0.7]],
    "L_Blade": [[0.3, -0.6, -0.4, 0.7, "out"], [0.8, -0.6, -0.4, 0.7]]
  },
  "weapons": {"bokuto": [[0.0, "left_hand"]], "katana": [[0.0, "right_hand"]]}
}
```

### 11. X cut: both raised, both cut down and across

```json
{
  "keys": {
    "Spine": [[0.3, -8, 0, 0, "out"], [0.45, -10, 0, 0], [0.57, 24, 0, 0, "in"], [1.1, 24, 0, 0]],
    "R_curl": [[0.3, 1.0], [1.1, 1.0]],
    "L_curl": [[0.3, 1.0], [1.1, 1.0]],
    "R_HandPos": [[0.3, "over_r_shoulder", -0.08, 0.02, 0.05, "out"], [0.45, "over_r_shoulder", -0.08, 0.02, 0.05], [0.51, "front", -0.1, 0.1, -0.1, "in"], [0.57, "low_front", 0.05, 0.08, 0.0, "out"], [1.1, "low_front", 0.05, 0.08, 0.0]],
    "L_HandPos": [[0.3, "over_l_shoulder", 0.08, 0.02, 0.05, "out"], [0.45, "over_l_shoulder", 0.08, 0.02, 0.05], [0.51, "front", 0.1, 0.1, -0.1, "in"], [0.57, "low_front", -0.05, 0.18, -0.1, "out"], [1.1, "low_front", -0.05, 0.18, -0.1]],
    "R_Blade": [[0.3, -0.2, 0.7, -0.7, "out"], [0.45, -0.2, 0.7, -0.7], [0.51, 0.0, 0.7, 0.7, "in"], [0.57, 0.6, -0.5, 0.6, "out"], [1.1, 0.6, -0.5, 0.6]],
    "L_Blade": [[0.3, 0.2, 0.7, -0.7, "out"], [0.45, 0.2, 0.7, -0.7], [0.51, 0.0, 0.7, 0.7, "in"], [0.57, -0.6, -0.5, 0.6, "out"], [1.1, -0.6, -0.5, 0.6]]
  },
  "weapons": {"bokuto": [[0.0, "left_hand"]], "katana": [[0.0, "right_hand"]]}
}
```

## Weapons block for each sword state

| State | Block |
|---|---|
| both at the hip | `"weapons": {"bokuto": [[0.0, "hip"]], "katana": [[0.0, "hip"]]}` |
| wooden sword drawn | `"weapons": {"bokuto": [[0.0, "right_hand"]], "katana": [[0.0, "hip"]]}` |
| guard pushed, blade showing a little | `"weapons": {"bokuto": [[0.0, "hip"]], "katana": [[0.0, "hip", 0.04]]}` |
| katana drawn | `"weapons": {"bokuto": [[0.0, "hip"]], "katana": [[0.0, "right_hand"]]}` |
| both drawn | `"weapons": {"bokuto": [[0.0, "left_hand"]], "katana": [[0.0, "right_hand"]]}` |
| neither shown | `"weapons": {"bokuto": [[0.0, "none"]], "katana": [[0.0, "none"]]}` |

A change of place is instant, so change it when the hand is on the grip. The slide only works at
`hip`; the sheath always stays there. Curl any hand that holds a sword to 1.0. After changing a
weapons block, build that clip again.

## Look at the strip: known traps

| Trap | What to do |
|---|---|
| Fingers do not visibly wrap round the grip | known limit of the model; leave it, note it in the report |
| A hand-placed arm cuts through the body (nothing pushes it out for you) | move the offset outward or forward (`z` +0.05; right hand `x` minus, left `x` plus) |
| A hand cannot reach across the body, or the arm cuts the chest doing it | turn `Spine` (y) and that `Shoulder` (y) toward the target, as in block 1 |
| Build says `wrist clamped` | move the hand, or point the blade less along the forearm |
| Build says `out of reach` | move the target closer, or turn `Spine` toward it |
| Blade swings the wrong way round | add a `Blade` key in the middle |
| Sword jumps when it changes hand or hip | change place only while the fist is on the grip, with `Blade` matching the sword's `tip` in `weapons.json` |
| Two blades or arms pass through each other | give one hand a different `y` or `z` |
