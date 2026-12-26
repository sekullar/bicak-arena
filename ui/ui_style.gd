class_name UiStyle
extends RefCounted
## Look of the whole interface: dark see-through sheets with one edge of colour, narrow letters, and everything
## important leaning like a cut.

const INK := Color(0.035, 0.035, 0.05, 1.0)
const PANEL_BG := Color(0.045, 0.05, 0.07, 0.62)
const PANEL_SOLID := Color(0.055, 0.06, 0.08, 0.94)
const CARD_BG := Color(0.13, 0.14, 0.17, 0.92)
const GOLD := Color(1.0, 0.76, 0.22, 1.0)
const TEAL := Color(0.16, 0.86, 0.80, 1.0)
const CORAL := Color(0.98, 0.36, 0.22, 1.0)
const DANGER := Color(0.94, 0.13, 0.17, 1.0)
const SUCCESS := Color(0.26, 0.88, 0.46, 1.0)
const TEXT_WHITE := Color(0.96, 0.95, 0.92, 1.0)
const TEXT_MUTED := Color(0.68, 0.69, 0.72, 1.0)
## Thin sheet behind text that floats over the match.
const GLASS := Color(0.03, 0.035, 0.05, 0.34)

## Sideways per height of everything that leans.
const LEAN := 0.18
const HEAVY_FONT: Font = preload("res://ui/fonts/BarlowCondensed-BoldItalic.ttf")


## Borders are only drawn when they mean something; the plain dark one is left out.
static func make_panel(
	bg_color := PANEL_BG,
	border_color := INK,
	radius := 14,
	border_w := 3,
	_bottom_shadow := 0,
	pad_h := 14,
	pad_v := 10
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(0 if border_color == INK else mini(border_w, 2))
	sb.set_corner_radius_all(mini(radius, 3))
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


## A leaning strip for one line of text over the match.
static func make_strip(bg_color := GLASS, edge := Color.TRANSPARENT, pad_h := 12, pad_v := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.skew = Vector2(LEAN, 0.0)
	if edge.a > 0.0:
		sb.border_color = edge
		sb.border_width_left = 4
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func make_button_style(
	bg_color: Color,
	border_color := INK,
	pressed := false,
	focused := false,
	_radius := 14
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = TEXT_WHITE if focused else border_color
	sb.set_border_width_all(2 if focused else 0)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 11 if pressed else 10
	sb.content_margin_bottom = 9 if pressed else 10
	return sb


static func apply_button_theme(btn: Button, base_color: Color, font_size := 22) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(base_color, INK, false, false))
	btn.add_theme_stylebox_override("hover", make_button_style(base_color.lightened(0.14), INK, false, false))
	btn.add_theme_stylebox_override("pressed", make_button_style(base_color.darkened(0.12), INK, true, false))
	btn.add_theme_stylebox_override("focus", make_button_style(Color.TRANSPARENT, INK, false, true))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.24, 0.25, 0.28, 0.85), INK, true, false))
	btn.add_theme_font_size_override("font_size", font_size + 2)
	# Dark letters on bright colours.
	var letters := INK if base_color.get_luminance() > 0.42 else TEXT_WHITE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(state, letters)
	btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.61, 0.64))


## One of several choices in a row; the pressed one is chosen.
static func apply_choice_theme(btn: Button) -> void:
	var states := {"normal": Color(1.0, 1.0, 1.0, 0.08), "hover": Color(1.0, 1.0, 1.0, 0.2), "pressed": TEXT_WHITE, "hover_pressed": TEXT_WHITE}
	for state: String in states:
		btn.add_theme_stylebox_override(state, make_strip(states[state], Color.TRANSPARENT, 11, 2))
	var ring := make_strip(Color.TRANSPARENT, Color.TRANSPARENT, 11, 2)
	ring.border_color = GOLD
	ring.border_width_bottom = 2
	btn.add_theme_stylebox_override("focus", ring)
	btn.add_theme_font_size_override("font_size", 18)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		btn.add_theme_color_override(state, TEXT_WHITE)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(state, INK)


## A big leaning word as an entry of a menu; pressed ones are the open page.
static func apply_word_theme(btn: Button, font_size: int) -> void:
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_override("font", HEAVY_FONT)
	btn.add_theme_font_size_override("font_size", font_size)
	var lit := make_strip(Color(1.0, 1.0, 1.0, 0.10), TEXT_WHITE, 16, 3)
	var chosen := make_strip(Color(DANGER, 0.82), Color.TRANSPARENT, 16, 3)
	var states := {"normal": make_strip(Color.TRANSPARENT, Color.TRANSPARENT, 16, 3), "hover": lit, "focus": lit,
			"pressed": chosen, "hover_pressed": chosen}
	states["disabled"] = states.normal
	for state: String in states:
		btn.add_theme_stylebox_override(state, states[state])
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(state, TEXT_WHITE)


## The one red strip on a page that goes on.
static func apply_go_theme(btn: Button, font_size: int) -> void:
	apply_word_theme(btn, font_size)
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var states := {"normal": DANGER.darkened(0.14), "hover": DANGER.lightened(0.08), "focus": DANGER.darkened(0.14),
			"pressed": DANGER.darkened(0.3), "disabled": Color(0.24, 0.25, 0.28, 0.85)}
	for state: String in states:
		var strip := make_strip(states[state], Color.TRANSPARENT, 26, 6)
		if state == "focus":
			strip.border_color = TEXT_WHITE
			strip.set_border_width_all(2)
		btn.add_theme_stylebox_override(state, strip)


static func apply_slider_theme(slider: HSlider) -> void:
	var states := {"slider": Color(1.0, 1.0, 1.0, 0.14), "grabber_area": TEXT_WHITE, "grabber_area_highlight": GOLD}
	for state: String in states:
		var line := StyleBoxFlat.new()
		line.bg_color = states[state]
		line.skew = Vector2(LEAN, 0.0)
		line.content_margin_top = 4.0
		line.content_margin_bottom = 4.0
		slider.add_theme_stylebox_override(state, line)


## `lift` is how much the text must stand out from what is behind it.
static func style_label(
	lbl: Label,
	font_size := 18,
	color := TEXT_WHITE,
	lift := 4
) -> void:
	lbl.add_theme_font_size_override("font_size", font_size + 2)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.5))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.add_theme_constant_override("shadow_outline_size", lift)


## Big leaning letters for numbers and headlines.
static func style_headline(lbl: Label, font_size: int, color := TEXT_WHITE, lift := 5) -> void:
	style_label(lbl, font_size - 2, color, lift)
	lbl.add_theme_font_override("font", HEAVY_FONT)


## Draws a leaning strip inside `rect`; `from` and `to` are shares of its width.
static func draw_strip(on: CanvasItem, rect: Rect2, color: Color, from := 0.0, to := 1.0) -> void:
	if to - from < 0.001:
		return
	var tilt := rect.size.y * LEAN
	var left := rect.position.x + (rect.size.x - tilt) * from
	var right := rect.position.x + (rect.size.x - tilt) * to
	on.draw_colored_polygon(PackedVector2Array([Vector2(left + tilt, rect.position.y), Vector2(right + tilt, rect.position.y),
			Vector2(right, rect.end.y), Vector2(left, rect.end.y)]), color)


static func ignore_mouse_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		ignore_mouse_recursive(child)
