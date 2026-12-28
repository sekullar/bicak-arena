extends "res://art/preview/pace/paced_windy.gd"
## The original cuts, only sped up and slowed down like a real arm: pulled faster and faster into the hit, then
## running out softly. Nothing ever stands still. For comparison only.

const EASED := {
	"d": {
		"quick": [[0.0, 0.0], [0.055, 0.021], [0.085, 0.060], [0.112, 0.105], [0.165, 0.140], [0.27, 0.190], [0.52, 0.50]],
		"heavy": [[0.0, 0.0], [0.15, 0.12], [0.205, 0.165], [0.25, 0.22], [0.29, 0.30], [0.36, 0.37], [0.50, 0.46], [0.98, 0.90]],
	},
	"e": {
		"quick": [[0.0, 0.0], [0.082, 0.020], [0.120, 0.060], [0.150, 0.105], [0.215, 0.142], [0.34, 0.195], [0.64, 0.50]],
		"heavy": [[0.0, 0.0], [0.20, 0.11], [0.275, 0.165], [0.32, 0.22], [0.36, 0.30], [0.44, 0.37], [0.60, 0.46], [1.15, 0.90]],
	},
}


func _keys() -> Array:
	return EASED[pace]["heavy" if _attack_heavy else "quick"]


func hit_after(heavy: bool) -> float:
	return EASED[pace]["heavy" if heavy else "quick"][3 if heavy else 2][0]


func _cut_hand(side: float, time: float) -> Transform3D:
	var pose := super(side, time)
	# The hand drifts on while it loses its speed.
	var way := (super(side, 0.105).origin - super(side, 0.028).origin).normalized()
	pose.origin += way * 0.06 * smoothstep(0.10, 0.22, time) * (1.0 - smoothstep(0.20, 0.42, time))
	return pose


func _camera_pose(time: float) -> Vector3:
	return super(time) * 0.8


## The light of the cut is gone as soon as the blade slows down.
func _draw_trail() -> void:
	super()
	var impact := _get_impact_time(_attack_heavy)
	if _attack_active and _attack_time > impact + 0.06:
		_trail_material.set_shader_parameter("left", 1.0 - smoothstep(impact + 0.06, impact + 0.13, _attack_time))
		if _attack_time > impact + 0.13:
			_trail.clear_surfaces()
