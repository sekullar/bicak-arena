class_name CharacterScreen
extends Control
## The page of the menu where the character is chosen: all faces along the lower edge, numbers on the left,
## abilities and combos on the right. The figure itself stands on the stage behind. What is shown is chosen.

signal picked(character: int)
## The figure on the stage shows the move of an ability.
signal play_wanted(slot: int)
signal closed

const TILE := Vector2(132.0, 118.0)

var tiles: Array[PictureTile] = []
var _character := 0
var _slot := 0
var _title := Label.new()
var _trait := Label.new()
var _numbers := HBoxContainer.new()
var _abilities: Array[Button] = []
var _ability_name := Label.new()
var _ability_cost := Label.new()
var _ability_text := Label.new()
var _combos := VBoxContainer.new()
var _done := Button.new()
var _left := VBoxContainer.new()
var _right := VBoxContainer.new()


func _init() -> void:
	name = "CharacterScreen"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_left()
	_build_right()
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -TILE.y - 34.0
	row.offset_bottom = -34.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The leaning edges reach into each other.
	row.add_theme_constant_override("separation", roundi(6.0 - TILE.y * UiStyle.LEAN))
	add_child(row)
	for index in Match.CHARACTERS.size():
		var stats: CharacterStats = Match.CHARACTERS[index]
		var portrait := Portrait.new(index)
		add_child(portrait)
		var tile := PictureTile.new()
		tile.name = "Character%d" % index
		tile.custom_minimum_size = TILE
		tile.picture = portrait.get_texture()
		tile.title = stats.display_name
		tile.colour = MenuStage.bright(stats.color)
		tile.pressed.connect(pick.bind(index))
		row.add_child(tile)
		tiles.append(tile)


func _build_left() -> void:
	_left.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_left.offset_left = 64.0
	_left.offset_right = 404.0
	_left.offset_top = 92.0
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_theme_constant_override("separation", 4)
	add_child(_left)
	_left.add_child(_title)
	UiStyle.style_label(_trait, 22, UiStyle.TEXT_WHITE, 3)
	_left.add_child(_trait)
	_left.add_child(_gap(20.0))
	_numbers.add_theme_constant_override("separation", 24)
	_left.add_child(_numbers)
	_left.add_child(_gap(26.0))
	_done.name = "Choose"
	_done.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiStyle.apply_go_theme(_done, 28)
	_done.pressed.connect(closed.emit)
	_left.add_child(_done)


func _build_right() -> void:
	_right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_right.offset_left = -468.0
	_right.offset_right = -56.0
	_right.offset_top = 84.0
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_theme_constant_override("separation", 6)
	add_child(_right)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	_right.add_child(row)
	for slot in 4:
		var button := AbilityButton.new()
		button.name = "Ability%s" % CharacterSheet.KEYS[slot]
		button.slot = slot
		button.custom_minimum_size = Vector2(98.0, 80.0)
		button.pressed.connect(func() -> void:
			show_ability(slot)
			play_wanted.emit(slot))
		button.mouse_entered.connect(show_ability.bind(slot))
		button.focus_entered.connect(show_ability.bind(slot))
		row.add_child(button)
		_abilities.append(button)
	_right.add_child(_gap(4.0))
	var head := HBoxContainer.new()
	_right.add_child(head)
	UiStyle.style_headline(_ability_name, 30)
	_ability_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_ability_name)
	head.add_child(_ability_cost)
	_ability_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Room for the longest one, so that the rows below stay where they are.
	_ability_text.custom_minimum_size.y = 118.0
	UiStyle.style_label(_ability_text, 17, UiStyle.TEXT_WHITE.darkened(0.08), 3)
	_right.add_child(_ability_text)
	var title := Label.new()
	title.text = "KOMBOLAR"
	UiStyle.style_headline(title, 22, UiStyle.TEXT_MUTED)
	_right.add_child(title)
	_combos.add_theme_constant_override("separation", 5)
	_right.add_child(_combos)


func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


func pick(character: int) -> void:
	show_character(character)
	picked.emit(_character)


