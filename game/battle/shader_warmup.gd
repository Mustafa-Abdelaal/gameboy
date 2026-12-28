class_name ShaderWarmup
extends Node
## Draws once, at battle load and behind a black cover, what the battle can show later (effects, status
## looks, the takeover, the face cut-in, dissolve, later waves' enemies), so the render pipelines compile
## before the first turn and not in the middle of the fight. Makes no sound, claims no flash, shakes no
## camera and touches no battle state. The node stays in the battle afterwards only to hold the drawn
## materials: a StandardMaterial3D shader dies with its last material, and its pipelines with it.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const COVER_LAYER := 127  # over every battle layer  # tune-ok
const KEY := "shader_warmup"
## A plain effect scene of a schedule says with this tag on its root that it is safe to draw at load (no sound, no script).
const WARM_UP := &"warm_up"
## Effect scenes of one hero that no schedule lists and GravityFx does not cover. They know `warming`.
const HERO_SCENES := {&"madara": "res://assets/effects/madara/fire_tsunami.tscn"}

## What the last run drew (for the log line and the tests).
var named_effects: Array[StringName] = []
var style_count := 0
var status_count := 0
var enemies: Array[StringName] = []
var kept: Dictionary = {}  # Material -> true
var props: Array[PackedScene] = []  # the things of prop cues: held, so the first throw does not read them from disk
var schedule_scenes: Array[PackedScene] = []  # the layered effect scenes of the party's moves, held for the same reason
var set_scenes: Array[PackedScene] = []  # the party's own stage sets: held, so opening one mid-move does not read it from disk


## Headless draws nothing, so there is nothing to compile.
static func wanted() -> bool:
	return DisplayServer.get_name() != "headless"


## `battle` is the battle scene, with its first wave already built.
func run(battle: Node) -> void:
	var config: BattlePresentationConfig = battle.config
	var camera: Camera3D = battle._camera
	var view_basis := camera.global_basis
	var chest := camera.global_position - view_basis.z * 6.0  # a few metres ahead  # tune-ok
	var feet := chest - view_basis.y * config.chest_height
	var from := chest - view_basis.x  # a shooter beside the target

	var cover := CanvasLayer.new()
	cover.layer = COVER_LAYER
	add_child(cover)
	for shader: Shader in [EffectsPlayer.OVERLAY_SHADER, TakeoverStage.WIPE_SHADER]:
		cover.add_child(_screen_rect(shader))
	var black := ColorRect.new()
	black.color = Color.BLACK  # tune-ok
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(black)

	var player := EffectsPlayer.new()
	player._warming = true  # no shake, no screen flash, no flash budget
	player.director = battle._director
	add_child(player)
	player.setup(camera, config)

	_takeover_light(feet)

	var styles: Array = battle._effect_styles_in_battle()
	var views := _later_enemies(battle, styles, feet, -view_basis.x)
	for style: EffectStyle in styles:
		player.hit(style, from, chest, feet, EffectsPlayer.Weight.NORMAL, false, 0.0, false)
		player.hit(style, from, chest, feet, EffectsPlayer.Weight.HEAVY, true, 0.0, false)
	style_count = styles.size()
	named_effects.clear()
	if config.vfx != null:
		for id: StringName in config.vfx.named_effects:
			player.play_named_effect(id, chest)
			named_effects.append(id)

	for preset: FxPreset in Content.registry.all_of(&"FxPreset"):
		var fx := SceneFx.new()
		fx.look = preset.look
		fx.warming = true
		add_child(fx)
		fx.global_position = chest
	_draw_props(chest)
	_draw_schedules(battle.sim.party, chest)
	_draw_traced(battle.sim.party, chest)
	_draw_hero_scenes(battle.sim.party, chest)
	hold_sets(battle.sim.party)
	var stands := _draw_companions(battle.views.values(), chest)

	var hero := Node3D.new()
	var boss := Node3D.new()
	for dummy: Node3D in [hero, boss]:
		add_child(dummy)
		dummy.global_position = feet
	status_count = 0
	for resource in Content.registry.all_resources():
		if resource is StatusEffect:
			player.status_applied(hero, KEY, resource as StatusEffect)
			status_count += 1
	player.shield_hit(KEY)
	player.bleed_tick(chest)
	player.heal(feet, chest)
	player.dust(feet, Color.GRAY, 1)
	player.telegraph_start(boss, KEY, hero)
	var style := config.default_hero_style
	player.ult_burst(style, feet, chest)
	player.ult_charge(style, feet, chest)
	player.windup_tell(style, feet, chest, 1.0)  # tune-ok
	player.ult_banner_in(style, "")

	var takeover := config.ultimate_takeover
	if takeover != null and takeover.face_cutin != null:
		for unit: Combatant in battle.sim.party:
			var panel := FaceCutinPanel.new()
			add_child(panel)
			panel.show_face(battle.views[unit.key], takeover.face_cutin)

	var frames := maxi(config.shader_warmup_frames, 2)  # tune-ok
	for i in frames:
		if i == frames / 2:  # the looks that replace others get their own frames  # tune-ok
			player.boss_break(boss, KEY)
			player.defeat(feet, chest, Color.WHITE)  # tune-ok
			for body in stands:
				body.set_gone(0.5)  # any share draws the dissolve  # tune-ok
			for view: CombatantView in views:
				Dissolve.new().begin(view.body_meshes(), config.dissolve_edge_color, config.dissolve_edge_width, config.dissolve_cell_size)
		_keep(self)
		await get_tree().process_frame
	_keep(self)
	for child in get_children():
		child.queue_free()
	print("shader warm-up: %d named effects, %d props, %d schedule scenes, %d hit styles, %d status effects, later enemies %s, %d materials kept, %d frames" % [
			named_effects.size(), props.size(), schedule_scenes.size(), style_count, status_count, enemies, kept.size(), frames])


