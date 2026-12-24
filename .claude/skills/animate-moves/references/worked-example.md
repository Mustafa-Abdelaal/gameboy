# Worked example: Gintoki's basic, from form to report

The form is `pipeline/gintoki/forms/Gintoki_Basic_OneCut.form.md`: he jogs over, cuts once, is back.
The lines below are real output.

**Step 1, form.** `tools/anim/move.sh gintoki form pipeline/gintoki/forms/Gintoki_Basic_OneCut.form.md`. No `FAIL`.
`KIND` is `basic`, so `<moment>` is `basic`.

```
What the viewer sees: an even run 1.30 s (...) > ... > THE HIT: chest twists toward its right side as... 0.70 s.
Arms: 1 action (relaxed hero, at most 3), left hand hangs loose 100%
167 frames = 2.78 s with 6 frozen, 9 hero beats, 5 enemy beats, 1 hits
```

**Step 2, a clip per beat.** `find` printed, among other lines:

```
2. BEAT run -119>-41
   1) imported/Shared_hsr_male_FastRun: the form names it
3. BEAT step -41>-29
   1) imported/Mix_HorizontalSlash: the form names it
4. BEATS gather -29>-19, wait -19>-4, strike -4>2, hold 2>18
   1) imported/Mix_HorizontalSlash: the form names it
5. BEAT vanish 18>22
   no clip: the battle hides the hero, `wire` writes it
```

Every `ready` beat is the idle clip. The other beats use the clip their row names. Nothing to bring.

**Step 4, plan.** No `--pick`. The join file has nine parts; three of them:

```
  {"clip": "imported/Mix_Idle", "to": 0.1, "blend": 0.2, "swap": true, "weapons": {...}},
  {"clip": "imported/Mix_HorizontalSlash", "from": 0.656, "to": 0.74, "speed": 0.36, "blend": 0, ...},
  {"clip": "imported/Mix_HorizontalSlash", "from": 0.78, "to": 0.98, "speed": 2.4, "blend": 0, ...},
```

The slow part is the wait and the fast one the strike. Both stay as written.

**Step 5, try.** `tools/anim/move.sh gintoki try Gintoki_Basic_OneCut --moment basic` took 90 s:

```
PASS  Gintoki_Basic_OneCut: 0 problem(s) to fix, 7 thing(s) to look at
  LOOK beat strike -4>2: the form says lean "lean", the body leans back (-9 degrees).  Fix: only if ...
PASS  length: the built clip is 2.65 s, the form's A rows (first to last frame, divided by 60) are 2.68 s; ...
ANSWER 1 starts and ends like the idle: yes (the last picture is 0 cm from the first, up to 10 is fine)
```

All six `ANSWER` lines say yes. No `FIX` line, so no fix round. The `LOOK` lines go in the report.

**Step 6, look.** Open both pictures. Then each `MUST_READ_AS` point, for example "one flat cut from his right to
his left": "I see it in picture N" or "can't tell".

**Step 7, keep.** `keep` prints the skin lines. Put them in `content/skins/gintoki_default.tres`, do what its
`HIT TIME` line says, then `reindex`.

**Step 8.** `wire` printed one line per form row and ended:

```
Rows: 23 written, 14 not needed, 0 not in the game yet (37 in all)
NOTE  Swing sound: nearest swing, the form wishes "nothing said"
```

The content check has no errors. `watch`:

```
ANSWER 2 the blade touches the enemy at the hit at frame 0: yes (0.08 m away, at most 0.3)
ANSWER 5 planted feet stand still: yes (a foot slides 0.06 m, at most 0.1)
PASS  Gintoki_Basic_OneCut in the battle
```

**Step 9, report.** Gintoki_Basic_OneCut; basic; 2.65 s; idle and the named clips; 0 fix rounds; `kept`; rows that
need game code: none; try 6 yes, watch 14 yes; the `NOTE` and `LOOK` lines.

Watch it with `tools/viewer.sh gintoki`, Animations tab.
