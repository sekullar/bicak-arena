class_name AdminPage
extends VBoxContainer
## Page of the host behind Esc: everyone in the match, with what can be done about them.

const REFRESH := 0.5
## The list scrolls beyond this height.
const TALLEST := 400.0

var match_: Match
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()
var _bans := VBoxContainer.new()
var _empty := Label.new()
var _auto := Button.new()
var _left := 0.0
## What is on the page now, so that buttons are not replaced under the mouse.
var _shown: Array = []
var _lines: Dictionary[int, Label] = {}


func _ready() -> void:
	custom_minimum_size.x = 640.0
	add_theme_constant_override("separation", 14)
	_rows.add_theme_constant_override("separation", 6)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_scroll.add_child(_rows)
	_rows.minimum_size_changed.connect(func() -> void:
		_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, TALLEST))
	UiStyle.style_label(_empty, 16, UiStyle.TEXT_MUTED, 3)
	_empty.text = "Henüz kimse katılmadı."
	add_child(_empty)
	_auto.toggle_mode = true
	_auto.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiStyle.apply_choice_theme(_auto)
	_auto.toggled.connect(func(on: bool) -> void:
		match_.referee.auto_donkey = on
		_write_auto())
	add_child(_auto)
	var note := Label.new()
	note.text = "Kural dışı yetenek istekleri her durumda engellenir. Yasak, sen oyunu kapatana kadar sürer."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyle.style_label(note, 14, UiStyle.TEXT_MUTED, 2)
	add_child(note)
	_bans.add_theme_constant_override("separation", 6)
	add_child(_bans)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or match_ == null or not match_.active:
		return
	_left -= delta
	if _left <= 0.0:
		refresh()


func refresh() -> void:
	_left = REFRESH
	var people := match_.fighters.values()
	var state: Array = [match_.referee.bans.duplicate()]
	for fighter: Fighter in people:
		state.append([fighter.id, fighter.player_name, fighter.donkey])
	if state != _shown:
		_shown = state
		_rebuild(people)
	for fighter: Fighter in people:
		_write_line(fighter)


func _rebuild(people: Array) -> void:
	for box: Control in [_rows, _bans]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_lines.clear()
	for fighter: Fighter in people:
		_add_row(fighter)
	_empty.visible = people.size() < 2
	_auto.set_pressed_no_signal(match_.referee.auto_donkey)
	_write_auto()
	for address: String in match_.referee.bans:
		var row := _new_row(_bans)
		_add_name(row, match_.referee.bans[address], "yasaklı  •  %s" % address)
		_add_button(row, "Affet", UiStyle.CARD_BG, func() -> void: match_.referee.pardon(address))


func _new_row(box: Control) -> HBoxContainer:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.PANEL_BG, UiStyle.INK, 3, 0, 0, 14, 6))
	box.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	strip.add_child(row)
	return row


func _add_name(row: Control, title: String, detail: String) -> Label:
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -4)
	row.add_child(names)
	var label := Label.new()
	label.text = title
	UiStyle.style_label(label, 19, UiStyle.TEXT_WHITE, 3)
	names.add_child(label)
	var line := Label.new()
	line.text = detail
	UiStyle.style_label(line, 13, UiStyle.TEXT_MUTED, 2)
	names.add_child(line)
	return line


func _add_button(row: Control, text: String, color: Color, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiStyle.apply_button_theme(button, color, 15)
	button.pressed.connect(func() -> void:
		action.call()
		refresh.call_deferred())
	row.add_child(button)


func _add_row(fighter: Fighter) -> void:
	var id := fighter.id
	var row := _new_row(_rows)
	_lines[id] = _add_name(row, fighter.player_name + ("  (sen)" if id == 1 else ""), "")
	# By id: the player may leave while the page is open.
	var on := not fighter.donkey
	_add_button(row, "Eşek yap" if on else "İnsan yap", UiStyle.GOLD if on else UiStyle.CARD_BG,
			_with.bind(id, func(who: Fighter) -> void: match_.referee.set_donkey(who, on)))
	if id == 1:
		return
	_add_button(row, "At", UiStyle.CARD_BG, _with.bind(id, func(who: Fighter) -> void: match_.referee.kick(who)))
	if fighter.brain == null:
		_add_button(row, "Yasakla", UiStyle.DANGER, _with.bind(id, func(who: Fighter) -> void: match_.referee.ban(who)))


func _with(id: int, action: Callable) -> void:
	if match_.fighters.has(id):
		action.call(match_.fighters[id])


func _write_line(fighter: Fighter) -> void:
	var line: Label = _lines[fighter.id]
	var parts: PackedStringArray = [fighter.stats.display_name, "%d öldürme" % fighter.kills]
	var ping := match_.referee.ping_of(fighter)
	if fighter.brain != null:
		parts.append("bot")
	elif ping >= 0:
		parts.append("%d ms" % ping)
	var blocked := match_.referee.blocked(fighter)
	if blocked > 0:
		parts.append("%d hileli istek engellendi" % blocked)
	line.text = "  •  ".join(parts)
	line.add_theme_color_override("font_color", UiStyle.CORAL if blocked >= Referee.STRIKES else UiStyle.TEXT_MUTED)


func _write_auto() -> void:
	_auto.text = "Skill spamlayan kendiliğinden eşek olur: %s" % ("AÇIK" if _auto.button_pressed else "KAPALI")
