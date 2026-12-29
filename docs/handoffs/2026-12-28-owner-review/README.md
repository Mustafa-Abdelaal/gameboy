# The owner's review of 28 December 2026: what we build from it

> **Read this first.** The owner watched the films of the night of 27 December. Their words are in the other files of this folder, each with
> the answers of Gemini and ChatGPT they pasted in. This page settles what gets built. Order of authority: the owner's own words, then this
> page, then the reference film, then Gemini's and ChatGPT's advice. The owner is away and has said: decide yourself.
> Method for every move: `docs/animation/flow-and-impact.md`.

All paths starting with `reports/` or `inbox/` are in the main folder, `/mnt/f/Projects/gameboy/`. Gemini's own comparison of our film with the
reference film is in `reports/video_review/2026-12-28/<move>.md` (if a file is missing, Gemini was too busy: ask again with
`tools/watch_film.sh`). "Checked" below means: looked up in the film picture by picture on 28 December.

## Welt's ultimate (`welt-ultimate.md`)

Reference: `inbox/downloaded welt assets/Gameboy Welt Ultimate demo.mp4`. Ours: `reports/morning/2026-12-28/welt_ultimate_after.avi`.

**Chain:** his cane gathers the light, he thrusts it at us, the flare from his hand becomes the black hole, it pulls the enemy and then us in,
we fall through into white, one slash cuts the hole open, the light of that cut is behind him as he pushes his glasses up, the arena comes
back with the same red line still in the air, he snaps the cane and the line explodes on the enemy.

Checked and wrong in ours (film seconds):

| Time | Ours | What it has to be |
|---|---|---|
| 0.3-1.0 | a blurred arena stands still for 0.7 s | the splash comes at once, as in the demo |
| 1.0-2.0 | flat splash picture | same picture, creeping closer, its lightning alive |
| 2.0-2.3 | a frontal standing picture with blue lines | gone: the demo has no such shot |
| 2.3-3.3 | seen from behind, crouched, still for a second | the demo's side view: he fills the left third, the enemy close at the right, he leans and brings the cane down while pink light runs along it; at most 1.2 s |
| 3.4-4.4 | he sits still in flat dark red, facing the wrong way; the flare dies and the picture is dark at 4.3 | camera from below, tilted 30 to 40 degrees, cane at the lens, hands moving, his real colours with pink light on them; **cut on the flare's brightest picture** |
| 4.4-5.7 | ring and rocks nearly stand still, the enemy is a yellow patch, the damage number sits on the ring | the camera falls in and rolls, rocks race inward on curves and vanish, the enemy is readable and dragged in, the ring changes thickness |
| 6.9-7.4 | white and then plain black for half a second | white at most 0.15 s, torn to black for 2 to 4 pictures, then the slash |
| 7.4-8.1 | a smooth pink wedge | ragged edge, broken rock inside the cut, sparks, a small tremble |
| 8.2-9.6 | black figure, grey-white fog, then the arena pops in | the slash's light is behind him, the arena is already visible at 8.6, warm, with the red line; his coat catches the red light. One camera move from here to the end |
| 9.6-10.5 | he points the cane and waits | he flourishes the cane and snaps it; the snap causes the blast |
| 10.6-11.4 | small pink star on the enemy | the loudest moment of the move: the red line snaps tight, a flash, a wave across the whole picture, camera kick, pink light on him and the ground, the enemy thrown |
| 11.4-11.9 | fades to black | no black; the camera eases home |

**Sound (checked by ear by Gemini, twice):** `welt_ult_demo` is the demo's whole soundtrack and has an **English voice in it**, on top of our
Japanese line. Take it out. Build the sound from Star Rail's own separate Welt sounds (`assets/audio/welt/sfx/`: ultimate cast, hit, loop),
placed on the new beats, plus the one Japanese line with a subtitle that says what he says. Which cues play today:
`content/presentation/timelines/welt_ultimate.tres:112`, `content/skins/welt_default.tres:62,68,75`.

Length: about 11 seconds, as in the demo plus the splash. Film and judge at 60 pictures a second.

## Madara's ultimate (`madara-ultimate.md`)

Reference: `inbox/madara/footage/clips/meteor_scene_cut.mp4` (the anime scene without the reactions) and sheets `c1` to `c4`.
The owner: "I JUST WANT THE SCENE FROM THE ANIME !! ofc cut the reactions and fluff, I want both meteor's presentations."
**Rebuild the scene, don't patch it. Keep his face (they like it) and both voice lines.**

