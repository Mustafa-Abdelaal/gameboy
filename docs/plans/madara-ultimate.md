# Madara's ultimate, Tengai Shinsei: shot table

> **Replaced on 28 December 2026.** The owner asked for the anime scene itself. The new shots and his pose are in
> `docs/handoffs/2026-12-28-owner-review/README.md`. The table below only says what the game shows today.

The owner's table in `docs/plans/madara-moves.md` ("Ultimate: Tengai Shinsei") is the order. This page sets it beside the
anime and beside what the game shows. Pictures: `inbox/madara/footage/` in the main folder (c2 to c4 anime, c5 the
Storm 3 game). Frames: 60 a second, 0 = the second impact. A cut may lie up to about 12 frames from the owner's frame,
because the smoothed body clip fixes where his arm goes up and comes down.

"Before" is the film of 28 December (`reports/morning/2026-12-28/madara_fluid_ultimate_after.avi`).

| Moment (owner's frames) | What the anime shows | Ours before | Ours now | State |
|---|---|---|---|---|
| -340 to -285: he lifts head and hand, the light darkens | c1: calm, one hand; c3 13:14: him against a grey, heavy sky | splash card, then a half shot under a friendly blue sky | same half shot, hand already up when the splash card leaves; the light is a cold grey under a closed sky | done |
| -285 to -205: one climb, hand, ruins, sky; the rock never fits | c2: only the underside comes in from the top edge, dark cratered lumps with white torn air, tiny soldiers on a thin strip of ground; c3 13:20: the rock fills the top of the picture | a cut to a small, whole ball on a bright blue sky | one unbroken move, no cut: from his half shot round behind him, past his raised hand, over the ruins and up to the rock, which overfills the top of the picture; the enemy tiny below. The whole underside is covered with rows of scales of pale torn air, small at the lowest point and larger up the sides. The scales are neater and sharper than the anime's blurred ones | done |
| -205 to -150: close-up, eyes to the enemies, "...the second one?" | c4 13:44 to 13:53: face in shade, tiny smile, slow creep in | right framing, face too bright; the line comes 1.5 seconds later | head close-up in grey light, no fan, slow creep in; the second line starts here | done |
| -150 to -90: extremely wide, first impact, no cut | c5: white flash, flat white ring racing out, dust wall, stones; c4 14:01: flat grey dust crown that grows from the contact point | fairly near, small red and orange lumps, an orange ring | far camera, no cut; white flash, a wide white ring round the rock that races out of the picture, soft layered grey dust that climbs, a hard shake; no fire | done |
| -90 to -55: shadow first, then the second, bigger rock | c4 13:53 to 13:56: the second comes through a hole in the clouds, the dark top of the first curves up from below | second rock looks smaller than the first, no shadow | a shadow on the field, then the camera tilts up to a second rock that is wider than the picture, over the top of the first | done |
| -55 to -30: Madara as before, hand up | c4 13:44: same calm face | the fan crosses his body | head and raised arm, no fan | done |
| -30 to 60: second impact, orange-white; from 6 very far back | c4 13:58 to 14:00: two dark curves close the last gap of sky; c5: flat ring, pillar of fire, white screen | whole ball, flat red lumps, a short step back, cut away at 42 | two dark curves close the gap, orange-white flash over the whole picture, a pillar of orange fire in brown dust, dark orange sky, a white ring racing out in front of the fire, rocks flying at the camera, a hard shake, long pull back over the field. No white crack on black before it; the far ground stays pinkish | done |
| 60 to 128: dust settles, close-up with orange glow, faint smirk, he lowers his hand | no picture (the anime cuts to the others); the owner's words | clean arena behind him, fan large in the corner | close-up in warm light; behind him black broken rock, smoke, sparks and an orange sky; he lowers the hand, slow pull back above the fan, and a small smile that can be seen in a large picture. The normal arena is back at the next cut | done |

Rock and air: dark grey with white torn air in every shot, no lava, no flames on the rock (c5's burning rock and c7's red
one are not copied). Fire is only in the second explosion.

Wishes the game cannot do yet: the music going out and coming back, a real muffling filter for the first impact, a
reflection in his eyes. They stay open.

Still open after the second run (28 December): a real white crack on black at the second impact; softer, more uneven edges
on the scales; the far ground, which stays pinkish under the orange sky; and his smile, which is small on purpose and hard
to see in a small window.

The shake: the timeline's shake cue only turns the camera (3 degrees at most, half a second), it never moves it, so a
measurement of its place shows nothing. The hard shake of both impacts is therefore in the set itself: `shake()` in
`pipeline/madara/make_tengai_set.py` moves the camera markers `first_*` and `blast_*`.
