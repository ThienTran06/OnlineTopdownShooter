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


func _update_zoom() -> void:
	var viewport_size := get_viewport_rect().size
	var fit := minf(viewport_size.x / reference_view_size.x, viewport_size.y / reference_view_size.y)
	zoom = Vector2.ONE * fit * zoom_multiplier * lerpf(1.0, smoke_zoom, smoothstep(0.0, 1.0, smoke_amount))
