@tool
class_name ItemDropLocation
extends Marker2D

enum Area { FIXED, BLUE, CENTER, RED }
@export var loot_area: Area = Area.FIXED:
	set(value):
		loot_area = value
		queue_redraw()
@export_range(1, 600, 1, "suffix:s") var reroll_seconds := 60.0
@export var item_definition: ItemDefinition:
	set(value):
		if item_definition != null and item_definition.changed.is_connected(queue_redraw):
			item_definition.changed.disconnect(queue_redraw)
		item_definition = value
		if Engine.is_editor_hint() and item_definition != null:
			item_definition.changed.connect(queue_redraw)
		queue_redraw()
@export_range(0.1, 120, 0.1, "suffix:s") var cooldown_min := 10.0
@export_range(0.1, 120, 0.1, "suffix:s") var cooldown_max := 25.0
@export var show_preview := true:
	set(value):
		show_preview = value
		queue_redraw()
@export var show_impact := true

var current_drop: ItemDrop
var running := false


var _roll_item: Callable
var _remaining := 0.0


func _ready() -> void:
	set_physics_process(false)


func start(roll_item := Callable()) -> void:
	if running or (not roll_item.is_valid() and item_definition == null):
		return
	running = true
	_roll_item = roll_item
	_spawn()


func _physics_process(delta: float) -> void:
	_remaining -= delta
	if _remaining > 0.00001:
		return
	if is_instance_valid(current_drop):
		current_drop.queue_free()
	_spawn()


func _spawn() -> void:
	var item: ItemDefinition = _roll_item.call(loot_area) if _roll_item.is_valid() else item_definition
	current_drop = ItemDrop.spawn(self, global_position, item)
	current_drop.taken.connect(_on_taken, CONNECT_ONE_SHOT)
	_remaining = reroll_seconds
	set_physics_process(_roll_item.is_valid())


func _on_taken() -> void:
	current_drop = null
	_remaining = randf_range(minf(cooldown_min, cooldown_max), maxf(cooldown_min, cooldown_max))
	set_physics_process(true)


func _draw() -> void:
	if Engine.is_editor_hint() and show_preview:
		if loot_area == Area.FIXED:
			ItemDrop.draw_icon(self, item_definition)
		else:
			var tint: Color = [Color.WHITE, Color.SKY_BLUE, Color.GOLD, Color.SALMON][loot_area]
			draw_circle(Vector2.ZERO, 68, Color(tint, 0.18))
			draw_circle(Vector2.ZERO, 68, tint, false, 5)
			draw_string(ThemeDB.fallback_font, Vector2(-50, 15), "A2" if loot_area == Area.CENTER else "A1", HORIZONTAL_ALIGNMENT_CENTER, 100, 40, tint)
