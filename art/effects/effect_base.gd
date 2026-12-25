class_name AbilityEffect
extends Node3D
## Base class for all ability visual effects (ground-level Node3D, +Y up, -Z forward).

var _duration := 0.0
var _radius := 1.0
var _elapsed := 0.0
var _playing := false
var _stopping := false
var _stop_elapsed := 0.0
var _fade_time := 0.28
var _fade_alpha := 1.0
var _built := false


func play(duration: float, radius: float) -> void:
	_radius = radius if radius > 0.0 else _get_default_radius()
	_duration = duration if duration > 0.0 else _get_natural_duration()
	_fade_time = _get_fade_duration()
	_elapsed = 0.0
	_stop_elapsed = 0.0
	_stopping = false
	_playing = true
	_fade_alpha = 1.0
	if not _built:
		_built = true
		_build_effect(_radius)
	_on_play(_duration, _radius)
	set_process(true)
	if Graphics.high:
		# Afterwards the caller has finished placing it.
		HighFx.enhance.call_deferred(self)


func stop() -> void:
	if _stopping:
		return
	_stopping = true
	_stop_elapsed = 0.0
	_fade_time = minf(_get_fade_duration(), 0.22)
	_on_stop()
	if not _playing:
		queue_free()


func _ready() -> void:
	set_process(_playing)


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta

	if _stopping:
		_stop_elapsed += delta
		_fade_alpha = clampf(1.0 - _stop_elapsed / maxf(_fade_time, 0.01), 0.0, 1.0)
		_update_effect(delta, _elapsed, _fade_alpha)
		if _stop_elapsed >= _fade_time:
			_playing = false
			queue_free()
		return

	if _duration > 0.0 and _elapsed >= _duration:
		var over := _elapsed - _duration
		_fade_alpha = clampf(1.0 - over / maxf(_fade_time, 0.01), 0.0, 1.0)
		if over == delta or (over > 0.0 and over - delta <= 0.0):
			_on_fade_begin()
		_update_effect(delta, _elapsed, _fade_alpha)
		if over >= _fade_time:
			_playing = false
			queue_free()
		return

	_fade_alpha = 1.0
	_update_effect(delta, _elapsed, 1.0)


func _get_default_radius() -> float:
	return 1.0


func _get_natural_duration() -> float:
	return 0.6


func _get_fade_duration() -> float:
	return 0.25


func _build_effect(_radius_val: float) -> void:
	pass


func _on_play(_duration_val: float, _radius_val: float) -> void:
	pass


func _on_fade_begin() -> void:
	pass


func _on_stop() -> void:
	_on_fade_begin()


func _update_effect(_delta: float, _time: float, _alpha: float) -> void:
	pass


static func _emit_burst(p: CPUParticles3D) -> void:
	if p.is_inside_tree():
		p.restart()
	p.emitting = true


static func _make_curve(points: Array[Vector2]) -> Curve:
	var curve := Curve.new()
	for pt in points:
		curve.add_point(pt)
	return curve


static func _make_gradient(stops: Array) -> Gradient:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array()
	grad.colors = PackedColorArray()
	for s in stops:
		grad.add_point(float(s[0]), s[1] as Color)
	return grad
