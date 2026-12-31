class_name WeaponTimer
extends RefCounted
## Attacker-side timing: windup, strike moment and cooldown of one weapon.

var _cooldown_left := 0.0
var _windup_left := -1.0


func try_start(weapon: WeaponStats, heavy: bool) -> bool:
	if _cooldown_left > 0.0:
		return false
	_cooldown_left = weapon.cooldown(heavy)
	_windup_left = weapon.windup(heavy)
	return true


## Returns true on the tick the weapon connects.
func advance(delta: float) -> bool:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _windup_left < 0.0:
		return false
	_windup_left -= delta
	return _windup_left < 0.0


func is_winding_up() -> bool:
	return _windup_left >= 0.0


## Thrown back: no new swing for so long, and one that has just begun is broken off.
func hold(seconds: float) -> void:
	_cooldown_left = maxf(_cooldown_left, seconds)
	_windup_left = -1.0


func reset() -> void:
	_cooldown_left = 0.0
	_windup_left = -1.0
