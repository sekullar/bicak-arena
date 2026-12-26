class_name MenuStage
extends Control
## The scene behind every page of the menu: a dark sheet with one cut in the colour of the chosen character, its
## name in giant letters and the character itself in front. Dragging turns it.

signal clicked

const FOV := 30.0
const DISTANCE := 5.7
## For those who carry something over their head.
const TALL_DISTANCE := 6.7
const REST_AFTER_DRAG := 2.5

var model: CharacterModel
## Where the figure stands, as a share of the width; moves there by itself.
var place := 0.7:
	set(value):
		place = value
		_shift()
## How far the figure is raised, in metres, to stand clear of what lies below it.
var lift := 0.0:
	set(value):
		lift = value
		_shift()

var _viewport := SubViewport.new()
var _picture := TextureRect.new()
var _name := Label.new()
var _studio: Dictionary = {}
var _colour := UiStyle.DANGER
var _pressed := false
var _dragged := 0.0
var _rest := 0.0
var _colouring: Tween
var _moving: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_name.name = "GiantName"
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.add_theme_font_override("font", UiStyle.HEAVY_FONT)
	_name.add_theme_font_size_override("font_size", 330)
	add_child(_name)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	_picture.texture = _viewport.get_texture()
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_fit()


## As sharp as the window, although the page itself is laid out for 720 lines.
func _fit() -> void:
	_viewport.size = Vector2i((size * _sharpness(self)).max(Vector2(8.0, 8.0)))
	_shift()


static func _sharpness(control: Control) -> float:
	return clampf(control.get_viewport().get_stretch_transform().x.x, 0.5, 2.0)


func set_drawn(on: bool) -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func show_character(character: int) -> void:
	var stats: CharacterStats = Match.CHARACTERS[character]
	if not _studio.is_empty():
		_studio.root.queue_free()
	_studio = build(load(stats.model_path), stats.color)
	var tall := stats.max_health >= 130 or character == 3
	_studio.camera.position.z = TALL_DISTANCE if tall else DISTANCE
	_viewport.add_child(_studio.root)
	model = _studio.model
	_name.text = stats.display_name.to_upper()
	_rest = 0.0
	_shift()
	if _colouring != null:
		_colouring.kill()
	_colouring = create_tween()
	_colouring.tween_method(_paint, _colour, bright(stats.color), 0.25)
	_studio.turntable.scale = Vector3.ONE * 0.94
	create_tween().tween_property(_studio.turntable, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func move_to(share: float, raise := 0.0) -> void:
	if _moving != null:
		_moving.kill()
	_moving = create_tween().set_parallel()
	_moving.tween_property(self, "lift", raise, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_moving.tween_property(self, "place", share, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func bright(colour: Color) -> Color:
	return colour.lightened(0.35) if colour.get_luminance() < 0.3 else colour


func _paint(colour: Color) -> void:
	_colour = colour
	_name.add_theme_color_override("font_color", Color(colour, 0.13))
	queue_redraw()


func _shift() -> void:
	_name.size = Vector2(1400.0, 420.0)
	_name.position = Vector2(size.x * place - 700.0, size.y * 0.44 - 210.0)
	if not _studio.is_empty():
		var width: float = 2.0 * _studio.camera.position.z * tan(deg_to_rad(FOV * 0.5)) * size.x / maxf(size.y, 1.0)
		_studio.camera.h_offset = (0.5 - place) * width
		_studio.camera.v_offset = -lift * (0.2 if _studio.camera.position.z > DISTANCE else 1.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.06, 0.078))
	var tilt := size.y * UiStyle.LEAN * 1.1
	var middle := size.x * place
	var cut := func(from: float, to: float, colour: Color) -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(middle + from + tilt, 0.0), Vector2(middle + to + tilt, 0.0),
				Vector2(middle + to - tilt, size.y), Vector2(middle + from - tilt, size.y)]), colour)
	cut.call(-250.0, 250.0, _colour.darkened(0.72))
	cut.call(-262.0, -250.0, Color(_colour, 0.9))
	cut.call(-276.0, -271.0, Color(_colour, 0.45))


