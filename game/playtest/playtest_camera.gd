extends Camera2D

@export var reference_view_size := Vector2(1536, 640)
## Above 1 zooms in. Below 1 shows more of the map.
@export_range(0.25, 4.0, 0.05) var zoom_multiplier := 1.0:
	set(value):
		zoom_multiplier = value
		if is_node_ready():
			_update_zoom()


@export_range(1.0, 2.0, 0.05) var smoke_zoom := 1.25
@export_range(0.01, 1.0, 0.01) var smoke_enter_time := 0.16
@export_range(0.01, 1.0, 0.01) var smoke_exit_time := 0.36
var smoke_amount := 0.0


func update_smoke(depth: float, delta: float, reset := false) -> void:
	var duration := smoke_enter_time if depth > smoke_amount else smoke_exit_time
	var next := 0.0 if reset else move_toward(smoke_amount, depth, delta / duration)
	if next != smoke_amount:
		smoke_amount = next
		_update_zoom()


func _ready() -> void:
	get_viewport().size_changed.connect(_update_zoom)
	_update_zoom()
	if OS.has_feature("web"):
		RenderingServer.frame_pre_draw.connect(_align_world_pixels)


func _align_world_pixels() -> void:
	if not is_inside_tree() or not is_current():
		return
	var viewport := get_viewport()
	var camera := viewport.canvas_transform
	var stretch := viewport.get_stretch_transform()
	if is_zero_approx(stretch.determinant()):
		return
	var pawn := get_parent() as Node2D
	var screen_position := stretch * camera * pawn.global_position
	# A fractional pan changes which texels a nearest-filtered sprite samples.
	# Round the final world translation, never the zoom, physics or HUD.
	camera.origin = stretch.affine_inverse() * (stretch * camera.origin).round()
	RenderingServer.viewport_set_canvas_transform(viewport.get_viewport_rid(), viewport.world_2d.canvas, camera)
	# Keep the followed pawn stable when the camera rounds up or down. Apply
	# only to its rendering RID, leaving aim, muzzle and collision unmodified.
	var parent := pawn.get_parent() as Node2D
	var to_screen := stretch * camera
	if parent:
		to_screen *= parent.global_transform
	var art := pawn.transform
	art.origin = to_screen.affine_inverse() * screen_position.round()
	RenderingServer.canvas_item_set_transform(pawn.get_canvas_item(), art)


func simulated_view(pawn: DemoPawn, depth: float, delta: float) -> Rect2:
	var duration := smoke_enter_time if depth > pawn.view_smoke else smoke_exit_time
	pawn.view_smoke = move_toward(pawn.view_smoke, depth, delta / duration)
	var screen := Vector2(pawn.view_aspect, 1.0)
	var span := screen / _fit(screen, pawn.view_smoke)
	var low := Vector2(limit_left, limit_top)
	var high := Vector2(limit_right, limit_bottom)
	span = span.min(high - low)
	return Rect2((pawn.global_position - span * 0.5).clamp(low, high - span), span)


func _fit(screen: Vector2, amount: float) -> float:
	var fit := minf(screen.x / reference_view_size.x, screen.y / reference_view_size.y)
	return fit * zoom_multiplier * lerpf(1.0, smoke_zoom, smoothstep(0.0, 1.0, amount))


func _update_zoom() -> void:
	var viewport_size := get_viewport_rect().size
	zoom = Vector2.ONE * _fit(viewport_size, smoke_amount)
