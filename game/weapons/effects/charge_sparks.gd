class_name ChargeSparks
extends Node2D

const FRAMES := preload("res://game/weapons/effects/charge_vfx_frames.tres")

var spark_count := 18


func _ready() -> void:
	var art := AnimatedSprite2D.new()
	art.sprite_frames = FRAMES
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Sits inside the 24 px orb frame; the star reads at the same size as the preview orb.
	art.scale = Vector2.ONE * 2.0
	add_child(art)
	art.play(&"charge")
