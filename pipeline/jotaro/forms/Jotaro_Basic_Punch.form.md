# Jotaro, basic: Jotaro's Punch

Frames are 60 a second and frame 0 is the hit. About 3 seconds. Jotaro hits by himself; Star Platinum is not seen.
Source: the owner's design, section 2, with the lengths of section 7.
Replaces `Jotaro_Basic_StarPlatinum` (a plan Claude made up, in which the stand punched).

**In plain words:** one calm man walks into range and hits once, hard, without a word.

**Where the design is silent, or our game wins**
- The design starts at -48 and doesn't say how he crosses the 11.5 metres to the enemy. He runs in first (-140 to -48). He doesn't vanish: the design forbids a visible teleport from idle.
- The way back: the design has him back at idle calmly by +25 but not how he gets home. Our basics must end 36 frames after the hit, too short to walk 10 metres, so he blinks home (16 to 20) like Gintoki and Mydei. This is the one place that goes against "no teleport".
- The design only says "the punching arm". The form uses the right one, his acting hand in `hero.json`, with the left foot in front.
- The design spreads the push into the punch over 24 frames. Here the fist waits, wound up, and the blow itself takes 8, or it would look slow.
- Clips, looked at on him: `Stock_Hook_Punch` has the big wind-up, but its blow swings wide like a hook, so the blow and the held arm come from `ual1/Punch_Cross`, a truly straight right.

**Body:** works on the Part 4 and the Part 3 model. Only "long coat and cap" is named, never a colour.
**Voice:** none, no ORA. **Sound:** `jotaro_punch_1` and `jotaro_arm_move`, from the game Heritage for the Future.

```form
MOVE: Jotaro_Basic_Punch
HERO: jotaro (bare hands, long coat, cap; Star Platinum is not seen in this move)
KIND: basic
TARGET: one enemy
SENTENCE: Jotaro runs in, plants himself before the enemy, draws his right fist back, and drives one straight punch into its chest; then he stands in his place as if nothing had happened.
FEEL: calm, stern, then one hard punch
REFERENCE: Jotaro's own fist fighting in Stardust Crusaders, before he leans on his stand; the owner's design, section 2
MUST_READ_AS: the man himself hits, no stand; the right fist is drawn back and waits; one straight punch with the shoulder behind it
MUST_NOT: Star Platinum; a second punch; a hook or an uppercut; a shout; a victory pose
WEAPON: none
COLOUR: white with a dark outline, only on the punch
A | -140>-134 | ready  | none   | none    | upright | none   | planted | ease  | stands a little turned, shoulders loose, head slightly lowered, eyes on the enemy; both hands hang loose |
A | -134>-60  | run    | body   | forward | upright | slight | run     | even  | an even run, no hurry in the face, eyes on the enemy; arms swing loose | Shared_hsr_male_FastRun
A | -60>-48   | step   | L_foot | forward | bent    | slight | step_L  | ease  | the last stride stops him before the enemy, left foot in front; both hands hang loose | stock/Stock_Hook_Punch 0.25-0.45
A | -48>-33   | gather | R_hand | back    | bent    | slight | planted | build | weight goes to the rear foot, right shoulder and elbow go back, fist beside his ribs; left hand stays close in front of his chest | stock/Stock_Hook_Punch 0.45-0.70
A | -33>-7    | wait   | R_hand | none    | bent    | slight | planted | drift | holds the drawn-back right fist, head low, eyes locked on the enemy; left hand stays close in front of his chest | stock/Stock_Hook_Punch 0.70-0.77
A | -7>1      | strike | R_hand | forward | bent    | lean   | step_L  | burst | pushes off the rear foot, left foot a short step forward, hips then shoulder, the right arm goes straight out and a little down, at a crouched enemy's head and a tall one's chest; left hand stays close to his chest | ual1/Punch_Cross 0.10-0.27
A | 1>16      | hold   | R_hand | none    | bent    | lean   | planted | drift | the arm stays straight for a moment, body quite still; left hand loose by his side | ual1/Punch_Cross 0.27-0.50
A | 16>20     | vanish | body   | back    | upright | none   | hidden  | even  | not seen |
A | 20>36     | ready  | none   | none    | upright | none   | planted | ease  | stands in his place, coat settles, both hands hang loose; no gesture |
E | -140>-78 | stand   | in its idle
E | -78>-48  | notice  | sees him come, weight goes back
E | -48>0    | brace   | sees the fist go back, guard comes up, leans away
E | 0>16     | skid    | a small stagger: the chest gives, pushed back a little on both feet, not thrown
E | 16>36    | recover | straightens, back in its place
C | 0 | R_hand | chest | hit | 0.00 | L2 | 6 | white burst with a dark outline, 0.6 m, a brief white light | jotaro_punch_1, one deep dry punch, no swing sound
G | -140 | 0.0  | 11.5 | 0.0 | 0.0
G | -134 | 0.0  | 11.5 | 0.0 | 0.0
G | -60  | 9.3  | 11.5 | 0.0 | 0.0
G | -48  | 10.0 | 11.5 | 0.0 | 0.0
G | -7   | 10.0 | 11.5 | 0.0 | 0.0
G | 1    | 10.38 | 11.5 | 0.0 | 0.0
G | 16   | 10.38 | 11.88 | 0.0 | 0.0
G | 20   | 0.0  | 11.75 | 0.0 | 0.0
G | 36   | 0.0  | 11.5 | 0.0 | 0.0
F | -140>-48 | neutral | target | slightly lowered
F | -48>16   | focused | target | chin down, stern, eyes under the cap
F | 16>36    | neutral | target | slightly lowered
V | 0>7      | ink_burst ink S | CORE | target's chest | 0.6 m, white with a dark outline, a short white light
M | -134>-7  | target  | follow | goes in with him, stops with him, no cut | Jotaro and the enemy from head to knees
M | 16>36    | neutral | return | smooth | battle view
N | -48 | jotaro_arm_move | the coat sleeve as the fist goes back, quiet
N | -7 | jotaro_arm_move | the sleeve and fist cut the air, quiet
D | -134>-48 | coat | trails the run, then hangs
D | 0>20     | coat | one swing forward with the hips, then settles
```
