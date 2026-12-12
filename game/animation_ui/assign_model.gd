class_name AssignModel
extends RefCounted
## The logic behind the animation assign screen (spec 06 part B): a working copy of one
## character's rules, editing them, the clip list with filters, and the dirty flag.
## Plain class, no nodes. The screen only shows it and calls it.

const CATALOG_PATH := "res://content/animation_catalog/stock_clips.json"
const STOCK_LIBRARY := "stock"

var character_id: StringName = &""
var rules: Array[AnimationRule] = []
var _saved_signature := ""


## Starts editing a copy of `map` (null = a new empty map). Nothing is dirty afterwards.
func load_from(id: StringName, map: AnimationMap) -> void:
	character_id = id
	rules.clear()
	if map != null:
		for rule in map.rules:
			if rule != null:
				rules.append(copy_rule(rule))
	_saved_signature = _signature()


## The working copy as a map ready to save.
func to_map() -> AnimationMap:
	var map := AnimationMap.new()
	map.id = character_id
	map.character_id = character_id
	for rule in rules:
		map.rules.append(copy_rule(rule))
	return map


func mark_saved() -> void:
	_saved_signature = _signature()


func is_dirty() -> bool:
	return _signature() != _saved_signature


func rules_in(slot: StringName) -> Array[AnimationRule]:
	var out: Array[AnimationRule] = []
	for rule in rules:
		if rule.slot == slot:
			out.append(rule)
	return out


## Adds a rule with no conditions and no clip at the end of the slot's rules.
func add_rule(slot: StringName) -> AnimationRule:
	var rule := AnimationRule.new()
	rule.slot = slot
	rules.append(rule)
	return rule


func delete_rule(rule: AnimationRule) -> void:
	rules.erase(rule)


## Moves `rule` one place up (-1) or down (+1) among the rules of its own slot.
## Returns false when it is already at that end.
func move_rule(rule: AnimationRule, direction: int) -> bool:
	var siblings := rules_in(rule.slot)
	var at := siblings.find(rule)
	var to := at + direction
	if at < 0 or to < 0 or to >= siblings.size():
		return false
	var a := rules.find(rule)
	var b := rules.find(siblings[to])
	rules[a] = siblings[to]
	rules[b] = rule
	return true


func set_clip(rule: AnimationRule, clip: StringName) -> void:
	rule.clip = clip


func set_conditions(rule: AnimationRule, conditions: Array[AnimationCondition]) -> void:
	rule.conditions = conditions


# --- Conditions

## The conditions the popup writes: empty strings and -1 mean "no condition of that kind".
static func build_conditions(delivery: String, min_tier: int, max_tier: int, size: String, move_id: String, weapon_class := "", weapon_id := "") -> Array[AnimationCondition]:
	var out: Array[AnimationCondition] = []
	if not delivery.is_empty():
		out.append(_cond(AnimationCondition.KIND_DELIVERY, delivery))
	if min_tier >= 0 or max_tier >= 0:
		var c := _cond(AnimationCondition.KIND_HIT_TIER, "")
		c.min_tier = min_tier
		c.max_tier = max_tier
		out.append(c)
	if not size.is_empty():
		out.append(_cond(AnimationCondition.KIND_ATTACKER_SIZE, size))
	if not move_id.strip_edges().is_empty():
		out.append(_cond(AnimationCondition.KIND_MOVE, move_id.strip_edges()))
	if not weapon_class.is_empty():
		out.append(_cond(AnimationCondition.KIND_WEAPON_CLASS, weapon_class))
	if not weapon_id.strip_edges().is_empty():
		out.append(_cond(AnimationCondition.KIND_WEAPON, weapon_id.strip_edges()))
	return out


## The first condition of `kind` in `rule`, or null.
static func find_condition(rule: AnimationRule, kind: StringName) -> AnimationCondition:
	for c in rule.conditions:
		if c != null and c.kind == kind:
			return c
	return null


## A short tag text for one condition, for example "delivery: projectile" or "tier: heavy+".
static func describe_condition(c: AnimationCondition, tier_names: Array[StringName] = []) -> String:
	match c.kind:
		AnimationCondition.KIND_DELIVERY:
			return "delivery: %s" % c.value
		AnimationCondition.KIND_ATTACKER_SIZE:
			return "attacker: %s" % c.value
		AnimationCondition.KIND_MOVE:
			return "move: %s" % c.value
		AnimationCondition.KIND_WEAPON_CLASS:
			return "weapon: %s" % c.value
		AnimationCondition.KIND_WEAPON:
			return "weapon id: %s" % c.value
		AnimationCondition.KIND_HIT_TIER:
			var lo := _tier_text(c.min_tier, tier_names)
			var hi := _tier_text(c.max_tier, tier_names)
			if c.max_tier < 0:
				return "tier: %s+" % lo
			if c.min_tier < 0:
				return "tier: up to %s" % hi
			return "tier: %s" % lo if c.min_tier == c.max_tier else "tier: %s to %s" % [lo, hi]
	return "? %s" % c.kind


static func _tier_text(index: int, tier_names: Array[StringName]) -> String:
	return String(tier_names[index]) if index >= 0 and index < tier_names.size() else str(index)


