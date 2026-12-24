# Weapons: put the hand at a spot, point the blade

Opened when a `FIX` line or [symptoms](symptoms.md) sends you to a recipe of a character who holds a weapon. First choice is always a
real clip. Never guess arm angles for a grip, a sheath or a guard: place the hand by position.

## Words

- **Channel**: one line under `"keys"`, for one body part.
- **Anchor**: a named spot on the body that moves with it. **Offset**: metres from it, `x, y, z`:
  x = the character's left (its right is minus), y = up, z = forward.
- `R_HandPos`, `L_HandPos`: where the fist is. Key `[time, "anchor", x, y, z, "ease"]`.
- `R_Blade`, `L_Blade`: which way the weapon points, grip to tip. Key `[time, x, y, z, "ease"]`.
- `[time, "free"]` as the last key lets the hand go. A recipe starts and ends free by itself.
- `"weapons"`: where each sword is: `[time, "place", metres the blade is slid out of the sheath]`.

| Anchor | Where |
|---|---|
| `chest`, `front` | just before the breastbone; a forearm ahead of the lower chest |
| `head` | just in front of the face |
| `hip_l`, `hip_r` | in front of that hip, where a grip sits |
| `over_r_shoulder`, `over_l_shoulder` | above that shoulder |
| `low_front` | hip height, ahead of the belly |

## Rules

- Read `sword_side` (the hip) and `acting_hand` in `pipeline/<id>/hero.json`. The blocks are for a right-handed
  sword at the left hip (Gintoki: `bokuto` wooden, `katana` steel). Names and places come from
  `pipeline/<id>/weapons.json`. No such file: leave out `"weapons"`.
- Left hand, sword at the right hip: mirror a block. Swap `R_` and `L_`, `hip_l` and `hip_r`,
  `over_r_shoulder` and `over_l_shoulder`, `right_hand` and `left_hand`. Turn the sign of every offset x, blade x,
  and `Spine` and shoulder second and third number. No mirrored block was tested: look at the picture.
- Any other pair (a sword on the back, right hand with the right hip): no block fits. Stop and report.
- Shift a block in time: add the same number to every time in it, weapons too. Two blocks with the same
  channel: join the lists, times going up.
- An arm with `HandPos` has no `UpperArm`, `LowerArm` or `Hand` lines.
- Adjust an offset by 0.05 at a time. Only the two marked (tested) were measured on a model: always look at the
  picture. The recipe checker does not judge strike speed or wind-up when there is a `HandPos`.
- A grip is curl 0.7 to 0.75; on the hit 0.05 to 0.1 more.

## Blocks

**Right hand to the grip of the wooden sword at the left hip (tested)**

```json
{
  "keys": {
    "Spine": [[0.35, 10, 24, 0, "out"], [0.6, 10, 24, 0]],
    "R_Shoulder": [[0.35, 0, 22, 5, "out"], [0.6, 0, 22, 5]],
    "R_curl": [[0.3, 0.7]],
    "R_HandPos": [[0.35, "hip_l", 0.03, -0.045, 0.05, "out"], [0.6, "hip_l", 0.03, -0.045, 0.05]],
    "R_Blade": [[0.35, 0.035, -0.43, -0.9, "out"], [0.6, 0.035, -0.43, -0.9]]
  },
  "weapons": {"bokuto": [[0.0, "hip"], [0.6, "right_hand"]]}
}
```

**Left hand holds the sheath**

```json
{
  "keys": {
    "L_curl": [[0.2, 0.7], [1.0, 0.7]],
    "L_HandPos": [[0.3, "hip_l", 0.0, 0.0, -0.05, "out"], [1.0, "hip_l", 0.0, 0.0, -0.05]]
  },
  "weapons": {"katana": [[0.0, "hip"]]}
}
```

**Draw the katana, from the grip to out in front**

```json
{
  "keys": {
    "Spine": [[0.3, 10, 24, 0, "out"], [0.42, 6, 0, 0, "in"], [0.52, 4, -18, 0, "out"]],
    "R_Shoulder": [[0.3, 0, 22, 5, "out"], [0.52, 0, 0, 5, "out"]],
    "R_curl": [[0.25, 0.7], [0.9, 0.7]],
    "R_HandPos": [[0.3, "hip_l", 0.02, 0.03, 0.06, "out"], [0.42, "front", 0.05, -0.15, -0.1, "in"], [0.52, "front", -0.3, 0.0, -0.1, "out"], [0.9, "front", -0.3, 0.0, -0.1]],
    "R_Blade": [[0.3, 0.035, -0.36, -0.93, "out"], [0.42, 0.9, -0.2, -0.2, "in"], [0.52, -0.3, 0.1, 0.95, "out"], [0.9, -0.3, 0.1, 0.95]]
  },
  "weapons": {"katana": [[0.0, "hip"], [0.3, "hip", 0.07], [0.42, "right_hand"]]}
}
```

