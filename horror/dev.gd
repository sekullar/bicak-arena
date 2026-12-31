class_name HorrorDev
extends CanvasLayer
## Developer panel of the test room. F1 opens and closes it.

signal action(name: String)

const SWITCHES := {
	"bright": "Tam aydınlık (sis yok)",
	"xray": "Duvar arkasını gör",
	"god": "Ölümsüzlük",
	"endless": "Sınırsız yetenek / atılma",
	"freeze": "Bot donsun",
	"passive": "Bot saldırmasın",
	"fly": "Serbest kamera (Space yukarı, Ctrl aşağı)",
	"slow": "Ağır çekim",
	"bigmap": "Labirentte dene (asıl harita)",
}
const BUTTONS := {
	"survivor": "Kaçan olarak başla",
	"wolf": "Kurt olarak başla",
	"witch": "Cadı olarak başla",
	"mimic": "Taklitçi olarak başla",
	"bot_wolf": "Bot kurt olsun",
	"bot_witch": "Bot cadı olsun",
	"bot_mimic": "Bot taklitçi olsun",
	"bot_reach": "Cadı kolunu uzatsın",
	"bot_sink": "Cadı altımdan çıksın",
	"pin_me": "Canavar üstüme atlasın",
	"bot_here": "Botu önüme getir",
	"bot_climb": "Bot duvara çıksın",
	"heal": "Ayağa kalk",
	"break": "Bütün mühürleri kır",
	"gate": "Kapıyı hemen aç",
}
const SOUNDS := ["growl", "roar", "bite", "howl", "breath", "scream", "crystal", "shatter", "chain", "ring",
		"step", "paw", "whisper", "hiss", "shriek", "creak", "snap", "gurgle", "squeal", "flesh", "splat"]

var on: Dictionary = {}
var info := Label.new()

var _panel := PanelContainer.new()


func _ready() -> void:
	layer = 5
	_panel.position = Vector2(12, 60)
	_panel.visible = false
	add_child(_panel)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	var title := Label.new()
	title.text = "DEV MODE  (F1 kapat)"
	column.add_child(title)
	var switches := GridContainer.new()
	switches.columns = 2
	column.add_child(switches)
	for key: String in SWITCHES:
		var box := CheckBox.new()
		box.text = SWITCHES[key]
		box.focus_mode = Control.FOCUS_NONE
		box.button_pressed = on.get(key, false)
		box.toggled.connect(func(pressed: bool) -> void:
			on[key] = pressed
			action.emit(key))
		switches.add_child(box)
	var buttons := GridContainer.new()
	buttons.columns = 2
	column.add_child(buttons)
	for key: String in BUTTONS:
		_button(buttons, BUTTONS[key], key)
	var heading := Label.new()
	heading.text = "Ses dene:"
	column.add_child(heading)
	var sounds := GridContainer.new()
	sounds.columns = 5
	column.add_child(sounds)
	for sound: String in SOUNDS:
		_button(sounds, sound, "sound:" + sound)
	column.add_child(info)
	var hint := Label.new()
	hint.text = "F1: dev paneli"
	hint.position = Vector2(12, 12)
	hint.modulate = Color(1, 1, 1, 0.6)
	add_child(hint)


func is_open() -> bool:
	return _panel.visible


func toggle() -> void:
	_panel.visible = not _panel.visible


func is_on(key: String) -> bool:
	return on.get(key, false)


func _button(to: Control, text: String, key: String) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void: action.emit(key))
	to.add_child(button)
