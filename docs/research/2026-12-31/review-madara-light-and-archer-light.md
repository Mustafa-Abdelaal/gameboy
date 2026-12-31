# Review of Madara's light attack and Archer's light attack before they join the main game

> **Read this first**
> Madara's light attack: **safe to join**. Two small changes to how it looks; the camera no longer misses his face.
> Archer's light attack: **too early to say, do not join it yet**. The new body movement is not in the game files, and its author says the same.

Checked on 31 December 2026, last look at 18:45, by reading only. Each piece of work sits in its own branch. (A branch is a
separate copy of the project where work is made before it is added to the main game.) Madara's is `work/helper-15` at the
saved version `04b3a86b`. Archer's is `work/helper-6` at `0d13bbfb`, plus two files its author had not saved into the branch yet.

A light attack here is the stronger everyday attack that costs a skill point. Your rule for it: several quick hits, and it ends quickly.

## What is fine in both

- **The rules of both attacks are untouched.** Neither branch changes a file with gameplay numbers for a move or a hero.

| | Madara | Archer |
|---|---|---|
| Who it hits | all enemies | one enemy |
| Number of hits | 4 | 2 |
| Damage strength | 0.9 | 1.56 |
| Skill points | costs 1 | costs 1 |
| Energy gained | 29 | 28 |

- **No shared battle code changed.** Nothing under `game/` is touched, so no other hero can change because of these two.
- **All changed look and timing numbers are in the right place**, under `content/presentation/` and in Archer's skin file. (A skin
  file says which model, movements and sounds a hero uses.)
- **The texts the player reads still match** what the attacks do.
- **Nothing was left behind:** no test scenes, pictures or logs. `project.godot`, the project's main settings file, is unchanged.
- **Both can be added to the main game without a clash**, and they share no files, so the order does not matter. For Archer
  this covers only what is saved in the branch.

## Madara's light attack

### What changed

1. **The camera now follows his head while he makes the hand sign.** Two camera stops, at 1.10 and 1.27 seconds, were
   set at a fixed height above the ground. His head is lower than that at this moment, so the camera looked over him. Now the
   height is measured from his head, as the stops around them already did.
   `content/presentation/camera/moves/madara_light.tres:66-90`
2. **He breathes a little while he holds still.** The strength went from 0.0 (off) to 0.6. Only his row changed in a
   file that all heroes share. `content/presentation/breath.tres:198`

### Do the hits land at the right moment?

Yes. The attack and his body movement both last 5.2 seconds. The fire leaves his mouth at 1.70 seconds and is planned to
reach the enemies at 3.03. The four hits land at 3.03, 3.30, 3.57 and 3.83. He starts to relax at 3.95, after the last hit.

### What the pictures show

I looked at the two strips of 12 pictures, before and after the fix. The new one is
`F:\Projects\gameboy\reports\morning\2026-12-31-day\madara_light\battle_v2.png`, and the old one is `battle_v1.png` next to it.

- **Does fire appear?** Yes. First a small flame, then a stream, then a wall of fire that fills the picture.
- **Does it start at his mouth or his hands?** At his mouth. Picture 5 shows it clearly.
- **Do the enemies react?** Yes, the one enemy there. It hangs in the fire in picture 8, damage numbers appear, and it is on its feet at the end.
- **Is his head in the picture?** Yes, now. Compare picture 3: the old strip shows only the top of his hair, the new one shows his face.

### Findings, worst first

None of these needs to stop the join.

1. **The breathing also runs during the hand sign.** The setting covers every still moment of this movement, not only the
   moment he blows fire. He could seem to breathe in while fire comes out.
   - Where: `content/presentation/breath.tres:198`
   - Smallest fix, only if it bothers you: name the seconds where the breathing stays off. The file already supports that (`pauses_for` in `breath_data.gd`).
