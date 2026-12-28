@tool
class_name GrenadeDefinition
extends ItemDefinition

enum Kind { FRAG, SMOKE, HIGH_EXPLOSIVE, INCENDIARY, CRYO }

@export var kind: Kind
@export var held_texture: Texture2D
@export_range(0.05, 4.0, 0.01) var held_scale := 0.35
@export var thrown_texture: Texture2D
@export var art_tint := Color.WHITE
@export_range(1, 2000, 1, "suffix:px") var throw_range := 700.0
@export_range(1, 3000, 1, "suffix:px/s") var throw_speed := 1050.0
@export_range(0.05, 10, 0.05, "suffix:s") var fuse := 3.0
@export_range(0.1, 4.0, 0.05, "suffix:s") var full_power_time := 1.5
@export_range(0.0, 1.0) var minimum_power := 0.15
@export_range(0.05, 1.5, 0.01, "suffix:s") var flight_time := 0.46
@export_range(1, 8000, 1, "suffix:px/s²") var friction := 2550.0
@export_range(0, 0.95) var bounce := 0.55
@export_range(0, 100, 1, "suffix:px/s") var stop_speed := 28.0
@export_range(0, 40, 1, "suffix:px") var pullback := 6.0
@export_range(0, 1, 0.01) var prime_speed_scale := 0.80
@export_range(0, 0.5, 0.01, "suffix:s") var throw_trail_time := 0.15
@export_range(1, 25) var throw_trail_width := 9.0
@export var throw_trail_color := Color("#ffe3a1bf")
@export_group("Frag")
@export_range(1, 36) var shard_count := 12
@export_range(1, 100) var shard_damage := 12
@export_range(1, 8) var max_hits_per_target := 2
@export_range(1, 3000, 1, "suffix:px") var shard_range := 320.0
@export_range(1, 5000, 1, "suffix:px/s") var shard_speed := 1300.0
@export_range(1, 300, 1, "suffix:px") var trail_length := 125.0
@export_range(1, 20) var trail_width := 7.0
@export_range(0, 1, 0.01) var trail_linger := 0.14
@export_range(0.25, 4, 0.05) var burst_scale := 1.0
@export var trail_color := Color("#ffc769")
@export_group("Area")
## Smoke or fire lifetime. For cryo this is the duration of the slow.
@export_range(0.1, 30, 0.1, "suffix:s") var duration := 6.0
@export_range(1, 1000, 1, "suffix:px") var radius := 240.0
## HE damage at the centre or damage per incendiary tick.
@export_range(0, 300) var area_damage := 0
@export_range(0.0, 1.0, 0.01) var edge_damage_ratio := 0.4
@export_range(0.1, 3, 0.05, "suffix:s") var tick_seconds := 0.5
@export_range(0.0, 0.95, 0.01) var slow_fraction := 0.35


func power_for_distance(distance: float) -> float:
	var lo := 0.0
	var hi := 1.0
	for step in 10:
		var t := (lo + hi) * 0.5
		var fraction := lerpf(minimum_power, 1.0, t)
		var speed := throw_speed * fraction
		if speed * flight_time * sqrt(fraction) + speed * speed / (2 * friction) < distance:
			lo = t
		else:
			hi = t
	return hi
