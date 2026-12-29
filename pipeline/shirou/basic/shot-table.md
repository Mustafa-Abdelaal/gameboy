# Shirou's basic: one swing with a pipe, in two versions

Plain pipe before "Trace On", the same swing with the reinforced pipe after it. Written before building.
Sources: the owner's design (`docs/handoffs/2026-12-26-owner-review/shirou-output-2.md`), the seconds table in
`docs/plans/shirou-moves.md`, and the UBW anime (poster fight with Lancer). Anime times
are those of the source video in the references' NOTES.md; the clip on disk starts 8.5 s later and ends at 0:54.

- **Is it hard for him?** Yes. He is a schoolboy without training. His whole body has to throw the pipe, and it carries
  him a little too far. No shouting, no rage: gritted teeth and eyes on the enemy.
- **Chain:** rear foot pushes, hips turn, chest turns, shoulder, elbow opens, the pipe arrives last.
- **Carried from shot to shot:** the pipe stays in his right hand; he is left and the enemy right; one camera, no cut.
- **Two of three:** camera, hero and enemy never all move at once. In the wait only the camera creeps. On the hit the
  camera stops and the enemy moves.
- **What the anime shows:** pipe or poster held up in front of him, one hand while he runs (1:06, 1:14), knees bent, body
  leaning in. After Trace On the WHOLE thing is mint teal (`#69c2cc`, brightest `#73e6ee`) with brighter lines in it, and
  the hit gives a short orange-white spark (0:47). There is no full side-on swing in the anime, so the swing itself comes
  from the owner's text.

Seconds count from the hit. The timeline has 30 frames a second, hit on frame 70.

## Second round (29 December 2026): both hands, and a blow that throws him back

The first round's film (kept as `shirou_pipe_run1`) scored 3 of 10 for weight. What changes, and why:

- **Both hands** hold the pipe from the skid on, close together at its lower end, as in the poster scene. The pipe is
  posed first and both arms follow it (`pipeline/shirou/basic/two_hands.gd`).
- **No standing still.** Between the skid and the swing he always moves: skid, turn away, sink, lift the front foot, stride.
- **The chain is seen:** front foot lands (66), hips (64 to 68), chest (66 to 70), hands and pipe last (67 to 70).
- **Steel on a body bounces.** After the freeze the pipe springs back, his chest is thrown back with it, the rear foot
  steps behind him and he sinks into the catch.

| Seconds | Frames | Shirou | Enemy | Camera | Light | Sound |
|---|---|---|---|---|---|---|
| -2.33 to -1.0 | 0 to 40 | runs in, pipe close to his body | sees him from -1.3 | follows from the side | reinforced: pipe and arm already lit | feet |
| -1.0 to -0.77 | 40 to 47 | skids on the front foot, second hand goes to the pipe, body leans back | raises his guard | slows | reinforced: lines fill up | cloth |
| -0.77 to -0.30 | 47 to 61 | turns away, sinks on the rear foot, pipe goes up and behind him, front foot lifts | holds the guard | comes closer | reinforced: brightest | silence |
| -0.30 to -0.13 | 61 to 66 | strides at the enemy, hips turn first, pipe still behind | still | keeps up | none | none |
| -0.13 to 0 | 66 to 70 | chest, arms, pipe; one swing from high right to level | still | stops | thin streak off the pipe | whoosh, breath of effort |
| 0 | 70 | pipe in the enemy's side, arms long, whole weight on the front foot | bent over the pipe, freezes with him | kicked by hand, 5 to 7 degrees of roll, world stops 7 to 8 pictures | small white-orange spark; light on pipe and enemy only | metal pipe, low thud, body |
| 0.05 to 0.2 (after the freeze) | 71 to 76 | pipe springs back, chest thrown back, rear foot steps behind | thrown back about a metre | settles | glow falls away | ring dies out |
| 0.2 to 0.33 | 76 to 80 | sinks into the catch | stumbles | holds | none | none |
| after | 80 to 89 | home in the same picture the battle view returns | comes back up | battle view | low steady glow | none |
