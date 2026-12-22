class_name ChargeSparks
extends Node2D

const PALETTE := [
	Color("#6424aa"), Color("#a354f2"), Color("#d5a4ff"), Color("#f1dfff"),
]

var spark_count := 18
var _elapsed := 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	for index in spark_count:
		var flight_time := 0.28 + 0.055 * (index % 5)
		var phase := _elapsed / flight_time + float(index) / spark_count
		var lap := floorf(phase)
		var progress := fposmod(phase, 1.0)
		var angle := TAU * (float(index) / spark_count + lap * 0.381966) + 0.22 * progress
		var direction := Vector2.from_angle(angle)
		var reach := 26.0 + 4.0 * (index % 3)
		var distance := lerpf(reach, 7.0, progress * progress)
		for pixel in PALETTE.size():
			var offset := float(PALETTE.size() - 1 - pixel) * 2.1
			var point := (direction * (distance + offset)).round()
			draw_rect(Rect2(point - Vector2.ONE, Vector2(2, 2)), PALETTE[pixel])
