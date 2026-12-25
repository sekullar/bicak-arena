class_name ChargeRing
extends Control
## Arc around the crosshair that fills while an ability is charged.

var power := -1.0:
	set(value):
		if not is_equal_approx(power, value):
			power = value
			queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if power < 0.0:
		return
	var center := size / 2.0
	draw_arc(center, 34.0, 0.0, TAU, 48, Color(0.05, 0.08, 0.14, 0.55), 9.0, true)
	var color := Color(0.3, 0.95, 0.9).lerp(Color(1.0, 0.85, 0.2), power)
	draw_arc(center, 34.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(power, 0.03), 48, color, 6.0, true)
