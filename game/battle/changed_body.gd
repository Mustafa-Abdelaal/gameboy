class_name ChangedBody
extends RefCounted
## Shows a ChangedLook on one fighter: the lines of light over its body and the glow on its own weapon. Off = nothing is on the
## meshes, so the body is exactly the one before the change. The fighter's view keeps it (CombatantView.set_changed) and ticks it
## on the fighter's own clock, so a hit-stop holds the light too. The toon materials are shared between fighters and menus; these
## are this fighter's own, laid on top.

const CIRCUITS := preload("res://game/battle/circuits.gdshader")
const REINFORCED := preload("res://game/battle/reinforced.gdshader")
## What the red of a circuit picture counts to, in metres (pipeline/shirou/paint_circuits.py, REACH).
const REACH := 0.01  # tune-ok

var look: ChangedLook
var on := false
var _lines: Dictionary[MeshInstance3D, ShaderMaterial] = {}
var _weapon: Dictionary[MeshInstance3D, ShaderMaterial] = {}
var _shine := 0.0  # 1 = the light is there, 0 = gone
var _drawn := 0.0  # how far from the wrist it has run
var _clock := 0.0
var _flare_amount := 0.0
var _flare_t := 0.0
var _flare_seconds := 0.0


## `body` = the meshes of the model, `weapon` = those of the weapon in its hand.
func _init(changed: ChangedLook, body: Array[MeshInstance3D], weapon: Array[MeshInstance3D]) -> void:
	look = changed
	for mesh in body:
		if look.circuits.has(mesh.name):
			_lines[mesh] = lines_material(look, mesh.name)
	for mesh in weapon:
		_weapon[mesh] = _weapon_material(mesh)


static func lines_material(changed: ChangedLook, mesh: StringName) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = CIRCUITS
	for field: StringName in [&"line_color", &"core_color", &"line_half", &"halo_width", &"halo", &"wash", &"energy", &"pulse"]:
		out.set_shader_parameter(field, changed.get(field))
	out.set_shader_parameter(&"reach", REACH)
	out.set_shader_parameter(&"mask", changed.circuits[mesh])
	out.set_shader_parameter(&"strength", changed.share_of(mesh))
	return out


## One small panel with the lines and one with the weapon's glow (the shader warm-up draws them behind its dark cover).
static func sample(changed: ChangedLook) -> Node3D:
	var out := Node3D.new()
	var mats: Array[ShaderMaterial] = []
	for mesh: StringName in changed.circuits:
		mats.append(lines_material(changed, mesh))
		break
	var metal := ShaderMaterial.new()
	metal.shader = REINFORCED
	mats.append(metal)
	for mat in mats:
		mat.set_shader_parameter(&"level", 1.0)
		mat.set_shader_parameter(&"drawn", 1.0)
		var panel := MeshInstance3D.new()
		panel.mesh = BoxMesh.new()
		panel.material_override = mat
		out.add_child(panel)
	return out


func _weapon_material(mesh: MeshInstance3D) -> ShaderMaterial:
	var box := mesh.mesh.get_aabb()
	var out := ShaderMaterial.new()
	out.shader = REINFORCED
	out.set_shader_parameter(&"glow_color", look.weapon_color)
	out.set_shader_parameter(&"rim_power", look.weapon_rim_power)
	out.set_shader_parameter(&"body_share", look.weapon_body_share)
	if look.weapon_lines > 0.0:
		out.set_shader_parameter(&"lines", look.weapon_lines)
		out.set_shader_parameter(&"line_color", look.weapon_line_color)
		out.set_shader_parameter(&"line_half", look.weapon_line_half)
		out.set_shader_parameter(&"line_step", look.weapon_line_step)
	out.set_shader_parameter(&"bottom", box.position.y)
	out.set_shader_parameter(&"length_up", box.size.y)
	return out


## The change, or back to the body before it. `instant` = it already was (a hero that comes back to the field).
func set_on(wanted: bool, instant := false) -> void:
	if wanted == on and not instant:
		return
	on = wanted
	_flare_amount = 0.0
	if on:
		_shine = 1.0
		_drawn = 1.0 if instant else 0.0
		_put_on()
		if not instant:
			flare(1.0, look.spread_seconds)
	elif instant:
		_shine = 0.0
	_show()


## Brighter for `seconds`, then back to the settled light. `amount` 1 = a full flare. Nothing before the change.
func flare(amount: float, seconds: float) -> void:
	if not on:
		return
	_flare_amount = amount
	_flare_t = 0.0
	_flare_seconds = seconds


## How bright the lines are now: the settled light, a flare over it.
func level() -> float:
	return lerpf(look.settled, look.flare, _flare_now()) * _shine


func is_lit() -> bool:
	return _shine > 0.0


func tick(step: float) -> void:
	if not is_lit():
		return
	_clock = fmod(_clock + step, look.pulse_seconds)
	_flare_t += step
	if on:
		_drawn = move_toward(_drawn, 1.0, step / look.spread_seconds)
	else:
		_shine = move_toward(_shine, 0.0, step / look.fade_seconds)
	_show()


func _flare_now() -> float:
	var come := clampf(_flare_t / look.flare_in_seconds, 0.0, 1.0)
	var gone := clampf((_flare_t - _flare_seconds) / look.flare_out_seconds, 0.0, 1.0)
	return _flare_amount * come * (1.0 - smoothstep(0.0, 1.0, gone))


func _show() -> void:
	if not is_lit():
		_take_off()
		return
	for shade: ShaderMaterial in _lines.values():
		shade.set_shader_parameter(&"level", level())
		shade.set_shader_parameter(&"drawn", _drawn)
		shade.set_shader_parameter(&"pulse_phase", _clock / look.pulse_seconds * TAU)
	for shade: ShaderMaterial in _weapon.values():
		shade.set_shader_parameter(&"level", lerpf(look.weapon_settled, look.weapon_flare, _flare_now()) * _shine)
		shade.set_shader_parameter(&"drawn", _drawn)


## The body's meshes have no overlay of their own (ToonLook). The weapon's overlay is the hit flash, so its glow goes over a
## copy of its own material.
func _put_on() -> void:
	for mesh in _lines:
		if is_instance_valid(mesh):
			mesh.material_overlay = _lines[mesh]
	for mesh in _weapon:
		if is_instance_valid(mesh) and mesh.material_override == null and mesh.get_active_material(0) != null:
			var metal := mesh.get_active_material(0).duplicate() as Material
			metal.next_pass = _weapon[mesh]
			mesh.material_override = metal


func _take_off() -> void:
	for mesh in _lines:
		if is_instance_valid(mesh) and mesh.material_overlay == _lines[mesh]:
			mesh.material_overlay = null
	for mesh in _weapon:
		if is_instance_valid(mesh) and mesh.material_override != null and mesh.material_override.next_pass == _weapon[mesh]:
			mesh.material_override = null
