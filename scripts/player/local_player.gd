class_name LocalPlayer
extends Node
## Turns keyboard and mouse into commands for the local fighter and drives the
## first-person camera and weapon.

## The own swing meets these fighters, as far as this peer can tell. The host may see it differently.
signal struck(victims: Array[Fighter], push: float)

const DONKEY_VIEW := "res://art/weapons/donkey_viewmodel.tscn"
const SETTINGS_PATH := "user://kontrol.cfg"
## Radians per pixel of mouse movement at sensitivity 1.
const TURN_PER_PIXEL := 0.0022
const SENSITIVITY_RANGE := Vector2(0.1, 5.0)
const PITCH_LIMIT := deg_to_rad(89.0)
const EYE_HEIGHT := 1.6
const BASE_FOV := 95.0
const MAX_FOV_KICK := 12.0
const SLIDE_FOV_KICK := 17.0
## Shrinking the weapon towards the eye looks identical but keeps it inside the
## body, so it cannot poke through walls.
const VIEWMODEL_SCALE := 0.3

const SHAKE_DECAY := 3.0
const MAX_SHAKE := deg_to_rad(2.2)
## High quality shakes in waves instead of single jumps and also moves the eye, in metres.
const WIDE_SHAKE := deg_to_rad(3.4)
const EYE_SHAKE := 0.07
const KICK_STIFFNESS := 260.0
const KICK_DAMPING := 13.0

## A click waits for the end of a swing: this share of its cooldown, within these seconds.
const CLICK_SHARE := 0.45
const CLICK_WAIT := Vector2(0.15, 0.3)
## So long a swing that met nobody goes on looking for somebody.
const WINDOW_QUICK := 0.08
const WINDOW_HEAVY := 0.1
const SLIDE_DROP := 0.7
const SLIDE_LEAN := 0.085

@export var match_: Match
@export var camera: Camera3D

## 1 is the normal speed of the mouse.
var sensitivity := 1.0
## Slows the view down while something heavy is aimed.
var turn_scale := 1.0
## May take over a heavy attack: (fighter) -> bool.
var heavy_override: Callable
## The free camera has the mouse and the movement keys; weapon and abilities still work.
var free_view := false
## Replaces the keyboard, used by automated tests.
var autopilot: BotBrain

var _fighter: Fighter
var _viewmodel: Node3D
var _yaw := 0.0
var _pitch := 0.0
var _jump_queued := false
var _slide_queued := false
var _click_left := 0.0
var _click_heavy := false
var _window_left := 0.0
var _lunge := Lunge.new()
var _lean := 0.0
var _dip := 0.0
var _roll := 0.0
var _shake := 0.0
## A donkey cannot bray all the time.
var _bray_left := 0.0
var _shake_time := 0.0
## Springy camera offset (pitch, yaw, roll) and its speed.
var _kick := Vector3.ZERO
var _kick_speed := Vector3.ZERO
var _zoom := 0.0
var _speed_fov := 0.0
var _crouch := 0.0
var _dizzy := 0.0
var _dizzy_time := 0.0
## Untyped: the killer may leave the game meanwhile.
var _killer: Variant = null


func _ready() -> void:
	match_.fighter_respawned.connect(_on_respawned)
	match_.fighter_died.connect(_on_died)
	match_.fighter_transformed.connect(func(fighter: Fighter) -> void:
		if fighter == _fighter and fighter.alive:
			turn_scale = 1.0
			_take_weapon())
	load_settings()


func load_settings(path := SETTINGS_PATH) -> void:
	var settings := ConfigFile.new()
	settings.load(path)
	set_sensitivity(float(settings.get_value("kontrol", "hassasiyet", 1.0)))


func save_settings(path := SETTINGS_PATH) -> void:
	# Tests must not touch the settings of the player.
	if path == SETTINGS_PATH and DisplayServer.get_name() == "headless":
		return
	var settings := ConfigFile.new()
	settings.set_value("kontrol", "hassasiyet", sensitivity)
	settings.save(path)


func set_sensitivity(value: float) -> void:
	sensitivity = clampf(value, SENSITIVITY_RANGE.x, SENSITIVITY_RANGE.y) if is_finite(value) else 1.0


func attach(fighter: Fighter) -> void:
	_fighter = fighter
	_fighter.landed.connect(_on_landed)
	_fighter.wall_jumped.connect(_on_wall_jumped)
	_enter_arena()


func detach() -> void:
	_fighter = null
	_drop_viewmodel()


