class_name LobbyBanner
extends VBoxContainer
## Shown below the clock while friends are still joining.

const STARTED_SECONDS := 2.5

var _panel := PanelContainer.new()
var _title := Label.new()
var _text := Label.new()
var _started_left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = 92.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.PANEL_BG, UiStyle.INK, 12, 3, 3, 18, 8))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	UiStyle.style_label(_title, 20, UiStyle.GOLD, 5)
	UiStyle.style_label(_text, 15, UiStyle.TEXT_WHITE, 4)
	for label: Label in [_title, _text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(label)
	hide()


## `address` is only given to the host.
func show_waiting(players: int, hosting: bool, address: String, rules: String) -> void:
	_title.text = "ISINMA  •  %d/%d oyuncu" % [players, Match.MAX_PLAYERS]
	_text.text = "Oyunu kuran başlatınca skorlar sıfırlanır"
	if hosting:
		_text.text = "Herkes gelince ENTER ile başlat"
		if not address.is_empty():
			_text.text += "\nListede görünmezse adresin: " + address
	_text.text = rules + "\n" + _text.text
	_started_left = STARTED_SECONDS
	_text.show()
	show()


func update_started(delta: float) -> void:
	if _started_left <= 0.0:
		hide()
		return
	_started_left -= delta
	_title.text = "MAÇ BAŞLADI!"
	_text.hide()
	show()


func clear() -> void:
	_started_left = 0.0
	hide()

