# Worked example: Alice's basic, from form to report

The form is `pipeline/alice/forms/Alice_Basic_TinySpark.form.md`: she holds up a hand, a paper spark appears, she flicks
it at the enemy. The lines below are real output, some left out.

**Step 1, ready.** `tools/anim/ready_check.sh alice --moves` ends with `custom moves alice: READY`.

**Step 2, build.** `tools/anim/move.sh alice build pipeline/alice/forms/Alice_Basic_TinySpark.form.md`, about 2 to 4 minutes:

```
PASS  form: no FAIL line
PASS  find: a clip or a recipe for every beat
PASS  plan: the join file and its recipes are there
... try (usually up to 110 s)
PASS  try: 2.08 s long, imported/HSR_Idle_HandOnHip, Alice_Basic_TinySpark_hand
    ANSWER 4 face clear of arms: yes (never hidden)
PASS  keep: custom/Alice_Basic_TinySpark is in the hero's own clips
PASS  skin: content/skins/alice_default.tres (as it was: pipeline/alice/work/build/...)
PASS  hit: hit time from the form, 1.15 s (Alice_Basic_TinySpark_hand is a recipe)
PASS  reindex: `find` knows custom/Alice_Basic_TinySpark now
PASS  wire: Rows: 19 written, 18 not needed, 0 not in the game yet (37 in all)
PASS  validate: no problem in alice's files
PASS  watch: Alice_Basic_TinySpark in the battle
REPORT Alice_Basic_TinySpark; basic; 2.08 s long, ...; fix rounds 0; kept; hit time from the form, 1.15 s ...
PICTURE .../Alice_Basic_TinySpark_full.png      (and three more)
PASS  build Alice_Basic_TinySpark: alice_basic plays custom/Alice_Basic_TinySpark. Next: open every PICTURE above ...
```

**When it stops.** Another move, Gintoki's basic, once ended with:

```
STOP hit: planned 2.08 s, measured 2.15 s, 0.07 s too late. In pipeline/gintoki/recipes/Gintoki_Basic_OneCut.move.json,
part 5 (imported/Mix_HorizontalSlash): "to": 0.626 instead of 0.71. Next: do that one change, then run the same command again.
It is fix round 3 of 3.
```

So: open that file, change `to` of the fifth part to 0.626, nothing else, and run the same `build` line. It said
`SKIP` for what was done, then `PASS  hit: hit time planned 2.08 s, measured 2.08 s: good`.

**Step 3, look.** Open all four pictures. No broken body part, no flying hair, no T-pose. Then each `MUST_READ_AS` and
`MUST_NOT` point of the form: "I see it in picture N" or "can't tell".

**Step 4, report.** Alice_Basic_TinySpark; basic; 2.08 s; idle and one recipe; 0 fix rounds; `kept`; hit time from the
form; rows that need game code: none; all `ANSWER` lines yes; nothing changed by hand.

Watch it with `tools/viewer.sh alice`, Animations tab.
