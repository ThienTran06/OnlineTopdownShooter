extends Node2D

var age := 0.0


func _ready() -> void:
	z_index = 8


func _process(delta: float) -> void:
	age += delta
	if age >= 0.38:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var t := age / 0.38
	var flare := sin(PI * pow(t, 0.55))
	for i in 16:
		var dir := Vector2.from_angle(i * TAU / 16.0)
		var point := (dir * (30.0 + 64.0 * t) * (1.0 + 0.12 * sin(i * 8.0))).snapped(Vector2.ONE * 5.0)
		var half := Vector2.ONE * (8.0 + 16.0 * flare)
		draw_rect(Rect2(point - half, half * 2), Color(1.0, 0.27, 0.05, 1.0 - t))
		draw_rect(Rect2(point - half * 0.6, half * 1.2), Color(1, 0.79, 0.22, 1.0 - t))
		var spark := dir * (80 + (i % 5 + 2) * 30 * t)
		draw_line(spark, spark + dir * 28 * (1 - t), Color(1, 0.88, 0.55, 1 - t), 6)
	if t < 0.43:
		draw_circle(Vector2.ZERO, 70 * (1 - t * 2), Color("#fffadc"))
