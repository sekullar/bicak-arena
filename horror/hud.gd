class_name HorrorHud
extends Control
## Drawn over the hunt: no names, no health bars. The wheel, the seals left, what can be done,
## the marks the wolf hears and smells, and the red edge when somebody is taken.

const WHEEL_COLOURS := [Color(0.09, 0.10, 0.12), Color(0.30, 0.04, 0.05), Color(0.10, 0.13, 0.20), Color(0.24, 0.09, 0.03)]

var role := 0
var objective := ""
var status := ""
var prompt := ""
## What the own monster can do, at the foot of the screen.
var keys := ""
## 0..1 ring in the middle: a friend being lifted, or nothing.
var progress := 0.0
## Heard places: {at, left, loud}. Only the wolf gets them.
var noises: Array[Dictionary] = []
## Smelled places: {at, left}.
var scents: Array[Dictionary] = []
var camera: Camera3D
## Dev: names of things, seen through walls: {at, text, color}.
var marks: Array[Dictionary] = []

var _spin_left := 0.0
var _spin_role := 0
var _red := 0.0
var _black := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float zoom = 0.0;
uniform vec2 pan = vec2(0.0);

void fragment() {
	vec2 away = SCREEN_UV - 0.5;
	float edge = smoothstep(0.04, 0.55, length(away));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 14; i++) {
		float t = float(i) / 13.0;
		sum += textureLod(screen, SCREEN_UV - away * zoom * edge * t * 2.0 - pan * (t - 0.5), 0.0).rgb;
	}
	COLOR = vec4(sum / 14.0, 1.0);
}"""
	var material_ := ShaderMaterial.new()
	material_.shader = shader
	_smear.material = material_
	_smear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smear.set_anchors_preset(Control.PRESET_FULL_RECT)
	_smear.show_behind_parent = true
	_smear.visible = false
	add_child(_smear)
	var wet := ShaderMaterial.new()
	wet.shader = preload("res://horror/lens.gdshader")
	for pair: Array in [["splash_a", "splat_0"], ["splash_b", "splat_2"], ["normal_a", "splat_0_normal"], ["normal_b", "splat_2_normal"]]:
		wet.set_shader_parameter(pair[0], load("res://horror/blood/%s.png" % pair[1]))
	_lens.material = wet
	_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lens.show_behind_parent = true
	_lens.visible = false
	add_child(_lens)
	_ages.resize(12)
	_ages.fill(1.0)
	_spots.resize(12)


func spin(to_role: int) -> void:
	_spin_role = to_role
	_spin_left = HorrorUI.SPIN_SECONDS
	_intro = 14.0


func spinning() -> bool:
	return _spin_left > 0.0


func flash_red(strength := 1.0) -> void:
	_red = maxf(_red, strength)


## Blood on the eye, mostly towards the edges: the middle has to stay clear enough to play.
func splash(count: int) -> void:
	for i in count:
		var oldest := 0
		for k in 12:
			if _ages[k] > _ages[oldest]:
				oldest = k
		var way := Vector2.from_angle(randf() * TAU) * randf_range(0.36, 0.62)
		_spots[oldest] = Vector4((0.5 + way.x) * size.x / maxf(size.y, 1.0), 0.45 + way.y * 0.8, randf_range(0.28, 0.75), randf() * TAU)
		_ages[oldest] = randf_range(0.0, 0.08)


## The sight closes slowly and is back at once.
func fade_out(seconds: float) -> void:
	_fade_long = seconds
	_fade = seconds


## The sight goes out for a moment.
func blackout(seconds: float) -> void:
	_black = seconds


func skip_wheel() -> void:
	_spin_left = 0.0


func clear() -> void:
	noises.clear()
	scents.clear()
	marks.clear()
	_ages.fill(1.0)
	_fade = 0.0
	keys = ""
	_red = 0.0
	_black = 0.0
	progress = 0.0
	status = ""
	prompt = ""


## How hard the view rushes: 0 none, 1 a leap.
var rush := 0.0
## Breath left for sprinting, 0 to 1; the bar shows only while some is missing.
var stamina := 1.0
## Smear of the view: outwards, and sideways in screen widths.
var blur_zoom := 0.0
var blur_pan := Vector2.ZERO
## Share of the blows taken: the edges stay bloodied.
var hurt := 0.0
var _smear := ColorRect.new()
var _lens := ColorRect.new()
var _spots := PackedVector4Array()
var _ages := PackedFloat32Array()
var _fade := 0.0
var _fade_long := 1.0
## Friends in need: id -> {at, left, down}. `down` for one who bleeds on the floor.
var helps: Dictionary = {}
var _intro := 0.0
var _smoke := _make_smoke()


func _process(delta: float) -> void:
	_smear.visible = blur_zoom > 0.004 or blur_pan.length() > 0.004
	if _smear.visible:
		(_smear.material as ShaderMaterial).set_shader_parameter("zoom", blur_zoom)
		(_smear.material as ShaderMaterial).set_shader_parameter("pan", blur_pan)
	var wet := false
	for i in _ages.size():
		_ages[i] = minf(_ages[i] + delta / 3.6, 1.0)
		wet = wet or _ages[i] < 1.0
	_lens.visible = wet
	if wet:
		var looks := _lens.material as ShaderMaterial
		looks.set_shader_parameter("spots", _spots)
		looks.set_shader_parameter("ages", _ages)
		looks.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	_fade = maxf(_fade - delta, 0.0)
	# A wall between hides nothing from the ears: the cloud goes only once the prey is in plain view.
	for noise in noises:
		noise.plain = false
		if camera != null and camera.is_inside_tree() and camera.global_position.distance_to(noise.at) < 5.0:
			var query := PhysicsRayQueryParameters3D.create(camera.global_position, noise.at, 1)
			noise.plain = camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	_spin_left = maxf(_spin_left - delta, 0.0)
	_red = maxf(_red - delta * 0.6, 0.0)
	for id: int in helps.keys():
		helps[id].left -= delta
		if helps[id].left <= 0.0:
			helps.erase(id)
	if _spin_left <= 0.0:
		_intro = maxf(_intro - delta, 0.0)
	_black = maxf(_black - delta, 0.0)
	for list: Array in [noises, scents]:
		for i in range(list.size() - 1, -1, -1):
			list[i].left -= delta
			if list[i].left <= 0.0:
				list.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var middle := size / 2
	if camera != null:
		for scent in scents:
			_mist(scent.at, Color(0.45, 0.62, 0.25, minf(scent.left / 3.0, 1.0) * 0.3), 1.0, scent.seed)
		for noise in noises:
			# Close by it needs eyes and ears, not a cloud over what it hunts.
			if not noise.loud and noise.get("plain", false):
				continue
			var strength := minf(noise.left / 1.5, 1.0)
			_mist(noise.at, Color(0.75, 0.22, 0.18, strength * (0.6 if noise.loud else 0.5)), 3.4 if noise.loud else 2.2, noise.seed)
	_draw_rush(middle)
	if hurt > 0.0:
		for i in 14:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-i * 9.0), Color(0.35, 0.0, 0.0, hurt * 0.55 * (1.0 - i / 14.0)), false, 9.0)
	_draw_help()
	if stamina < 0.999:
		draw_rect(Rect2(middle.x - 90.0, size.y - 46.0, 180.0, 5.0), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(middle.x - 90.0, size.y - 46.0, 180.0 * stamina, 5.0), Color(0.85, 0.82, 0.72, 0.7))
	if camera != null:
		for mark in marks:
			if not camera.is_position_behind(mark.at):
				var seen := camera.unproject_position(mark.at)
				draw_arc(seen, 9.0, 0.0, TAU, 16, mark.color, 2.0, true)
				draw_string(UiStyle.HEAVY_FONT, seen + Vector2(12, 5), mark.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, mark.color)
	if _fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, smoothstep(0.0, 0.8, 1.0 - _fade / _fade_long)))
	if _black > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, minf(_black * 10.0, 1.0)))
	if _red > 0.0:
		for i in 24:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-i * 7.0), Color(0.7, 0.0, 0.0, _red * 0.5 * (1.0 - i / 24.0)), false, 7.0)
	_line(objective, 40.0, 22, Color(0.8, 0.78, 0.72, 0.8))
	_line(status, size.y - 110.0, 26, Color(0.95, 0.25, 0.2))
	_line(prompt, middle.y + 70.0, 20, Color(0.9, 0.9, 0.85))
	if _intro <= 0.0:
		_line(keys, size.y - 62.0, 18, Color(0.8, 0.78, 0.72, 0.75))
	if _intro > 0.0 and _spin_left <= 0.0 and status.is_empty():
		# What this role can do stays a while longer than the wheel.
		var told: PackedStringArray = HorrorUI.ROLE_HINTS[_spin_role].split("\n")
		for i in told.size():
			_line(told[i], size.y - 190.0 + i * 24.0, 17, Color(0.85, 0.83, 0.78, 0.85 * minf(_intro, 1.0)))
	draw_circle(middle, 2.0, Color(1, 1, 1, 0.35))
	if progress > 0.0:
		draw_arc(middle, 28.0, -PI / 2, -PI / 2 + TAU * progress, 48, Color(0.9, 0.9, 0.8), 4.0, true)
	if _spin_left > 0.0:
		_draw_wheel(middle)


## A wheel of the four roles that slows down on the own one.
func _draw_wheel(middle: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.97))
	var done := clampf((HorrorUI.SPIN_SECONDS - _spin_left) / (HorrorUI.SPIN_SECONDS - 1.8), 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - done, 3.0)
	const PARTS := 8
	var part := TAU / PARTS
	# The pointer is at the top; end with a part of the own role under it.
	var turn := -PI / 2 - part * (_spin_role + 0.5) + TAU * 5.0 * (eased - 1.0)
	for i in PARTS:
		var from := turn + part * i
		var points := PackedVector2Array([middle])
		for step in 9:
			points.append(middle + Vector2.from_angle(from + part * step / 8.0) * 230.0)
		draw_colored_polygon(points, WHEEL_COLOURS[i % 4])
		draw_set_transform(middle, from + part / 2, Vector2.ONE)
		draw_string(UiStyle.HEAVY_FONT, Vector2(88, 8), HorrorUI.ROLE_NAMES[i % 4], HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
				Color(0.9, 0.88, 0.82))
		draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([middle + Vector2(-16, -252), middle + Vector2(16, -252),
			middle + Vector2(0, -214)]), Color(0.95, 0.9, 0.8))
	if done >= 1.0:
		draw_circle(middle, 190.0, Color(0.02, 0.02, 0.03, 0.96))
		_line(HorrorUI.ROLE_NAMES[_spin_role], middle.y - 4.0, 54, Color(0.85, 0.1, 0.12))
		var hints: PackedStringArray = HorrorUI.ROLE_HINTS[_spin_role].split("\n")
		for i in hints.size():
			_line(hints[i], middle.y + 260.0 + i * 26.0, 19, Color(0.85, 0.83, 0.78))


func _line(text: String, y: float, font_size: int, color: Color) -> void:
	if not text.is_empty():
		draw_string(UiStyle.HEAVY_FONT, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)


## A drifting cloud where something was heard or smelled; metres is how wide it is there. Behind
## the back it thickens at the edge of the view.
func _mist(at: Vector3, color: Color, metres: float, seed_: float) -> void:
	var seen := camera.unproject_position(at)
	var away := maxf(camera.global_position.distance_to(at), 2.0)
	var radius := clampf(metres * size.y / away, 30.0, size.y * 0.3)
	if camera.is_position_behind(at):
		var side := (at - camera.global_position).dot(camera.global_basis.x)
		seen = Vector2(size.x if side > 0.0 else 0.0, size.y * 0.55)
		radius = size.y * 0.3
	seen = seen.clamp(Vector2.ZERO, size)
	var time := Time.get_ticks_msec() / 1000.0 + seed_
	for i in 9:
		var turn := seed_ + i * 2.4 + time * (0.35 if i % 2 == 0 else -0.28)
		var drift := Vector2.from_angle(turn) * radius * (0.15 + 0.07 * i) * Vector2(1.0, 0.6)
		var wide := radius * (0.75 + 0.25 * sin(time * 1.3 + i))
		draw_texture_rect(_smoke, Rect2(seen + drift - Vector2.ONE * wide, Vector2.ONE * wide * 2.0), false,
				Color(color, color.a * 0.5))


## Where friends in need are, and how far.
func _draw_help() -> void:
	if camera == null:
		return
	for help: Dictionary in helps.values():
		var at: Vector3 = help.at + Vector3.UP
		var seen := camera.unproject_position(at)
		if camera.is_position_behind(at):
			var side := (at - camera.global_position).dot(camera.global_basis.x)
			seen = Vector2(size.x if side > 0.0 else 0.0, size.y / 2)
		seen = seen.clamp(Vector2(90, 60), size - Vector2(90, 90))
		var text := "%s  %d m  •  %d sn" % ["YERDE" if help.down else "İMDAT", roundi(camera.global_position.distance_to(at)), ceili(help.left)]
		var beat := sin(Time.get_ticks_msec() / (260.0 if help.down else 110.0))
		draw_string(UiStyle.HEAVY_FONT, seen - Vector2(90, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 180, 18,
				Color(1.0, 0.62, 0.25, 0.65 + 0.2 * beat) if help.down else Color(1.0, 0.35, 0.28, 0.7 + 0.3 * beat))


## Streaks tearing past the edges in a leap.
func _draw_rush(middle: Vector2) -> void:
	if rush <= 0.01:
		return
	var time := Time.get_ticks_msec() / 90.0
	for i in 70:
		var angle := i * 2.39996
		var run := fposmod(time * 0.13 + i * 0.617, 1.0)
		var way := Vector2.from_angle(angle)
		var from := middle + way * size.x * (0.34 + 0.3 * run)
		draw_line(from, from + way * size.x * 0.11 * rush, Color(0.8, 0.82, 0.85, 0.16 * rush * (1.0 - run)), 2.0, true)


static func _make_smoke() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	var made := GradientTexture2D.new()
	made.gradient = fade
	made.fill = GradientTexture2D.FILL_RADIAL
	made.fill_from = Vector2(0.5, 0.5)
	made.fill_to = Vector2(1.0, 0.5)
	return made
