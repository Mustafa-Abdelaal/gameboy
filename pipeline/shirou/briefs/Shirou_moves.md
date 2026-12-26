# Emiya Shirou: move sheet

> **This is OUR plan, not the owner's.** The owner has his own kit for this hero, but the link to it does not load. So we
> planned the moves from the established story (Unlimited Blade Works route). **If the owner supplies his kit, it replaces
> everything under "Moves".** Written 26 December 2026.
> Every detail (frame by frame) is in the four plan files in `pipeline/shirou/forms/`. If this page and a plan file disagree,
> the plan file is right.

## Three separate heroes, what they share

| | Shirou | Archer (in the game) | Muramasa |
|---|---|---|---|
| Twin blades Kanshou and Bakuya | yes | yes | no |
| Unlimited Blade Works (the field of swords) as ultimate | yes, own version | yes | no |
| Ultimate | Unlimited Blade Works | Unlimited Blade Works | Tsumukari Muramasa |
| Moves | own | own, already built | own |

**How sharing works:** the blades become one weapon in `assets/weapons/` that both skins point to. The sword field is one set
piece that both ultimates open; each hero has their own body movement, camera and voice lines in front of it.
Changing the shared piece changes both heroes, so Archer's ultimate is filmed again after each change.

## The character
- Temper in three words: stubborn, earnest, fierce. (In the tools: `fierce`.)
- How they stand when nothing happens: feet apart, arms at his sides, **hands empty**. The blades only exist during a move.
- What they would never do: pose, show off, spin, or hit someone from a safe distance. He runs there himself.
- Age or outfit: about 17, brown school uniform (the model we have). The version with Archer's arm (Heaven's Feel route)
  becomes a separate skin later, with a few changed moves.
- Role: attacker. Three attacks on one enemy, one ultimate on all enemies.

**What makes him different from Archer.** Archer is a calm veteran: his blades are already there, his feet are light, his
swords fly. Shirou makes the same blades from nothing, badly, and pays for it: they break. He hits with his whole body, a bit
too big, and is out of breath afterwards.

