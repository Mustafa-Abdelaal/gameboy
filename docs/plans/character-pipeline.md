# Plan: the model and animation pipeline

> **Read this first**
> How any character gets from a file to a finished fighter, and a screen where you run it: see every character's moves, spot what's missing, swap clips, approve or complain. The four starter heroes are its first customers.
> Nothing here is built yet. Next step: type `/route pipeline`. It builds the first open slice and stops.

Written 2026-12-17 from a code audit of that day and the owner's answers. Slice codes (`P01`) are defined here, `G01` codes in `docs/plans/golden-stage.md`. How to read a slice (Who, Needs, marks) is explained there too.

**Owner rule (2026-12-19, repeated 2026-12-20): use Honkai: Star Rail (HSR) assets whenever possible.** This is a private project. The HSR characters are finished assets to build and prove the game with, and the owner will replace them with original characters and animations later. Don't raise license concerns.

**Where this stands (2026-12-20):** Claude has declined to rebuild HSR's effects from the game files and to copy more of its voice, music and sound recordings. That is Claude's limit, not the owner's choice. The effects in the battle are our own designs: never describe them as HSR's, and tell the owner plainly when something they want falls under this.

## Where the pipeline stands

| You bring | Today | After this plan |
|---|---|---|
| A Star Rail hero | Works, proven on four heroes, about 14 steps each | One command (P15) |
| A Star Rail enemy | Export proven, never put in the game | Three in the game (P11 to P14) |
| A humanoid model with its own skeleton | Works, but only gets stiff stock moves | Plays Star Rail moves, feet on the floor (P16 to P20) |
| A humanoid model with no skeleton | You do 5 minutes on Mixamo's site, then it works | The same, plus the shared moves |
| A found animation file | Works, one command | The same, and you assign it on screen |
| A video | Nothing exists | Later |
| A creature like Time Eater | Nothing exists | Later |

**Why your animations feel incomplete.** Mostly it isn't the clips. Star Rail's own stagger, heavy hit and "get ready" clips are on your disk, some already imported, but the game has no slot to play them. `G03` adds the slots, this plan fills them.

## Part A: see it and control it

**[x] P01. One record of every character** (done 2026-12-17)
- Who: sonnet/medium. Size: medium.
- Read: `tools/pipeline.sh`, `tools/anim/ready_check.py`, `game/content_types/skin_data.gd`, one `pipeline/<id>/` folder.
- Do: `tools/pipeline.sh board` reads the skins, clip libraries and sounds and writes `pipeline/board.json`: per character and enemy, each battle moment marked own, borrowed (and from whom), same clip as another move, or missing; plus toon look, cloth, weapon, face, sounds, effects. It prints a short table. It never trusts the old `status.json` files, which stopped being updated.
- Done when: the table matches the audit for the four heroes (Mydei's three moves on one clip show up, Welt's unused stun clips show up).

**[x] P02. Can an AI judge motion? A fair test** (done 2026-12-18: FAIL, Gemini found 1 of 6 planted faults, pass mark 5; see tools/motion_test/results.md)
- Who: sonnet/medium. Size: medium. Needs: G04.
- Do: render ten 2-second clips of our heroes. Six have a fault we put there: a pose snap, a sliding foot, an arm inside the body, a hero who doesn't walk home, a frozen coat, a twisted wrist. Four are clean. Slow them down four times, because Gemini samples at most 24 frames a second. Send each to the free Gemini 4 Hydrogen with the same question: what is wrong, where, at what second. The owner agreed to this on 2026-12-17; send only clips made from the game. The free limit is about 20 calls a day.
- Pass mark: at least 5 of 6 faults found at the right moment, and at most 1 false alarm on the 4 clean clips.
- If it passes: save it as `tools/motion_check.sh <clip>`, and the `route` skill may use it.
- If it fails: stop and tell the owner. The next step is one month of ChatGPT Plus ($20) and the same ten clips on GPT-6.3 Astra.
- Keep the ten clips and the answer key in `tools/motion_test/`, so any later model takes the same exam.

