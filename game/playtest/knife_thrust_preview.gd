extends Node2D
## Standalone F6 timing study. No state from the active match is changed.

const POSES := [
	preload("res://game/player/poses/hero.tres"),
	preload("res://game/player/poses/terrorist.tres")
]
const WORLD_PER_PIXEL := 6.0 # Pawn scale 4 × Visual scale 1.5 in Outpost.
const STAGE_ORIGIN := Vector2(84, 64)
const ZOOM := 4.0

@export var knife: MeleeDefinition
@export var auto_loop := true
@export var hit_target := true
@export var slow := false
@export var red_team := false

@onready var blade := $Stage/Knife
@onready var yard: Node2D = $Stage/Yard
@onready var stage: SubViewport = $Stage

var elapsed := 0.0
var clock := 0.0


func _ready() -> void:
	blade.texture = knife.held_texture
	blade.contact = knife.hit_time
	blade.tip_distance = knife.reach / WORLD_PER_PIXEL
	yard.draw.connect(_draw_yard)
	$View.texture = stage.get_texture()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_update_title()
	show_frame(0.0, 0.0)


func _layout() -> void:
	var size := get_viewport_rect().size
	var magnification := minf(size.x / 272.0, (size.y - 96.0) / 128.0)
	$View.position = size * 0.5
	$View.scale = Vector2.ONE * magnification
	$Title.size.x = size.x
	$Title.position.y = (size.y - 128.0 * magnification) * 0.25 - 14.0
	$Keys.size.x = size.x
	$Keys.position.y = size.y - (size.y - 128.0 * magnification) * 0.25 - 10.0
	queue_redraw()


func _draw() -> void:
	draw_rect(get_viewport_rect(), Color("#0b1420"))


func _update_title() -> void:
	$Title.text = ArenaText.t("DAO TÂM LINH     /     %s     •     %s     •     %s") % [
		ArenaText.t("Trúng bia") if hit_target else ArenaText.t("Đâm hụt"),
		"¼×" if slow else "1×",
		ArenaText.t("Lặp") if auto_loop else ArenaText.t("Từng đòn")
	]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		auto_loop = false
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: auto_loop = false
			KEY_S: slow = not slow
			KEY_H: hit_target = not hit_target
			KEY_T: red_team = not red_team
			KEY_V: blade.show_trail = not blade.show_trail
			KEY_L: auto_loop = not auto_loop
			_: return
	else:
		return
	_update_title()
	show_frame(0.0, clock)


func _process(delta: float) -> void:
	var dt := delta * (0.25 if slow else 1.0)
	var t := elapsed + dt
	if auto_loop:
		t = fmod(t, maxf(knife.cooldown, knife.hit_time + 0.15))
	show_frame(t, clock + dt)


func show_frame(time: float, idle_time: float) -> void:
	elapsed = time
	clock = idle_time
	blade.sample_attack(elapsed, hit_target, clock)
	yard.queue_redraw()


func _draw_yard() -> void:
	# A blue-black training pad under both actors. Coordinates below are sprite pixels.
	var tiles := [Color("#1b2b3c"), Color("#1c2c3d"), Color("#1c2e40")]
	for y in 6:
		for x in 12:
			var corner := Vector2(24 * x - 8, 24 * y - 8)
			yard.draw_rect(Rect2(corner, Vector2(24, 24)), Color("#132333"))
			yard.draw_rect(Rect2(corner + Vector2.ONE, Vector2(23, 23)), tiles[(y * 7 + x * 5 + x * y) % 3])
			yard.draw_rect(Rect2(corner + Vector2(1, 1), Vector2(23, 1)), Color("#24374a"))
	for x in [12, 260]:
		for y in [11, 117]:
			var v := Vector2(x, y)
			yard.draw_line(v, v + Vector2(signf(136.0 - x) * 11, 0), Color("#536d82"), 2.0)
			yard.draw_line(v, v + Vector2(0, signf(64.0 - y) * 10), Color("#536d82"), 2.0)
	yard.draw_set_transform(STAGE_ORIGIN, 0.0, Vector2.ONE * ZOOM)
	var center := Vector2(blade.tip_distance, 0.0 if hit_target else -10.0)
	_draw_pad(center)
	_draw_player()


func _draw_pad(center: Vector2) -> void:
	var age := elapsed - knife.hit_time
	var struck := hit_target and age >= 0.0 and age < 0.125
	var recoil := sin(PI * age / 0.125) * 1.3 if struck else 0.0
	var plate := center + Vector2(recoil, 0.0)
	var face := Color("#ffca64") if struck and age < 0.06 else Color("#d35d43")
	yard.draw_circle(center + Vector2.DOWN * 0.75, 5.3, Color("#102032"))
	yard.draw_circle(plate, 5.1, Color("#53718a"))
	yard.draw_circle(plate, 4.65, Color("#101c2b"))
	yard.draw_circle(plate, 3.8, face)
	yard.draw_circle(plate, 2.45, Color("#ffebbb"))
	yard.draw_circle(plate, 1.3, face)
	for i in 4:
		var axis := Vector2.from_angle(i * PI * 0.5)
		yard.draw_line(center + axis * 5.7, center + axis * 6.8, Color("#e59864"), 0.55)


func _draw_player() -> void:
	var pose: HoldPose = POSES[int(red_team)].knife
	var u := elapsed / knife.hit_time
	var windup := smoothstep(0.0, 0.48, u) - smoothstep(0.60, 1.0, u)
	var follow := smoothstep(0.68, 1.0, u) - smoothstep(1.28, 2.20, u)
	var offset := Vector2(follow * 0.82 - windup * 0.66, 0.0)
	var turn := -PI * 0.5 + deg_to_rad(5.0 * windup - 3.0 * follow)
	yard.draw_circle(Vector2(0.0, 1.0), 10.0, Color("#0b14229d"))
	yard.draw_set_transform(STAGE_ORIGIN + offset * ZOOM, turn, Vector2.ONE * ZOOM)
	yard.draw_texture(pose.body, Vector2(-32, -32))
	# The hand stays attached to the body through the entire thrust.
	yard.draw_line(Vector2(-6, 5), Vector2(-4, 8), Color("#191d21"), 4.5)
	yard.draw_line(Vector2(-6, 5), Vector2(-4, 8), Color("#474957"), 2.5)
	yard.draw_texture(pose.front_hand, Vector2(-32, -32))
	yard.draw_set_transform(Vector2.ZERO)
