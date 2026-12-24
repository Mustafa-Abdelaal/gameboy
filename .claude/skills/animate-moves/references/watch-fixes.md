# Watch fixes: which way first

For a `STOP watch` line of `build`, or a `FIX` line of `watch`. After the change: `build` again. A line not in this table is followed as written.

| `FIX` about (else do what it says) | Change first |
|---|---|
| reaches the enemy | `build --from wire` again; still no: do what the line says |
| touches | hidden: end the `vanish` row before the hit. Else in this order: 1. the line prints clip seconds: write those in the `A` rows; 2. it prints metres: move hero x in that hit's `G` row that far toward enemy x (never nearer than 0.8); 3. still no: another `--pick` for the strike |
| glides on his feet | run on until 0.6 m before his place (`G` row at the end of `run`), then one `step` row of 10 to 12 frames |
| whole hero in the picture | the `M` row at the hit: the words the line gives |
| planted feet | he turns or changes stance in that row: feet `step_R`/`step_L`. Else same hero x in its `G` rows. The line names every such row: change all at once |
| home and idle | last `G` row hero x 0.0, last `A` row `ready` |
