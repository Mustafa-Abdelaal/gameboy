# What the game still needs for cinematic ultimates

An **ultimate** is a hero's biggest move: 5 to 8 seconds, told in several camera shots. The recipe for building
one is the skill `.claude/skills/animate-ultimate/`. This list holds what the recipe asks for and the game cannot
do yet, best buys first. Rows marked **done** work: see "How to use the finished ones" at the
end. Numbers are (untested).

**Words.** *Cue*: a line in a move's timeline file that says "at this frame, do this". *Clip*: one saved body
animation. *Prop*: a thing that is not the body, like a book. *Shader*: a small program that colours a surface.
*Grey version*: body, camera and timing only, without effects.

**Sizes.** Small: one or two files, a few lines each. Medium: one new part plus its test. Large: several parts
that must work together.

**When an entry is finished**, whoever built it writes **done** in its row and adds the exact line under "How to use the
finished ones" at the bottom. For an ultimate nobody types those lines: `tools/ult/ult.sh <id> wire` writes them from the shot
card. A new ability must be added there too (`tools/ult/ult.py`).

## Decide first (owner)

- **Alice's ultimate hits each enemy twice today; your text has one big hit.** `hits = 2` in
  `content/moves/alice_ultimate.tres`. My pick: 1 hit with the same total damage, because one calm stamp cannot
  land twice. It is a combat number, so nobody changes it without your yes.

## Part 1. The smallest set for Alice's ultimate

Entries 1, 2 and 6, plus the owner's answer above, are enough for the grey version. After it, the owner can already judge pictures and rhythm.

| # | What | Why it matters | Files | Size | State |
|---|---|---|---|---|---|
| 1 | **Hero path cue**: the hero floats, sinks or glides along points given per frame. Plus Alice's floating clip | she hovers 2.6 m up for most of the move; today a cue can only slide a hero toward the target and back | `game/battle/cue_player.gd`, `game/battle/combatant_view.gd`, `game/content_types/timeline_cue.gd`; the clip is made beforehand by a stronger model with the skill `animate-moves` | medium | **done** (the cue). Alice's floating clip is `custom/Alice_Ultimate_StorybookRewrite` |
| 2 | **Speed cue**: the world at 0.2 speed for chosen frames | the held breath before the seal drops. `punch()` in `game/battle/battle_clock.gd` already slows the game; it only needs a cue | `cue_player.gd`, `timeline_cue.gd` | small | **done** |
| 3 | **White-gold flash instead of the impact drawing** | the game always shows the hard black and white drawing on an ultimate's last hit; her text wants a flash. The flash must pass through `flash_limiter.gd`, which protects players with epilepsy and stays unchanged | `game/battle/battle.gd` (`_wants_impact`), `cue_player.gd` | small | **done** |
| 4 | **Enemy path cue**: thrown back 3 m, skid, walk back | without it the biggest hit in the game moves nobody | same as 1, for the targets | medium | **done** |
| 5 | **Dark stage and hidden arena between two chosen frames** | the real arena must snap back at frame 68; today both last the whole move | `game/battle/takeover_stage.gd`, `game/content_types/ultimate_takeover.gd`, `game/battle/fx_schedule_player.gd` | medium | **done** (`takeover` and `lights_up`; a set hides the arena by itself) |
| 6 | **Her smile and narrowed eyes** | the first shot is nothing but her face. Done with the `face` cue: any expression of her face library at any frame | `game/battle/face_player.gd`, `content/presentation/face_expressions.tres` | medium | **done** |
| 7 | **Storybook arena**: folding walls, book sky with stars and gold cracks, shatter | this is the idea of the move | `content/presentation/stage_sets/storybook.tscn`, `game/battle/stage_set_player.gd` | large | **done** (the `set` cue) |
| 8 | **Wax seal star** | the thing that hits | `content/presentation/props/alice_seal.tscn` | small | **done** (prop `seal`) |
| 9 | **Big grimoire and turning halo** | her outline in the first shot; the small book exists (`content/presentation/alice_grimoire_look.tres`) | `content/presentation/props/alice_grimoire_grand.tscn` | medium | **done** (prop `grimoire_grand`) |
| 10 | **Three ready-made effects** (floor ring, big blast, smoke afterwards) **and a crimson colour set** | useful for every hero, not only Alice. Another session is adding ready-made effects now: check first | `content/presentation/fx_presets/shock_floor.tres`, `blast.tres`, `aftermath_smoke.tres`; `fx_palettes/crimson.tres`; names in `fx_picks.tres` | medium | **done** |
| 11 | **Paper pages and petals** | says "book" during the explosion | `content/presentation/stage_sets/pages.tscn` | small | **done** (the `set` cue `pages`) |
| 12 | **Four sounds**: snap, unfolding paper, stamp with glass, falling shards | half of the weight of a hit is sound | `content/audio/audio.tres`, a row each in `docs/assets/<hero id>.md` (or the matching `docs/assets/shared-*.md`) | small | **done**, with sounds the project had: `archer_layer_mark_glass` (snap), `saber_ult_scatter` (paper), `mydei_ult_press` and `welt_lattice_break` (stamp and glass), `layer_lattice_glass_b` (shards) |

