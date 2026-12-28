class_name HorrorUI
extends CanvasLayer
## Every screen of the horror mode: entry menu, lobby, role wheel, the little there is on screen
## while hunting, and the result.

signal host_pressed(player_name: String)
signal solo_pressed(player_name: String)
signal join_pressed(player_name: String, address: String)
signal start_pressed(wolves: int)
signal back_pressed
signal lobby_pressed

const SPIN_SECONDS := 4.5
const ROLE_NAMES := ["KAÇAN", "KÖR KURT"]
const ROLE_HINTS := [
	"Mühürleri bıçakla kır, kapıdan çık.\nWASD yürü  •  Shift koş (duyulursun)  •  Ctrl eğil (sessiz)\nSol tık bıçak  •  E arkadaşını kaldır  •  Q adrenalin  •  F fener",
	"Neredeyse körsün: sesleri ve kokuyu takip et.\nWASD yürü  •  Shift koş\nSol tık atıl (hırıltıdan sonra sıçrarsın)",
]

var hud: Control

var _menu: Control
var _lobby: Control
var _result: Control
var _message: Label
var _name: LineEdit
var _address: LineEdit
var _games: VBoxContainer
var _players: Label
var _wolves: SpinBox
var _start: Button
var _address_note: Label


func _ready() -> void:
	hud = HorrorHud.new()
	add_child(hud)
	_build_menu()
	_build_lobby()
	_result = _page()
	show_only(_menu)


func show_menu(message := "") -> void:
	show_only(_menu)
	_message.text = message


func show_lobby(names: Array, is_host: bool, wolves: int, address: String) -> void:
	show_only(_lobby)
	_players.text = "\n".join(names)
	_wolves.visible = is_host
	(_wolves.get_meta("caption") as Label).visible = is_host
	_wolves.min_value = 0 if names.size() == 1 else 1
	_wolves.max_value = maxi(names.size() - 1, 1)
	_wolves.value = wolves
	_start.visible = is_host
	_start.text = "Tek başına dene" if names.size() == 1 else "Avı başlat"
	_address_note.text = "Aynı ağdakiler oyunu listede görür. Adresin: %s" % address if is_host \
			else "Oyunu kuranın başlatması bekleniyor..."


func show_game() -> void:
	show_only(hud)


func show_result(survivors_won: bool, out: int, total: int, reveal: Array, is_host: bool) -> void:
	for child in _result.get_child(0).get_children():
		child.queue_free()
	var column: VBoxContainer = _result.get_child(0)
	_headline(column, "KAÇANLAR KAZANDI" if survivors_won else "CANAVARLAR KAZANDI", 72)
	_text(column, "%d / %d kaçan kapıdan çıktı" % [out, total], 22)
	_text(column, "\n".join(reveal), 24)
	if is_host:
		_button(column, "Lobiye dön", lobby_pressed.emit)
	_button(column, "Ana menü", back_pressed.emit)
	show_only(_result)


func set_games(games: Array) -> void:
	for child in _games.get_children():
		child.queue_free()
	for game: Dictionary in games:
		var button := _button(_games, "%s  (%d kişi)" % [game.name, game.players], func() -> void:
			join_pressed.emit(player_name(), game.address))
		button.add_theme_font_size_override("font_size", 20)


func player_name() -> String:
	var clean := Match.clean_name(_name.text)
	return clean if not clean.is_empty() else "Oyuncu"


func show_only(screen: Control) -> void:
	for other: Control in [_menu, _lobby, _result, hud]:
		if other != null:
			other.visible = other == screen


func _build_menu() -> void:
	_menu = _page()
	var column: VBoxContainer = _menu.get_child(0)
	_headline(column, "KARANLIK MÜHÜR (BETA)", 76)
	_text(column, "Deneme sürümü: Kör Kurt", 20)
	var saved := ConfigFile.new()
	saved.load("user://oyuncu.cfg")
	_name = _edit(column, "Adın", str(saved.get_value("oyuncu", "ad", "")))
	_button(column, "Oyun kur", func() -> void: host_pressed.emit(player_name()))
	_button(column, "Tek başına dene", func() -> void: solo_pressed.emit(player_name()))
	_games = VBoxContainer.new()
	column.add_child(_games)
	_address = _edit(column, "ya da kuranın adresi", "")
	_button(column, "Adrese katıl", func() -> void: join_pressed.emit(player_name(), _address.text.strip_edges()))
	_button(column, "Bıçak Arena'ya dön", back_pressed.emit)
	_message = _text(column, "", 18)


func _build_lobby() -> void:
	_lobby = _page()
	var column: VBoxContainer = _lobby.get_child(0)
	_headline(column, "LOBİ", 64)
	_players = _text(column, "", 26)
	var caption := _text(column, "Kaç canavar olsun?", 20)
	_wolves = SpinBox.new()
	_wolves.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wolves.set_meta("caption", caption)
	column.add_child(_wolves)
	_start = _button(column, "Avı başlat", func() -> void: start_pressed.emit(int(_wolves.value)))
	_address_note = _text(column, "", 18)
	_button(column, "Ayrıl", back_pressed.emit)


func _page() -> Control:
	var page := ColorRect.new()
	page.color = Color(0.008, 0.008, 0.012)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	page.add_child(column)
	return page


func _headline(column: Control, text: String, size: int) -> Label:
	var label := _text(column, text, size)
	UiStyle.style_headline(label, size, Color(0.75, 0.08, 0.1))
	return label


func _text(column: Control, text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	column.add_child(label)
	return label


func _button(column: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size.x = 320.0
	UiStyle.apply_button_theme(button, Color(0.16, 0.05, 0.06), 24)
	button.pressed.connect(action)
	column.add_child(button)
	return button


func _edit(column: Control, hint: String, text: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.text = text
	edit.max_length = 16
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	edit.custom_minimum_size.x = 320.0
	column.add_child(edit)
	return edit
