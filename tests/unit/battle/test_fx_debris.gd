extends GdUnitTestSuite
## Debris with weight (FxDebris), the puffs it leaves (FxWake) and the ground's own colours (FxMatter): thrown pieces fall,
## bounce lower each time, never go through the floor, come to rest and then leave; places by word and by the lens.

const FLOOR := -0.5
const STEP := 1.0 / 60.0


func _layer(chunk := SceneFxRampLayer.Chunk.ROCK) -> SceneFxRampLayer:
	var l := SceneFxRampLayer.new()
	l.name = &"chunks"
	l.kind = SceneFxRampLayer.Kind.DEBRIS
	l.chunk = chunk
	l.life = 3.0
	l.spark_count = 24
	l.spark_size = 0.3
	l.spark_speed = 6.0
	l.spark_gravity = 12.0
	l.spark_spread_degrees = 50.0
	l.bit_tumble = 400.0
	return l


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


func _debris(layer: SceneFxRampLayer) -> FxDebris:
	return FxDebris.new(layer, layer.spark_count, FLOOR, _rng())


func test_no_piece_goes_through_the_floor() -> void:
	for p in _debris(_layer()).pieces:
		var d := _debris(_layer())
		var t := 0.0
		while t < 3.0:
			assert_float(d.spot_of(p, t).y).is_greater_equal(FLOOR)
			t += STEP


func test_nothing_is_thrown_at_the_hero_when_the_layer_spares_him() -> void:
	var layer := _layer()
	layer.hero_gap_degrees = 50.0
	var to_hero := Vector3(-3.0, 0.0, 1.0)
	for p in FxDebris.new(layer, layer.spark_count, FLOOR, _rng(), to_hero).pieces:
		var way := Vector3(p.speeds[0].x, 0.0, p.speeds[0].z)
		assert_float(rad_to_deg(way.angle_to(to_hero))).is_greater(49.0)


func test_each_bounce_is_lower_than_the_one_before() -> void:
	var d := _debris(_layer())
	var bounced := 0
	for p in d.pieces:
		assert_int(p.starts.size() - 1).is_less_equal(d.layer.bounces + 1)
		var before := INF
		for i in p.speeds.size() - 1:  # the last one is the roll
			assert_float(p.speeds[i].y).is_less(before)
			before = p.speeds[i].y
			bounced += int(i > 0)
	assert_int(bounced).is_greater(d.pieces.size() / 2)


func test_the_way_has_no_jumps_and_ends_lying_still() -> void:
	var d := _debris(_layer())
	for p in d.pieces:
		var last := d.spot_of(p, 0.0)
		var t := STEP
		while t < 3.0:
			var now := d.spot_of(p, t)
			assert_float(now.distance_to(last)).is_less(0.4)
			last = now
			t += STEP
		assert_vector(d.speed_of(p, p.rests_at + STEP)).is_equal(Vector3.ZERO)
		assert_vector(d.spot_of(p, p.rests_at)).is_equal_approx(d.spot_of(p, p.rests_at + 1.0), Vector3.ONE * 0.001)


func test_pieces_lie_there_and_then_sink_away() -> void:
	var d := _debris(_layer())
	for p in d.pieces:
		assert_float(d.leaving(p, p.life * 0.7)).is_equal(0.0)
		assert_float(d.leaving(p, p.life)).is_equal(1.0)
		assert_float(d.place(p, p.life).basis.get_scale().length()).is_less(0.01)


func test_there_are_big_and_small_pieces() -> void:
	var sizes: Array[float] = []
	for p in _debris(_layer()).pieces:
		sizes.append(p.size.length())
	assert_float(sizes.max() / sizes.min()).is_greater(1.7)


func test_the_same_seed_throws_the_same_way() -> void:
	assert_array(_debris(_layer()).buffer(0.4, 0.0)).is_equal(_debris(_layer()).buffer(0.4, 0.0))


func test_heaved_plates_come_up_past_their_height_and_stay() -> void:
	var l := _layer(SceneFxRampLayer.Chunk.PLATE)
	l.heaves = true
	l.spark_emit_radius = 1.0
	var d := _debris(l)
	for p in d.pieces:
		var rests := d.spot_of(p, p.rests_at).y
		var most := -INF
		for i in 20:
			most = maxf(most, d.spot_of(p, p.starts[0] + l.heave_seconds * i / 20.0).y)
		assert_float(most).is_greater(rests)
		assert_float(d.spot_of(p, 2.0).y).is_equal_approx(rests, 0.0001)
		assert_float(d.spot_of(p, 0.0).y).is_less(FLOOR)


func test_a_drop_ends_as_a_flat_spot() -> void:
	var d := _debris(_layer(SceneFxRampLayer.Chunk.DROP))
	var p := d.pieces[0]
	var flat := d.place(p, p.lands_at + 0.1).basis.get_scale()
	assert_float(flat.x).is_greater(flat.y * 5.0)


func test_puffs_are_born_where_the_piece_was() -> void:
	var d := _debris(_layer())
	var w := SceneFxRampLayer.new()
	w.kind = SceneFxRampLayer.Kind.WAKE
	w.life = 0.5
	w.spark_count = 24
	w.wake_landing = 1.0
	w.wake_seconds = 9.0
	var wake := FxWake.new(w, 24, d, _rng())
	for i in wake.size():
		assert_float(wake._born[i]).is_equal_approx(d.pieces[i].lands_at, 0.0001)
		assert_vector(wake._at[i]).is_equal_approx(d.spot_of(d.pieces[i], d.pieces[i].lands_at), Vector3.ONE * 0.001)


func test_every_wake_on_the_shelf_names_pieces_above_it() -> void:
	for file in ResourceLoader.list_directory(FxPreset.DIR):
		var seen := {}
		for l in (load(FxPreset.DIR.path_join(file)) as FxPreset).look.layers:
			var layer := l as SceneFxRampLayer
			if layer.kind == SceneFxRampLayer.Kind.DEBRIS:
				seen[layer.name] = layer.delay
			elif layer.kind == SceneFxRampLayer.Kind.WAKE:
				assert_float(seen.get(layer.wake_of, -1.0)).override_failure_message("%s: %s" % [file, layer.name]).is_equal(layer.delay)


func test_a_wrong_layer_is_told() -> void:
	var l := _layer()
	assert_array(l.validate()).is_empty()
	l.spark_gravity = 0.0
	assert_array(l.validate()).is_not_empty()
	l = _layer()
	l.kind = SceneFxRampLayer.Kind.WAKE
	l.texture = PlaceholderTexture2D.new()
	assert_array(l.validate()).is_not_empty()


func test_the_grounds_dust_gets_darker_with_the_light_but_never_black() -> void:
	var earth := load("res://content/presentation/fx_matters/earth.tres") as FxMatter
	assert_array(earth.validate()).is_empty()
	var env := Environment.new()
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 5.0
	assert_float(earth.light_share(env)).is_equal(1.0)
	env.ambient_light_energy = 0.0
	assert_float(earth.light_share(env)).is_equal(earth.least_light)
	assert_float(earth.light_share(null)).is_equal(1.0)
