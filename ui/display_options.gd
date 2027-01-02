class_name DisplayOptions
extends VBoxContainer
## Settings of the picture as rows of choices, used by the menu and by the pause.

const WIDTH := 560.0

var _rows: Array[Dictionary] = []


func _ready() -> void:
	custom_minimum_size.x = WIDTH
	add_theme_constant_override("separation", 14)
	_add("Kalite", "Orta: aynı görünüm, daha hafif. Düşük: çizgi film modelleri, en hızlısı.", ["Düşük", "Orta", "Yüksek"],
			[Graphics.LOW, Graphics.MEDIUM, Graphics.HIGH], func() -> float: return Graphics.level,
			func(value: float) -> void: Graphics.set_level(int(value)),
			func(value: float) -> bool: return Graphics.is_slow(int(value)))
	var names: Array[String] = []
	for share in DisplaySettings.SCALES:
		names.append("Oto" if share <= 0.0 else "%%%d" % roundi(share * 100.0))
	_add("Çözünürlük", "Yalnızca 3B görüntüyü küçültür, yazılar net kalır. Düşük değer daha çok FPS verir.", names,
			DisplaySettings.SCALES, func() -> float: return Graphics.display.scale_wanted,
			func(value: float) -> void: Graphics.display.scale_wanted = value)
	_add("FPS sınırı", "Pili ve ısıyı korur.", ["Yok", "60", "120", "144", "240"], DisplaySettings.LIMITS,
			func() -> float: return Graphics.display.limit, func(value: float) -> void: Graphics.display.limit = int(value))
	_add("VSync", "Açık: görüntü yırtılmaz. Oyun 30 FPS'e kilitleniyorsa kapatmayı dene.", ["Kapalı", "Açık"], [0, 1],
			func() -> float: return float(Graphics.display.vsync), func(value: float) -> void: Graphics.display.vsync = value > 0.5)
	_add("FPS göstergesi", "FPS'i ve oyunu neyin yavaşlattığını gösterir. Kısayol: F10", ["Kapalı", "Açık"], [0, 1],
			func() -> float: return float(Graphics.display.measuring), func(value: float) -> void: Graphics.display.measuring = value > 0.5)
	_add_report()
	refresh()


## `is_slow` tells whether a choice would hold up the picture: then it is made behind the loading picture.
func _add(title: String, hint: String, names: Array, values: Array, read: Callable, write: Callable, is_slow := Callable()) -> void:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 2)
	add_child(block)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 3)
	block.add_child(line)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.style_label(label, 18, UiStyle.TEXT_WHITE, 3)
	line.add_child(label)
	var buttons: Array[Button] = []
	for i in values.size():
		var button := Button.new()
		button.text = names[i]
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(50.0, 32.0)
		UiStyle.apply_choice_theme(button)
		var choose := func() -> void:
			write.call(float(values[i]))
			Graphics.display.apply()
			Graphics.save()
			refresh()
		button.pressed.connect(func() -> void:
			if is_slow.is_valid() and is_slow.call(float(values[i])):
				Passage.over("GRAFİK\nAYARI", false, [choose])
			else:
				choose.call())
		line.add_child(button)
		buttons.append(button)
	var note := Label.new()
	note.text = hint
	UiStyle.style_label(note, 13, UiStyle.TEXT_MUTED, 2)
	block.add_child(note)
	_rows.append({"buttons": buttons, "values": values, "read": read})


func _add_report() -> void:
	var button := Button.new()
	button.text = "Performans raporunu kopyala"
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiStyle.apply_button_theme(button, UiStyle.CARD_BG, 17)
	add_child(button)
	var hint := Label.new()
	hint.text = "Oyun kasıyorsa: biraz oyna, buna bas, mesaja yapıştırıp gönder. Oyuncu adı ve IP içermez."
	UiStyle.style_label(hint, 13, UiStyle.TEXT_MUTED, 2)
	add_child(hint)
	button.pressed.connect(func() -> void:
		var text: String = Graphics.performance.report()
		DisplayServer.clipboard_set(text)
		# Some systems end their lines differently.
		var arrived := DisplayServer.clipboard_get().replace("\r", "") == text
		button.text = "Kopyalandı, şimdi yapıştır" if arrived else "Kopyalanamadı, tekrar dene"
		await get_tree().create_timer(3.0).timeout
		button.text = "Performans raporunu kopyala")


func refresh() -> void:
	for row in _rows:
		var now: float = row.read.call()
		for i: int in row.values.size():
			row.buttons[i].set_pressed_no_signal(is_equal_approx(float(row.values[i]), now))