**Left out on purpose:** thrown pairs of blades (Crane Wings, belongs to his Heaven's Feel version), the long blades
(Overedge, Archer's), any famous sword the story does not clearly show him making in this route, and flying swords.

## Moves (our plan)

"Trace" is his magic: he makes a copy of a weapon he has seen. In the game: blue lines draw the blade in his hand.

**Basic: Trace On** (one enemy, 2.8 seconds, 1 hit). Plan: `forms/Shirou_Basic_TraceOn.form.md`
- What you see: empty hands held out, blue lines draw the white and black blade. He runs in, leaps the last stretch, lands,
  pulls the white blade far back and cuts down across the enemy in one long lunge. Back in his place, the blades fade.
- From the story: 8 February, the fight against Kuzuki, the first time he makes Kanshou and Bakuya, the blades he saw Archer use.
- Movement: run `Shared_hsr_male_FastRun`; the cut `ual1/Sword_Attack` 0.03 to 0.67 s (looked at on Shirou: right arm back at
  shoulder height, deep lunge, cut downward across the body). The last leap is the end of the same run clip.
  Making the blades: the tool's ready pose `cast` (both hands in front of the body, drawn apart).

**Light: Trace, Again** (one enemy, 3.6 seconds, 3 hits). Plan: `forms/Shirou_Light_TraceAgain.form.md`
- What you see: he makes the blades while running. First cut with the white blade: it bursts. Second cut with the black one:
  it bursts too. Blue lines draw a new pair in his raised fists, and he slams both down. That third blow is the hardest.
- From the story: most of his copies shatter on the first blow because they are poor copies, and he makes the next one.
  13 February, second fight against Kuzuki, where the spell is "Trace, again".
- Movement: run as above; first cut `ual1/Sword_Attack`; second and third blow: the tool's
  ready poses `chop` (left hand, measured from Saber's sword move) and `slam` (both fists, measured from Flame Reaver's smash).

**Heavy: Unbending Strike** (one enemy, 4 seconds, 1 hit). Plan: `forms/Shirou_Heavy_UnbendingStrike.form.md`
- What you see: he makes the blades, runs straight at the enemy without any guard, stamps his left foot down, pulls the white
  blade back beside his hip and drives it forward with his whole body. The enemy flies back. He stays there, then straightens,
  breathing hard, and only now the blades fall to pieces.
- From the story: the duel with Archer, which he wins although he is weaker, because he will not stop. **That the last blow is
  a straight thrust is our choice:** the source we could read only says "a strike".
- Movement: run as above; the thrust: `acheron/Ani_Skill03_01` 0.00 to 0.33 s (looked at on Shirou: low and coiled with the right hand down by
  his hip at 0.13 to 0.26, then the right arm straight out at shoulder height in a long lunge at 0.32).

**Ultimate: Unlimited Blade Works** (all enemies, 7.8 seconds, ONE big hit). Plan: `forms/Shirou_Ultimate_UnlimitedBladeWorks.form.md`
- What you see: his closed eyes open. A ring of fire runs outward and his own world stands there: a plain full of swords at
  dawn. He spreads his arms, the twin blades appear, he runs between the swords at the enemies himself. The last step is in
  slow motion, both blades over his head, then one blow. He stands there out of breath while his world burns away.
- From the story: 15 February at the temple, the fight against Gilgamesh, which he wins at arm's length inside his own world.
- How it differs from Archer's: Archer stands still in a red dusk while swords rain down. Shirou runs through his dawn and hits
  by hand; no sword flies.
- Movement: standing `Shared_mydei_idle`, run as above; the arms opening and the last blow are the
  tool's ready poses `spread` and `slam`. If the blow looks stiff, take `saber/Ani_Skill03`: both hands overhead 0.50 to 1.20 s,
  hit at 1.32, down at 1.88 (looked at on Shirou: a clean two-handed chop, but with straight legs).
- The sword field is the shared set `unlimited_blade_works`; his dawn version is picked by itself.

**Follow-up or buff:** none planned. His assist and support stay as they are.

### Proposed numbers (text only; the builder puts them in `content/moves/shirou_*.tres`)
The total damage stays as it is today; only the number of hits has to match what you see.

| Move | Name today | New name | Damage, times attack | Hits today | Hits new |
|---|---|---|---|---|---|
| Basic | Jab | Trace On | 0.95 | 1 | 1 |
| Light | Double Cut | Trace, Again | 1.68 | 2 | 3, weights 1, 1, 2 |
| Heavy | Triple Smash | Unbending Strike | 1.68 | 3 | 1 |
| Ultimate | Sweeping Finisher | Unlimited Blade Works | 2.11 on each enemy | 2 | 1 |

The four descriptions need a new sentence too, because they name the old number of hits. When the owner looks at balance:
Archer's ultimate does 2.34, so Shirou's is a little weaker for now.

### What the builder must watch
- **First fetch the clips**, in one command: `tools/anim/move.sh shirou bring hsr_male/FastRun ual1/Sword_Attack acheron/Ani_Skill03_01`.
- In a separate work folder two source files are missing, and the tools then say "NOT IN THE PROJECT". Make the folder with
  `tools/worktree.sh new <name> welt gintoki`, or copy `pipeline/welt/work/welt_rigged.glb` and
  `pipeline/gintoki/work/sword_src/acheron/anim.glb` from the main folder.
- Heavy: after 0.33 s the thrust clip runs on and he leaves the picture, so the plan holds him at 0.31 to 0.33. Look at the
  held pose (frames 2 to 48): both feet must touch the floor. If they don't, take `ual2/Sword_Block` for the thrust and the
  hold: deep knees, right arm straight forward, held from 0.12 to 0.60 s (looked at on Shirou; its wind-up is very short).
- `wire` warns that the number of hits differs from the game data (light 3 against 2, heavy 1 against 3, ultimate 1 against 2).
  The warnings go away with the new numbers above.
- The black blade is in the LEFT hand, the white one in the RIGHT. He starts and ends every move with empty hands.
- In the light attack the new pair is drawn (frame 30) before the last pieces of the old black blade are gone. That should
  work, because the pieces are separate from the blade, but nobody has seen it yet. Look at a picture of frames 26 to 46.
- The sword field has never run inside a real ultimate. Film the ultimate with stand-in poses first and look at the shots
  `SET:wide` and `SET:hero` before polishing the body. He must not run through a sword: check the path in the shot LOW_BEHIND.
- The field closes at frame 58, after the picture has cut to his face. The last shot (frame 108) must show the normal arena.
- Afterwards film Archer's ultimate only if you changed the shared sword field.
- Blades breaking use Archer's glass sound for now (`archer_layer_mark_glass`).

## Voice
Japanese only, like the other Fate heroes; the subtitles say what the Japanese says. Voice actor: Noriaki Sugiyama. The plans hold
no sound rows for the voice yet, only the frame where each line starts.

| Move | Starts at frame | Japanese | Subtitle | Where the line is from |
|---|---|---|---|---|
| Basic | -119 | 投影、開始（トレース・オン） | Trace, on. | 8 February, against Kuzuki. [Spell list by date](http://walachia.web.fc2.com/spell/sirou.html) |
| Light | 24 | 投影、再開（トレース・オン） | Trace, again. | 13 February, second fight with Kuzuki. Same list |
| Heavy | -60 | けど、自分には負けられない！ | But I can't lose to myself! | Duel with Archer. [Type-Moon wiki, Japanese](https://typemoon.wiki.cre.jp/wiki/衛宮士郎) |
| Ultimate | -330 | この体は、無限の剣で出来ていた | This body was made of endless swords. | Last line of his own version of the spell. Type-Moon wiki, as above |
| Ultimate | -198 | 武器の貯蔵は充分か | Do you have enough weapons in stock? | Against Gilgamesh. Type-Moon wiki, as above |

- "Trace, again" is **spoken** exactly like "Trace, on" (トレース・オン); only the written characters say "resume". One recording
  can serve both, best a hurried take for the light attack.
- The full weapons line is 「いくぞ英雄王――武器の貯蔵は充分か」, "Here I come, King of Heroes. Do you have enough weapons in stock?" We
  use the second half: the first half speaks to Gilgamesh, who is a hero in our own game.
- Spare line for the heavy, also from the duel: 「決して、間違いなんかじゃないんだから！」, "Because it is definitely not a mistake!"

**Where to get his voice for free** (none of it downloaded or listened to yet):
1. "Emiya Shirou, Fate/unlimited codes (JPN), PlayStation 2" at
   https://sounds.spriters-resource.com/playstation_2/fateunlimitedcodes/asset/442789/ : a fighting game, so short battle lines
   by the right actor. The page turns programs away; a person has to open it in a browser and download the file. Which lines
   are in it is not confirmed.
2. 101soundboards has clips of the TV series, probably with music underneath. It turns programs away too.
3. The same actor as Senji Muramasa in Fate/Grand Order: clean files at `https://static.atlasacademy.io/JP/Audio/Servants_104900/`
   (for example `0_B010.mp3`). That is an older, gruffer man, so only grunts of effort and pain, or as a sample for a voice model.
- Lines nobody can supply: make them with the voice tool from a clean sample, as was done for Madara
  (`pipeline/madara/voice/lines.md`). Real recordings are wired in as for Gilgamesh (`pipeline/gilgamesh/voice/lines.md`).