**Pose (settled):** no raised open hand anywhere. The cast is the anime's own (sheet c1, 10:28.3 to 10:29): forearms folded before the chest,
one hand upright at his mouth, hair blown up, under a second. From there the hand sinks and the arms are simply **crossed**
(`inbox/madara/spec_pictures/01_1_...jpg`; he already has an idle with crossed arms). He stays like that to the end. This replaces "one hand
rises" in his older design.

**Shots, about 12 seconds after the splash:**

| # | Seconds | Picture |
|---|---|---|
| 1 | 1.5 | Low, looking up at him. The sign, the technique's name, arms crossed. The light turns grey, as if something stood before the sun |
| 2 | 3 | **The panning shot the owner asked for.** Starts low behind the enemies, small in front of the ruins. A shadow runs over the ground. Then one unbroken tilt up: ruins, clouds pushed apart, the underside of the first rock, which never fits in the picture. It comes down painfully slowly |
| 3 | 1.5 | From far, side on: the rock, with the enemies and the ruins tiny under it, grinds into the ruins and the sand and **stops there** (hit 1): dust ring, deep blow, the enemies pressed to the ground. It hangs over them, dust pouring off |
| 4 | 1.8 | His face in shade, arms crossed. "And what will you do about the second one?" The real recording is `inbox/madara/footage/voice/1_second_meteor_voice_only.wav` |
| 5 | 2 | Tilt up along the first rock: the clouds open and the second, larger one comes through, both in one picture (c4, 13:53) |
| 6 | 0.8 | Close: two dark curves close the last gap of sky. Silence. White crack on black for a few pictures |
| 7 | 2 | Contact (hit 2, the loudest): the second drives the first down, both break into large blocks, grey dust crown growing outward, the ground caves in. Far camera, everything shakes |
| 8 | 1.2 | Him in front of the dust, arms still crossed, coat blown by the late wind. Then an eased way home |

**Rock:** broken, uneven outline, layers, craters and cracks at three sizes, plain dark grey-brown like c4. The white petal pattern on its
underside goes (checked: it reads as a flower). Clouds bend round it, crumbs and dust trail off it. No lava and no fire on the rock.
The collision is stone and dust; fire at most as a short glow inside the dust.

## Archer's heavy (`archer-heavy.md`)

> **Owner's correction, 29 December, after watching the first films. It goes before everything below about his body:** "Archer heavy now looks
> like he's exerting himself way too much! this should feel like a routine for a guardian such as himself, again use HSR as reference for how he
> SHOULD look and feel!" So: no shaking arms, no body thrown back, no sliding foot, no long brace. His body does what Star Rail's does: a calm draw,
> still while he aims, only the bow hand moves at the release, then the arms drop and he stands relaxed while it blows up behind the enemy.
> The impact the owner missed on 28 December comes from the arrow, the pierce, the blast, the enemy, the camera, the light and the sound.

Reference: `inbox/archer/references/archer_skill.mp4`, normal-speed takes only. Ours: `archer_heavy_after.avi`.
The owner: "I feel no sense of impact or weight from it at all", "a silent model holding another model and some VFX are happening".

**Chain:** he drags the bow open against a pull that shakes his arms, lets go, the shot throws him back, we fly with it, it goes through the
enemy, one beat of nothing, then the world behind the enemy goes up and the wind reaches him.

Checked and wrong: from 0.8 to 2.0 s he is one held pose; at the release he does not move; the camera stands in every shot; at 3.3 s he is
already upright and relaxed while the explosion still grows; at 4.2 s the normal arena pops back.
What to do: load the back leg and shoulder, tremble that grows, coat pulled toward the arrow and then blown back; recoil on the release
picture (bow arm kicked up, trunk back, drawing hand flung open, a foot sliding) and **he stays braced until the blast is over**; the camera
narrows while he aims, jumps wide at the release and rides with the arrow; freeze of 3 to 5 pictures as it pierces, near silence, then the
dome with a slow heavy shake; orange light on his coat and the ground; the enemy bent and thrown; dust, embers and a scar on the ground that
fade for a second. His clip is Star Rail's own: lay the coil, tremble and recoil over it (the `"over"` layer in
`.claude/skills/animate-moves/references/joining.md`). One big blow stays one big blow. Length up to 5 s.

## Madara's light (`madara-light.md`)

Reference: `inbox/madara/footage/clips/fire_anime.mp4` (times in `inbox/madara/footage/NOTES.md`, section b). The owner likes the set-up and the
big fire. Missing: the middle, and an ending you can take in. "Even if it added like 1-2s ... but try not making it too long."

