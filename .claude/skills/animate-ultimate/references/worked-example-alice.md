# Worked example: Alice's "Storybook Rewrite"

The finished card is `pipeline/alice/forms/Alice_Ultimate_StorybookRewrite.form.md`. Read it next to
[card](card.md). It comes from the owner's text in `pipeline/alice/moves-owner.md`. His frames: 30 a
second, hit at 123, end at 186. Card frame = (his - 123) x 2 gives -246 to 126, 6.2 s. He then found her other moves too fast to
follow, so the parts with something new were stretched: -336 to 136, 7.9 s.

## From his words to rows

| His words | Rows |
|---|---|
| "tight close-up ... delighted, slightly unhinged smile" | `S \| -336>-256 \| cut \| FACE@160 \| still, size=6.5 height=0.02 look_height=0.02`, and F `wide_smile` |
| "arena lighting dims to deep obsidian" | `W \| -336>72 \| stage dark` |
| "gold-trimmed grimoire and halo behind her head" | P `grimoire_grand`, place `behind_hero` |
| "sweeps backward and upward into a crane shot as she lifts off" | two S rows, `CRANE@130` near her for the snap, then `CRANE@85` from higher up; G rows with her height 0 to 3.2 |
| "snaps her fingers on frame 52" | stretched to -208: the A row (hand up 32 frames before) `cast`, the V row `shock_floor`, the N row of the snap |
| "battlefield folds into a pop-up storybook" | `W \| -208>72 \| set storybook \| unfold -208>-168, idle -168>-30, ...` |
| "low hero shot past the enemies" | `PAST_ENEMIES@167`, G row: 7 m forward, 3.4 m high; hero left, enemies `right, bottom, silhouette` |
| "wax seal between her palms, presses at 108" | P `seal`: `appear` and `grow` in `between_hands`, then `fly high_arc` at -54, `hover above_enemies`, `fly straight` -24>0 |
| "slow motion 110 to 122" | `T \| -30>-2 \| 0.2` |
| "white-and-gold flash" | the word `flash` in the C row |
| "arena snaps back at 157" | the `stage dark` and set rows end at 72 |
| "touches down on her toes" | A `land` 110>116, G height 0 at 110 |

## What was learned

- The seal was 1.4 m in her hands and hid her. Now it is 0.2 to 0.3 m there, at her waist, and grows to 4.5 m after it has flown over the enemies.
- She was a speck in the low shot. The camera was not wrong: her path was. 4.5 m before the enemies she fills half the picture.
- An orange light on her stained her skin. Now a white lamp lights her and only the edge line round her is warm.
- The first card gave each new thing half a second or less: pretty in slow motion, not seen at normal speed. See "Time to see" in [speed](speed.md).
- The seal fell past the low camera: huge, red and half outside. The fall now has its own wide shot, which stays through the shatter.
- Black smoke at the hit hid the shatter. It now starts 40 frames later, small and pale.
- Her body is a real floating clip with two hand gestures laid over it: [floating](floating.md).
- She lands inside the last shot, not before it: otherwise she just stands there when the camera comes back.
- Two X rows (shot length, moving shots) carry his wish for one long sweep without a cut.
- Everything the card needed and the game lacked was built first by a stronger model: the two sets and two props.
  Pictures of them alone: `docs/art/ult/`.