func _unhandled_input(event: InputEvent) -> void:
	if _fighter == null or free_view or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		turn_view(event.screen_relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		press_attack(event.button_index == MOUSE_BUTTON_RIGHT)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2] \
			or event.is_action_pressed("parry") and not event.is_echo():
		press_parry()
	elif event.is_action_pressed("jump"):
		_jump_queued = true
	elif event.is_action_pressed("slide"):
		_slide_queued = true
	elif event.is_action_pressed("inspect"):
		inspect_weapon()


## Remembers a click until the weapon is ready again. The last one counts.
func press_attack(heavy: bool) -> void:
	if not Feel.on or _fighter == null or not _fighter.alive:
		return
	_click_heavy = heavy
	_click_left = clampf(_fighter.stats.weapon.cooldown(_fighter.swing_heavy) * CLICK_SHARE, CLICK_WAIT.x, CLICK_WAIT.y)


## Holds the weapon up against a blow that is about to land.
func press_parry() -> void:
	if _fighter == null or not match_.parry.can_press(_fighter):
		return
	if _window_left > 0.0:
		# The last swing ends here. The host refuses a parry as long as it waits for that blow.
		match_.strike(_fighter)
	_forget_swing()
	if match_.parry.press(_fighter):
		_viewmodel.raise_weapon(Parry.WINDOW + Parry.PATIENCE)


## Two blades met: the own one was held up, or it was the one that struck.
func meet_blade(defended: bool) -> void:
	if _viewmodel == null:
		return
	if defended:
		_viewmodel.meet_blade()
		add_shake(0.5)
		push_view(Vector3(0.9, 0.0, randf_range(-1.2, 1.2)))
	else:
		_forget_swing()
		_viewmodel.bounce(1.0)
		add_shake(0.75)
		push_view(Vector3(2.4, 0.0, randf_range(-1.6, 1.6)))


## The parry met nothing: the weapon hangs low for a moment.
func miss_blade(seconds: float) -> void:
	if _viewmodel != null:
		_viewmodel.lower_weapon(seconds)


func turn_view(pixels: Vector2) -> void:
	var turn := pixels * TURN_PER_PIXEL * sensitivity * turn_scale
	_yaw = wrapf(_yaw - turn.x, -PI, PI)
	_pitch = clampf(_pitch - turn.y, -PITCH_LIMIT, PITCH_LIMIT)


func _physics_process(delta: float) -> void:
	if _fighter == null or not _fighter.alive or match_.over:
		_jump_queued = false
		_slide_queued = false
		_forget_swing()
		return
	_fighter.carries_speed = Feel.on and autopilot == null
	_fighter.can_slide = Feel.on
	var cmd := _read_command(delta)
	_fighter.look_yaw = _yaw
	_fighter.look_pitch = _pitch
	_fighter.simulate(cmd, delta)
	_lunge.advance(_fighter, match_, delta)
	_run_weapon(delta, cmd.move)


func _read_command(delta: float) -> PlayerCommand:
	if autopilot != null:
		autopilot.clock = match_.clock()
		var planned := autopilot.think(_fighter, match_.fighters.values(), delta)
		_yaw = planned.yaw
		_pitch = planned.pitch
		if autopilot.wants_parry:
			press_parry()
		return planned
	var cmd := PlayerCommand.new()
	cmd.yaw = _yaw
	cmd.pitch = _pitch
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not free_view:
		cmd.move = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
		cmd.sprint = Input.is_action_pressed("sprint")
		cmd.jump_pressed = _jump_queued
		# Held in the air: slides on as soon as it lands.
		cmd.slide_pressed = _slide_queued or Input.is_action_pressed("slide") and not _fighter.is_on_floor()
	_jump_queued = false
	_slide_queued = false
	return cmd