## Every thing a prop cue can show, with all of its parts visible (some wait hidden for their verb).
## The scenery of a set cue is still folded away here: it is drawn, but nothing of it can be seen.
func _draw_props(at: Vector3) -> void:
	props.clear()
	var files: Array[String] = []
	for dir: String in [PropCueConfig.SCENES, StageSet.SCENES]:
		for file in ResourceLoader.list_directory(dir):
			if file.get_extension() == "tscn":
				files.append(dir.path_join(file))
	for file in files:
		var scene: PackedScene = load(file)
		props.append(scene)
		var thing: Node3D = scene.instantiate()
		for part: Node3D in thing.find_children("*", "Node3D", true, false):
			part.visible = true
		add_child(thing)
		thing.global_position = at


## The party's own effect scenes (HERO_SCENES), every part at once.
func _draw_hero_scenes(party: Array[Combatant], at: Vector3) -> void:
	for unit in party:
		if not HERO_SCENES.has(unit.data.id):
			continue
		var scene: PackedScene = load(HERO_SCENES[unit.data.id])
		schedule_scenes.append(scene)
		var made: Node3D = scene.instantiate()
		made.set(&"warming", true)
		add_child(made)
		made.global_position = at


## The companions that only come in moves: hidden at the start, so their looks would else be drawn first in the move.
func _draw_companions(views: Array, at: Vector3) -> Array[CompanionBody]:
	var out: Array[CompanionBody] = []
	for view: CombatantView in views:
		var companion := view.companion()
		if companion != null and companion.look.only_in_moves:
			var body := CompanionBody.create(companion.look)
			add_child(body)
			body.global_position = at
			out.append(body)
	return out


## The traced weapons of the party (the metal, its lines of light and its shards) and what a hero wears after it changed.
func _draw_traced(party: Array[Combatant], at: Vector3) -> void:
	for unit in party:
		var pair: TracedPair = unit.skin.traced_pair if unit.skin != null else null
		if pair != null:
			_draw_sample(TracedWeapons.sample(pair), at)
		if unit.skin != null and unit.skin.changed_look != null:
			_draw_sample(ChangedBody.sample(unit.skin.changed_look), at)


## The stage sets named after a party member ("<hero id>_<set>.tscn"), loaded now and kept.
func hold_sets(party: Array[Combatant]) -> void:
	set_scenes.clear()
	for file in ResourceLoader.list_directory(StageSet.SCENES):
		if file.ends_with(".tscn") and party.any(func(unit: Combatant) -> bool: return file.begins_with("%s_" % unit.data.id)):
			set_scenes.append(load(StageSet.SCENES.path_join(file)) as PackedScene)


