class_name MenuSheet
## The dark sheet behind the menu with its leaning cut. Alone in this file, so that the first picture of the game can
## show it without loading the menu.

## Where the cut lies on the first page, as a share of the width.
const HOME := 0.68


static func draw(on: Control, middle: float, colour: Color) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.055, 0.06, 0.078))
	var tilt := on.size.y * UiStyle.LEAN * 1.1
	var cut := func(from: float, to: float, paint: Color) -> void:
		on.draw_colored_polygon(PackedVector2Array([Vector2(middle + from + tilt, 0.0), Vector2(middle + to + tilt, 0.0),
				Vector2(middle + to - tilt, on.size.y), Vector2(middle + from - tilt, on.size.y)]), paint)
	cut.call(-250.0, 250.0, colour.darkened(0.72))
	cut.call(-262.0, -250.0, Color(colour, 0.9))
	cut.call(-276.0, -271.0, Color(colour, 0.45))
