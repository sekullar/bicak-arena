extends Control
## Main menu: a few big words beside the chosen character. Characters, the match and joining have their own pages,
## all in front of the same stage.

signal host_requested(player_name: String, character: int, map: int)
signal join_requested(player_name: String, character: int, address: String)
signal practice_requested(player_name: String, character: int, map: int)
signal quit_requested
signal settings_requested

const MAX_NAME_LENGTH := 16
const SETTINGS_PATH := "user://oyuncu.cfg"
const GLIDE_SECONDS := 0.2
enum Page { HOME, CHARACTERS, MATCH, JOIN }
## Where the character stands on each page, as a share of the width.
const PLACES: Array[float] = [MenuSheet.HOME, 0.45, 0.85, 0.85]

## Combo rules for a game started here.
var combos_on := true
const MOST_BOTS := 8
const USUAL_BOTS := 3

var _built := false
var _page := Page.HOME
var _pages: Array[Control] = []
var _busy := false
var _selected_character := 0
var _selected_map := 0
var _hosting := false

var _stage := MenuStage.new()
var _screen := CharacterScreen.new()
var _back := Button.new()
var _name_box: Control
var _name_input := LineEdit.new()

var _home_words: Array[Button] = []
var _join_word: Button

var _match_title := Label.new()
var _map_cards: Array[PictureTile] = []
var _mode := Match.Mode.FREE
var _mode_buttons: Array[Button] = []
var _mode_note := Label.new()
var _kills_rule: Control
var _kills_box: SpinBox
var _minutes_box: SpinBox
var _combo_button := Button.new()
var _parry_button := Button.new()
## Parrying is still on trial: on in practice, off among friends unless the host wants it.
var _parry_wanted := {false: true, true: false}
var _bots_box: SpinBox
var _fill_button := Button.new()
var _level_buttons: Array[Button] = []
var _bot_level := BotBrain.Level.NORMAL
var _start := Button.new()

var _address_input := LineEdit.new()
var _join_btn := Button.new()
var _lan_list := VBoxContainer.new()

var _message_panel := PanelContainer.new()
var _message_label := Label.new()


func _ready() -> void:
	_ensure_built()
	visibility_changed.connect(_on_seen)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.clicked.connect(func() -> void:
		if _page == Page.HOME and not _busy:
			open_page(Page.CHARACTERS))
	add_child(_stage)
	_screen.picked.connect(_select_character.bind(true))
	_screen.play_wanted.connect(play)
	_screen.closed.connect(go_back)
	for page: Control in [_build_home(), _screen, _build_match(), _build_join()]:
		page.offset_transform_enabled = true
		add_child(page)
		_pages.append(page)
	_build_name()
	_back.name = "Back"
	_back.text = "‹  Geri"
	_back.set_position(Vector2(48.0, 26.0))
	UiStyle.apply_word_theme(_back, 26)
	_back.pressed.connect(go_back)
	add_child(_back)
	_build_message()
	set_lan_games([])
	_select_map(int(_saved("harita", 0)))
	_selected_character = clampi(int(_saved("karakter", 0)), 0, Match.CHARACTERS.size() - 1)
	_screen.show_character(_selected_character)
	open_page(Page.HOME)
	# The figure comes with the next picture: it takes as long as everything else here together.
	add_to_group(Passage.BUSY)


func _process(_delta: float) -> void:
	set_process(false)
	remove_from_group(Passage.BUSY)
	if _stage.model == null:
		_stage.show_character(_selected_character)


#region Pages