func _run_weapon(delta: float, move := Vector2.ZERO) -> void:
	_click_left = maxf(_click_left - delta, 0.0)
	if _fighter.is_disabled() or _fighter.hands_busy():
		_lunge.cancel()
		if _window_left > 0.0:
			_window_left = 0.0
			if not _fighter.is_disabled():
				match_.strike(_fighter)
		_fighter.weapon_timer.advance(delta)
		return
	var quick := false
	var heavy := false
	if autopilot != null:
		quick = autopilot.wants_attack
		heavy = quick and autopilot.wants_heavy
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		quick = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		heavy = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if match_.parry.holds_back(_fighter):
		_fighter.weapon_timer.advance(delta)
		return
	if _click_left > 0.0:
		quick = true
		heavy = _click_heavy
	var timer := _fighter.weapon_timer
	if _fighter.donkey:
		_forget_swing()
		_bray_left = maxf(_bray_left - delta, 0.0)
		if (quick or heavy) and _bray_left <= 0.0:
			_bray_left = Referee.BRAY_PAUSE + 0.1
			match_.start_attack(false)
			_viewmodel.play_attack(false)
		return
	if heavy and heavy_override.is_valid() and heavy_override.call(_fighter):
		_forget_swing()
		timer.advance(delta)
		return
	if (quick or heavy) and timer.try_start(_fighter.stats.weapon, heavy):
		_forget_swing()
		_fighter.swing_heavy = heavy
		match_.start_attack(heavy)
		_viewmodel.play_attack(heavy)
		if Feel.on and autopilot == null:
			_lunge.start(_fighter, match_, move, heavy)
	if timer.advance(delta):
		var contact := match_.predict_contact(_fighter)
		if contact == Match.Contact.NONE and autopilot == null:
			var pull := Feel.swing_pull(_viewmodel.body_way(), _fighter.stats.weapon.knockback(_fighter.swing_heavy))
			_kick_speed += pull * Graphics.shake
		if contact == Match.Contact.NONE and Feel.on and autopilot == null:
			_window_left = WINDOW_HEAVY if _fighter.swing_heavy else WINDOW_QUICK
			return
		_feel_strike(contact)
		match_.strike(_fighter)
	elif _window_left > 0.0:
		_window_left -= delta
		if match_.predict_contact(_fighter) == Match.Contact.FIGHTER:
			_window_left = 0.0
			_feel_strike(Match.Contact.FIGHTER, true)
			match_.strike(_fighter)
		elif _window_left <= 0.0:
			match_.strike(_fighter)


## Nothing of an earlier click or swing is left.
func _forget_swing() -> void:
	_click_left = 0.0
	_window_left = 0.0
	_lunge.cancel()


## Shows the weapon off; an attack or ability interrupts it at once.
func inspect_weapon() -> void:
	if _viewmodel != null and _fighter.alive and not _fighter.is_disabled() and not _fighter.hands_busy():
		_viewmodel.play_inspect()


## Immediate feedback for the attacker, without waiting for the host.
func _feel_strike(contact: Match.Contact, late := false) -> void:
	var heavy := _fighter.swing_heavy
	var weapon := _fighter.stats.weapon
	# Heavier weapons kick more: 0 for a light knife, 1 for the axe.
	var weight := clampf(weapon.knockback(heavy) / 13.0, 0.15, 1.0)
	match contact:
		Match.Contact.FIGHTER:
			add_shake(lerpf(0.55, 1.0, weight))
			_kick_speed += Vector3(-1.0, randf_range(-0.3, 0.3), [-0.7, 0.7].pick_random()) * lerpf(0.6, 2.6, weight)
			_zoom = lerpf(2.5, 9.0, weight)
			var push := weapon.knockback(heavy)
			var stop := Feel.stop_seconds(push) if Feel.has_weight() else lerpf(0.045, 0.13, weight)
			if late:
				_viewmodel.play_late_impact(stop)
			else:
				_viewmodel.play_impact(stop)
			if Feel.on:
				struck.emit(match_.predicted, push)
		Match.Contact.WALL:
			add_shake(lerpf(0.4, 0.8, weight))
			_kick_speed += Vector3(0.8, 0.0, 0.5) * lerpf(0.5, 1.8, weight)
			if Feel.has_weight():
				_viewmodel.play_impact(lerpf(Feel.WALL_STOP.x, Feel.WALL_STOP.y, weight))
				_viewmodel.bounce(weight)
				# The view is thrown back from where the body was going.
				_kick_speed -= Feel.swing_pull(_viewmodel.body_way(), weapon.knockback(heavy)) * Graphics.shake
			else:
				_viewmodel.play_impact(0.04)
			CombatEffects.play_at(match_, &"hit_wall", camera.global_position - camera.global_basis.z)


## The last blow killed somebody: everything stops for a moment longer.
func feel_kill() -> void:
	if not Feel.on or _fighter == null or not _fighter.alive:
		return
	add_shake(0.9)
	_zoom = maxf(_zoom, 13.0)
	if _viewmodel != null:
		_viewmodel.hold(0.17)


## The local player was hit: the view is thrown away from the attacker.
func take_hit(attacker: Fighter, strong: bool) -> void:
	add_shake(1.0 if strong else 0.65)
	var angle := angle_to(attacker.global_position) if attacker != null else 0.0
	_kick_speed += Vector3(cos(angle), 0.0, sin(angle)) * (2.8 if strong else 1.2)


