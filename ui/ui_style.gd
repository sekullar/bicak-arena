class_name UiStyle
extends RefCounted
## Shared chunky cartoon StyleBox and typography helpers for HUD and Main Menu.

const INK := Color(0.08, 0.07, 0.13, 1.0)
const PANEL_BG := Color(0.11, 0.14, 0.23, 0.90)
const PANEL_SOLID := Color(0.13, 0.17, 0.28, 0.98)
const CARD_BG := Color(0.16, 0.21, 0.34, 0.96)
const GOLD := Color(1.0, 0.84, 0.18, 1.0)
const TEAL := Color(0.16, 0.86, 0.80, 1.0)
const CORAL := Color(0.96, 0.38, 0.24, 1.0)
const DANGER := Color(0.98, 0.25, 0.28, 1.0)
const SUCCESS := Color(0.26, 0.88, 0.46, 1.0)
const TEXT_WHITE := Color(0.98, 0.99, 1.0, 1.0)
const TEXT_MUTED := Color(0.75, 0.82, 0.92, 1.0)


static func make_panel(
	bg_color := PANEL_BG,
	border_color := INK,
	radius := 14,
	border_w := 3,
	bottom_shadow := 6,
	pad_h := 14,
	pad_v := 10
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w + bottom_shadow
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v + int(bottom_shadow * 0.5)
	return sb


static func make_button_style(
	bg_color: Color,
	border_color := INK,
	pressed := false,
	focused := false,
	radius := 14
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = GOLD if focused else border_color
	var bw := 4 if focused else 3
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw + (2 if pressed else 6)
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 12 if pressed else 10
	sb.content_margin_bottom = 10 if pressed else 14
	return sb


static func apply_button_theme(btn: Button, base_color: Color, font_size := 22) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(base_color, INK, false, false))
	btn.add_theme_stylebox_override("hover", make_button_style(base_color.lightened(0.14), INK, false, false))
	btn.add_theme_stylebox_override("pressed", make_button_style(base_color.darkened(0.12), INK, true, false))
	btn.add_theme_stylebox_override("focus", make_button_style(base_color.lightened(0.08), GOLD, false, true))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.32, 0.35, 0.42, 0.85), INK, true, false))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", TEXT_WHITE)
	btn.add_theme_color_override("font_hover_color", TEXT_WHITE)
	btn.add_theme_color_override("font_pressed_color", TEXT_WHITE)
	btn.add_theme_color_override("font_focus_color", TEXT_WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.65, 0.68, 0.74))
	btn.add_theme_color_override("font_outline_color", INK)
	btn.add_theme_constant_override("outline_size", 5)


static func style_label(
	lbl: Label,
	font_size := 18,
	color := TEXT_WHITE,
	outline := 4
) -> void:
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", INK)
	lbl.add_theme_constant_override("outline_size", outline)


static func ignore_mouse_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		ignore_mouse_recursive(child)
