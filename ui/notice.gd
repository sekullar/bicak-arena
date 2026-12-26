class_name Notice
extends PanelContainer
## One line of news over the match, for a few seconds or until it is cleared.

var _label := Label.new()
var _left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	offset_top = 176.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel", UiStyle.make_strip(UiStyle.PANEL_BG, UiStyle.GOLD, 18, 4))
	UiStyle.style_headline(_label, 24, UiStyle.TEXT_WHITE, 4)
	add_child(_label)
	UiStyle.ignore_mouse_recursive(self)
	hide()


func say(text: String, seconds: float) -> void:
	_label.text = text
	_left = seconds
	reset_size()
	show()


func clear() -> void:
	_left = 0.0
	hide()


func _process(delta: float) -> void:
	if visible:
		_left -= delta
		visible = _left > 0.0
