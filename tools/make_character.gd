extends SceneTree
## Makes a new character from stock move templates: rolls each number once inside the template's
## range (seeded, so the same seed gives the same result) and writes the BAKED files:
##   content/moves/<id>_<slot>.tres, content/characters/<id>.tres (and content/skins/<id>_default.tres
##   when no --skin is given). Nothing is rolled at runtime. How to use: docs/pipeline/make-a-character.md
## Run: tools/make_character.sh --id=hero_id --name="Hero Name" --hp=900 --attack=140 --defense=55 --speed=108 \
##        --basic=basic_jab --light=light_flurry --heavy=heavy_crusher --ultimate=ult_sweep --seed=7

const SLOTS: Array[String] = ["basic", "light", "heavy", "ultimate", "support"]
const OPTIONAL_SLOTS: Array[String] = ["support"]
const STAT_ARGS: Array[String] = ["hp", "attack", "defense", "speed"]
const MOVES_DIR := "res://content/moves"
const CHARACTERS_DIR := "res://content/characters"
const SKINS_DIR := "res://content/skins"
const ID_PATTERN := "^[a-z][a-z0-9_]*$"
const FORBIDDEN_ID_PART := "kiana"  # the owner's character with their own files: never written by this tool
const ROUND_STEP := 0.01  # rounds rolled multipliers to two decimals (a file-format choice, not gameplay)
const SKIN_SATURATION := 0.5  # look of the placeholder capsule, not gameplay
const SKIN_VALUE := 0.8  # look of the placeholder capsule, not gameplay

var _args := {}
var _registry := ContentRegistry.new()


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else "true"
	if _args.has("spec"):
		_merge_spec(String(_args["spec"]))
	var error := _run()
	if not error.is_empty():
		printerr("make_character: %s" % error)
		quit(1)
		return
	quit(0)


## Values from the JSON spec file fill in whatever the command line did not give.
func _merge_spec(path: String) -> void:
	if not FileAccess.file_exists(path):
		_args["_error"] = "spec file not found: %s" % path
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		_args["_error"] = "spec file is not a JSON object: %s" % path
		return
	for key in data:
		if not _args.has(key):
			_args[key] = str(data[key])


func _run() -> String:
	if _args.has("_error"):
		return String(_args["_error"])
	_registry.load_all()
	var cid := String(_args.get("id", ""))
	var regex := RegEx.create_from_string(ID_PATTERN)
	if regex.search(cid) == null:
		return "--id=<lowercase letters, digits, _> is required"
	if cid.contains(FORBIDDEN_ID_PART) or String(_args.get("skin", "")).contains(FORBIDDEN_ID_PART):
		return "this tool never writes or uses the '%s' files" % FORBIDDEN_ID_PART
	for stat in STAT_ARGS:
		if int(_args.get(stat, "0")) <= 0:
			return "--%s=<number above 0> is required" % stat
	var char_path := "%s/%s.tres" % [CHARACTERS_DIR, cid]
	if FileAccess.file_exists(char_path) and not _args.has("force"):
		return "%s already exists (use --force to overwrite)" % char_path
	if _registry.character(StringName(cid)) != null and not FileAccess.file_exists(char_path):
		return "a character with id '%s' already exists in another file" % cid
	var skin_id := String(_args.get("skin", ""))
	if not skin_id.is_empty() and _registry.skin(StringName(skin_id)) == null:
		return "--skin=%s: no such skin in content/" % skin_id

	var seed_value := int(_args.get("seed", "0"))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pair_rng := RandomNumberGenerator.new()  # Light and Heavy roll the same fractions, so they match
	var baked := {}  # slot -> {"path", "text", "line"}
	var picks := {}
	for slot in SLOTS:
		var template_id := String(_args.get(slot, ""))
		if template_id.is_empty():
			if slot in OPTIONAL_SLOTS:
				continue
			return "--%s=<template id> is required" % slot
		var template := _registry.move_template(StringName(template_id))
		if template == null:
			return "--%s=%s: no such move template (see content/move_templates/)" % [slot, template_id]
		if template.slot != _kind_of(slot):
			return "--%s=%s: that template is for the %s slot" % [slot, template_id, MoveData.Kind.keys()[template.slot].to_lower()]
		var r := rng
		if slot == "light" or slot == "heavy":
			pair_rng.seed = hash("pair_%d" % seed_value)
			r = pair_rng
		baked[slot] = _bake_move("%s_%s" % [cid, slot], template, r)
		picks[slot] = template_id

	var ultimate_cost: int = baked["ultimate"]["energy_cost"]
	var max_energy := int(_args.get("energy", str(ultimate_cost)))
	if max_energy < ultimate_cost:
		return "--energy=%d is below the rolled ultimate cost %d" % [max_energy, ultimate_cost]

	# All checks passed: write the files.
	var written := PackedStringArray()
	for slot in baked:
		var move_path := "%s/%s_%s.tres" % [MOVES_DIR, cid, slot]
		if not _write(move_path, baked[slot]["text"]):
			return "could not write %s" % move_path
		written.append(move_path)
	if skin_id.is_empty():
		skin_id = "%s_default" % cid
		var skin_rng := RandomNumberGenerator.new()
		skin_rng.seed = hash("skin_%d" % seed_value)
		var skin_path := "%s/%s.tres" % [SKINS_DIR, skin_id]
		if not _write(skin_path, _skin_text(skin_id, String(_args.get("name", cid)), skin_rng.randf())):
			return "could not write %s" % skin_path
		written.append(skin_path)
	if not _write(char_path, _character_text(cid, baked, skin_id, max_energy)):
		return "could not write %s" % char_path
	written.append(char_path)

	print("make_character: wrote %d files for '%s' (seed %d, energy bar %d)" % [written.size(), cid, seed_value, max_energy])
	for slot in baked:
		print("  %-8s %-20s %s" % [slot, picks[slot], baked[slot]["line"]])
	for path in written:
		print("  file: %s" % path)
	return _validate_written(char_path)


