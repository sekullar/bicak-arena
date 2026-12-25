class_name WeaponStats
extends Resource

@export var reach := 2.6
## Half angle of the swing around the crosshair.
@export var half_arc_degrees := 35.0
## How many fighters one swing can hit.
@export var max_targets := 1

@export_group("Quick")
@export var quick_damage := 20
@export var quick_windup := 0.06
@export var quick_cooldown := 0.32
@export var quick_knockback := 1.5

@export_group("Heavy")
@export var heavy_damage := 40
@export var heavy_windup := 0.22
@export var heavy_cooldown := 0.9
@export var heavy_knockback := 4.0
## 0 uses the values shared by both attacks.
@export var heavy_reach := 0.0
@export var heavy_half_arc_degrees := 0.0


func reach_of(heavy: bool) -> float:
	return heavy_reach if heavy and heavy_reach > 0.0 else reach


func half_arc_of(heavy: bool) -> float:
	return heavy_half_arc_degrees if heavy and heavy_half_arc_degrees > 0.0 else half_arc_degrees


func damage(heavy: bool) -> int:
	return heavy_damage if heavy else quick_damage


func windup(heavy: bool) -> float:
	return heavy_windup if heavy else quick_windup


func cooldown(heavy: bool) -> float:
	return heavy_cooldown if heavy else quick_cooldown


func knockback(heavy: bool) -> float:
	return heavy_knockback if heavy else quick_knockback
