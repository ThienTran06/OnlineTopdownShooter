extends SceneTree

# Compare to a full scan, including landmark ties and points beyond the map.
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
var failed := false


func _initialize() -> void:
	run.call_deferred()


func reference(nav: DemoNavigation, point: Vector2, combat: DemoCombat = null, threat := Vector2.ZERO) -> int:
	var search := DemoNavigation.SEARCH_RADIUS if combat == null else DemoNavigation.COVER_RADIUS
	var best := -1
	var distance := search ** 2
	for i in nav._points.size():
		var candidate := nav._points[i]
		var d := point.distance_squared_to(candidate)
		if d >= distance or not nav.can_travel(point, candidate):
			continue
		if combat == null or not combat.wall_hit(threat, candidate).is_empty():
			distance = d
			best = i
	return best


func run() -> void:
	var game: DemoMatch = MAIN.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	var nav := game.navigation
	var rng := RandomNumberGenerator.new()
	rng.seed = 74051
	var points := PackedVector2Array([Vector2.ZERO, Vector2(-648, -648), Vector2(648, 648), Vector2(8685, 3668)])
	for team in 2:
		points.append(game.capture_center(team))
		points.append(game.flags[team].base_point)
	for i in 120:
		points.append(Vector2(rng.randf_range(-400, 17800), rng.randf_range(-400, 7800)))
	var sizes := 0
	var slow := 0
	var fast := 0
	for point in points:
		var threat := point + Vector2(950, -430)
		var t := Time.get_ticks_usec()
		var expected := reference(nav, point)
		var cover := reference(nav, point, game.combat, threat)
		slow += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		var connected := nav._connection(point)
		var sheltered := nav.nearby_cover(point, threat, game.combat)
		fast += Time.get_ticks_usec() - t
		sizes += nav._nearby(point, nav.SEARCH_RADIUS).size()
		if connected != expected or sheltered != (Vector2.INF if cover < 0 else nav._points[cover]):
			push_error("Navigation mismatch at %s" % point)
			failed = true
	if nav._points.size() < 100 or sizes == 0 or sizes >= nav._points.size() * points.size() / 2.0:
		push_error("Spatial index missing or not narrowing the search")
		failed = true
	print("Navigation samples=%d points=%d average candidates=%.1f full=%d us indexed=%d us PASS=%s" % [
			points.size(), nav._points.size(), float(sizes) / points.size(), slow, fast, not failed])
	game.queue_free()
	await process_frame
	quit(int(failed))
