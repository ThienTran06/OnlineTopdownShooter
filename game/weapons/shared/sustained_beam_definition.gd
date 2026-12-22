class_name SustainedBeamDefinition
extends BeamDefinition

@export_range(0.1, 8.0, 0.05, "suffix:s") var charge_duration := 2.0
@export_range(100.0, 10000.0, 1.0, "suffix:px/s") var extension_speed := 3500.0
@export_range(1.0, 200.0, 0.5, "suffix:dmg/s") var damage_per_second := 8.0
@export_range(0.05, 1.0, 0.05, "suffix:s") var damage_tick := 0.25
@export_range(1.0, 200.0, 1.0, "suffix:ammo/s") var ammo_per_second := 25.0
@export_range(10.0, 720.0, 5.0, "suffix:°/s") var turn_speed := 120.0
@export var ribbon_enabled := false
