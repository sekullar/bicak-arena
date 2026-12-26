class_name CharacterScreen
extends Control
## Full page of the menu about one character: turning model, abilities and combos.

signal chosen(character: int)
signal closed

## Builds the small studio of the character cards: (scene, sky top, horizon, accent, camera height, distance).
var build_studio: Callable

var _character := 0
var _title := Label.new()
var _trait := Label.new()
var _numbers := Label.new()
var _sheet := CharacterSheet.new()
var _choose := Button.new()
var _viewport := SubViewport.new()
var _studio: Dictionary = {}
var _dragging := false
var _rest_until := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	var shell := CenterContainer.new()
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shell)
	var columns := HBoxContainer.new()
	columns.custom_minimum_size = Vector2(1210.0, 676.0)
	columns.add_theme_constant_override("separation", 16)
	shell.add_child(columns)
	columns.add_child(_build_stage())
	columns.add_child(_build_page())


func _build_stage() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 420.0
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.INK, UiStyle.INK, 16, 4, 6, 2, 2))
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_default_cursor_shape = Control.CURSOR_DRAG
	frame.gui_input.connect(_on_stage_input)
	panel.add_child(frame)
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.handle_input_locally = false
	frame.add_child(_viewport)
	return panel


func _build_page() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.PANEL_SOLID, UiStyle.INK, 16, 4, 6, 18, 10))
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 6)
	panel.add_child(page)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	page.add_child(head)
	head.add_child(_title)
	UiStyle.style_label(_trait, 16, UiStyle.TEXT_MUTED, 3)
	_trait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_trait)
	for step: int in [-1, 1]:
		var arrow := Button.new()
		arrow.name = "Previous" if step < 0 else "Next"
		arrow.text = "<" if step < 0 else ">"
		arrow.tooltip_text = "Önceki karakter" if step < 0 else "Sonraki karakter"
		UiStyle.apply_button_theme(arrow, UiStyle.CARD_BG, 20)
		arrow.pressed.connect(_step.bind(step))
		head.add_child(arrow)
	UiStyle.style_label(_numbers, 16, UiStyle.TEXT_WHITE, 3)
	page.add_child(_numbers)

	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sheet.ability_pointed.connect(play)
	page.add_child(_sheet)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	page.add_child(actions)
	var back := Button.new()
	back.name = "Back"
	back.text = "Geri"
	back.custom_minimum_size.x = 150.0
	UiStyle.apply_button_theme(back, UiStyle.CARD_BG, 19)
	back.pressed.connect(close)
	actions.add_child(back)
	_choose.name = "Choose"
	_choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.apply_button_theme(_choose, UiStyle.DANGER.darkened(0.12), 19)
	_choose.pressed.connect(func() -> void:
		chosen.emit(_character)
		close())
	actions.add_child(_choose)
	return panel


func open(character: int) -> void:
	show()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_show(character)
	_choose.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	_dragging = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_clear_stage()
	closed.emit()


func _clear_stage() -> void:
	if not _studio.is_empty():
		_studio.root.queue_free()
		_studio = {}


func _step(by: int) -> void:
	_show(posmod(_character + by, Match.CHARACTERS.size()))


func _show(character: int) -> void:
	_character = character
	var stats: CharacterStats = Match.CHARACTERS[character]
	var accent := stats.color
	_title.text = stats.display_name.to_upper()
	UiStyle.style_label(_title, 30, accent.lightened(0.35) if accent.get_luminance() < 0.3 else accent, 6)
	_trait.text = CharacterGuide.TRAITS[character]
	_numbers.text = CharacterGuide.numbers(character)
	_choose.text = "%s ile oyna" % stats.display_name
	_sheet.show_character(character)
	_clear_stage()
	# The scythe reaches higher than its owner.
	var big := stats.max_health >= 130 or character == 3
	_studio = build_studio.call(load(stats.model_path), accent.darkened(0.42), accent.lightened(0.42), accent,
			1.04 if big else 0.96, 4.6 if big else 4.0)
	_viewport.add_child(_studio.root)


## The model shows the move of an ability.
func play(slot: int) -> void:
	if not visible or _studio.is_empty() or _studio.model == null:
		return
	var gesture: Array = Abilities.GESTURES.get(Abilities.LOADOUT[_character][slot], [&"cast", 0.5])
	# Without the pause that waits for the key to be released.
	_studio.model.play_gesture(gesture[0], gesture[1])


func _on_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging and not _studio.is_empty():
		_studio.turntable.rotation.y += event.relative.x * 0.012
		_rest_until = 2.5


func _process(delta: float) -> void:
	if not visible or _studio.is_empty() or _dragging:
		return
	_rest_until -= delta
	if _rest_until <= 0.0:
		_studio.turntable.rotation.y += delta * 0.45


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_page_up"):
		_step(-1)
	elif event.is_action_pressed("ui_page_down"):
		_step(1)
	else:
		return
	get_viewport().set_input_as_handled()