func step(by: int) -> void:
	pick(posmod(_character + by, tiles.size()))
	tiles[_character].grab_focus()


func show_character(character: int) -> void:
	_character = character
	var stats: CharacterStats = Match.CHARACTERS[character]
	var accent := MenuStage.bright(stats.color)
	for index in tiles.size():
		tiles[index].chosen = index == character
	_title.text = stats.display_name.to_upper()
	UiStyle.style_headline(_title, 92, accent)
	_trait.text = CharacterGuide.TRAITS[character]
	_done.text = "%s ile oyna" % stats.display_name
	for child in _numbers.get_children():
		_numbers.remove_child(child)
		child.queue_free()
	_add_number("Can", stats.max_health)
	_add_number("Sol tık", stats.weapon.damage(false))
	_add_number("Sağ tık", stats.weapon.damage(true))
	if stats.weapon.max_targets > 1:
		_add_number("Hedef", stats.weapon.max_targets)
	for button: AbilityButton in _abilities:
		button.character = character
		button.queue_redraw()
	for child in _combos.get_children():
		_combos.remove_child(child)
		child.queue_free()
	for combo: Array in CharacterGuide.combos(character):
		var line := RichTextLabel.new()
		line.bbcode_enabled = true
		line.fit_content = true
		line.scroll_active = false
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_font_size_override("normal_font_size", 17)
		line.add_theme_color_override("default_color", UiStyle.TEXT_MUTED)
		line.text = "[color=#%s]%s[/color]   %s" % [accent.lerp(UiStyle.TEXT_WHITE, 0.4).to_html(false), combo[0], combo[1]]
		_combos.add_child(line)
	show_ability(0)


func _add_number(caption: String, value: int) -> void:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", -6)
	var number := Label.new()
	number.text = str(value)
	UiStyle.style_headline(number, 40)
	block.add_child(number)
	var below := Label.new()
	below.text = caption
	UiStyle.style_label(below, 15, UiStyle.TEXT_MUTED, 3)
	block.add_child(below)
	_numbers.add_child(block)


func show_ability(slot: int) -> void:
	_slot = slot
	var entry: Array = CharacterGuide.abilities(_character)[slot]
	_ability_name.text = entry[0]
	_ability_text.text = entry[1]
	if slot == Abilities.ULTIMATE:
		_ability_text.text += "\n" + CharacterGuide.ultimate_rule()
	_ability_cost.text = CharacterGuide.cost(_character, slot)
	UiStyle.style_label(_ability_cost, 19, UiStyle.GOLD if slot == Abilities.ULTIMATE else UiStyle.TEXT_MUTED, 3)
	for button: AbilityButton in _abilities:
		button.chosen = button.slot == slot
		button.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_page_up"):
		step(-1)
	elif event.is_action_pressed("ui_page_down"):
		step(1)
	else:
		return
	get_viewport().set_input_as_handled()


## Symbol and key of one ability.
class AbilityButton extends Button:
	var character := 0
	var slot := 0
	var chosen := false

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _draw() -> void:
		var accent := UiStyle.GOLD if slot == Abilities.ULTIMATE else MenuStage.bright(Match.CHARACTERS[character].color)
		UiStyle.draw_strip(self, Rect2(Vector2.ZERO, size), Color(accent.darkened(0.55), 0.75) if chosen else Color(0.03, 0.035, 0.05, 0.55))
		UiStyle.draw_strip(self, Rect2(0.0, size.y - 4.0, size.x - size.y * UiStyle.LEAN, 4.0), accent if chosen else Color(1.0, 1.0, 1.0, 0.2))
		var side := size.y * 0.62
		draw_texture_rect(AbilityIcons.of(character, slot), Rect2((size - Vector2.ONE * side) * 0.5 + Vector2(4.0, 1.0), Vector2.ONE * side), false,
				Color.WHITE if chosen else Color(1.0, 1.0, 1.0, 0.72))
		draw_string(get_theme_default_font(), Vector2(18.0, 20.0), CharacterSheet.KEYS[slot], HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
				UiStyle.TEXT_WHITE if chosen else UiStyle.TEXT_MUTED)
