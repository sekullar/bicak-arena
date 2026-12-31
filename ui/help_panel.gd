class_name HelpPanel
extends CenterContainer
## Abilities of the own character, visible only while the key is held.

var _title := Label.new()
var _numbers := Label.new()
var _moves := Label.new()
var _sheet := CharacterSheet.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_bottom = -110.0
	hide()
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 640.0
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.PANEL_BG, UiStyle.INK, 16, 4, 6, 16, 10))
	add_child(panel)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 5)
	panel.add_child(page)
	page.add_child(_title)
	UiStyle.style_label(_numbers, 14, UiStyle.TEXT_WHITE, 3)
	page.add_child(_numbers)
	UiStyle.style_label(_moves, 14, UiStyle.TEXT_WHITE, 3)
	_moves.text = "Shift: depar  •  Ctrl: koşarken kay, zıplarsan hızın kalır  •  F ya da yan fare tuşu: savuştur  •  V: silahına bak"
	page.add_child(_moves)
	_sheet.compact = true
	page.add_child(_sheet)


func open(character: int, with_combos: bool) -> void:
	var stats: CharacterStats = Match.CHARACTERS[character]
	_title.text = stats.display_name.to_upper()
	UiStyle.style_label(_title, 22, stats.color.lightened(0.35) if stats.color.get_luminance() < 0.3 else stats.color, 5)
	_numbers.text = CharacterGuide.numbers(character)
	_sheet.show_character(character, with_combos)
	UiStyle.ignore_mouse_recursive(self)
	show()
