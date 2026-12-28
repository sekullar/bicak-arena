class_name HorrorHud
extends Control
## Drawn over the hunt: no names, no health bars. The wheel, the seals left, what can be done,
## the marks the wolf hears and smells, and the red edge when somebody is taken.

var role := 0
var objective := ""
var status := ""
var prompt := ""
## 0..1 ring in the middle: a friend being lifted, or nothing.
var progress := 0.0
## Heard places: {at, left, loud}. Only the wolf gets them.
var noises: Array[Dictionary] = []
## Smelled places: {at, left}.
var scents: Array[Dictionary] = []
var camera: Camera3D

var _spin_left := 0.0
var _spin_role := 0
var _red := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func spin(to_role: int) -> void:
	_spin_role = to_role
	_spin_left = HorrorUI.SPIN_SECONDS


func spinning() -> bool:
	return _spin_left > 0.0


func flash_red() -> void:
	_red = 1.0


func clear() -> void:
	noises.clear()
	scents.clear()
	_red = 0.0
	progress = 0.0
	status = ""
	prompt = ""


func _process(delta: float) -> void:
	_spin_left = maxf(_spin_left - delta, 0.0)
	_red = maxf(_red - delta * 0.6, 0.0)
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
			_mark(scent.at, Color(0.45, 0.75, 0.25, minf(scent.left / 3.0, 0.5)), 6.0, false)
		for noise in noises:
			var strength := minf(noise.left / 1.5, 1.0)
			_mark(noise.at, Color(1.0, 0.2, 0.15, strength), 26.0 if noise.loud else 14.0, true)
	if _red > 0.0:
		for i in 24:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-i * 7.0), Color(0.7, 0.0, 0.0, _red * 0.5 * (1.0 - i / 24.0)), false, 7.0)
	_line(objective, 40.0, 22, Color(0.8, 0.78, 0.72, 0.8))
	_line(status, size.y - 110.0, 26, Color(0.95, 0.25, 0.2))
	_line(prompt, middle.y + 70.0, 20, Color(0.9, 0.9, 0.85))
	draw_circle(middle, 2.0, Color(1, 1, 1, 0.35))
	if progress > 0.0:
		draw_arc(middle, 28.0, -PI / 2, -PI / 2 + TAU * progress, 48, Color(0.9, 0.9, 0.8), 4.0, true)
	if _spin_left > 0.0:
		_draw_wheel(middle)


## A wheel of the two roles that slows down on the own one.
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
		draw_colored_polygon(points, Color(0.30, 0.04, 0.05) if i % 2 == 1 else Color(0.09, 0.10, 0.12))
		draw_set_transform(middle, from + part / 2, Vector2.ONE)
		draw_string(UiStyle.HEAVY_FONT, Vector2(88, 8), HorrorUI.ROLE_NAMES[i % 2], HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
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


## A ring where a place in the world is on the screen; at the edge if it is behind.
func _mark(at: Vector3, color: Color, radius: float, ripple: bool) -> void:
	var seen := camera.unproject_position(at)
	if camera.is_position_behind(at):
		var side := (at - camera.global_position).dot(camera.global_basis.x)
		seen = Vector2(size.x - 30.0 if side > 0.0 else 30.0, size.y / 2)
	seen = seen.clamp(Vector2(30, 30), size - Vector2(30, 30))
	draw_arc(seen, radius, 0.0, TAU, 32, color, 3.0, true)
	if ripple:
		var wave := fmod(Time.get_ticks_msec() / 700.0, 1.0)
		draw_arc(seen, radius * (1.0 + wave), 0.0, TAU, 32, Color(color, color.a * (1.0 - wave)), 2.0, true)
