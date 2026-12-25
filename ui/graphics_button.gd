class_name GraphicsButton
extends Button
## Opens the settings of the picture and always shows the current quality.


func _ready() -> void:
	add_theme_font_size_override("font_size", 14)
	tooltip_text = "Kalite, çözünürlük, VSync ve FPS göstergesi"
	pressed.connect(DisplayPanel.open.bind(self))
	Graphics.changed.connect(_show)
	_show()


func _show() -> void:
	text = "GRAFİK: %s" % ["DÜŞÜK", "ORTA", "YÜKSEK"][Graphics.level]
	var fill := UiStyle.GOLD if Graphics.high else UiStyle.CARD_BG
	var ink := UiStyle.INK if Graphics.high else UiStyle.TEXT_WHITE
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, UiStyle.make_panel(
				fill.lightened(0.15) if state == "hover" else fill, UiStyle.INK, 9, 2, 2, 10, 4))
	add_theme_stylebox_override("focus", UiStyle.make_panel(Color.TRANSPARENT, UiStyle.TEXT_WHITE, 9, 2, 0, 10, 4))
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(color, ink)