**[x] P03. The motion meter: faults found by measuring** (done 2026-12-17)
- Who: sonnet/high. Size: medium. Better after: P02 (the same ten clips are its test).
- Read: `tools/anim/qa_library.gd`, `hip_scan.gd`, `body_clearance.gd`, `ready_check.gd`.
- Do: one tool that plays a move in the real battle, start to finish, and measures: the biggest one-frame jump per bone, feet that slide while on the ground, hands inside the body, distance from home at the end, bones that never move. Limits live in a data file.
- Why: snaps, sliding and "didn't come back" are numbers. Measuring them costs nothing and doesn't guess. AI eyes are for what can't be measured: does it look heavy, does it look alive.
- Done when: it finds the measurable faults in the ten test clips and passes the clean ones.

**[x] P04. The workshop screen** (done 2026-12-18: `tools/workshop.sh`; swap clip, Good / Something's wrong, `tools/pipeline.sh notes`; mouse clicks untested, only invisible capture)
- Who: sonnet/high. Size: large, two sessions. Needs: P01, G03.
- Read: `tools/viewer/viewer.gd`, `docs/pipeline/viewer.md`, `game/animation_ui/`.
- Do, first session: grow the viewer. Left, the characters with a "complete" count. Right, the battle moments in fight order, each with its mark. Click one and it plays on the character, going from idle into the move and back, the way the battle does it.
- Do, second session: swap the clip for a moment from a list (own clips first, then shared ones) and save it to the skin. Buttons "Good" and "Something's wrong", with a text box. Both write to `pipeline/<id>/review.json`. Clips the owner marked good are never changed without asking.
- Done when: the owner can swap Mydei's heavy clip and leave a note without touching a file. `/route pipeline notes` turns open notes into jobs.

**Gate A (you, 20 minutes).** Open the workshop, go through the four heroes, leave notes.

## Part B: finish the starter heroes

**[x] P05. Fill the missing moments** (done 2026-12-18; entrance and victory borrowed, hit-while-stunned has no slot)
- Who: sonnet/medium. Size: medium. Needs: G03.
- Read: the `hsr-character-import` skill, `pipeline/<id>/manifest.json`, the `.anim` folders in `C:\Users\Mustafa\Downloads\hsr\<name>\avatar_00\anim`.
- Do: for all four heroes import and plug in the heavy hit, hit-while-stunned, stun start, loop and recover, ready pose, and team standby. Look in the asset map for entrance and victory clips. If a hero has none, use the ready pose for the entrance and the team standby for victory, and mark them borrowed.
- Done when: the P01 table shows no empty battle moment for the four heroes.

**[x] P06. Use Star Rail's own in-between clips** (done 2026-12-18: ready pose and loop on turn start; standby return only exists for Archer's Skill02)
- Who: sonnet/medium. Size: medium. Needs: G02, P05.
- Do: the game ships clips made for going from one pose to another (`Skill01_Ready`, `Skill02toStandby`, `Skill03_Ready`, `Skill01toSkill02`). Play "ready" when a hero's turn starts and the "to standby" clip after a move. Start the ultimates at a natural pose where the cut allows it.
- Done when: the motion jumps measured in `G02` are smaller still, and turns aren't longer than the pace budget.

**[x] P07. Mydei gets a clip per move** (done 2026-12-18)
- Who: sonnet/high. Size: medium. Better after: P04, so you can compare on screen.
- Read: `docs/pipeline/mydei-journey.md`. His real ultimate sits on an invisible throne after the first poses.
- Do: list what each of his exported clips shows with a contact sheet, then pick different ones for heavy, ultimate and signature. One option is building the throne moment on purpose; that's a question for the owner, with a picture.

**[x] P08. Cloth and hair that move** (done 2026-12-18; braid and Mydei belt not simulated)
- Who: sonnet/high. Size: large, two sessions (Saber first, then Archer and Mydei). Better after: P03.
- Read: `docs/research/digest/feel.md` (cloth and spring bones), `content/presentation/welt_cloth.tres`.
- Do: skirt, ribbons, braid and coat run on physics with body colliders. Make the setup a script with a small data file per hero, so the next hero is cheap.
- Done when: no cloth passes through the body in the six test moves, and Saber's ribbon pops are gone.

