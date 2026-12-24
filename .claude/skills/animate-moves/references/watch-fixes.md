# Watch fixes: which way first

For a `STOP watch` line of `build`, or a `FIX` line of `watch`. After the change: `build` again. A line not in this table is followed as written.
`build` has already done the sums (clip seconds, metres, foot words, camera) by itself, see its `AUTO` lines. What is
left here needs another piece or another row.

| `FIX` about (else do what it says) | Change first |
|---|---|
| reaches the enemy | `build --from wire` again; still no: do what the line says |
| touches | hidden: end the `vanish` row before the hit. Else what the line says; still no: another `--pick` for the strike |
| strikes the floor in front of him | another piece for the strike and the row after it, in which the blade ends on the enemy's side: `--pick`, or `tools/anim/sheet.sh` to see a clip |
| glides on his feet | run on until 0.6 m before his place (`G` row at the end of `run`), then one `step` row of 10 to 12 frames |
| whole hero in the picture | the `M` row at the hit: the words the line gives |
| planted feet | he turns or changes stance in that row: another piece for it, or the same hero x in its `G` rows. The line names every such row: change all at once |
| home and idle | last `G` row hero x 0.0, last `A` row `ready` |
