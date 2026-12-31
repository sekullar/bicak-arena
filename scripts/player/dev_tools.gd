class_name DevTools
extends Label
## Tools that only work in dev mode (F1): F2 flies a free camera around the own fighter, whose weapon and
## abilities still answer. In practice F3 freezes the bots and F4 takes them out or brings them back.
## The text shows the keys and what is on.

const SPEED := 9.0
const FAST := 3.0
const SPEED_RANGE := Vector2(1.0, 60.0)
const PITCH_LIMIT := deg_to_rad(89.0)
## Place of the camera at the start, seen from the fighter.
const START := Vector3(0.0, 2.6, 5.0)

var match_: Match
var local: LocalPlayer
var abilities: Abilities
var first_person: Camera3D
var hud: CanvasLayer
var _camera := Camera3D.new()
var _yaw := 0.0
var _pitch := 0.0
var _speed := SPEED
## Number of bots taken out.
var _missing := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	grow_vertical = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(self, 14, UiStyle.TEXT_WHITE, 4)
	_camera.top_level = true
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.fov = 75.0
	first_person.get_parent().add_child.call_deferred(_camera)
	match_.session_reset.connect(_on_session_reset)
	for change: Signal in [match_.fighter_respawned, match_.fighter_transformed]:
		change.connect(func(fighter: Fighter) -> void:
			if local.free_view and fighter == match_.local_fighter():
				_show_body(fighter))


func is_flying() -> bool:
	return local.free_view


func is_practising() -> bool:
	return multiplayer.multiplayer_peer is OfflineMultiplayerPeer


func _unhandled_input(event: InputEvent) -> void:
	if match_.local_fighter() == null or not abilities.dev_mode or event.is_echo():
		return
	if event.is_action_pressed("free_camera"):
		set_flying(not local.free_view)
	elif event.is_action_pressed("freeze_bots") and is_practising():
		match_.bots_frozen = not match_.bots_frozen
	elif event.is_action_pressed("remove_bots") and is_practising():
		toggle_bots()
	elif local.free_view and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			var turn: Vector2 = event.screen_relative * LocalPlayer.TURN_PER_PIXEL * local.sensitivity
			_yaw = wrapf(_yaw - turn.x, -PI, PI)
			_pitch = clampf(_pitch - turn.y, -PITCH_LIMIT, PITCH_LIMIT)
		elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_speed = clampf(_speed * (1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), SPEED_RANGE.x, SPEED_RANGE.y)


func toggle_bots() -> void:
	if _missing > 0:
		match_.add_bots(_missing)
		_missing = 0
	else:
		_missing = match_.remove_bots()


func set_flying(on: bool) -> void:
	if on == local.free_view:
		return
	local.free_view = on
	var me := match_.local_fighter()
	hud.visible = not on and me != null
	if not on:
		first_person.make_current()
		if me != null:
			# Effects that hang on the body must not outlive it.
			me.stop_attached()
			me.shield_effect = null
			me.setup_visual(false)
			local.cancel_gesture()
		return
	_show_body(me)
	_speed = SPEED
	_yaw = me.look_yaw
	_pitch = -0.2
	var eye := me.global_position + Vector3.UP * LocalPlayer.EYE_HEIGHT
	var wanted := me.global_position + Basis(Vector3.UP, _yaw) * START
	# Not behind a wall.
	var query := PhysicsRayQueryParameters3D.create(eye, wanted, Melee.WORLD_MASK)
	var hit := first_person.get_world_3d().direct_space_state.intersect_ray(query)
	_camera.global_position = wanted if hit.is_empty() else eye.lerp(hit.position, 0.85)
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)
	_camera.make_current()


func _show_body(me: Fighter) -> void:
	if me.visual != null:
		return
	me.setup_visual(true)
	me.tag.text = ""


func _on_session_reset() -> void:
	_missing = 0
	Feel.reset()
	set_flying(false)


func _process(delta: float) -> void:
	visible = abilities.dev_mode and match_.local_fighter() != null
	if local.free_view and not visible:
		set_flying(false)
	if not visible:
		return
	_write()
	if not local.free_view or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var turn := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	var way := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var climb := float(Input.is_action_pressed("jump")) - float(Input.is_physical_key_pressed(KEY_CTRL))
	var course := (turn * Vector3(way.x, 0.0, way.y) + Vector3.UP * climb).limit_length(1.0)
	_camera.global_position += course * _speed * (FAST if Input.is_action_pressed("sprint") else 1.0) * delta
	_camera.basis = turn


func _write() -> void:
	var lines: PackedStringArray = ["F2  Serbest kamera" + (": AÇIK" if local.free_view else "")]
	if local.free_view:
		lines.append("      WASD uç, Space yukarı, Ctrl aşağı")
		lines.append("      Shift hızlı, tekerlek hız ayarı")
		lines.append("      Saldırı ve yetenekler çalışır")
	if is_practising():
		lines.append("F3  Botları dondur" + (": DONUK" if match_.bots_frozen else ""))
		lines.append("F4  Botları geri getir" if _missing > 0 else "F4  Botları sil")
		lines.append("F6  Vuruş hissi: " + Feel.label())
	text = "\n".join(lines)