func _kind_of(slot: String) -> MoveData.Kind:
	return MoveData.Kind[slot.to_upper()]


## Loads the new character from disk and runs the content check on it. Problems fail the tool.
func _validate_written(char_path: String) -> String:
	var res := ResourceLoader.load(char_path, "", ResourceLoader.CACHE_MODE_IGNORE) as CharacterData
	if res == null:
		return "could not load %s after writing it" % char_path
	var problems := ContentValidator.validate([res])
	for w in ContentValidator.warnings:
		print("  guideline note: %s" % w)
	if not problems.is_empty():
		return "the new character failed the content check:\n  " + "\n  ".join(problems)
	print("make_character: content check passed")
	return ""


func _write(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


func _roll_f(r: RandomNumberGenerator, lo: float, hi: float) -> float:
	return snappedf(lo + r.randf() * (hi - lo), ROUND_STEP)


## Rolls one move's numbers and returns {"text": file text, "line": summary, "energy_cost": int}.
func _bake_move(move_id: String, t: MoveTemplate, r: RandomNumberGenerator) -> Dictionary:
	var sp := r.randi_range(t.skill_point_min, t.skill_point_max)
	var gain := r.randi_range(t.energy_gain_min, t.energy_gain_max)
	var cost := r.randi_range(t.energy_cost_min, t.energy_cost_max)
	var needed := r.randi_range(t.charge_needed_min, t.charge_needed_max)
	var scripts := {"effect_data": "1", "move_data": "2"}
	var used := {}
	var subs := ""
	var refs := PackedStringArray()
	var notes := PackedStringArray()
	for i in t.effects.size():
		var e := t.effects[i]
		var sub := "[sub_resource type=\"Resource\" id=\"eff_%d\"]\n" % i
		match e.kind:
			EffectTemplate.Kind.DAMAGE:
				var m := _roll_f(r, e.value_min, e.value_max)
				used["damage_effect"] = true
				sub += "script = ExtResource(\"damage_effect\")\nmultiplier = %s\nhits = %d\n" % [m, e.hit_count()]
				if not e.hit_weights.is_empty():
					sub += "hit_weights = Array[float]([%s])\n" % ", ".join(Array(e.hit_weights).map(func(w): return str(w)))
				notes.append("damage x%s over %d hit(s)" % [m, e.hit_count()])
			EffectTemplate.Kind.HEAL:
				var m := _roll_f(r, e.value_min, e.value_max)
				used["heal_effect"] = true
				sub += "script = ExtResource(\"heal_effect\")\nscale_with = %d\nmultiplier = %s\n" % [e.heal_scale_with, m]
				notes.append("heal x%s" % m)
			EffectTemplate.Kind.SKILL_POINTS:
				var a := r.randi_range(e.amount_min, e.amount_max)
				used["skill_points_effect"] = true
				sub += "script = ExtResource(\"skill_points_effect\")\namount = %d\n" % a
				notes.append("%d skill point(s)" % a)
			EffectTemplate.Kind.SUPPORT_BUFF:
				var s := _roll_f(r, e.value_min, e.value_max)
				used["support_buff_effect"] = true
				sub += "script = ExtResource(\"support_buff_effect\")\nstat = %d\nshare = %s\n" % [e.buff_stat, s]
				notes.append("buff %s +%s" % [SupportBuff.Stat.keys()[e.buff_stat], s])
		sub += "target = %d\ntiming = %d\n\n" % [e.target, e.timing]
		subs += sub
		refs.append("SubResource(\"eff_%d\")" % i)
	var head := "[gd_resource type=\"Resource\" script_class=\"MoveData\" format=3]\n\n"
	var ext := ""
	for key in ["effect_data", "move_data", "damage_effect", "heal_effect", "skill_points_effect", "support_buff_effect"]:
		if scripts.has(key) or used.has(key):
			ext += "[ext_resource type=\"Script\" path=\"res://game/content_types/%s.gd\" id=\"%s\"]\n" % [key, key]
	var body := "[resource]\nscript = ExtResource(\"move_data\")\nid = &\"%s\"\ndisplay_name = \"%s\"\n" % [move_id, t.display_name]
	body += "description = \"%s.\"\nkind = %d\n" % [t.summary.substr(0, 1).to_upper() + t.summary.substr(1), t.slot]
	body += "skill_point_change = %d\nenergy_gain = %d\nenergy_cost = %d\npick = %d\n" % [sp, gain, cost, t.pick]
	if t.charge_source != MoveData.ChargeSource.NONE:
		body += "charge_source = %d\ncharge_per_event = %d\ncharge_needed = %d\n" % [t.charge_source, t.charge_per_event, needed]
	body += "effects = Array[ExtResource(\"effect_data\")]([%s])\n" % ", ".join(refs)
	var line := "%s; skill points %+d, energy +%d" % ["; ".join(notes), sp, gain]
	if cost > 0:
		line += ", costs %d energy" % cost
	if needed > 0:
		line += ", charges 1 per event, fires at %d" % needed
	return {"text": head + ext + "\n" + subs + body, "line": line, "energy_cost": cost}


func _skin_text(skin_id: String, char_name: String, hue: float) -> String:
	var c := Color.from_hsv(hue, SKIN_SATURATION, SKIN_VALUE)
	var t := "[gd_resource type=\"Resource\" script_class=\"SkinData\" format=3]\n\n"
	t += "[ext_resource type=\"Script\" path=\"res://game/content_types/skin_data.gd\" id=\"1\"]\n\n"
	t += "[resource]\nscript = ExtResource(\"1\")\nid = &\"%s\"\ndisplay_name = \"%s (Default)\"\n" % [skin_id, char_name]
	t += "placeholder_color = Color(%s, %s, %s, 1)\n" % [snappedf(c.r, ROUND_STEP), snappedf(c.g, ROUND_STEP), snappedf(c.b, ROUND_STEP)]
	return t


## The line a player reads when no --description is given: the hero and their moves.
func _default_description(char_name: String, baked: Dictionary) -> String:
	var names := PackedStringArray()
	for slot in baked:
		var template := _registry.move_template(StringName(String(_args.get(slot, ""))))
		names.append(template.display_name)
	return "%s is a fighter who uses %s." % [char_name, ", ".join(names)]


func _character_text(cid: String, baked: Dictionary, skin_id: String, max_energy: int) -> String:
	var t := "[gd_resource type=\"Resource\" script_class=\"CharacterData\" format=3]\n\n"
	t += "[ext_resource type=\"Script\" path=\"res://game/content_types/character_data.gd\" id=\"script\"]\n"
	t += "[ext_resource type=\"Script\" path=\"res://game/content_types/skin_data.gd\" id=\"skin_type\"]\n"
	t += "[ext_resource type=\"Resource\" path=\"%s/%s.tres\" id=\"skin\"]\n" % [SKINS_DIR, skin_id]
	for slot in baked:
		t += "[ext_resource type=\"Resource\" path=\"%s/%s_%s.tres\" id=\"%s\"]\n" % [MOVES_DIR, cid, slot, slot]
	var char_name := String(_args.get("name", cid))
	var description := String(_args.get("description", _default_description(char_name, baked)))
	t += "\n[resource]\nscript = ExtResource(\"script\")\nid = &\"%s\"\ndisplay_name = \"%s\"\ndescription = \"%s\"\n" % [cid, char_name, description]
	t += "max_hp = %d\nattack = %d\ndefense = %d\nspeed = %d\nmax_energy = %d\n" % [int(_args["hp"]), int(_args["attack"]), int(_args["defense"]), int(_args["speed"]), max_energy]
	for slot in baked:
		t += "%s = ExtResource(\"%s\")\n" % ["support_skill" if slot == "support" else slot, slot]
	t += "default_skin = ExtResource(\"skin\")\nskins = Array[ExtResource(\"skin_type\")]([ExtResource(\"skin\")])\n"
	return t