## Hands and view of an ability. `points` are world positions to hold on to.
func play_gesture(gesture: StringName, seconds: float, points: Array[Vector3] = [],
		hold_at := -1.0) -> void:
	# A click from before must not break off the ability.
	_click_left = 0.0
	if _viewmodel != null:
		_viewmodel.play_gesture(gesture, seconds, points, hold_at)


func release_gesture() -> void:
	if _viewmodel != null:
		_viewmodel.release_gesture()


func cancel_gesture() -> void:
	if _viewmodel != null:
		_viewmodel.cancel_gesture()


func play_slam_swing() -> void:
	play_swing(true)


func play_swing(heavy: bool) -> void:
	if _viewmodel != null:
		_viewmodel.play_attack(heavy)


func face(yaw: float) -> void:
	_yaw = yaw
	_pitch = 0.0


func set_faded(on: bool) -> void:
	if _viewmodel != null and _viewmodel.has_method(&"set_faded"):
		_viewmodel.set_faded(on)


## The weapon is on its chain in the world: 0 in hand, 1 flying, 2 caught something.
func set_hook(state: int) -> void:
	if _viewmodel != null and _viewmodel.has_method(&"set_hook"):
		_viewmodel.set_hook(state)


## Where the chain leaves the hand, moved out along the view to world depth.
func hook_hand() -> Vector3:
	if _viewmodel != null and _viewmodel.has_method(&"hook_hand"):
		var way: Vector3 = camera.global_transform.affine_inverse() * _viewmodel.hook_hand()
		if way.z < -0.02:
			return camera.global_transform * (way * (0.7 / -way.z))
	return camera.global_transform * Vector3(0.3, -0.28, -0.7)


func is_swinging() -> bool:
	return _viewmodel != null and _viewmodel._attack_active


func set_crow(on: bool) -> void:
	if _viewmodel != null and _viewmodel.has_method(&"set_crow"):
		_viewmodel.set_crow(on)


func set_burning(on: bool) -> void:
	if _viewmodel != null and _viewmodel.has_method(&"set_burning"):
		_viewmodel.set_burning(on)


## The held guard turns a blade away.
func parry() -> void:
	if _viewmodel != null and _viewmodel.has_method(&"parry"):
		_viewmodel.parry()


func land_slam() -> void:
	if _viewmodel != null:
		_viewmodel.play_impact(0.14)


func push_view(speed: Vector3) -> void:
	_kick_speed += speed


func add_shake(amount: float) -> void:
	_shake = clampf(maxf(_shake, amount), 0.0, 1.35 if Graphics.high else 1.0)


## How hard the view is shaken at the moment.
func jolt() -> float:
	return _shake * _shake


## Yaw and pitch of the view.
func look() -> Vector2:
	return Vector2(_yaw, _pitch)


## How the view trembles at the moment, up to about 1 per axis, before the wish of the player for less.
func tremble() -> Vector3:
	return _wave(0.0) * _shake * _shake