## One figure under its own light: {root, model, turntable, camera}.
static func build(scene: PackedScene, accent: Color) -> Dictionary:
	var root := Node3D.new()
	var sky := Sky.new()
	var colours := ProceduralSkyMaterial.new()
	colours.sky_top_color = Color(0.42, 0.45, 0.54)
	colours.sky_horizon_color = accent.lerp(Color(0.75, 0.77, 0.82), 0.72)
	colours.ground_horizon_color = colours.sky_horizon_color
	colours.ground_bottom_color = accent.darkened(0.6)
	sky.sky_material = colours
	var low := Environment.new()
	low.background_mode = Environment.BG_CLEAR_COLOR
	low.sky = sky
	low.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	low.ambient_light_energy = 0.8
	var world := WorldEnvironment.new()
	Graphics.follow(world, low, 0.75)
	root.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 34.0, 0.0)
	sun.shadow_enabled = true
	root.add_child(sun)
	# Light from behind in the colour of the character cuts it out of the dark.
	var edges: Array[OmniLight3D] = []
	for side: float in [-1.0, 1.0]:
		var edge := OmniLight3D.new()
		edge.position = Vector3(1.9 * side, 2.3, -1.7)
		edge.omni_range = 5.0
		edge.light_color = bright(accent)
		root.add_child(edge)
		edges.append(edge)
	# The drawn look turns every light into a full step of brightness.
	var dim := func() -> void:
		for edge in edges:
			edge.light_energy = 2.6 if Graphics.high else 0.25
		sun.light_energy = 1.15 if Graphics.high else 0.8
	Graphics.changed.connect(dim)
	root.tree_exiting.connect(func() -> void:
		if Graphics.changed.is_connected(dim):
			Graphics.changed.disconnect(dim))
	dim.call()

	var turntable := Node3D.new()
	turntable.rotation_degrees.y = 158.0
	root.add_child(turntable)
	root.add_child(_glow_on_floor(3.4, Color(bright(accent), 0.55)))
	root.add_child(_glow_on_floor(1.5, Color(0.0, 0.0, 0.0, 0.75)))
	var figure := scene.instantiate() as CharacterModel
	turntable.add_child(figure)

	var camera := Camera3D.new()
	camera.fov = FOV
	camera.current = true
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.35, DISTANCE), Vector3(0.0, 0.98, 0.0))
	return {"root": root, "model": figure, "turntable": turntable, "camera": camera}


static func _glow_on_floor(width: float, colour: Color) -> MeshInstance3D:
	var fade := Gradient.new()
	fade.set_color(0, colour)
	fade.set_color(1, Color(colour, 0.0))
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = spot
	material.render_priority = -1 if colour.get_luminance() > 0.0 else 0
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * width
	plane.material = material
	var floor_ := MeshInstance3D.new()
	floor_.mesh = plane
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_.position.y = 0.004 if colour.get_luminance() > 0.0 else 0.008
	return floor_


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if _pressed and not event.pressed and _dragged < 6.0 and absf(event.position.x - size.x * place) < 230.0:
			clicked.emit()
		_pressed = event.pressed
		_dragged = 0.0
	elif event is InputEventMouseMotion and _pressed and not _studio.is_empty():
		_dragged += absf(event.relative.x)
		_studio.turntable.rotation.y += event.relative.x * 0.012
		_rest = REST_AFTER_DRAG


func _process(delta: float) -> void:
	if _studio.is_empty() or _pressed:
		return
	_rest -= delta
	if _rest <= 0.0:
		# Sways around the front instead of showing its back.
		var front := deg_to_rad(158.0) + sin(Time.get_ticks_msec() * 0.00045) * 0.42
		_studio.turntable.rotation.y = lerp_angle(_studio.turntable.rotation.y, front, 1.0 - exp(-2.5 * delta))
