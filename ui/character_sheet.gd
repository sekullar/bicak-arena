class_name CharacterSheet
extends VBoxContainer
## Abilities and combos of one character as rows, for the menu and for the help during a match.

signal ability_pointed(slot: int)

const KEYS: PackedStringArray = ["C", "Q", "E", "X"]

var character := -1
## Smaller text for the panel in the match.
var compact := false


func show_character(index: int, with_combos := true) -> void:
	character = index
	for child in get_children():
		remove_child(child)
		child.queue_free()
	add_theme_constant_override("separation", 5 if compact else 6)
	var list := CharacterGuide.abilities(index)
	for slot in list.size():
		add_child(_ability_row(slot, list[slot]))
	var title := Label.new()
	title.text = "KOMBOLAR" if with_combos else "KOMBOLAR (bu oyunda kapalı)"
	UiStyle.style_label(title, 14 if compact else 18, UiStyle.GOLD, 4)
	add_child(title)
	for combo: Array in CharacterGuide.combos(index):
		add_child(_combo_row(combo, with_combos))
	if not compact:
		add_child(_text(CharacterGuide.ultimate_rule(), UiStyle.GOLD))


func _ability_row(slot: int, entry: Array) -> Control:
	var card := PanelContainer.new()
	card.name = "Ability%s" % KEYS[slot]
	card.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.CARD_BG, UiStyle.INK, 11, 2, 2, 8, 5))
	card.mouse_entered.connect(func() -> void: ability_pointed.emit(slot))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var icon := AbilityIcon.new()
	icon.character = character
	icon.slot = slot
	icon.custom_minimum_size = Vector2.ONE * (44.0 if compact else 58.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var head := HBoxContainer.new()
	texts.add_child(head)
	var title := Label.new()
	title.text = "%s   %s" % [KEYS[slot], entry[0]]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.style_label(title, 16 if compact else 20, UiStyle.TEXT_WHITE, 4)
	head.add_child(title)
	var price := Label.new()
	price.text = CharacterGuide.cost(character, slot)
	UiStyle.style_label(price, 13 if compact else 17, UiStyle.GOLD if slot == Abilities.ULTIMATE else UiStyle.TEAL, 3)
	head.add_child(price)
	texts.add_child(_text(entry[1], UiStyle.TEXT_MUTED))
	return card


func _combo_row(entry: Array, lit: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = entry[0]
	title.custom_minimum_size.x = 122.0 if compact else 158.0
	UiStyle.style_label(title, 14 if compact else 17, UiStyle.TEXT_WHITE if lit else UiStyle.TEXT_MUTED, 3)
	row.add_child(title)
	row.add_child(_text(entry[1], UiStyle.TEXT_MUTED))
	return row


func _text(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.style_label(label, 13 if compact else 16, color, 3)
	return label


## The picture from the ability bar without its key and timer.
class AbilityIcon extends Control:
	const Bar := preload("res://ui/ability_bar.gd")

	var character := 0
	var slot := 0
	var _painter := Bar.AbilitySlot.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		_painter.plain = true
		_painter.character = character
		_painter.slot_index = slot
		_painter.accent_color = Bar.accent_of(character)
		_painter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_painter.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_painter)