**Raise over the right shoulder (wind-up)**

```json
{
  "keys": {
    "Spine": [[0.3, -5, -20, 0, "out"], [0.45, -6, -22, 0]],
    "R_curl": [[0.3, 0.7], [0.45, 0.7]],
    "R_HandPos": [[0.3, "over_r_shoulder", -0.05, 0.02, 0.08, "out"], [0.45, "over_r_shoulder", -0.05, 0.02, 0.08]],
    "R_Blade": [[0.3, -0.1, 0.5, -0.85, "out"], [0.45, -0.1, 0.5, -0.85]]
  },
  "weapons": {"bokuto": [[0.0, "right_hand"]]}
}
```

**Strike down across, to low on the left. Put the block above before it; it lands at 0.57**

```json
{
  "keys": {
    "Spine": [[0.45, -6, -22, 0], [0.57, 20, 24, 0, "in"], [0.9, 20, 24, 0]],
    "R_Shoulder": [[0.45, 0, 0, 5], [0.57, 0, 22, 5, "in"], [0.9, 0, 22, 5]],
    "R_curl": [[0.45, 0.7], [0.9, 0.7]],
    "R_HandPos": [[0.45, "over_r_shoulder", -0.05, 0.02, 0.08], [0.51, "front", -0.1, 0.1, -0.05, "in"], [0.57, "low_front", 0.1, 0.1, -0.05, "out"], [0.9, "low_front", 0.1, 0.1, -0.05]],
    "R_Blade": [[0.45, -0.1, 0.5, -0.85], [0.51, 0.0, 0.6, 0.8, "in"], [0.57, 0.6, -0.4, 0.7, "out"], [0.9, 0.6, -0.4, 0.7]]
  },
  "weapons": {"bokuto": [[0.0, "right_hand"]]}
}
```

**Blade held straight out to the side (tested)**

```json
{
  "keys": {
    "R_curl": [[0.2, 0.7], [0.9, 0.7]],
    "R_HandPos": [[0.3, "chest", -0.3, -0.12, 0.2, "out"], [0.9, "chest", -0.3, -0.12, 0.2]],
    "R_Blade": [[0.3, -1, 0, 0, "out"], [0.9, -1, 0, 0]]
  },
  "weapons": {"katana": [[0.0, "right_hand"]]}
}
```

**Sheathe slowly. In from 0.9 to 1.7; add the sheath block for the left hand**

```json
{
  "keys": {
    "Spine": [[0.3, 4, 0, 0], [0.8, 8, 20, 0, "inout"], [1.8, 8, 20, 0]],
    "R_Shoulder": [[0.3, 0, 0, 5], [0.8, 0, 22, 5, "inout"], [1.8, 0, 22, 5]],
    "R_curl": [[0.3, 0.7], [1.8, 0.7]],
    "R_HandPos": [[0.3, "front", -0.2, -0.1, -0.05, "out"], [0.6, "front", 0.05, -0.15, -0.1], [0.9, "hip_l", 0.02, 0.06, 0.12, "out"], [1.7, "hip_l", 0.02, 0.03, 0.06, "inout"], [1.8, "hip_l", 0.02, 0.03, 0.06]],
    "R_Blade": [[0.3, -0.5, -0.1, 0.85, "out"], [0.6, 0.9, -0.2, -0.2], [0.9, 0.035, -0.36, -0.93, "out"], [1.8, 0.035, -0.36, -0.93]]
  },
  "weapons": {"katana": [[0.0, "right_hand"], [0.9, "hip", 0.07], [1.7, "hip"]]}
}
```

## Where the swords are

| State | Block |
|---|---|
| both at the hip | `"weapons": {"bokuto": [[0.0, "hip"]], "katana": [[0.0, "hip"]]}` |
| blade showing a little | `"katana": [[0.0, "hip", 0.04]]` |
| steel sword drawn | `"weapons": {"bokuto": [[0.0, "hip"]], "katana": [[0.0, "right_hand"]]}` |
| both drawn | `"weapons": {"bokuto": [[0.0, "left_hand"]], "katana": [[0.0, "right_hand"]]}` |

A change of place is instant: do it when the fist is on the grip.

## Traps

| You see | Do |
|---|---|
| arm cuts through the body | offset outward (right hand x minus) or z +0.05 |
| hand cannot reach across, "out of reach" | turn `Spine` y and that `Shoulder` y toward the target, as in the first block |
| "wrist clamped" | point the blade less along the forearm |
| blade swings the wrong way round | a `Blade` key in the middle |
| two blades pass through each other | another y or z for one hand |
| fingers do not wrap round the grip | a limit of the model: report it |
