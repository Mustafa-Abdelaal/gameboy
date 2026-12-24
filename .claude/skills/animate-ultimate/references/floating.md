# A hero who floats

Opened by step 2. A standing pose lifted into the air looks like a doll on a string. A floating body has: legs
together or one knee bent, toes pointing down, a slow drift, hair and cloth moving all the time.

**The way that worked (Alice):** take a real floating clip of Star Rail as the whole body and lay a hand gesture over
it. The clip brings legs, back, hair and cloth; the gesture only moves the arms.

1. Fetch the floating clip: `tools/anim/move.sh <id> bring Shared_flame_reaver_Ani_Skill08`. It hangs in the air with one
   knee bent and streaming cloth. Others: `tools/anim/move.sh <id> find "float hover air cast"`.
2. Make the hand gesture as a recipe (animate-moves, gesture library).
3. In the join file (the list of clip parts, animate-moves `references/joining.md`) use the floating clip for every
   part in the air and add the gesture with `"arms"`. Example:
   `pipeline/alice/recipes/Alice_Ultimate_StorybookRewrite.move.json`.
4. A long wait in the air: `"hold"` with `"drift": true`. Don't play a part slower than 0.85: it reads as slow motion and `try` refuses it.
5. Hands higher than the chin hide the face from the front: `try` says so. Lower the upper arms.

The clip stays at floor height. The `G` rows of the card lift her: `wire` does that.
The landing: toes first, 6 frames, then at least 20 frames to settle.
