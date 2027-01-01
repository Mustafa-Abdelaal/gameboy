extends GdUnitTestSuite
## Attack, hit and defeat clips must play once: the battle can wait forever for one saved as looping.
## Idle, ready and stagger waits loop on purpose, and must not double as one of those clips.

const SLOTS_THAT_LOOP: Array[StringName] = [&"idle", &"victory", &"block"]  # every other animation map slot plays once
const HIT_MOMENTS: Array[StringName] = [&"light_hit", &"heavy_hit", &"hit_left", &"hit_right", &"hit_back", &"defeat_heavy"]
## Moments the screen switches to looping while it waits in them (combatant_view.gd).
const WAIT_MOMENTS: Array[StringName] = [&"ready_loop", &"stagger_loop"]
const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const STEP := 1.0 / 60.0
const RUN := &"custom/BoostRun"
## Attack clips that stay saved as looping: "hero id: clip". The battle view plays them once as an attack
## (test_a_looping_attack_clip_ends_and_the_run_still_loops proves it), so the file may keep the loop.
## Sonic Rush (sonic_signature) attacks with his run clip, which sonic_anims.res saves as looping.
const KNOWN_LOOPING: Array[String] = ["sonic: custom/BoostRun"]

var _stored := {}  # library path -> the library as the file holds it (a played battle changes the loaded one)


func test_no_attack_hit_or_defeat_clip_loops() -> void:
	var wearers := {}  # skin -> ids of the heroes and enemies that wear it
	for file: String in Content.registry.skin_files():
		wearers[load(file)] = []
	for hero: CharacterData in Content.registry.all_of(&"CharacterData"):
		for skin: SkinData in [hero.default_skin] + hero.skins:
			if skin != null and not wearers.get_or_add(skin, []).has(hero.id):
				wearers[skin].append(hero.id)
	for enemy: EnemyData in Content.registry.all_of(&"EnemyData"):
		if enemy.skin != null:
			wearers.get_or_add(enemy.skin, []).append(enemy.id)

	var bad: Array[String] = []
	var checked := 0
	var known_seen := {}
	for skin: SkinData in wearers:
		var worn := skin.worn()
		if worn.model_scene == null:
			continue
		var model: Node = auto_free(worn.model_scene.instantiate())
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player == null:
			continue
		for holder: StringName in wearers[skin] if not wearers[skin].is_empty() else [&""]:
			var who := "%s (%s)" % [holder, skin.id]
			var once := _once_clips(worn, holder, player)
			var waits := _wait_clips(worn)
			for clip: StringName in once:
				checked += 1
				if _stored_animation(player, clip).loop_mode != Animation.LOOP_NONE:
					if KNOWN_LOOPING.has("%s: %s" % [holder, clip]):
						known_seen["%s: %s" % [holder, clip]] = true
						continue
					bad.append("%s: %s (%s) is saved as looping" % [who, clip, once[clip]])
				if waits.has(clip):
					bad.append("%s: %s (%s) is also the %s clip, which the screen loops" % [who, clip, once[clip], waits[clip]])
	assert_int(checked).is_greater(0)
	assert_array(known_seen.keys()).override_failure_message("KNOWN_LOOPING names a clip that no longer loops") \
			.contains_exactly_in_any_order(KNOWN_LOOPING)
	assert_array(bad).override_failure_message("\n".join(bad)).is_empty()


## Sonic Rush on a real view: the run plays one round and hands over to the idle; played as a run it repeats.
func test_a_looping_attack_clip_ends_and_the_run_still_loops() -> void:
	var view: CombatantView = auto_free(VIEW_SCENE.instantiate())
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	view.setup(Combatant.from_character(load("res://content/characters/sonic.tres"), 0), Content.registry.presentation())
	var run := view._anim.get_animation(RUN)
	run.loop_mode = Animation.LOOP_LINEAR  # as saved; a battle played earlier may have changed the loaded clip
	var one_round := ceili(run.length / STEP) + 1

	assert_str(String(view.play_attack(false, &"sonic_signature"))).is_equal(String(RUN))
	view.tick(STEP)
	assert_str(String(view._anim.current_animation)).is_equal(String(RUN))
	for i in one_round:
		view.tick(STEP)
	assert_str(String(view._anim.current_animation)).is_equal(String(view._clips[&"idle"]))
	assert_float(view.clip_position(RUN)).is_equal(INF)  # what the battle waits on
	assert_int(run.loop_mode).is_equal(Animation.LOOP_LINEAR)

	view._anim.play(RUN)  # the same clip, not as an attack
	for i in one_round * 2:
		view.tick(STEP)
	assert_str(String(view._anim.current_animation)).is_equal(String(RUN))


## Every clip the model has that can play as an attack, a hit or a defeat, with the place that names it.
func _once_clips(skin: SkinData, holder: StringName, player: AnimationPlayer) -> Dictionary:
	var config := Content.registry.presentation()
	var out := {}
	var add := func(clip: Variant, from: String) -> void:
		if clip != null and StringName(clip) != &"" and player.has_animation(StringName(clip)):
			out[StringName(clip)] = from
	for kind: StringName in [&"attack", &"ultimate", &"hit", &"defeat"]:
		# The first of these the model has is the one played (CombatantView._resolve_clip).
		for clip: Variant in [skin.get("anim_" + kind), config.get("anim_" + kind)] + CombatantView.CLIP_ALIASES[kind]:
			if clip != null and StringName(clip) != &"" and player.has_animation(StringName(clip)):
				add.call(clip, "anim_" + kind)
				break
	for table: Dictionary in [skin.move_anims, skin.repeat_move_anims]:
		for move: Variant in table:
			for clip: Variant in table[move]:
				add.call(clip, "move %s" % move)
	for moment: StringName in HIT_MOMENTS:
		add.call(skin.moment_clip(moment), "moment %s" % moment)
	var map := Content.registry.animation_map(holder) if holder != &"" else null
	if map != null:
		for rule: AnimationRule in map.rules:
			if not SLOTS_THAT_LOOP.has(rule.slot):
				add.call(rule.clip, "animation map %s" % rule.slot)
	return out


## Clip -> the looping wait it belongs to.
func _wait_clips(skin: SkinData) -> Dictionary:
	var out := {}
	if skin.anim_idle != &"":
		out[skin.anim_idle] = "idle"
	for moment: StringName in WAIT_MOMENTS:
		if skin.moment_clip(moment) != &"":
			out[skin.moment_clip(moment)] = moment
	for move: Variant in skin.ready_poses:
		out[StringName(skin.ready_poses[move][0])] = "ready pose"
	return out


func _stored_animation(player: AnimationPlayer, clip: StringName) -> Animation:
	var library_name := &""
	var clip_name := clip
	if String(clip).contains("/"):
		library_name = StringName(String(clip).get_slice("/", 0))
		clip_name = StringName(String(clip).get_slice("/", 1))
	var library := player.get_animation_library(library_name)
	var path := library.resource_path
	if path.ends_with(".res") or path.ends_with(".tres"):
		if not _stored.has(path):
			_stored[path] = ResourceLoader.load(path, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE)
		library = _stored[path]
	return library.get_animation(clip_name)