func open_page(page: Page) -> void:
	_page = page
	for index in _pages.size():
		_pages[index].visible = index == page
	_back.visible = page != Page.HOME
	_name_box.visible = page == Page.HOME
	_stage.move_to(PLACES[page], 0.34 if page == Page.CHARACTERS else 0.0)
	var shown := _pages[page]
	shown.modulate.a = 0.0
	shown.offset_transform_position = Vector2(-36.0, 0.0)
	var glide := create_tween().set_parallel()
	glide.tween_property(shown, "modulate:a", 1.0, GLIDE_SECONDS)
	glide.tween_property(shown, "offset_transform_position", Vector2.ZERO, GLIDE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not is_visible_in_tree():
		return
	match page:
		Page.HOME:
			_home_words[0].grab_focus(true)
		Page.CHARACTERS:
			_screen.tiles[_selected_character].grab_focus(true)
		Page.MATCH:
			_start.grab_focus(true)
		Page.JOIN:
			_address_input.grab_focus(true)


func go_back() -> void:
	if not _busy:
		open_page(Page.HOME)


func _open_match(hosting: bool) -> void:
	_hosting = hosting
	_match_title.text = "OYUN KUR" if hosting else "ANTRENMAN"
	_start.text = "Oyunu başlat" if hosting else "Antrenmana gir"
	_show_bot_rules()
	_show_parry()
	open_page(Page.MATCH)


func _new_column(width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = 64.0
	column.offset_right = 64.0 + width
	column.offset_top = 84.0
	column.offset_bottom = -44.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return column


func _new_page(column: Control) -> Control:
	var page := Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(column)
	return page


func _build_home() -> Control:
	var column := _new_column(420.0)
	column.offset_top = 40.0
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	var title := Label.new()
	title.text = "BIÇAK\nARENA"
	UiStyle.style_headline(title, 112)
	title.add_theme_constant_override("line_spacing", -34)
	column.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size.y = 26.0
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	_add_word(column, "Antrenman", _open_match.bind(false))
	_add_word(column, "Oyun kur", _open_match.bind(true))
	_join_word = _add_word(column, "Oyuna katıl", open_page.bind(Page.JOIN))
	_add_word(column, "Karakterler", open_page.bind(Page.CHARACTERS))
	_add_word(column, "Karanlık Mühür (beta)", Passage.to.bind(Passage.HORROR))
	_add_word(column, "Ayarlar", settings_requested.emit, 26)
	_add_word(column, "Çıkış", quit_requested.emit, 26)
	var page := _new_page(column)
	# Their licence asks for the names of the makers.
	var makers := Label.new()
	makers.text = "Yetenek simgeleri: Lorc, Delapouite, DarkZaitzev  •  game-icons.net  •  CC BY 3.0"
	makers.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	makers.offset_top = -26.0
	makers.offset_right = -10.0
	makers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyle.style_label(makers, 11, Color(UiStyle.TEXT_MUTED, 0.6), 0)
	page.add_child(makers)
	return page


func _add_word(column: Control, text: String, action: Callable, font_size := 38) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.custom_minimum_size.x = 270.0
	UiStyle.apply_word_theme(button, font_size)
	button.pressed.connect(action)
	column.add_child(button)
	_home_words.append(button)
	return button


func _build_match() -> Control:
	var column := _new_column(720.0)
	column.add_theme_constant_override("separation", 14)
	UiStyle.style_headline(_match_title, 58)
	column.add_child(_match_title)
	var grid := GridContainer.new()
	grid.name = "Maps"
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", -20)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for index in MapList.MAPS.size():
		var entry := MapList.MAPS[index]
		var card := PictureTile.new()
		card.name = "MapCard%d" % index
		card.title = entry.name
		card.note = entry.description
		card.picture = load(entry.preview)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.pressed.connect(_on_map_card_pressed.bind(index))
		grid.add_child(card)
		_map_cards.append(card)
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 6)
	column.add_child(modes)
	for text: String in ["Klasik", "Silah yarışı"]:
		var button := Button.new()
		button.text = text
		button.toggle_mode = true
		UiStyle.apply_choice_theme(button)
		button.pressed.connect(_select_mode.bind(_mode_buttons.size(), true))
		modes.add_child(button)
		_mode_buttons.append(button)
	UiStyle.style_label(_mode_note, 15, UiStyle.TEXT_MUTED, 3)
	modes.add_child(_mode_note)
	var rules := HBoxContainer.new()
	rules.add_theme_constant_override("separation", 12)
	column.add_child(rules)
	_kills_rule = HBoxContainer.new()
	_kills_rule.add_theme_constant_override("separation", 12)
	rules.add_child(_kills_rule)
	_kills_box = _add_rule_box(_kills_rule, "Kazanmak için", "öldürme", 1, 100, "oldurme", 10)
	_minutes_box = _add_rule_box(rules, "Süre", "dk", 1, 60, "dakika", 8)
	_combo_button.name = "ComboToggle"
	_combo_button.toggle_mode = true
	_combo_button.button_pressed = combos_on
	_combo_button.tooltip_text = "Karakterlerin vuruş ve yetenek kombolarını açar veya kapatır"
	UiStyle.apply_choice_theme(_combo_button)
	_combo_button.toggled.connect(func(on: bool) -> void:
		combos_on = on
		_show_combos())
	rules.add_child(_combo_button)
	_show_combos()
	column.add_child(_build_bot_rules())
	_select_mode(int(_saved("mod", Match.Mode.FREE)), false)
	_start.name = "StartButton"
	_start.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_start.custom_minimum_size.x = 320.0
	UiStyle.apply_go_theme(_start, 32)
	_start.pressed.connect(_on_start_pressed)
	column.add_child(_start)
	return _new_page(column)


func mode() -> Match.Mode:
	return _mode


func _select_mode(mode_: int, by_hand: bool) -> void:
	_mode = clampi(mode_, 0, _mode_buttons.size() - 1) as Match.Mode
	for index in _mode_buttons.size():
		_mode_buttons[index].set_pressed_no_signal(index == _mode)
	_mode_note.text = "  Her öldürmede sıradaki karaktere geçersin, dokuzunu bitiren kazanır" if _mode == Match.Mode.RACE \
			else "  Herkes kendi karakteriyle, sayıya ilk ulaşan kazanır"
	# The number of characters is the goal of the race.
	_kills_rule.visible = _mode != Match.Mode.RACE
	if by_hand:
		_save("mod", _mode)


## The settings lie over the menu: its words must neither shine through nor take the keys.
func cover(on: bool) -> void:
	if on:
		_pages[_page].hide()
		_name_box.hide()
	else:
		open_page(_page)


## How many bots join, and how well they play. Among friends they only fill up the game, when the host wants that.
func _build_bot_rules() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_fill_button.name = "FillToggle"
	_fill_button.text = "Botlarla doldur"
	_fill_button.toggle_mode = true
	_fill_button.tooltip_text = "Boş yerlere bot girer, arkadaşların geldikçe çıkarlar"
	UiStyle.apply_choice_theme(_fill_button)
	_fill_button.button_pressed = bool(_saved("botla_doldur", false))
	_fill_button.toggled.connect(func(on: bool) -> void:
		_save("botla_doldur", on)
		_show_bot_rules())
	row.add_child(_fill_button)
	_bots_box = _add_rule_box(row, "Bot", "tane", 0, MOST_BOTS, "bot", USUAL_BOTS)
	for text in BotBrain.LEVEL_NAMES:
		var button := Button.new()
		button.text = text
		button.toggle_mode = true
		UiStyle.apply_choice_theme(button)
		button.pressed.connect(_select_bot_level.bind(_level_buttons.size(), true))
		row.add_child(button)
		_level_buttons.append(button)
	_select_bot_level(int(_saved("bot_seviye", BotBrain.Level.NORMAL)), false)
	_parry_button.name = "ParryToggle"
	_parry_button.toggle_mode = true
	_parry_button.tooltip_text = "F ya da yan fare tuşu: tam zamanında basan, önden gelen bıçağı geri çevirir"
	UiStyle.apply_choice_theme(_parry_button)
	_parry_button.toggled.connect(func(on: bool) -> void:
		_parry_wanted[_hosting] = on
		_show_parry())
	var gap := Control.new()
	gap.custom_minimum_size.x = 14.0
	row.add_child(gap)
	row.add_child(_parry_button)
	_show_parry()
	return row


func _select_bot_level(level: int, by_hand: bool) -> void:
	_bot_level = clampi(level, 0, _level_buttons.size() - 1) as BotBrain.Level
	for index in _level_buttons.size():
		_level_buttons[index].set_pressed_no_signal(index == _bot_level)
	if by_hand:
		_save("bot_seviye", _bot_level)


func _show_bot_rules() -> void:
	_fill_button.visible = _hosting
	var used := not _hosting or _fill_button.button_pressed
	_bots_box.editable = used
	_bots_box.modulate.a = 1.0 if used else 0.4
	for button in _level_buttons:
		button.disabled = not used
		button.modulate.a = 1.0 if used else 0.4


func bot_level() -> BotBrain.Level:
	return _bot_level


## Bots for a practice, or to fill a game among friends with.
func bots(hosting: bool) -> int:
	return int(_bots_box.value) if not hosting or _fill_button.button_pressed else 0


func _show_combos() -> void:
	_combo_button.text = "Kombolar açık" if combos_on else "Kombolar kapalı"


func _show_parry() -> void:
	_parry_button.set_pressed_no_signal(parry_on(_hosting))
	_parry_button.text = "Savuşturma açık" if parry_on(_hosting) else "Savuşturma kapalı"


func parry_on(hosting: bool) -> bool:
	return _parry_wanted[hosting]


## Number of the match rules, changed with the arrows, the wheel or by typing.
func _add_rule_box(row: Container, title: String, unit: String, lowest: int, highest: int, key: String, normal: int) -> SpinBox:
	var label := Label.new()
	label.text = title
	UiStyle.style_label(label, 17, UiStyle.TEXT_WHITE, 3)
	row.add_child(label)
	var box := SpinBox.new()
	box.name = "Rule_" + key
	box.min_value = lowest
	box.max_value = highest
	box.rounded = true
	box.suffix = unit
	box.value = clampi(int(_saved(key, normal)), lowest, highest)
	box.value_changed.connect(func(value: float) -> void: _save(key, int(value)))
	_style_line_edit(box.get_line_edit(), 17)
	box.get_line_edit().custom_minimum_size.x = 116.0
	row.add_child(box)
	return box


func _build_join() -> Control:
	var column := _new_column(560.0)
	column.add_theme_constant_override("separation", 12)
	# Messages about the connection appear below.
	column.offset_bottom = -112.0
	var title := Label.new()
	title.text = "OYUNA KATIL"
	UiStyle.style_headline(title, 58)
	column.add_child(title)
	column.add_child(_caption("Aynı ağdaki oyunlar"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	_lan_list.name = "LanGames"
	_lan_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_lan_list)
	column.add_child(_caption("Adresle katıl"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_address_input.name = "AddressInput"
	_address_input.text = str(_saved("adres", "127.0.0.1"))
	_address_input.placeholder_text = "127.0.0.1"
	_address_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_line_edit(_address_input, 24)
	_address_input.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	row.add_child(_address_input)
	_join_btn.name = "JoinButton"
	_join_btn.text = "Katıl"
	UiStyle.apply_go_theme(_join_btn, 28)
	_join_btn.pressed.connect(_on_join_pressed)
	row.add_child(_join_btn)
	var note := _caption("Haritayı ve kuralları oyunu kuran belirler.")
	UiStyle.style_label(note, 15, UiStyle.TEXT_MUTED, 3)
	column.add_child(note)
	return _new_page(column)


func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	UiStyle.style_label(label, 19, UiStyle.TEXT_WHITE, 3)
	return label


func _build_name() -> void:
	var row := HBoxContainer.new()
	row.name = "PlayerName"
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	row.offset_left = -330.0
	row.offset_right = -48.0
	row.offset_top = 28.0
	row.add_theme_constant_override("separation", 10)
	var label := _caption("Adın")
	row.add_child(label)
	_name_input.name = "PlayerNameInput"
	_name_input.max_length = MAX_NAME_LENGTH
	_name_input.text = str(_saved("ad", "Oyuncu")).strip_escapes().left(MAX_NAME_LENGTH)
	_name_input.placeholder_text = "En fazla 16 harf"
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_line_edit(_name_input, 21)
	_name_input.text_changed.connect(func(_text: String) -> void: show_message("", false))
	row.add_child(_name_input)
	add_child(row)
	_name_box = row


func _build_message() -> void:
	var line := CenterContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top = -96.0
	line.offset_bottom = -30.0
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	_message_panel.hide()
	_message_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_message_panel)
	UiStyle.style_label(_message_label, 19, UiStyle.TEXT_WHITE, 3)
	_message_panel.add_child(_message_label)


func _style_line_edit(edit: LineEdit, font_size: int) -> void:
	var states := {"normal": Color(1.0, 1.0, 1.0, 0.3), "focus": UiStyle.TEXT_WHITE, "read_only": Color(1.0, 1.0, 1.0, 0.12)}
	for state: String in states:
		var strip := UiStyle.make_strip(Color(0.02, 0.022, 0.03, 0.7), Color.TRANSPARENT, 14, 4)
		strip.border_color = states[state]
		strip.border_width_bottom = 2
		edit.add_theme_stylebox_override(state, strip)
	edit.add_theme_font_size_override("font_size", font_size)
	edit.add_theme_color_override("font_color", UiStyle.TEXT_WHITE)
	edit.add_theme_color_override("font_placeholder_color", UiStyle.TEXT_MUTED)
	edit.add_theme_color_override("caret_color", UiStyle.TEXT_WHITE)

#endregion


## During a match the figure must neither move nor be drawn.
func _on_seen() -> void:
	var seen := is_visible_in_tree()
	process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	_stage.set_drawn(seen)
	if seen:
		open_page(_page)


## An empty text takes the message away.
func show_message(text: String, is_error: bool) -> void:
	_ensure_built()
	_message_label.text = text
	_message_panel.visible = not text.strip_edges().is_empty()
	_message_panel.add_theme_stylebox_override("panel", UiStyle.make_strip(
			Color(UiStyle.DANGER.darkened(0.45), 0.95) if is_error else Color(0.12, 0.13, 0.17, 0.95),
			UiStyle.DANGER if is_error else UiStyle.TEXT_WHITE, 22, 8))


func set_busy(on: bool) -> void:
	_ensure_built()
	_busy = on
	for button: Button in find_children("*", "Button", true, false):
		button.disabled = on or button.get_meta("unusable", false)
	for edit: LineEdit in [_name_input, _address_input]:
		edit.editable = not on
	for box: SpinBox in [_kills_box, _minutes_box]:
		box.editable = not on


## Shows the games of LanDiscovery; a click joins.
func set_lan_games(games: Array[Dictionary]) -> void:
	_ensure_built()
	_join_word.text = "Oyuna katıl" if games.is_empty() else "Oyuna katıl  •  %d" % games.size()
	for row in _lan_list.get_children():
		_lan_list.remove_child(row)
		row.queue_free()
	if games.is_empty():
		var hint := Label.new()
		hint.text = "Aranıyor... Aynı Wi-Fi'daki arkadaşın oyunu başlatınca burada çıkar."
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiStyle.style_label(hint, 17, UiStyle.TEXT_MUTED, 3)
		_lan_list.add_child(hint)
		return
	for game in games:
		var row := Button.new()
		var note: String = "%d/%d" % [game.players, game.max]
		if not game.same_version:
			note = "farklı sürüm"
		elif game.players >= game.max:
			note = "dolu"
		if game.get("mode", 0) == Match.Mode.RACE:
			note = "silah yarışı  •  " + note
		row.text = "%s  •  %s  •  %s" % [game.name, MapList.MAPS[game.map].name, note]
		row.clip_text = true
		row.set_meta("unusable", not game.same_version or game.players >= game.max)
		row.disabled = _busy or row.get_meta("unusable")
		UiStyle.apply_word_theme(row, 24)
		row.add_theme_stylebox_override("normal", UiStyle.make_strip(Color(0.02, 0.022, 0.03, 0.6), Color.TRANSPARENT, 16, 5))
		row.pressed.connect(_on_lan_game_pressed.bind(game.address))
		_lan_list.add_child(row)


func _on_lan_game_pressed(address: String) -> void:
	_address_input.text = address
	_on_join_pressed()


func kills_to_win() -> int:
	return _number_in(_kills_box)


func match_minutes() -> int:
	return _number_in(_minutes_box)


## Also what is still being typed. The letters of a hidden box are old and must not count.
func _number_in(box: SpinBox) -> int:
	if box.get_line_edit().has_focus():
		box.apply()
	return int(box.value)


func _select_character(character: int, by_hand: bool) -> void:
	_selected_character = clampi(character, 0, Match.CHARACTERS.size() - 1)
	_stage.show_character(_selected_character)
	if by_hand:
		_save("karakter", _selected_character)
		_stage.model.play_attack(false)
	else:
		_screen.show_character(_selected_character)


## The figure shows the move of an ability.
func play(slot: int) -> void:
	var gesture: Array = Abilities.GESTURES.get(Abilities.LOADOUT[_selected_character][slot], [&"cast", 0.5])
	# Without the pause that waits for the key to be released.
	_stage.model.play_gesture(gesture[0], gesture[1])


func _select_map(map: int) -> void:
	_selected_map = clampi(map, 0, MapList.MAPS.size() - 1)
	for index in _map_cards.size():
		_map_cards[index].chosen = index == _selected_map


func _on_map_card_pressed(map: int) -> void:
	_select_map(map)
	_save("harita", map)


func _validated_player_name() -> String:
	var cleaned := _name_input.text.strip_edges().left(MAX_NAME_LENGTH)
	if cleaned.is_empty():
		show_message("Önce bir oyuncu adı yaz.", true)
		open_page(Page.HOME)
		_name_input.grab_focus()
		return ""
	_save("ad", cleaned)
	return cleaned


func _saved(key: String, normal: Variant) -> Variant:
	var file := ConfigFile.new()
	if _is_automated() or file.load(SETTINGS_PATH) != OK:
		return normal
	return file.get_value("oyuncu", key, normal)


func _save(key: String, value: Variant) -> void:
	if _is_automated():
		return
	var file := ConfigFile.new()
	file.load(SETTINGS_PATH)
	file.set_value("oyuncu", key, value)
	file.save(SETTINGS_PATH)


## Tests press the same buttons and must not change the player's name.
func _is_automated() -> bool:
	return DisplayServer.get_name() == "headless"


func _on_start_pressed() -> void:
	var player_name := _validated_player_name()
	if _busy or player_name.is_empty():
		return
	(host_requested if _hosting else practice_requested).emit(player_name, _selected_character, _selected_map)


func _on_join_pressed() -> void:
	var player_name := _validated_player_name()
	if _busy or player_name.is_empty():
		return
	var address := _address_input.text.strip_edges()
	if address.is_empty():
		show_message("Önce bir adres yaz.", true)
		_address_input.grab_focus()
		return
	_save("adres", address)
	join_requested.emit(player_name, _selected_character, address)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and _page != Page.HOME and event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()