func _process(delta: float) -> void:
	if _fighter == null:
		return
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-10.0 * delta))
	_roll = lerpf(_roll, 0.0, 1.0 - exp(-7.0 * delta))
	var body := _fighter.get_global_transform_interpolated().origin
	var sliding := _fighter.is_sliding()
	_crouch = lerpf(_crouch, 0.75 if _fighter.has_status(&"crouch") else (SLIDE_DROP if sliding else 0.0), 1.0 - exp(-18.0 * delta))
	_lean = lerpf(_lean, SLIDE_LEAN if sliding else 0.0, 1.0 - exp(-12.0 * delta))
	_dizzy = move_toward(_dizzy, 1.0 if _fighter.has_status(&"dizzy") else 0.0, delta * 2.5)
	_dizzy_time += delta
	camera.global_position = body + Vector3.UP * (EYE_HEIGHT - _dip - _crouch)
	_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)
	if not _fighter.alive:
		_watch_killer(delta)
	if _viewmodel != null:
		_viewmodel.visible = not free_view
	_advance_kick(delta)
	var shake := _shake * _shake * MAX_SHAKE * Graphics.shake
	var trembling := Vector3(randf_range(-shake, shake), randf_range(-shake, shake), randf_range(-shake, shake))
	_shake_time += delta
	if Graphics.high:
		trembling = _wave(0.0) * _shake * _shake * WIDE_SHAKE * Graphics.shake
		camera.global_position += _wave(40.0) * _shake * _shake * EYE_SHAKE * Graphics.shake
	var motion := _kick + Vector3(sin(_dizzy_time * 3.1) * 0.07, sin(_dizzy_time * 2.3) * 0.10,
			sin(_dizzy_time * 1.9) * 0.24) * _dizzy
	if _viewmodel != null:
		motion += _viewmodel.get_camera_motion()
	# Only the picture moves; the aim in _yaw and _pitch stays exact.
	camera.rotation = Vector3(_pitch, _yaw, _roll + _lean) + motion + trembling
	var speed := Vector2(_fighter.velocity.x, _fighter.velocity.z).length()
	var kick := clampf((speed - _fighter.stats.run_speed) * 1.5, 0.0, SLIDE_FOV_KICK if sliding else MAX_FOV_KICK)
	_speed_fov = lerpf(_speed_fov, kick, 1.0 - exp(-(18.0 if sliding else 8.0) * delta))
	_zoom = lerpf(_zoom, 0.0, 1.0 - exp(-11.0 * delta))
	camera.fov = BASE_FOV + _speed_fov - _zoom + sin(_dizzy_time * 2.7) * 9.0 * _dizzy
	if _viewmodel != null:
		var top := _fighter.stats.run_speed
		# No steps while sliding.
		_viewmodel.set_motion(0.0 if sliding else speed, _fighter.is_on_floor(),
				Basis.from_euler(Vector3(0.0, _yaw, 0.0)).inverse() * _fighter.velocity,
				not sliding and speed > lerpf(top, _fighter.stats.sprint_speed, 0.4))
		_viewmodel.set_view(_yaw, _pitch)


## Smooth noise between -1 and 1 for each axis.
func _wave(offset: float) -> Vector3:
	var t := _shake_time + offset
	return Vector3(sin(t * 71.0) * 0.6 + sin(t * 113.0 + 1.3) * 0.4, sin(t * 63.0 + 2.1) * 0.6 + sin(t * 127.0) * 0.4,
			sin(t * 57.0 + 4.0) * 0.6 + sin(t * 97.0 + 0.7) * 0.4)


func _advance_kick(delta: float) -> void:
	# Small fixed steps keep the spring stable at low frame rates.
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 0.008)
		_kick_speed -= (_kick * KICK_STIFFNESS + _kick_speed * KICK_DAMPING) * step
		_kick += _kick_speed * step
		left -= step


## Angle of a world position relative to the view, positive to the right.
func angle_to(target: Vector3) -> float:
	var offset := target - _fighter.global_position
	return wrapf(_yaw - atan2(-offset.x, -offset.z), -PI, PI)


func _enter_arena() -> void:
	var to_center := -_fighter.global_position
	_yaw = atan2(-to_center.x, -to_center.z)
	_pitch = 0.0
	_dip = 0.0
	_shake = 0.0
	_kick = Vector3.ZERO
	_kick_speed = Vector3.ZERO
	_zoom = 0.0
	_take_weapon()


func _take_weapon() -> void:
	_drop_viewmodel()
	_viewmodel = (load(DONKEY_VIEW if _fighter.donkey else _fighter.stats.viewmodel_path) as PackedScene).instantiate()
	_viewmodel.scale = Vector3.ONE * VIEWMODEL_SCALE
	camera.add_child(_viewmodel)
	_viewmodel.play_equip()


func _drop_viewmodel() -> void:
	if _viewmodel != null:
		_viewmodel.queue_free()
		_viewmodel = null


func _on_respawned(fighter: Fighter) -> void:
	if fighter == _fighter:
		_enter_arena()


func _on_died(victim: Fighter, attacker: Fighter) -> void:
	if victim == _fighter:
		_drop_viewmodel()
		_killer = attacker if attacker != victim else null


## A dead player's view turns to whoever did it.
func _watch_killer(delta: float) -> void:
	if not is_instance_valid(_killer) or _killer.visual == null:
		return
	var offset: Vector3 = _killer.visual.global_position + Vector3.UP - camera.global_position
	if offset.length() < 0.5:
		return
	var weight := 1.0 - exp(-7.0 * delta)
	_yaw = lerp_angle(_yaw, atan2(-offset.x, -offset.z), weight)
	_pitch = lerpf(_pitch, atan2(offset.y, Vector2(offset.x, offset.z).length()), weight)


func _on_landed(impact_speed: float) -> void:
	_dip = clampf(impact_speed * 0.015, 0.0, 0.35)


func _on_wall_jumped(normal: Vector3) -> void:
	var right := Basis(Vector3.UP, _yaw).x
	_roll = -normal.dot(right) * 0.09