Order: 1, 2 and 6; grey version; owner looks; 3, 4 and 5; 10; then 7, 8, 9, 11 and 12. If the owner changes
the shots after the grey version, no art was wasted.

## Part 2. Better for every hero

| # | What | Why it matters | Files | Size | State |
|---|---|---|---|---|---|
| 13 | **Card checker and builder**: checks the shot rows, then writes the camera and timeline files | today a small model copies these by hand, the most likely place for a mistake. Biggest saving here | `tools/anim/check_form.py`, a new script in `tools/anim/` | medium | **done**: `tools/ult/ult.sh <id> card` and `wire` |
| 14 | **Effects light up bodies** | a blast that leaves the hero grey looks pasted on | `game/battle/stage_cue_player.gd` | medium | **done** as a cue (`light`) |
| 15 | **Hero off-centre** in the picture | today the camera always looks straight at its subject, so most shots put the hero in the middle | `game/content_types/camera_key.gd`, `game/battle/camera_director.gd` | small | **done** (`screen_place`) |
| 16 | **Effects break apart at their end** | our own scenes vanish in one frame | `fx_schedule_player.gd` and each scene | medium | open |
| 17 | **Camera follows a chosen body part or the enemy in flight** | today it can only follow the hero's head | `camera_director.gd` | medium | **done** (`follow`) |
| 18 | **Impact drawing at a chosen frame** and for a chosen length | lets it sit before or after the hit | `game/battle/impact_frame.gd`, `cue_player.gd` | small | chosen length on a normal move's main hit: **done** (`impact`). Before or after the hit: open |
| 19 | **Finger curls**: pointing, open, fist as a layer over any clip | hands fill the picture in close shots | `combatant_view.gd` | medium | open |
| 20 | **Prop cue with a path**: appear, float, fly, break | done with the `prop` cue: the scene is only the thing, its cue lines move it | `game/battle/prop_player.gd` | medium | **done** |
| 21 | **Empty world**: any hero's fight in a coloured void with lines | a cheap version of Alice's own world | `takeover_stage.gd` | medium | open |
| 22 | **Choose who is seen in each shot** | hides allies or enemies who stand in the way | `cue_player.gd`, `combatant_view.gd` | small | **done** (`hide` and `show`; `ult.sh` writes them from "not seen") |
| 23 | **Camera ease that starts slowly and ends fast** | the crash toward a face; today a cut does that job | `camera_key.gd`, `camera_director.gd` | small | **done** (ease 7) |
| 24 | **Blur that streaks out from the hit** | adds speed for a few frames; the last polish | a shader and a cue | small | open |
| 27 | **Destruction that fits the arena's ground** | today every arena throws up earth, which only looks right on `dirt_duel`. The neon arena should break into metal plates, sparks and cables, and a snow arena should throw snow with dirt under it. The idea: one word for the ground's material in the stage's data (earth, metal, snow), which the effects read | `game/content_types/stage_data.gd`, `content/presentation/fx_presets/`, `game/battle/effects_player.gd` | large | open |
| 28 | **Camera shake before the main hit** | a `jolt` row with a frame below 0 is dropped by `wire` (the first of Madara's two meteors shakes only because his set moves its own camera) | `tools/anim/wire_move.py` (`surroundings`) | small | **done**: `W \| -90>-40 \| jolt \| strong` works at any frame |
| 29 | **Music that drops out and comes back on the hit**, and a muffled version of an impact | Madara's ultimate asks for silence at the meteor reveal and a dull first impact; today the music only goes quiet with `stage dark` | a music cue in `game/battle/cue_player.gd` | medium | **done**: `W \| -300>0 \| music out, fade=0.6, back=0.15`, and the word `muffled` on an N row (`N \| -6 \| hit_heavy \| muffled`) |
| 30 | **A reflection in the eyes** | Madara's last close-up should show the orange blast in his eyes | the eye material of the hero, a cue | medium | open |

## Part 3. Tools for checking

| # | What | Why it matters | Files | Size | State |
|---|---|---|---|---|---|
| 25 | **Capture at 60 pictures a second** | ours makes 30, so the flash check for epilepsy safety cannot be trusted yet. Do this before the first flashy ultimate is called finished | `tools/capture_clip.sh`, `tools/move_frames.sh` | small | **done** for ultimates: `tools/ult/ult.sh <id> watch` |
| 26 | **Capture with one effect switched off** | the effect checker needs a picture without it to measure one effect alone | same | small | open |

## How to use the finished ones

A timeline file is `content/presentation/timelines/<name>.tres`. Each block below is one cue. Paste it above
`[resource]`, give it its own `id`, and add `SubResource("that id")` to the `cues` list at the bottom.

**Rules for every block**
- `ExtResource("3")` must be the id of `timeline_cue.gd` in that file. Look at its other cues.
- `frame` counts from the hit, 30 frames a second. 0 is the hit, -10 is ten frames before it.
- `scope`: 0 = once in the move, 1 = every hit, 2 = the last hit, 3 = the first hit.
  If a target dies earlier, its last hit is the one that kills it: the number, freeze, shake, sound, flash, effect,
  reaction and flight of `scope = 2` come there. The attacker's own things and the camera keep the planned last hit.
- `who = 1` is the attacker. Leave `who` out for the target.
- In an ultimate, a cue with `scope = 0` belongs to the opening, so its frame is below 0.
- Check with `tools/verify.sh`, or only the data: `tools/godot.sh headless -s res://tools/validate_content.gd`.
  It says in plain words what is wrong.
- The highest, furthest and longest allowed values are in `content/presentation/body_cues.tres`, for `prop` in
  `prop_cues.tres` beside it.

### Move a body: path

One text line per point: `"<frame> <direction> <metres> ... <ease>"`.
- The frame counts from the cue's own frame.
- Directions: `up`, `down`, `toward` and `away` (from the other fighter), `left`, `right`.
- Every point is measured from the body's own place, not from the point before. What you leave out is 0.
- The last line must be `"<frame> home"`.
- The **ease** is how the speed changes on the way to that point. `linear` steady (used when you write none),
  `in` slow start, `out` slow end, `in_out` both, `rise` thrown up, `fall` dropping, `cut` waits and then jumps.
- To hold a height, let the body drift a little (`up 2.6`, then `up 2.5`). A dead still body looks broken.
- The move is over only when every body is home. If the enemy's way back is longer than the hero's clip, the hero
  stands in the clip's last pose meanwhile. Then shorten the way back.

The hero floats up, hovers and sinks (row 1):
```
[sub_resource type="Resource" id="hover"]
script = ExtResource("3")
frame = -60
kind = &"path"
scope = 0
who = 1
path = PackedStringArray("20 up 2.6 in_out", "40 up 2.5 in_out", "60 up 2.6 in_out", "80 home in_out")
```

The enemy is launched, thrown back 3 m, skids and walks back (row 4):
```
[sub_resource type="Resource" id="thrown"]
script = ExtResource("3")
frame = 0
kind = &"path"
scope = 2
path = PackedStringArray("6 up 1.4 away 0.8 rise", "10 up 1.5 away 1.2 linear", "18 away 2.4 fall", "28 away 3 out", "40 away 3", "64 home in_out")
```

### Slow the world: speed

`amount` is the speed (1 = normal, 0.2 = a fifth), `frames` how long. Frames are counted in slowed time: 6 frames
at 0.2 last one real second. Sounds and effects stay on their frames, and sounds keep their pitch (row 2):
```
[sub_resource type="Resource" id="breath"]
script = ExtResource("3")
frame = -10
kind = &"speed"
scope = 0
amount = 0.2
frames = 6
```

### Blink: hide and show

Hides the body with its weapon and shadow. Every hide needs a later show with the same `scope` and `who`. To
appear elsewhere, add a path with `cut` while the body is hidden. Here the hero vanishes and stands 2 m closer:
```
[sub_resource type="Resource" id="gone"]
script = ExtResource("3")
frame = 4
kind = &"hide"
scope = 2
who = 1

[sub_resource type="Resource" id="elsewhere"]
script = ExtResource("3")
frame = 4
kind = &"path"
scope = 2
who = 1
path = PackedStringArray("2 toward 2 cut", "20 toward 2", "30 home in_out")

[sub_resource type="Resource" id="back"]
script = ExtResource("3")
frame = 8
kind = &"show"
scope = 2
who = 1
```

### How the target takes the blow: react

`name` is `light`, `heavy`, `launch`, `knockdown` or `get_up`. `launch` (in the air) and `knockdown` (on the floor)
are held, moving on slowly, until `get_up`, so they need one with the same `scope`. It only picks the body
animation: add a path to move the body too.
```
[sub_resource type="Resource" id="up"]
script = ExtResource("3")
frame = 0
kind = &"react"
scope = 2
name = &"launch"

[sub_resource type="Resource" id="stand"]
script = ExtResource("3")
frame = 28
kind = &"react"
scope = 2
name = &"get_up"
```
A skin without the clip plays the next best one and the log says so. No skin has its own launch clip yet, so a
launch shows the heavy hit. To give a skin one, add `launch`, `knockdown`, `knockdown_loop` or `get_up` to its
`moments`. A boss that is charging, or a broken enemy, only flinches.

### White-gold flash on an ultimate's last hit: finisher

Only in a hero's ultimate (`hits_in_turn = true`), once, always these values (row 3). Without it the black and
white drawing shows as before. The epilepsy protection can still refuse the flash; then nothing flashes.
```
[sub_resource type="Resource" id="gold"]
script = ExtResource("3")
frame = 0
kind = &"finisher"
scope = 2
name = &"white_gold"
```

### The black and white drawing on a normal move: impact

For the move's main hit, once, with `scope = 3`. `frames` is how long it stays; put the blast, the shake and the light
on the frame after it. A later crit or kill in the same move then shows no second drawing. The epilepsy protection
can refuse it: then the plain hit shows and nothing waits.
```
[sub_resource type="Resource" id="drawing"]
script = ExtResource("3")
frame = 0
kind = &"impact"
scope = 3
frames = 5
```

### Coloured light or a darker arena: light, dim

`path` has the times in frames: `in`, `hold`, `out`. `light` needs a colour name from `fx_picks.tres` and a
`place` (0 = the target, 1 = the attacker, 2 = the middle of the enemies, 3 = every enemy); `amount` is its strength,
1 is normal. `dim` has only an `amount`: the share of the arena's light taken away. Fighters keep their own colours,
and the light always comes back. Numbers: `content/presentation/stage_cues.tres`.
```
[sub_resource type="Resource" id="blast_light"]
script = ExtResource("3")
frame = 0
kind = &"light"
scope = 3
name = &"crimson"
amount = 1.0
place = 2
path = PackedStringArray("in 2", "hold 2", "out 6")
```

### Wind on cloth and hair: gust

`name` is `away` (from the other fighter), `toward` or `up`; `amount` the strength, `frames` how long. It pushes the
springs of the character's cloth data; they swing out by themselves. A character without springs shows nothing.
```
[sub_resource type="Resource" id="blast_wind"]
script = ExtResource("3")
frame = 5
kind = &"gust"
scope = 3
who = 1
name = &"away"
amount = 1.0
frames = 12
```

### The target sees it coming: react brace

`name = &"brace"` in a `react` cue, with a frame below 0. It plays the skin's `brace` moment; without one the body
leans away and sinks a little. The hit takes over from there. Numbers: `content/presentation/body_cues.tres`.

### Her face: face

The attacker shows the expression `name` until the next `face` cue. At the end of the move, on a skip or when she is
hit, the normal battle faces take over again. She keeps blinking.
- Names: the expressions of the character's face library, or a word of the move forms that `words` in
  `content/presentation/face_expressions.tres` maps to one (`wide_smile` is Alice's `delighted`).
- A wrong name: the validator lists the names that character has. In the game her face stays as it is.
```
[sub_resource type="Resource" id="smile"]
script = ExtResource("3")
frame = -14
kind = &"face"
scope = 0
name = &"half_smile"
```

### A thing in her hand that flies: prop

One cue per thing, one text line per moment: `"<frame> <verb> <where> <size from> [<size to>]"`.
- **Here the frame counts from the hit**, like the cue's own `frame` (not from the cue, as in `path`), and `.5` is
  allowed. The first line belongs to the cue's own frame. Sizes are metres.
- Verbs: `appear`, `grow`, `rattle`, `spin`, `held`, `fly`, `open`, `hover`, `lock`, `burst`, `fade`.
- Places: `R_hand`, `L_hand`, `between_hands`, `above_target`, `around_target`, `on_target`, `floor`, `behind_hero`,
  `between_enemies` (the floor in the middle of all the move's enemies; only for ultimates, it is not in the move form).
  `on_target` is the spot on the chest where the ready-made effects hit (`chest_share` in `fx_picks.tres`).
- `fly` takes a way instead of a place: `low_arc`, `high_arc` or `straight`. It starts where the line before was and
  lands where the next line is, on that line's frame. So a next line at frame 0 lands exactly on the blow.
- The thing is the scene `content/presentation/props/<character>_<name>.tscn`, or `<name>.tscn` for everybody. Build
  it about 1 m big: the cue sets the size. Without a scene the validator notes it and the move plays on without it.
- A hit-stop (the short freeze on a blow) also holds what is in a hand; a flying thing goes on.
- The last line may say when it ends: `"8>30 fade on_target 0.6 0"`. Without that it lasts `last_frames` (per verb).
- When the game stutters, a line that was due still shows its start for one picture; it is never left out.
- Hand bones, arc heights, turning speeds and `last_frames`: `content/presentation/prop_cues.tres`.
- A thing with its own shader fades only if that shader has `instance uniform float fade` (see `paper_prop.gdshader`).
  It fades on its last line only, so a `burst` with a `fade` after it stays solid while it bursts.
- Finished for Alice: `alice_spark`, `alice_orb` (opens into three hexagon frames), `alice_sigil` (the same frames as a
  seal that locks round the waist and breaks), `alice_bomb` (swells, rattles, steams). Whole lives in pictures:
  `docs/art/props/`. An animation in the scene named like a verb plays while that verb runs.
- A scene can do two things itself with the script `game/battle/prop_fx/prop_scene.gd` on its root: `turns_itself` (the
  cue doesn't turn it, its own rings do) and `keeps_size` (verbs during which its size stays, because its pieces fly).
- Every scene in the props folder is drawn once at battle start, so a new one needs no extra step.
- In an ultimate with a dash (`travel`), the `prop` and `face` cues of the opening must come before the dash.
```
[sub_resource type="Resource" id="spark"]
script = ExtResource("3")
frame = -11
kind = &"prop"
scope = 0
name = &"spark"
path = PackedStringArray("-11.5 appear R_hand 0.03 0.12", "-7 fly low_arc 0.15", "0 burst on_target 0.15 0")
```
Both blocks in Alice's basic attack: `docs/art/moves/alice_face_and_spark.png`.

### Scenery around the enemies: set

Scenery stands round the enemies, its front to the hero. One text line per state: `"<frame>[>end] <state>"`.
- The frames count from the hit, 30 a second, like those of a `prop`. The cue's own `frame` is that of the first line.
- A state is stretched over its line, so you choose its length. `idle` repeats at its own speed. Without an end a line
  lasts until the next one. The last line needs an end: then the scenery is gone.
- The scene is `content/presentation/stage_sets/<character>_<name>.tscn`, or `<name>.tscn` for everybody. Its root has
  the script `stage_set.gd`; its states are the clips of its AnimationPlayer. `hides_arena_from` says when the real
  arena is hidden (below 0: never). It comes back exactly as it was at the end, on a skip and on a restart.
- `storybook`: `unfold` (21 frames look right), `idle`, `cracks`, `shatter` (33). 3 draw calls (jobs for the graphics
  card), no particles. The real arena is hidden from 45 % of `unfold` until the last frame, so the stage is dark while
  the pieces fly.
- `pages`: `burst` (33) throws paper pages, petals, coloured glass and gold confetti; `snow` (30) is the quiet fall
  afterwards. 2 draw calls, no particles. It hides nothing, so both sets can run at once.
- Pictures: `docs/art/ult/storybook.png`, `pages.png`.
```
[sub_resource type="Resource" id="storybook"]
script = ExtResource("3")
frame = -71
kind = &"set"
scope = 0
name = &"storybook"
path = PackedStringArray("-71 unfold", "-50 idle", "-13 cracks", "1>34 shatter")

[sub_resource type="Resource" id="pages"]
script = ExtResource("3")
frame = 0
kind = &"set"
scope = 0
name = &"pages"
path = PackedStringArray("0 burst", "33>63 snow")
```

### Alice's wax seal and grand grimoire: prop

- `seal`: a crimson wax star with five points. It forms between her palms, grows, drops face down in the middle of the
  enemies, presses and breaks. While it is 1.4 m big it covers part of her body from the side: use the front or low shot.
- `grimoire_grand`: the open book with the turning halo. It stands behind her, so it frames her head. Its two lamps
  (warm gold and crimson, on her hair) are in the scene and go away with it. Don't add a `light` cue here: it washes her
  face pink.
- Pictures: `docs/art/ult/seal.png`, `grimoire.png`.
```
[sub_resource type="Resource" id="grimoire"]
script = ExtResource("3")
frame = -121
kind = &"prop"
scope = 0
name = &"grimoire_grand"
path = PackedStringArray("-121 appear behind_hero 1.2", "-109 hover behind_hero 1.2", "-60>-50 fade behind_hero 1.2")

[sub_resource type="Resource" id="seal"]
script = ExtResource("3")
frame = -38
kind = &"prop"
scope = 0
name = &"seal"
path = PackedStringArray("-38 appear between_hands 0.05 0.3", "-28 grow between_hands 0.3 1.4", "-15 held between_hands 1.4", "-5 fly straight 1.4 4", "0 lock between_enemies 4", "4 burst between_enemies 4", "16>34 fade between_enemies 4")
```

### The dark ends before the move does: takeover, lights_up

`takeover` darkens the arena, hides the bars and lowers the music. `lights_up` brings the real light back at a chosen frame
while the bars stay hidden until the move is over. Only together with `takeover`, and after it.
```
[sub_resource type="Resource" id="dark"]
script = ExtResource("3")
frame = -123
kind = &"takeover"
scope = 0

[sub_resource type="Resource" id="light_back"]
script = ExtResource("3")
frame = 34
kind = &"lights_up"
scope = 3
```

### Hero off-centre, camera that follows, slow start: camera keys

These are fields of one key (one point of the camera's path) in a file under `content/presentation/camera/moves/`.
- `screen_place`: where the thing the camera looks at sits. -1 is the left or lower edge, 1 the right or upper edge, 0 the middle.
- `follow`: the camera keeps up with this: `body`, `hips`, `R_hand`, `L_hand`, or a prop's name. With
  `follow_look_only = true` it stays in its place and only turns.
- `ease = 7`: starts slowly and ends fast.
```
[sub_resource type="Resource" id="key_1"]
script = ExtResource("2")
frame = 40
ease = 7
screen_place = Vector2(-0.36, 0)
follow = &"seal"
follow_look_only = true
```

### A film at 60 pictures a second, with answers: watch

`tools/ult/ult.sh <id> watch` plays the ultimate in the real battle, unseen, counts the flashes for epilepsy safety from
every picture, and saves labelled pictures in `pipeline/<id>/work/watch/`. For ultimates with a shot card only.
