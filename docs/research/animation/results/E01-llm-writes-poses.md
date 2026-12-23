# E01: getting an AI model to write good poses

Research date: 2026-12-23. Every web page in the source list was opened on that date (some through a stored copy, as the list says). Every test was run on that date in a scratch folder, on the repo's own templates (`.claude/skills/animate-moves/templates/`) from `main` at commit `d77c3d5`, posed on Saber with the E02 Python rebuild of the recipe maths. No Godot was run and no small model was run: none could be downloaded here (section 6). All frame counts are at **60 frames per second**. 1 frame = 1/60 second.

## 1. Read this first

1. **The answer:** a language model, and above all a small one, should not invent joint angles. Every published system that works gives the model a small set of words or named building blocks, lets code do the geometry, and checks the result with something outside the model. For us that means: pick a real clip or a template first; if a beat is missing, write the pose **in words first** (where each hand is, which way the chest turns, the lean), copy the numbers from the words-to-numbers table, then have a script read the pose back in words and compare.
2. **How sure:** sure that unchecked raw angles fail and that outside checks help (six studies, section 2). Sure about what the read-back check catches on our templates (test X1: 46 of 61 planted mistakes, every one that moved a hand 30 cm or more). Not sure how often a small model makes each mistake, because no small model could be run here (section 6 says how to test it on the owner's PC).
3. **Try this first:** add one step to `animate-moves` step 3: after writing a recipe, run `E01-scripts/tool/pose_words.py <recipe> --expect <file>` with the words the move should show at each key, and fix every FAIL before `move.sh try`. The repo's linter caught only **3 of the 61** planted direction mistakes, because it checks timing and limits, not direction.

**How to read the marks**

- **verified**: I read the original source, or I ran the test myself (tests X1 and X2, section 3).
- **reported**: somebody else says so, including the project's own files and earlier reports when I did not redo their work.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Language model (LLM) | A program that writes text, such as Claude, GPT or Qwen. A "small" one has few parameters and runs on a home PC; it is cheaper and makes more mistakes. |
| Key pose (key) | One pose at one moment. The computer fills in the frames between keys. |
| Recipe | The project's small JSON file of key poses (`docs/pipeline/authoring-animations.md`). |
| Channel | One body part in a recipe, such as `R_UpperArm`. `R_` is the character's own right. |
| Joint angles | Describing a pose by how many degrees each bone turns (`R_UpperArm [-22, 74, 0]`). |
| Hand target | Describing a pose by where the hand should be; code then works out the arm. In our recipes: `R_HandPos`. |
| IK (inverse kinematics) | The maths that turns "hand goes here" into arm angles. |
| Named pose library | A list of ready poses or moves with names ("guard", "overhead wind-up") that the model picks from. Our templates and real clips are one. |
| Posecode | A short fact about a pose that a script can work out, such as "left hand above the head" or "right elbow bent". From the PoseScript research (S3). |
| Pose words | My version of posecodes for our recipes: for each key, each hand's height, depth and side, elbow bend, how far apart the hands are, which way the chest turns, and the lean. |
| Read-back | A script that turns the numbers the model wrote back into pose words, so the model can see what it actually made. |
| Pose card | The words the model writes **before** the numbers: what each key should show. Saved as an "expect file" for the read-back check. |
| Feedback loop | Make, check, fix, check again. |
| Self-correction | Asking the model to look at its own answer and improve it with nothing outside to check against. |
| Planted mistake | A known mistake I put into a good recipe on purpose, to see whether a check notices it. |
| False alarm | A check complaining about a recipe that is fine. |
| Margin | How far past the edge of a word a value must be before the check calls it wrong. Stops tiny changes from flipping words. |
| Linter | `tools/anim/lint_recipe.py`: a script that lists a recipe's faults before building. |

### 2.2 What research and tools have tried

No published work has a small, text-only model write good key poses as raw joint angles. The systems that work all share one shape: the model chooses from a small vocabulary, code does the geometry, and an outside check closes the loop. (**verified** for each row; the "shape" is my summary)

| System | What the model writes | What code does | How it checks | Result |
|---|---|---|---|---|
| Iterative Motion Editing, Goel and others, 2024 (S1) | A short Python program calling "motion editing operators": a joint, a coarse direction (higher, lower, abduct), a time or event ("when the waist is highest") | A motion model fills in the motion around the edit | Program errors are sent back to the model, which retries | People rated how well edits followed the request 4.48 and 4.52 out of 5, against 1.56 and 1.72 for two learned editors. Uses GPT-4 |
| CoMo, Huang and others, 2024 (S2) | Edits a list of pose codes (392 codes in 70 groups, such as "left knee slightly bent") | A decoder turns codes into motion | None beyond the decoder | Over 70% of 54 people preferred its edits. Weakest on whole-body speed and emotion. It "tends to select broader frame ranges" for fast moves. GPT-4 |
| FreeMotion, 2024 (S4) | A designer writes keyframes as a whole-body sentence plus one sentence per body part; an animator moves joints and hands with commands such as "move the hand by dx, dy, dz" | IK, interpolation at 20 frames a second, a physics tracker | A picture of the pose and the joint positions after every command, up to 5 fixes per body part | Without body-part sentences, preference fell to 26% (against 74%); without the pictures, to 32% (against 68%). GPT-4V |
| EMOTION, 2024 (S5) | Hand positions, hand directions and finger closing for 10 steps of a robot gesture | IK and smoothing on the robot | People's spoken feedback ("hands higher"), 1.9 rounds a gesture on average | Rated as natural as gestures made by a person (no significant difference). The authors tried joint angles and found them "harder for the LLM". GPT-4o |
| GenEM, Mahadevan and others, 2024 (S6) | Code that calls a library of small named robot skills ("nod", "look at") | The robot's own controllers | Optional user feedback | 44 of 50 runs worked, against 34 of 50 when the model wrote everything in one go |
| LogoMotion, Liu and others, 2024 (S7) | Animation code for a logo | The browser plays it | A script compares the last frame with the target layout and sends the model the faulty element and a picture pair; up to 4 fixes | 64% right first time; 96% after 4 fixes with pictures, 82% with text only |
| Keyframer, Tseng and others, 2024 (S8) | CSS animation code from a description | The browser plays it | The user looks and re-prompts | All 13 users animated one part at a time and refined it; holistic prompts were rarer (4 of 13). 6.7% of code had syntax errors |
| ChatPose, Feng and others, 2024 (S9) | A special pose token decoded by a trained network (not words) | The network outputs the body pose | None | A text-only model asked for joint positions "often predict[s] symmetrical poses". Trained pose output beats GPT-4 describing a pose in words and a tool turning that into a pose |
| Prompt a Robot to Walk, Wang and others, 2023 (S10) | Raw joint targets for a four-legged robot, 10 times a second | A motor controller | Recent sensor readings go back into the prompt | Only GPT-4 managed; GPT-3.5, Llama 2, Vicuna and Alpaca did not. Writing numbers as whole numbers from 0 to 200 raised success from 0 to 0.6 |
| ChatGPT for Robotics, Vemprala and others, 2023 (S11) | Code calling a library of named, documented functions | The robot | A person corrects in the chat | Advice: named high-level functions, a clear task description, corrections in the chat. Seen failures: wrong turn sign, degrees passed where radians were needed, image and world positions mixed, invented variables |
| BlenderAlchemy, Huang and others, 2024 (S12) | Edits to a Blender program | Blender renders it | A vision model compares 8 renders a round over 4 rounds and keeps the best so far | Removing the "go back to the best so far" step hurt as much as removing the pictures |

### 2.3 Which way of describing a pose works best

From best to worst for a small model (ranking is my **guess**, built from the rows above):

1. **Pick a ready piece.** A real clip, a template, or a proven formula from `references/real-clips.md`. The model only chooses and trims; nothing can point the wrong way. GenEM (named skills) and ChatGPT for Robotics (named functions) both found that a library of named, documented pieces beats writing low-level values. Our `animate-moves` skill already does this first. (**verified** for the sources and the skill)
2. **Hand and foot targets, said in body words.** "Right fist in front of the chest, a forearm out, blade to its right." EMOTION found joint angles harder than hand positions; FreeMotion moves hands by IK. Our recipes support this with `R_HandPos`, `R_Blade` and `FootPos`. (**verified**)
3. **Words first, then numbers from a table.** The model writes pose words (like posecodes), then copies numbers from `references/posing.md`. Test X2 shows that table is accurate on Saber: the arm lands within 6° of the height it names (section 3.2). Body-part sentences made FreeMotion's keyframes clearly better (26% against 74%). (**verified**)
4. **Small relative changes to a pose that already works.** "Raise the right hand higher", "turn the chest further left". This is how Iterative Motion Editing and EMOTION's feedback work. Good for fixing, not for starting. (**verified** for the sources)
5. **Raw joint angles from nothing.** Worst. Each number depends on an axis order and a sign rule the model cannot see, and one sign mistake moved the hand 81 cm in test X1 (median). Only the biggest model managed raw joint numbers in S10. (**verified**)

Code as the output (a script that builds the pose) helps big models (S1, S6, S11) because errors come back as messages. For a small model a fixed JSON layout is safer, because the format can be forced: Ollama can force a reply to match a JSON layout ("schema") and suggests temperature 0 (S13). (**verified** for the documentation; that it helps here is a **guess**)

### 2.4 Feedback: what helps the model correct itself

- **Only outside checks help.** Asked to recheck its own answer with nothing to compare against, GPT-4 got worse on maths (95.5% to 91.5% to 89.0%) and GPT-3.5 fell from 75.8% to 38.1% on a common-sense test. It improved only when told which answers were wrong (S14). So never ask "is this pose good?" without giving it a check result. (**verified**)
- **Exact error text works.** S1 sends program errors back word for word; LogoMotion sends the faulty element's name, what is wrong and a target picture. (**verified**)
- **Pictures help for big, visible faults; numbers for direction.** LogoMotion fixed 96% with pictures against 82% without; FreeMotion lost a lot without pictures. But E04 found a video model agreed with experts only on coarse questions (κ 0.70), almost not at all on fine body-part ones (κ 0.10). So use the strip from `move.sh try` for "arm through the face", "back to the camera", "both arms the same", and use the pose words for "is the hand above the shoulder, in front, on its right". (**verified** for the sources; the split is my **guess**)
- **Keep the best version and go back to it.** BlenderAlchemy's scores drifted away without this. (**verified**)
- **A few rounds, not many.** LogoMotion allowed 4 fixes, FreeMotion 5 per body part, EMOTION averaged 1.9 rounds. The repo's own rule is 3 rounds. (**verified**, repo rule **reported**)
- **One part at a time.** Keyframer's users all worked part by part; FreeMotion reports that long prompts make the model miss requirements. (**verified**)

### 2.5 Mistakes models are reported to make

| Mistake | Where it was seen | Mark |
|---|---|---|
| Wrong sign on a turn (turning right with the "left" sign) | ChatGPT for Robotics (S11) | verified |
| Degrees and radians mixed | S11 | verified |
| Two coordinate systems mixed (picture pixels used as world positions) | S11 | verified |
| Symmetric poses when asked for joint positions in text | ChatPose (S9) | verified |
| Invented functions, parameters or names | GenEM ablation, S11 | verified |
| Edit placed at the wrong moment; too wide a time span on fast moves | CoMo (S2) | verified |
| Emotion or style not really shown | CoMo (S2), FreeMotion "lack dynamics" (S4) | verified |
| Poses the body cannot reach | EMOTION (S5), CoMo (S2) | verified |
| Small wording changes in the prompt change the result a lot | Prompt a Robot to Walk (S10) | verified |
| Left and right, and turning, confused in pictures | LRR-Bench (S15): best models scored 57 on camera turning against 90 for people, and 10 on movement direction against 90 | verified |
| Only one arm moves while the body stands still | Our own skill: "looks like a man standing still and waving one arm" | reported |

## 3. Our tests

The scripts and what they printed are in `E01-scripts/` (README there). Rig: Saber. Model space: x = the character's left, y = up, z = forward.

### 3.1 Test X1: which checks catch which mistake

I planted the mistakes from section 2.5 into the eight templates, one at a time, and asked two checks whether anything changed: the repo's **linter**, and **pose words** at every key time (compared with the clean template, a word counting as wrong only when the value is clearly past its edge).

| Planted mistake | Cases | Caught by pose words | Linter FAIL | Linter FAIL or WARN | Median hand move |
|---|---|---|---|---|---|
| M1z: sign of z flipped on the main swing key of the upper arm | 7 | 7 | 0 | 1 | 81 cm |
| M1y: sign of y flipped on that key | 1 | 1 | 0 | 0 | 77 cm |
| M1x: sign of x flipped on that key | 8 | 2 | 1 | 1 | 7 cm |
| M2: left and right channels swapped without flipping signs | 8 | 8 | 1 | 1 | 85 cm |
| M3: chest twist turned the wrong way | 8 | 4 | 0 | 0 | 18 cm |
| M4: radians written for degrees on the swinging arm | 8 | 8 | 0 | 0 | 54 cm |
| M5: both arms the same (mirror image) | 5 | 4 | 0 | 1 | 84 cm |
| M6: arm only, no hips, back, neck or head keys | 8 | 6 | 0 | 0 | 41 cm |
| M7: lean forward and back swapped | 8 | 6 | 1 | 2 | 25 cm |
| **All** | **61** | **46** | **3** | **6** | |

Pose-word numbers are at margin 1.5 (below). (**verified**)

- **Every planted mistake that moved a hand 30 cm or more was caught (38 of 38).** The 15 misses moved a hand 7 cm (median): mostly x sign flips on keys whose x was small, chest twists on poses that barely turn, and the idle, where the arms hardly move. (**verified**)
- **The linter is not a direction check.** It caught invented body-part names (I tried `R_Forearm`: FAIL) and limits (a back bent too far), but not a hand on the wrong side or an arm pointing down instead of up. (**verified**)

**False alarms.** A check that complains about tiny differences is useless, because the model will chase noise. I added random noise to every angle of every key (20 tries per template) and counted how often pose words complained:

| Margin (x base: 5 cm, 10° elbow, 5° chest, 3° lean) | Planted caught (of 61) | ±5° noise flagged (of 160) | ±10° noise flagged (of 160) |
|---|---|---|---|
| 1 | 47 | 22 | 140 |
| **1.5** | **46** | **3** | **94** |
| 2 | 41 | 1 | 61 |
| 3 | 32 | 0 | 6 |
| 4 | 25 | 0 | 0 |

At 1.5 the check ignores ±5° wobble but notices ±10° on every part at once, which really does move a hand. Words whose clean value sits right at an edge are not checked at all ("not confident"), as PoseScript does with its "ignored" zones (S3). (**verified**)

### 3.2 Test X2: is the words-to-numbers table right?

The skill's `references/posing.md` turns words like "right arm forward, 90 up" into numbers. I built each row on Saber and measured where the upper arm pointed. (**verified**)

| Words | Numbers | Measured height (asked) | Measured direction (asked) |
|---|---|---|---|
| forward 20 up | -20, 0, 54 | 18° (20) | 20° inward (0) |
| forward 45 up | -45, 0, 54 | 42° (45) | 7° inward (0) |
| forward 90 up | -37, 88, 0 | 86° (90) | 2° (0) |
| forward 160 up | -107, 88, 0 | 156° (160) | 15° outward (0) |
| out to the side 45 up | 0, 0, 9 | 39° (45) | to its right (right) |
| out to the side 90 up | 0, 0, -36 | 84° (90) | to its right (right) |
| out to the side 135 up | 0, 0, -81 | 129° (135) | to its right (right) |
| back 45 | 45, 0, 54 | 48° (45) | behind (behind) |

The table lands within 6° of the height it names on every row. So a model that copies from it gets the arm where the words say, which it would not if it worked out angles itself. Low forward arms drift up to 20° toward the body, which is fine for a near-hanging arm. Measured on Saber only.

## 4. Rules table

| Rule (an instruction) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| R1. Use a real clip, proven formula or template first. Write a recipe only for a beat nothing covers. | | all | `animate-moves` order | S6, S11, own skill | verified |
| R2. Before any number, write a pose card: for each key, its frame, each hand's height, depth and side, elbow, chest turn and lean, in the words of `pose_words.py`. | 3 to 6 keys per move | attacks, hits, poses | `pose_words.py --expect` | S4 (26% vs 74%), S3 | verified |
| R3. Take arm numbers from `references/posing.md`. Never work out an angle yourself. | table within 6° (X2) | arm poses | X2 | X2 | verified |
| R4. When a hand must be at a spot (grip, guard, face), place it with `R_HandPos` / `L_HandPos`, the blade with `R_Blade`. | | grips, guards, casts | build warnings, strip | S5, S4, authoring doc | verified |
| R5. Left and right are the character's own. Its right is negative x. Before each key, say which hand leads. | | all | pose words side words | posing.md, S3 | verified |
| R6. The chest turn word must change between wind-up and strike: turned one way, then ahead or the other way. | chest turn past 15° (pose words edge) | attacks | pose words | X1 (M3, M6), slash template | verified |
| R7. Never give the two arms mirror-image keys in an attack. | | attacks | pose words: L and R words not mirrored | S9, X1 M5 | verified |
| R8. Every attack key moves hips, back and head too, not only the arm. | | attacks | pose words chest and lean | own skill, X1 M6 | reported |
| R9. Write degrees as whole numbers and metres with two decimals. Never radians. | degrees usually 1 to 180 | all | pose words (M4 caught 8 of 8) | S10, S11 | verified (S10 was a robot; for us guess) |
| R10. Run `pose_words.py --expect` after every edit. Fix every FAIL before building. | margins 7.5 cm, 15° elbow, 7.5° chest, 4.5° lean | all | tool | X1 | verified |
| R11. Then run the linter for timing and limits. It does not check direction. | linter caught 3 of 61 direction mistakes | all | `lint_recipe.py` | X1 | verified |
| R12. Give the model the exact FAIL lines and picture lines, never just "try again" or "is it good?". | | all | | S1, S7, S14 | verified |
| R13. Change one thing per round. At most 3 rounds. Keep the best version so far and go back to it if a change made it worse. | 3 rounds | all | | S12, S7 (4), own skill (3) | verified |
| R14. Use the picture strip for big faults only: arm through the face, back to the camera, both arms the same, weapon floating. Trust pose words for height, depth and side. | | all | `move.sh try` strips | S7, E04 (κ 0.10 on fine detail) | verified |
| R15. One move, one beat at a time. A short prompt with the move's sheet line. | | all | | S8 (13 of 13), S4 | verified |
| R16. For fast moves, name the exact frame of every key. Do not write "around the middle". | strike keys at least 5 frames apart (0.08 s) | strikes | linter | S2, own skill | verified; 0.08 s reported |
| R17. With a local model, force the recipe's JSON layout and use temperature 0. | temperature 0 | all | | S13 | verified (doc); benefit guess |
| R18. Do not ask the model for emotion or style through angles alone. Pick a clip or template that has it. | | idles, victory, taunts | | S2, S4 | verified |

## 5. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| A hand on the wrong side of the body | Left and right mixed up, or the x sign of a hand offset flipped | Check the pose card's side words; swap `L_`/`R_` and flip the sign of y and z (x for positions) |
| An arm goes down when it should go up, or swings to the wrong side | Sign of the upper arm's z (or y) flipped | Copy the row from `posing.md` again; never change one sign by hand |
| The body turns away from the target on the strike | Sign of y on Spine, Chest, UpperChest flipped | Turn right is minus y; check the chest turn word |
| The arm hardly moves although the numbers "look right" | Radians written for degrees (values under 3) | Use degrees; pose words show the hand not moving |
| Both arms do the same thing | Mirror-image keys | Give the free hand its own job (guard, balance, back) |
| Only one arm moves, body stays still | No hips, back or head keys | Copy the torso lines from the nearest template; better, use a real clip |
| Passes the linter but looks wrong | The linter checks timing, not direction | Run `pose_words.py --expect` |
| The model keeps "fixing" a pose that was right | Asked to recheck itself with no outside result | Only send it real FAIL lines; keep the best version |
| A FAIL appears and disappears between tiny edits | The value sits at the edge of a word | That word is not checked when it starts at an edge; if it still happens, move the pose clearly to one side |
| The edit lands at the wrong moment | Time given loosely on a fast move | Give the key's exact frame |
| Unknown body part FAIL from the linter | The model invented a channel name (`R_Forearm`) | Use only the channel list in the authoring doc |

## 6. Worked example: the slash template, key by key

The template `slash.json` is a right-handed sword cut, 2.0 s. A small model following R2 writes this pose card first (the words are exactly what `pose_words.py` printed for the template on Saber). Frame = time x 60.

| Frame | Time | What happens | Pose words (pose card) |
|---|---|---|---|
| 0 | 0.00 | standing | (the stance; not checked) |
| 23 | 0.38 | wind-up: weapon up by the head, body turns right | right hand above shoulder, behind chest, its right side, elbow straight; left hand below shoulder, in front, its right side; hands wide; chest turned right; upright |
| 33 | 0.55 | hold, a little deeper | right hand above shoulder, behind chest, middle; left hand as before; hands wide; chest turned right; upright |
| 37 | 0.62 | the cut, contact (hit lands here) | right hand shoulder height, in front, middle; left hand below shoulder, beside chest, its left side; hands wide; chest ahead; upright |
| 44 | 0.74 | follow-through across the body | right hand below shoulder, beside chest, middle; left hand below shoulder, behind chest, middle; hands apart; chest turned left; leaning forward |
| 69 | 1.15 | hold the end pose still | same as frame 44 |
| 102 | 1.70 | back to standing | both hands below shoulder, beside chest, middle; hands close; chest ahead; upright |
| 120 | 2.00 | still | (the stance) |

The chest goes right, ahead, left (R6), the two arms do different jobs (R7), and the lean only comes on the follow-through. The numbers come from the template (R1). Saved as an expect file, the card catches mistakes:

- Flipping the sign of z on the two wind-up keys of `R_UpperArm` gave 8 FAIL lines, the first: `FAIL 0.38s (frame 23) R_hand: is "below shoulder" (-0.34), meant "above shoulder"`.
- Flipping the chest twist gave 7 FAIL lines, such as `FAIL 0.55s (frame 33) chest: is "ahead" (8.16), meant "turned right"`.
- The clean template gives `PASS`.

```
python3 docs/research/animation/results/E01-scripts/tool/pose_words.py <recipe.json> --write-expect <card.json>   # from a good recipe
python3 docs/research/animation/results/E01-scripts/tool/pose_words.py <recipe.json> --expect <card.json>         # check
```

For a new move the model writes the card by hand, in the words listed at the top of the tool, before any number.

## 7. What is unknown or disputed

- **How often a small model makes each mistake.** Not measured. Hugging Face (where small models are downloaded) was blocked here, and there was no graphics card. To test on the owner's PC (6 GB card): run a 3B to 8B model in Ollama with the JSON layout forced, give it five move lines from a moves sheet, the posing table and the authoring doc, and score each recipe with `pose_words.py` against a card written by hand. Compare "angles only" with "pose card first plus read-back". (**guess**: the second should fail less)
- **Whether pose words describe what the owner cares about.** They cover hands, elbows, chest and lean, not legs, fingers, weapons, silhouette or appeal. Appeal stays with the owner's eye (project rule).
- **Hand targets.** `pose_words.py` does not read `R_HandPos` or `R_Blade` keys, because the Python rebuild has no hand IK. The build's own warnings and the strip are the check there.
- **Other rigs.** Margins and the table check were measured on Saber only. Margins are scaled to body size, but a very different body (big head, short arms) may need its own.
- **Pictures for a small model.** The picture studies used large vision models (GPT-4V, GPT-4o). Small local vision models may read our strips badly; not tested.
- **LR-Bench on left-right confusion of people** (a paper from late 2026 about models confusing a person's left with the viewer's) could not be read: the fetch service's limit for arxiv.org was reached twice. It may hold numbers for rule R5.
- **Disputed:** S10 says only the largest model could write raw joint numbers, but that was 2023 and a walking robot; newer small models may do better. Not checked.

## 8. Sources

| # | Source | Opened |
|---|---|---|
| S1 | Goel and others, "Iterative Motion Editing with Natural Language", SIGGRAPH 2024. https://arxiv.org/abs/2312.11538 | first 100,000 characters (stored copy); its limitations section was cut off |
| S2 | Huang and others, "CoMo: Controllable Motion Generation through Language Guided Pose Code Editing", ECCV 2024. https://arxiv.org/abs/2403.13900 | yes (stored copy) |
| S3 | Delmas and others, "PoseScript: Linking 3D Human Poses and Natural Language". https://arxiv.org/abs/2210.11795 | first 100,000 characters (stored copy) |
| S4 | "FreeMotion: MoCap-Free Human Motion Synthesis with Multimodal Large Language Models", 2024. https://arxiv.org/abs/2406.10740 | yes (stored copy) |
| S5 | "EMOTION: Expressive Motion Sequence Generation for Humanoid Robots with In-Context Learning", 2024. https://arxiv.org/abs/2410.23234 | yes (stored copy) |
| S6 | Mahadevan and others, "Generative Expressive Robot Behaviors using Large Language Models", 2024. https://arxiv.org/abs/2401.14673 | yes (stored copy) |
| S7 | Liu and others, "LogoMotion: Visually-Grounded Code Synthesis for Creating and Editing Animation", 2024. https://arxiv.org/abs/2405.07065 | first 100,000 characters (stored copy); its user study was cut off |
| S8 | Tseng and others, "Keyframer: Empowering Animation Design using Large Language Models", 2024. https://arxiv.org/abs/2402.06071 | first 100,000 characters (stored copy) |
| S9 | Feng and others, "ChatPose: Chatting about 3D Human Pose", CVPR 2024. https://arxiv.org/abs/2311.18836 | yes (stored copy) |
| S10 | Wang and others, "Prompt a Robot to Walk with Large Language Models", 2023. https://arxiv.org/abs/2309.09969 | yes (stored copy) |
| S11 | Vemprala and others, "ChatGPT for Robotics: Design Principles and Model Abilities", 2023. https://arxiv.org/abs/2306.17582 | first 100,000 characters (stored copy) |
| S12 | Huang and others, "BlenderAlchemy: Editing 3D Graphics with Vision-Language Models", ECCV 2024. https://arxiv.org/abs/2404.17672 | first 100,000 characters (stored copy) |
| S13 | Ollama documentation, "Structured outputs". https://docs.ollama.com/capabilities/structured-outputs | yes |
| S14 | Huang and others, "Large Language Models Cannot Self-Correct Reasoning Yet", ICLR 2024. https://arxiv.org/abs/2310.01798 | yes (stored copy) |
| S15 | "LRR-Bench: Left, Right or Rotate? Vision-Language Models Still Struggle With Spatial Understanding Tasks", 2025. https://arxiv.org/abs/2507.20174 | yes (stored copy) |
| S16 | Yazdian and others, "MotionScript: Natural Language Descriptions for Expressive 3D Human Motions". https://arxiv.org/abs/2312.12634 | yes (stored copy); background only, not used for a rule |
| E04 | Project report `E04-automatic-quality-checks.md` (video model agreement κ 0.70 coarse, 0.10 fine) | reported |
| Repo | `docs/pipeline/authoring-animations.md`, `.claude/skills/animate-moves/` (skill, `references/posing.md`, templates), `tools/anim/lint_recipe.py` | read |
