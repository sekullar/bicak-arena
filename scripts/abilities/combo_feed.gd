class_name ComboFeed
extends CanvasLayer
## Short combo messages below the crosshair and a progress line above the ability bar.

const SHOW_SECONDS := 2.2

var _message := Label.new()
var _progress := Label.new()
var _left := 0.0


func _ready() -> void:
	layer = 1
	_place(_message, 0.66, 26, UiStyle.GOLD, 7)
	_place(_progress, 0.755, 17, UiStyle.TEXT_WHITE, 5)


func _place(label: Label, height: float, size: int, color: Color, outline: int) -> void:
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.anchor_top = height
	label.anchor_bottom = height
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(label, size, color, outline)
	add_child(label)


func announce(text: String) -> void:
	_message.text = text
	_left = SHOW_SECONDS


func set_progress(text: String) -> void:
	_progress.text = text


func clear() -> void:
	_left = 0.0
	_message.text = ""
	_progress.text = ""


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	_message.modulate.a = minf(_left / 0.4, 1.0)
