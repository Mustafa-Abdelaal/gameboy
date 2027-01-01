class_name RunMap
extends RefCounted
## The node map of one run, generated from a seed (same seed + config = same map).
##
##   var map := RunMap.generate(config, difficulty.node_count, seed)
##   map.nodes            Array[RunNode], index = node id
##   map.layers           Array of Array[int]: node ids per layer, left to right; the last is the boss
##   map.node(id)         the RunNode
##   map.first_layer()    ids the player can pick at the start
##   map.is_reachable_all()  true when every node can be reached from the first layer
##
## Shape (placeholder design, tune in content/run/run.tres): layers of layer_min..layer_max
## nodes, every node links to 1-2 nodes of the next layer, the last layer is one boss node,
## a reward node is forced in every reward_every_layers-th layer, layer 1 only has fights.

var nodes: Array[RunNode] = []
var layers: Array = []


## How many stops one path through a map of `node_count` nodes has, near enough: the layers of
## layer_min..layer_max nodes, plus the boss.
static func expected_stops(config: RunConfig, node_count: int) -> int:
	return roundi((node_count - 1) * 2.0 / (config.layer_min + config.layer_max)) + 1  # tune-ok: average of two


static func generate(config: RunConfig, node_count: int, rng_seed: int) -> RunMap:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var map := RunMap.new()
	var remaining := node_count - 1
	while remaining > 0:
		var size := rng.randi_range(config.layer_min, config.layer_max)
		if remaining <= config.layer_max:
			size = remaining
		elif remaining - size < config.layer_min:
			size = remaining - config.layer_min
		map._add_layer(config, size, rng)
		remaining -= size
	map._add_boss()
	map._link(config, rng)
	# Item shops are drawn last, from their own stream, so they never shift the layout rolls above.
	var shop_rng := RandomNumberGenerator.new()
	shop_rng.seed = hash([rng_seed, "item_shop"])
	for n in map.nodes:
		if n.kind == RunNode.Kind.REWARD:
			n.has_item_shop = shop_rng.randf() < config.reward_item_shop_chance
	return map


func node(id: int) -> RunNode:
	return nodes[id]


func first_layer() -> Array[int]:
	var result: Array[int] = []
	result.assign(layers[0])
	return result


func boss_node() -> RunNode:
	return nodes[layers[layers.size() - 1][0]]


func is_reachable_all() -> bool:
	var seen := {}
	var open: Array[int] = first_layer()
	while not open.is_empty():
		var id: int = open.pop_back()
		if seen.has(id):
			continue
		seen[id] = true
		open.append_array(nodes[id].next)
	return seen.size() == nodes.size()


func _add_layer(config: RunConfig, size: int, rng: RandomNumberGenerator) -> void:
	var layer_index := layers.size()
	var ids: Array[int] = []
	var reward_slot := -1
	if (layer_index + 1) % config.reward_every_layers == 0:
		reward_slot = rng.randi_range(0, size - 1)
	for i in size:
		var n := RunNode.new()
		n.id = nodes.size()
		n.layer = layer_index
		if i == reward_slot:
			n.kind = RunNode.Kind.REWARD
		else:
			n.kind = _random_kind(config, rng, layer_index == 0)
		nodes.append(n)
		ids.append(n.id)
	layers.append(ids)


func _add_boss() -> void:
	var n := RunNode.new()
	n.id = nodes.size()
	n.layer = layers.size()
	n.kind = RunNode.Kind.BOSS
	nodes.append(n)
	layers.append([n.id] as Array[int])


static func _random_kind(config: RunConfig, rng: RandomNumberGenerator, fights_only: bool) -> RunNode.Kind:
	var weights := [config.weight_easy, config.weight_hard, config.weight_reward]
	if fights_only:
		weights[RunNode.Kind.REWARD] = 0.0
	var total := 0.0
	for w in weights:
		total += w
	var roll := rng.randf() * total
	for k in weights.size():
		if roll < weights[k]:
			return k as RunNode.Kind
		roll -= weights[k]
	return RunNode.Kind.EASY_FIGHT


## Every node gets 1 link forward, every node of the next layer gets at least 1 link in,
## then some nodes get a second link.
func _link(config: RunConfig, rng: RandomNumberGenerator) -> void:
	for l in layers.size() - 1:
		var here: Array = layers[l]
		var there: Array = layers[l + 1]
		for id in here:
			nodes[id].next.append(there[rng.randi_range(0, there.size() - 1)])
		for target in there:
			var has_parent := false
			for id in here:
				if nodes[id].next.has(target):
					has_parent = true
			if has_parent:
				continue
			var singles: Array = here.filter(func(i: int) -> bool: return nodes[i].next.size() < 2)  # tune-ok
			var pool: Array = singles if not singles.is_empty() else here
			nodes[pool[rng.randi_range(0, pool.size() - 1)]].next.append(target)
		for id in here:
			if nodes[id].next.size() == 1 and there.size() > 1 and rng.randf() < config.extra_link_chance:
				var other: int = there[rng.randi_range(0, there.size() - 1)]
				if not nodes[id].next.has(other):
					nodes[id].next.append(other)