2. **His spoken line stays on screen longer in the new strip.** "Fire Style: Great Fire Annihilation!" is still there in
   pictures 9 to 12, and lies over his fan in the last one. In the old strip it is gone by picture 9. This branch changes nothing about
   subtitles, so the cause is somewhere else, and I did not find it.
   - Smallest fix: none in this branch. Watch for it when you play.
3. **5.2 seconds is long for a light attack.** The branch did not cause this. You asked on 28 December for a middle part where the
   fire travels, so I read it as your choice.

## Archer's light attack

### What it will be

He throws both swords, the camera shows them flying, and then they cut the enemy one after the other. It uses a ready
movement from Honkai: Star Rail with the camera made for it, which fits your rule that a ready movement beats a hand-made one.

### Findings, worst first

1. **The new body movement is missing.** The attack asks for a movement called `Ani_PassiveSkill`, and none of Archer's four
   animation files has it. If this joined now, the game would skip his throw and the camera made for it, while the swords still
   fly. The project's content check should also refuse it. The author knows: the last saved note says "clip and skin follow;
   do not join yet", and the command that brings the movement in was started and had not finished.
   - Where: `content/presentation/timelines/archer_light.tres:48`; the file that must gain it is `assets/characters/archer/archer_imported.res`
   - Smallest fix: finish the import and save that file into the branch.
2. **Two changed files are not saved into the branch.** One is the skin file, which connects the new movement and its camera to
   the attack. The other is a list of his movements that already calls this one "USED".
   - Where: `content/skins/archer_default.tres:61` and `:92`, `pipeline/archer/clips_all.md`
   - Smallest fix: save both together with the imported movement.
3. **The second hit comes slightly after its sword.** The second sword reaches the enemy at 1.50 seconds and the hit counts at
   1.55. That is three pictures at 60 pictures a second. It looks deliberate, and few people would notice. The first sword and
   hit match exactly, at 1.367.
   - Where: `pipeline/archer/light/build.py:102`, the script that writes these files
   - Smallest fix, only if it shows: remove the `- 0.05` there and run the script again.
4. **The start may jump.** Once you pick this attack, Archer waits in a fighting pose. The plan for the move says the throw
   starts from his normal standing pose. Reading cannot show whether the change is smooth.
   - Where: `pipeline/archer/light/shot-table.md`, and `content/skins/archer_default.tres:55`
   - Smallest fix: look at the first half second of the film before joining.
5. **The button pictures look swapped.** His light attack shows the picture named `heavy.png`, and his heavy shows `light.png`.
   This is already so in the main game and may be on purpose.
   - Where: `content/moves/archer_light.tres:6` and `content/moves/archer_heavy.tres:6`
   - Smallest fix: look at both buttons, and swap the two names if they are wrong.

### Do the hits land at the right moment?

On paper, yes. It stays short, with two quick hits.

| Moment | Now in the main game | In the branch |
|---|---|---|
| First hit | 1.10 seconds | 1.37 seconds |
| Second hit | 1.47 seconds | 1.55 seconds |
| End | about 2.07 seconds | 2.0 seconds |

The swords leave his hands at 0.55 seconds. The enemies are hidden until 1.22 seconds, because they would stand between him and the
far camera. They are back 0.15 seconds before the first hit. Behind each sword fly six fainter copies of the sword itself, so the
trail should follow the blade.

### Before it joins

The missing movement and the two unsaved files must be in. After that it needs the project's full check, one film, and a short second review.

## What I could not check

- I made no film and ran no tests. Whether either attack looks and feels good is yours to judge by playing.
- Madara's pictures show one enemy. I could not see the fire hit a full group, though the data says it hits everyone.
- Twelve still pictures cannot show whether his breathing looks natural or the camera moves smoothly.
- I do not know how long Archer's new movement lasts, because it is not in the game yet. So I cannot say that both hits fall inside it.
- I looked at no pictures of Archer's new attack.
- I did not read the long guide to the battle code, `game/battle/README.md`. Neither branch changes that code.
