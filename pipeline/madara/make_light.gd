extends SceneTree
## Builds Madara_Light_GreatFire into madara_anims.res: the body of his light "Great Fire Annihilation", cut from the real
## Naruto Storm 4 clips FireSeal (hand seal, breath, head thrust) and FireHold (the held blow, repeats), ported from the
## Zerneas MadaraMod pack. It starts and ends in his idle, so nothing pops. The length and the move's timing are those of
## content/presentation/timelines/madara_light.tres: nothing else of the move changes. Animation, not gameplay.
## Port first:  pipeline/madara/light/upscale_pack_glb.py, then tools/anim/port_pack.sh madara <its output> --only FireSeal,FireHold --fingers --bonemap pipeline/madara/light/storm_pack_bonemap.json
## then run:    tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/make_light.gd

const DIR := "res://assets/characters/madara/"
const CLIP := &"Madara_Light_GreatFire"
const FPS := 60.0
const LENGTH := 312.0 / 60.0

## [second of our clip, second of FireSeal]: the way between two rows is a straight line. The seal is formed and held,
## then he twists back for the breath and drops into the lunge as the fire starts.
const SEAL_AT := [[0.0, 0.0], [0.45, 0.2], [1.0, 0.26], [1.2, 0.34], [1.35, 0.43], [1.52, 0.53]]
## Seconds: idle turns into the seal; the seal turns into the held blow; the blow ends; he is back in his idle.
const IN := [0.0, 0.35]
const TO_HOLD := [1.45, 1.65]
const OUT := [3.95, 4.6]


func _initialize() -> void:
	var clips := load(DIR + "madara_imported.res") as AnimationLibrary
	var idle := clips.get_animation(&"Shared_mydei_idle")
	var seal := clips.get_animation(&"FireSeal")
	var hold := clips.get_animation(&"FireHold")
	var made := load(DIR + "madara_anims.res") as AnimationLibrary
	if made.has_animation(CLIP):
		made.remove_animation(CLIP)
	made.add_animation(CLIP, _build(idle, seal, hold))
	var saved := ResourceSaver.save(made, DIR + "madara_anims.res")
	print("make_light: ", made.get_animation(CLIP).length, " s, saved ", saved == OK)
	quit(0 if saved == OK else 1)


func _build(idle: Animation, seal: Animation, hold: Animation) -> Animation:
	var anim := Animation.new()
	anim.length = LENGTH
	var keys := {}  # [path, type] of every bone track in any of the three clips
	for source: Animation in [idle, seal, hold]:
		for i in source.get_track_count():
			var type := source.track_get_type(i)
			if type == Animation.TYPE_ROTATION_3D or type == Animation.TYPE_POSITION_3D:
				keys[[source.track_get_path(i), type]] = true
	for key: Array in keys:
		var track := anim.add_track(key[1])
		anim.track_set_path(track, key[0])
		for frame in int(roundf(LENGTH * FPS)) + 1:
			var at := frame / FPS
			var rest: Variant = _value(idle, key, fmod(at, idle.length))
			var blow: Variant = _value(hold, key, fmod(maxf(at - TO_HOLD[0], 0.0), hold.length))
			var acted: Variant = _mix(_value(seal, key, _mapped(at)), blow, smoothstep(TO_HOLD[0], TO_HOLD[1], at))
			var weight := smoothstep(IN[0], IN[1], at) * (1.0 - smoothstep(OUT[0], OUT[1], at))
			var value: Variant = _mix(rest, acted, weight)
			if value == null:
				continue
			if key[1] == Animation.TYPE_ROTATION_3D:
				anim.rotation_track_insert_key(track, at, value)
			else:
				anim.position_track_insert_key(track, at, value)
	return anim


## What a clip says about a bone at a time, or null when it has no track for it.
static func _value(source: Animation, key: Array, at: float) -> Variant:
	var i := source.find_track(key[0], key[1])
	if i < 0:
		return null
	return source.rotation_track_interpolate(i, at) if key[1] == Animation.TYPE_ROTATION_3D else source.position_track_interpolate(i, at)


static func _mix(a: Variant, b: Variant, k: float) -> Variant:
	if a == null:
		return b
	if b == null:
		return a
	return (a as Quaternion).slerp(b, k) if a is Quaternion else (a as Vector3).lerp(b, k)


static func _mapped(at: float) -> float:
	for i in range(1, SEAL_AT.size()):
		if at <= SEAL_AT[i][0]:
			return remap(at, SEAL_AT[i - 1][0], SEAL_AT[i][0], SEAL_AT[i - 1][1], SEAL_AT[i][1])
	return SEAL_AT[-1][1]
