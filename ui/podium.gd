class_name Podium
extends Control
## The three best of a finished match on their steps, and the awards below.

## Place, height of the step and colour for the first, second and third.
const STEPS: Array[Array] = [
	[Vector3(0, 0, 0), 1.0, Color(1.0, 0.8, 0.2)],
	[Vector3(-2.1, 0, 0.35), 0.62, Color(0.75, 0.82, 0.9)],
	[Vector3(2.1, 0, 0.35), 0.36, Color(0.85, 0.5, 0.28)],
]

var _viewport: SubViewport
var _stage: Node3D
var _models: Array[Node3D] = []
var _next_move: Array[float] = []
var _awards := HBoxContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	frame.add_child(_viewport)
	_build_studio()
	_awards.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_awards.offset_top = -150.0
	_awards.offset_bottom = -34.0
	_awards.alignment = BoxContainer.ALIGNMENT_CENTER
	_awards.add_theme_constant_override("separation", 16)
	add_child(_awards)
	UiStyle.ignore_mouse_recursive(self)


func _build_studio() -> void:
	var surroundings := WorldEnvironment.new()
	var look := Environment.new()
	look.background_mode = Environment.BG_COLOR
	look.background_color = Color(0.13, 0.1, 0.26)
	look.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	look.ambient_light_color = Color(0.75, 0.78, 1.0)
	look.ambient_light_energy = 0.6
	Graphics.follow(surroundings, look, 1.0)
	_viewport.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.shadow_enabled = true
	_viewport.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 42.0
	_viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.5, 8.6), Vector3(0, 1.35, 0))
	_add_box(Vector3(0, -0.1, -2), Vector3(60, 0.2, 40), Color(0.24, 0.18, 0.42))
	for step in STEPS:
		var height: float = step[1]
		_add_box(step[0] + Vector3.UP * height * 0.5, Vector3(1.9, height, 1.7), step[2])
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	var confetti := CPUParticles3D.new()
	confetti.position = Vector3(0, 6.5, -0.5)
	confetti.amount = 90
	confetti.lifetime = 4.5
	confetti.preprocess = 3.0
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	confetti.emission_box_extents = Vector3(6, 0.3, 2)
	confetti.gravity = Vector3(0, -1.6, 0)
	confetti.angular_velocity_max = 260.0
	confetti.particle_flag_rotate_y = true
	var flake := QuadMesh.new()
	flake.size = Vector2(0.13, 0.09)
	var paper := StandardMaterial3D.new()
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.vertex_color_use_as_albedo = true
	flake.material = paper
	confetti.mesh = flake
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray([UiStyle.GOLD, UiStyle.TEAL, UiStyle.CORAL, UiStyle.TEXT_WHITE])
	confetti.color_initial_ramp = colors
	_viewport.add_child(confetti)


func _add_box(at: Vector3, size_: Vector3, color: Color) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	mesh.material = paint
	box.mesh = mesh
	box.position = at
	_viewport.add_child(box)


## `best`: the fighters by rank.
func open(best: Array[Fighter]) -> void:
	close()
	for i in mini(best.size(), STEPS.size()):
		var fighter := best[i]
		var place := Node3D.new()
		place.position = STEPS[i][0] + Vector3.UP * float(STEPS[i][1])
		# The models look along -Z, the camera stands on +Z.
		place.rotation.y = PI + [0.0, 0.25, -0.25][i]
		_stage.add_child(place)
		var model: Node3D = (load(fighter.stats.model_path) as PackedScene).instantiate()
		place.add_child(model)
		var tag := Fighter.make_tag("%d. %s" % [i + 1, fighter.player_name])
		# On the front of the step, where the title never covers it.
		tag.position = Vector3(0, -0.18, -1.0)
		tag.no_depth_test = true
		place.add_child(tag)
		_models.append(model)
		_next_move.append(0.5 + 0.7 * i)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# The arena behind the podium need not be drawn.
	get_viewport().disable_3d = true
	show()


func show_awards(awards: Array) -> void:
	for old in _awards.get_children():
		old.queue_free()
	for award: Array in awards:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(230, 0)
		card.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.PANEL_SOLID, UiStyle.INK, 14, 3, 5, 14, 10))
		var lines := VBoxContainer.new()
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(lines)
		for i in 3:
			var line := Label.new()
			line.text = str(award[i])
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UiStyle.style_label(line, [17, 22, 16][i], [UiStyle.GOLD, UiStyle.TEXT_WHITE, UiStyle.TEXT_MUTED][i], 4)
			lines.add_child(line)
		_awards.add_child(card)
	UiStyle.ignore_mouse_recursive(_awards)


func close() -> void:
	if not visible:
		# The awards are handed out before the podium opens.
		show_awards([])
		return
	hide()
	for place in _stage.get_children():
		place.queue_free()
	_models.clear()
	_next_move.clear()
	show_awards([])
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_viewport().disable_3d = false


func _process(delta: float) -> void:
	if not visible:
		return
	for i in _models.size():
		_next_move[i] -= delta
		# The winner shows off, the others join in now and then.
		if _next_move[i] <= 0.0:
			_models[i].play_attack(randf() < 0.5)
			_next_move[i] = randf_range(1.1, 1.8) if i == 0 else randf_range(2.6, 4.2)