Checked: the wall already stands at full size on the first picture of the wide shot, and at 3.3 s it cuts to a clean arena.
Keep everything up to the flame bursting from his mouth. Then new:
1. **Travel, about 0.8 s:** low beside the front of the fire, racing over the ground with it from him toward the enemies (anime 4:57.6). It
   starts as wide as he is and grows into a wave.
2. **Contact, about 0.4 s:** from the enemies' side, small and dark, the wave fills the horizon and hits: short freeze, bright picture,
   they are thrown back.
3. **The wall**, as now, with the four damage ticks.
4. **Dying down, about 0.8 s, no cut:** the wall sinks into low flames, smoke and embers; the burnt enemies stagger and are readable; the
   total stands still long enough to read. Then ease home.
The thin stiff jet from his mouth becomes a widening stream. Total at most 5.2 s.

## Archer's ultimate (`archer-ultimate.md`)

Reference: `inbox/archer/references/archer_ultimate.mp4`. Star Rail's shots win where Gemini's general advice differs (his closed eyes that open,
for example, are Star Rail's). To fix, strongest first: the sword rain in three growing waves that meet at the enemy, with one huge blade
last; the freeze and a camera kick on it; speed lines with an open middle, so the enemy can be seen being hit; the enemy reacts; low camera
behind him when the world opens, so he and the gears tower; swords that tremble before they fall; orange and blue light on him; the fireball as
one mass; a rise, a short silence and a deep hit in the sound.

## Madara's heavy (`madara-heavy.md`)

The best of them already. To fix: he commands each blow with a small gesture (he looks like a bystander); the arena darkens by a third
while the giant stands and blue light falls on him and the ground; his hair must not turn flat blue in the first picture; dust with soft, uneven,
see-through edges and different left and right; rocks shaded, sinking or fading out; the eye shot shorter (about 0.15 s) with a push in; the
giant burns away over about 0.4 s where we can see it. Swing: a band across the whole picture, as in the anime
(`inbox/madara/footage/clips/susanoo_swings_cut.mp4`).

## Ultimates out of turn: focus and turn list (`short-notes.md`)

**What Star Rail does** (check it in any gameplay video before building, and save stills to `inbox/hsr_common/turn_list/`): the moment you press a
hero's ultimate, that hero becomes the one in focus: camera behind them, their ready pose, their card lit, targets chosen for them. In the turn list a new
entry with their face and an ultimate mark slides in on top, and the hero whose turn it was moves one place down. Several waiting
ultimates stand in order. After the last one the entry leaves and the view and list return to the interrupted hero.

**Why ours doesn't** (found in the code): `battle.gd` `_begin_aim` changes the buttons and rings, never the stage, the card or the pose;
`camera_director.gd` `show_pick` always frames `sim.current_actor()`; with `only_actor_visible` on, the ultimate's owner is even
hidden while you aim. After the ultimate nothing resets `_stage_actor`. The list (`turn_rail.gd`) only knows `sim.preview_turns`.
**Traps:** the extra entry needs its own key (`ult:<hero>`), or the normal entry slides up; cancelling must undo everything; enemy turns and
back-row heroes too; autoplay and the rehearsal use the same path. `BattleSim` needs no change.

## Sounds (`short-notes.md`)

"beeb and poop stock sounds are horrible !! get ACTUAL sound effects used by actual games like HSR, naruto storm...etc". Counted: 64 entries
are tones made by our own scripts, 86 come from a free stock pack (Kenney). **All 150 get replaced by real game sounds**, menus included.
Real Star Rail sounds come out of the installed game with `tools/hsr_audio/resolve_event.py`
(`/mnt/e/Games/Star Rail/Games/StarRail_Data/StreamingAssets/Audio`). Hero sounds have known names (`Ev_sfx_avatar_<Name>_Skill01`...). Menu sounds do
not: export the sound bank that holds them and let Gemini sort them (`tools/watch_film.sh listen`), or take them from clean recordings of the menus.
For Madara: Naruto Storm's own effects (fire, Susanoo, impacts), from sound collections online.

## Answers to the questions of the last morning page

1. 3D picture at 150%: **yes**, as a switch in Options, on by default.
2. Full screen: stays an option; the game opens in the window.
3. The three junk files are deleted (28 December).
4. Welt's mouth moves when he speaks: **yes**.
5. Unqueued work: **yes, after the more urgent work**: Jotaro's time stop, Mash's Camelot wall, Shirou's Rho Aias, then Shirou's own music.
6. Weekly limit per night: 30 points.