static func _cond(kind: StringName, value: String) -> AnimationCondition:
	var c := AnimationCondition.new()
	c.kind = kind
	c.value = value
	return c


static func copy_rule(rule: AnimationRule) -> AnimationRule:
	var r := AnimationRule.new()
	r.slot = rule.slot
	r.clip = rule.clip
	r.note = rule.note
	for c in rule.conditions:
		if c == null:
			continue
		var n := AnimationCondition.new()
		n.kind = c.kind
		n.value = c.value
		n.min_tier = c.min_tier
		n.max_tier = c.max_tier
		r.conditions.append(n)
	return r


func _signature() -> String:
	var parts := PackedStringArray()
	for rule in rules:
		var conds := PackedStringArray()
		for c in rule.conditions:
			conds.append("%s/%s/%d/%d" % [c.kind, c.value, c.min_tier, c.max_tier])
		parts.append("%s|%s|%s|%s" % [rule.slot, rule.clip, ";".join(conds), rule.note])
	return "\n".join(parts)


# --- Testing a situation

## Which rule would win in `slot` for `context` (same keys as AnimationResolver), using the
## unsaved working copy. Returns {clip, rule} where rule is the 1-based place among that slot's
## rules (0 = no rule matched, so the skin's own animation or the generic default plays).
func test_situation(slot: StringName, context: Dictionary) -> Dictionary:
	var clip := AnimationResolver.resolve(to_map(), slot, context)
	var place := 0
	if clip != &"":
		var n := 0
		for rule in rules_in(slot):
			n += 1
			if rule.matches(context):
				place = n
				break
	return {"clip": clip, "rule": place}


## The context for the Test panel: empty delivery = any (key left out), empty move = none.
static func test_context(delivery: String, tier: int, size: String, move_id: String, weapon_class := "") -> Dictionary:
	var ctx := {&"hit_tier": tier, &"attacker_size": StringName(size)}
	if not delivery.is_empty():
		ctx[&"delivery"] = StringName(delivery)
	if not move_id.strip_edges().is_empty():
		ctx[&"move_id"] = StringName(move_id.strip_edges())
	if not weapon_class.is_empty():
		ctx[&"weapon_class"] = StringName(weapon_class)
	return ctx


## The words shown after a test. `available` = the character's model has this clip.
static func test_result_text(result: Dictionary, available: bool) -> String:
	if result["clip"] == &"":
		return "No rule matches: the skin's own animation plays, or the generic default if the skin has none."
	var text := "Plays: %s (rule %d)" % [result["clip"], result["rule"]]
	return text if available else text + ". This character does not have that clip, so there is nothing to preview."


# --- The clip list

## The catalog's clip entries (Dictionaries straight from the JSON); empty when unreadable.
static func load_catalog(path: String = CATALOG_PATH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return out
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("clips") is Array:
		for entry in data["clips"]:
			if entry is Dictionary:
				out.append(entry)
	return out


## Every clip to show: each clip the model can play (with catalog facts when it is a stock
## clip) plus every catalog clip the model lacks (available = false).
## Entry keys: name (library/clip), available, category, gender, weapon, use_when, review, in_catalog.
static func build_clip_list(model_clips: Array[StringName], catalog: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_name := {}
	for entry in catalog:
		by_name["%s/%s" % [STOCK_LIBRARY, entry.get("id", "")]] = entry
	var seen := {}
	for clip in model_clips:
		seen[String(clip)] = true
		out.append(_clip_entry(String(clip), by_name.get(String(clip), {}), true))
	for clip_name in by_name:
		if not seen.has(clip_name):
			out.append(_clip_entry(clip_name, by_name[clip_name], false))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["available"] != b["available"]:
			return a["available"]
		return a["name"] < b["name"])
	return out


static func _clip_entry(clip_name: String, info: Dictionary, available: bool) -> Dictionary:
	return {
		"name": clip_name, "available": available, "in_catalog": not info.is_empty(),
		"category": String(info.get("category", "")), "gender": String(info.get("gender", "")),
		"weapon": String(info.get("weapon", "")), "use_when": String(info.get("use_when", "")),
		"review": bool(info.get("needs_owner_review", false)),
	}


## Keeps entries whose name or use_when contains `search` (any case) and whose category, gender
## and weapon equal the given values; an empty value = no filter on that field.
static func filter_clips(clips: Array[Dictionary], search: String, category := "", gender := "", weapon := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var needle := search.strip_edges().to_lower()
	for c in clips:
		if not category.is_empty() and c["category"] != category:
			continue
		if not gender.is_empty() and c["gender"] != gender:
			continue
		if not weapon.is_empty() and c["weapon"] != weapon:
			continue
		if not needle.is_empty() and not (String(c["name"]).to_lower().contains(needle) or String(c["use_when"]).to_lower().contains(needle)):
			continue
		out.append(c)
	return out


## The sorted distinct values of one field ("category", "gender" or "weapon") for the filter drop-downs.
static func distinct(clips: Array[Dictionary], field: String) -> Array[String]:
	var out: Array[String] = []
	for c in clips:
		var v: String = c[field]
		if not v.is_empty() and not out.has(v):
			out.append(v)
	out.sort()
	return out