## Every layered effect scene (GravityFx) that the party's effect schedules start, all layers at once.
func _draw_schedules(party: Array[Combatant], at: Vector3) -> void:
	schedule_scenes.clear()
	for file in ResourceLoader.list_directory(FxSchedule.DIR):
		if not party.any(func(unit: Combatant) -> bool: return file.begins_with("%s_" % unit.data.id)):
			continue
		var schedule := load(FxSchedule.DIR.path_join(file)) as FxSchedule
		if schedule == null:
			continue
		if schedule.backdrop != null:
			_draw_sample(BackdropPlayer.sample(), at)
		for entry in schedule.entries:
			if entry == null or entry.scene == null or schedule_scenes.has(entry.scene):
				continue
			var made := entry.scene.instantiate()
			if made is ArcherBowFx and (made as ArcherBowFx).look != null:
				_draw_sample(ArcherBowFx.sample((made as ArcherBowFx).look), at)
			if not made is GravityFx:
				if made is Node3D and made.has_meta(WARM_UP):
					schedule_scenes.append(entry.scene)
					add_child(made)
					(made as Node3D).global_position = at
				else:
					made.free()
				continue
			schedule_scenes.append(entry.scene)
			(made as GravityFx).warming = true
			add_child(made)
			(made as GravityFx).global_position = at


func _draw_sample(sample: Node3D, at: Vector3) -> void:
	add_child(sample)
	sample.global_position = at


## A view of every enemy that is not on screen yet (later waves, the boss, its summons); their skins'
## effect styles are added to `styles`.
func _later_enemies(battle: Node, styles: Array, feet: Vector3, side: Vector3) -> Array[CombatantView]:
	var seen: Array = []
	var queue: Array = []
	for unit: Combatant in battle.sim.enemies:
		seen.append(unit.data)
	for unit: Combatant in battle.sim.enemy_queue:
		queue.append(unit.data)
	var encounter: EncounterData = battle.run.encounter if battle.run != null else null
	if encounter != null:
		for wave in encounter.wave_count():
			queue.append_array(encounter.enemies_of_wave(wave))
	for data: EnemyData in seen + queue:
		for phase in data.phases:
			queue.append_array(phase.summons)

	var out: Array[CombatantView] = []
	enemies.clear()
	for data: EnemyData in queue:
		if seen.has(data):
			continue
		seen.append(data)
		enemies.append(data.id)
		if data.skin != null:
			var skin := data.skin.worn()
			for style in [skin.effect_style] + skin.move_effect_styles.values():
				if style != null and not styles.has(style):
					styles.append(style)
		var unit := Combatant.from_enemy(data, out.size(), out.size())
		unit.key = "%s_%d" % [KEY, out.size()]
		var view: CombatantView = VIEW_SCENE.instantiate()
		add_child(view)
		view.setup(unit, battle.config)
		view.place(feet + side * (out.size() * 0.5), battle._camera.global_position)  # tune-ok
		view.set_phase_look(data.phases.size())
		out.append(view)
	return out


## The two meshes of the takeover's spotlight (TakeoverStage), drawn without touching the lighting.
func _takeover_light(at: Vector3) -> void:
	var cone := CylinderMesh.new()
	cone.cap_top = false
	cone.cap_bottom = false
	var disc := PlaneMesh.new()
	disc.flip_faces = true
	for mesh: PrimitiveMesh in [cone, disc]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		var material := ShaderMaterial.new()
		material.shader = TakeoverStage.LIGHT_SHADER
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		node.global_position = at


func _screen_rect(shader: Shader) -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	return rect


## Holds on to every material drawn under `node` right now.
func _keep(node: Node) -> void:
	var found: Array = []
	if node is GeometryInstance3D:
		found.append(node.material_override)
		found.append(node.material_overlay)
		var mesh: Mesh = null
		if node is MeshInstance3D or node is CPUParticles3D:
			mesh = node.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				found.append(node.get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i))
		if node is GPUParticles3D:
			found.append(node.process_material)
	elif node is CanvasItem:
		found.append(node.material)
	for material: Material in found:
		if material != null:
			kept[material] = true
	for child in node.get_children():
		_keep(child)
