class_name ChargeShotDefinition
extends Resource

@export_range(0.1, 10.0, 0.05, "suffix:s") var charge_duration := 2.0
@export_range(0.1, 10.0, 0.05, "suffix:s") var orb_lifetime := 2.0
@export_range(1.0, 3000.0, 1.0, "suffix:px/s") var orb_speed := 750.0
@export_range(4.0, 160.0, 1.0, "suffix:px") var preview_diameter := 28.0
@export_range(8.0, 240.0, 1.0, "suffix:px") var orb_diameter := 72.0
@export_range(1, 300) var orb_hit_damage := 30
@export_range(1, 24) var shard_count := 8
@export_range(1, 8) var max_shard_hits_per_target := 2
@export var orb_frames: SpriteFrames
@export_range(0.0, 180.0, 1.0, "suffix:°/s") var spin_speed := 35.0
@export_range(0, 32) var spark_count := 18
