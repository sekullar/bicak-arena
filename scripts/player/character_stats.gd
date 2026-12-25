class_name CharacterStats
extends Resource

@export var display_name := ""
@export var max_health := 100
@export var color := Color.WHITE
@export var weapon: WeaponStats
@export_file("*.tscn") var model_path := ""
@export_file("*.tscn") var viewmodel_path := ""

@export_group("Movement")
@export var run_speed := 9.0
@export var sprint_speed := 13.0
@export var ground_accel := 80.0
@export var ground_friction := 60.0
@export var air_accel := 28.0
@export var jump_velocity := 9.0
## Sideways speed of a wall jump at 1.0x boost.
@export var wall_push := 13.0
## Boost of the regular wall jump that every character has.
@export var wall_boost := 0.5
@export var wall_lift := 8.5
## Wall jumps allowed before touching the ground again; 0 means no limit.
@export var max_wall_jumps := 0