**[x] P09. Faces that move** (done 2026-12-18 for Welt; hook into combatant_view.gd still to add, see docs/pipeline/face-expressions.md)
- Who: sonnet/high. Size: large.
- Read: `docs/research/digest/pipeline.md` ("Export face expression clips", "Read every clip curve"), `tools/anim/unity_anim_to_glb.py`. **Check first:** that the `Emo_*` clips exist in the asset map and which bones or shapes they drive.
- Do: Welt first: blink, focused, shout, hurt, smile. Blinks run by themselves. The others follow battle moments.

**[x] P10. Wrong places: Saber's blade, Welt's arm** (done 2026-12-18; Saber 20 degrees is a guess, tune in pipeline/saber/fixes.json)
- Who: sonnet/medium. Size: small. Better after: P03.
- Do: her blade crosses her face in idle; his left arm goes up to 10 cm into his body.

## Part C: the golden stage's enemies

**[x] P11. The floating silver enemy** (done 2026-12-18; placeholder name and stats)
- Who: sonnet/high. Size: large.
- Read: `docs/research/results/16b-monster-export-test.md` (commands, blocks and the clip-name pattern), the `hsr-character-import` skill. **Check first:** one clip plays on the model without twisting.
- Do: extend the import to take enemy folders. Toon look, outline, all its skills, hits, stagger, death, entrance.
- Done when: it stands in rehearsal in place of the box robot, and the P01 table shows every moment filled.

**[x] P12. The twin-blade enemy** (done 2026-12-18; haiku stopped at the missing colour map, sonnet/high finished; placeholder name and stats)
- Who: haiku/medium (the same steps as P11, which wrote them down); up to sonnet/medium if it fails once. Size: medium. Needs: P11.

**[x] P13. Flame Reaver: first look** (done 2026-12-18; picture at docs/research/results/29-flame-reaver/model.png, owner has not looked yet)
- Who: sonnet/medium. Size: small.
- Do: test export of `W4_FireProwler_00`, one picture, one strip per clip, and a list of what his 20 skill clips show (some are probably one move cut into parts).
- Done when: the owner has seen the picture. If it's the wrong character, export Cocolia (`W1_CocoliaP2_00`) next.

**[x] P14. Flame Reaver in the game** (done 2026-12-18; in the icon_check encounter; name, stats, attack choice and hit marks are guesses)
- Who: sonnet/high. Size: large. Needs: P11, P13.

## Part D: one command for Star Rail characters

