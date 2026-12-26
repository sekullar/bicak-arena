class_name PictureTile
extends Button
## A leaning picture with a name on its lower edge; one of a group is chosen.

var picture: Texture2D
var title := ""
var note := ""
var colour := UiStyle.DANGER
var chosen := false:
	set(value):
		chosen = value
		queue_redraw()

var _lit := 0.0


func _init() -> void:
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	var wanted := 1.0 if chosen else (0.6 if is_hovered() or has_focus() else 0.0)
	if not is_equal_approx(_lit, wanted):
		_lit = move_toward(_lit, wanted, delta * 7.0)
		queue_redraw()


func _draw() -> void:
	var tilt := size.y * UiStyle.LEAN
	var corners := PackedVector2Array([Vector2(tilt, 0.0), Vector2(size.x, 0.0), Vector2(size.x - tilt, size.y), Vector2(0.0, size.y)])
	draw_colored_polygon(corners, colour.darkened(0.72 - 0.34 * _lit))
	if picture != null:
		# Fills the tile whatever its shape is.
		var from := picture.get_size()
		var scale_ := maxf(size.x / from.x, size.y / from.y)
		var share := size / (from * scale_)
		var uvs := PackedVector2Array()
		for corner in corners:
			uvs.append(corner / size * share + (Vector2.ONE - share) * 0.5)
		draw_polygon(corners, PackedColorArray([Color(1.0, 1.0, 1.0).darkened(0.24 * (1.0 - _lit))]), uvs, picture)
	# Darker towards the letters.
	var half := size.y * 0.52
	var top := func(y: float) -> float: return tilt * (1.0 - y / size.y)
	var clear := Color(0.0, 0.0, 0.0, 0.0)
	var dark := Color(0.02, 0.022, 0.03, 0.78)
	draw_polygon(PackedVector2Array([Vector2(top.call(half), half), Vector2(size.x - tilt + top.call(half), half), corners[2], corners[3]]),
			PackedColorArray([clear, clear, dark, dark]))
	var line := 4.0
	UiStyle.draw_strip(self, Rect2(0.0, size.y - line, size.x - tilt + line * UiStyle.LEAN, line),
			colour if chosen else Color(1.0, 1.0, 1.0, 0.2 + 0.4 * _lit))
	var foot := size.y - 12.0
	if not note.is_empty():
		draw_string(get_theme_default_font(), Vector2(14.0, foot), note, HORIZONTAL_ALIGNMENT_LEFT, size.x - tilt - 24.0, 16, UiStyle.TEXT_MUTED)
		foot -= 20.0
	var letters := 28 if not note.is_empty() else 22
	draw_string(UiStyle.HEAVY_FONT, Vector2(14.0, foot), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - tilt - 16.0, letters,
			UiStyle.TEXT_WHITE if _lit > 0.3 else UiStyle.TEXT_WHITE.darkened(0.2))
	if has_focus():
		var ring := corners.duplicate()
		ring.append(corners[0])
		draw_polyline(ring, UiStyle.TEXT_WHITE, 2.0, true)