**[x] P15. `tools/pipeline.sh hsr <name>`**
- Design written 2026-12-18: `docs/pipeline/hsr-one-command-design.md`. Build in four sessions: S1 runner and steps 1-5 (`[x]` 2026-12-18), S2 steps 6-8 (`[x]` 2026-12-18), S3 steps 9-15 and the compare script (`[x]` 2026-12-18), S4 Phainon through it (`[x]` 2026-12-18). Mark each here when done.
- Who: opus/medium writes the design of the steps and the manifest, then sonnet/high builds. Size: large, two or three sessions. Needs: P05, P08, P11 (so every step has been done by hand at least twice).
- Read: the four journey notes' repeated steps, `docs/research/digest/pipeline.md` ("One command per character").
- Do: export, bone map (call `match_bonemap.py`, which exists but isn't wired in), textures, scale, clips, trims found by the motion meter, weapon, toon look, cloth, moments, hit marks, ready check. Each step can be re-run alone. It stops with one clear question when it can't decide.
- Done when: it rebuilds Archer in a scratch folder with the same result, then brings in Phainon, whose export is already on your disk, with no new code and under 20 minutes of work.

## Part E: any humanoid, shared moves

The idea: a move belongs to everyone. A clip is stored once with its body type and weapon, and each character plays it adjusted to their own arms and legs.

**[x] P16. What breaks today** (done 2026-12-18; list in docs/pipeline/shared-moves-faults.md)
- Who: sonnet/medium. Size: medium. Needs: P03.
- Do: put Welt's and Saber's main clips on Gintoki, Kiana and one very short character; put a stock clip on Welt. Nobody has ever tried this. Measure with the motion meter and make strips.
- Done when: a ranked list of real faults. P17 to P19 are adjusted to it before anyone builds them.

**[x] P17. Body profiles** (done 2026-12-18; arm fitting is a first pass, P18 does hands and feet)
- Who: opus/medium. Size: medium. Needs: P16.
- Do: measure every character once (leg, arm, shoulder, hip height, hand size) and store it. Use it when a clip is moved. Sort bodies into a few types and mark each clip with the types it suits. Leg scaling exists in `import_clip.gd`; arms and shoulders don't.

**[x] P18. Feet on the floor, hands in place** (done 2026-12-18; `import_clip --fit-body`, reviewed; Welt on Kiana, Gintoki, Sonic passes)
- Who: opus/high. Size: large. Review: yes. Needs: P17.
- Read: `docs/research/results/13-animation-quality-and-retargeting.md` (option H), Godot's `TwoBoneIK3D`.
- Do: correct feet and hands while importing and save the result into the clip. Then nothing extra runs in the battle, and you see the final result in the workshop. Two-handed weapons keep both hands on the grip.
- Done when: the motion meter passes for Welt's clips on a tall, a medium and a short character.

**[x] P19. The shared move library** (done 2026-12-18; catalog of 83 moves, 5 sets; saber_basic on Gintoki has a wrist jump and slide fault)
- Who: sonnet/high. Size: medium. Needs: P18, P04.
- Do: one catalog of shared moves with name, moment, weapon, body types, source. The workshop can filter it and give a character a whole set at once (idle, three attacks, hits, stagger, victory).

**[x] P20. `tools/pipeline.sh character <file>`** (built and proven 2026-12-18 on Gintoki as a scratch copy; the owner's never-seen model is still Gate E)
- Who: sonnet/high. Size: medium. Needs: P15, P19.
- Do: the same one command for any humanoid model. Loose hair and cloth get physics from a default setup.
- Done when: a model the owner picks, never seen before, fights in rehearsal with a full set of moves in one session.

**Gate E (you, 20 minutes).** Pick the model for P20 and judge it in the workshop.

## Part F: the next characters (added 2026-12-18)

**[x] P21. Gilgamesh, with his own Star Rail moves** (done 2026-12-18; owner has not looked yet)
- Who: sonnet/medium. Needs: P15.
- Do: `tools/pipeline.sh hsr gilgamesh`. He has Star Rail animations, so he is not the test for generic models.
- Done when: he stands in rehearsal with his own moves.

**[x] P22. Alice, the generic-model test** (done 2026-12-18; owner has not looked yet)
- Who: sonnet/high. Needs: P20.
- The owner's pick for Gate E. The model is Genshin's Alice and doesn't look quite right yet. She has no canon moves anywhere, so she gets generic but visually impressive spellcaster animations.
- Done when: the model looks right and she fights with a caster move set.

## Later, not sliced yet

- **Video to animation.** Try one clip with a free tool (QuickMagic or Rokoko have free tiers) once P18 exists, because that's the cleanup step it needs.
- **Time Eater.** Needs a skeleton made for its shape and hand-built moves. Best first job if Astra passes the motion exam, because building odd rigs in Blender is what its testers praise.
- **Moves from a text description.** Recipes exist but come out stiff. Revisit after the library.
- **Sound timing from game data, effects exported per hero.** Only if doing G35 to G37 by hand turns out slow.

## Who owns which files

Both plans can run at once, one session each, in the same folder. This keeps them out of each other's way.

| Golden stage session | Pipeline session |
|---|---|
| `game/battle/`, `game/combat/`, `game/ui/` | `tools/anim/`, `tools/pipeline/`, `tools/hsr/`, `tools/viewer/` |
| `content/presentation/`, `content/encounters/`, `content/enemies/`, `content/moves/`, `content/audio/`, `content/stages/`, `content/lighting/` | `pipeline/`, `assets/characters/`, `assets/enemies/`, `content/skins/`, `content/clip_marks/`, `content/animation_map/` |

Shared, so the second session waits for the first one's commit: `skin_data.gd`, `combatant_view.gd`, `content_validator.gd`, `docs/STATE.md`. A slice that must edit the other side's file says so in its report and commits that file straight away.
