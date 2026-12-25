class_name DisplayPanel
extends CanvasLayer
## Settings of the picture, opened by the graphics button in the menu and in the pause.

const SCALE_HINT := "Yalnızca 3B görüntüyü küçültür, yazılar net kalır. Düşük değer daha çok FPS verir."

static var _open: DisplayPanel
var _quality: Button
var _scale: Button
var _sync: Button
var _limit: Button
var _measure: Button


static func open(from: Node) -> void:
	if is_instance_valid(_open):
		return
	_open = DisplayPanel.new()
	from.get_tree().root.add_child(_open)


func _ready() -> void:
	layer = 70
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.PANEL_SOLID, UiStyle.INK, 16, 4, 6, 20, 16))
	middle.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 420.0
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "GÖRÜNTÜ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(title, 26, UiStyle.GOLD, 5)
	box.add_child(title)
	_quality = _add(box, "Yüksek: her şey açık. Orta: aynı görünüm, daha hafif. Düşük: çizgi film, en hızlısı.", func() -> void:
		Graphics.set_level((Graphics.level + 1) % 3))
	_scale = _add(box, SCALE_HINT, func() -> void:
		Graphics.display.scale_wanted = _after(DisplaySettings.SCALES, Graphics.display.scale_wanted))
	_sync = _add(box, "Açık: görüntü yırtılmaz. Oyun 30 FPS'e kilitleniyorsa kapatmayı dene.", func() -> void:
		Graphics.display.vsync = not Graphics.display.vsync)
	_limit = _add(box, "Pili ve ısıyı korumak için en yüksek FPS.", func() -> void:
		Graphics.display.limit = roundi(_after(DisplaySettings.LIMITS, Graphics.display.limit)))
	_measure = _add(box, "FPS'i ve oyunu neyin yavaşlattığını gösterir. Kısayol: F10", func() -> void:
		Graphics.display.measuring = not Graphics.display.measuring)
	var close := Button.new()
	close.text = "Tamam"
	close.custom_minimum_size.y = 44.0
	UiStyle.apply_button_theme(close, Color(0.18, 0.72, 0.62), 18)
	close.pressed.connect(queue_free)
	box.add_child(close)
	close.grab_focus.call_deferred()
	_show()


func _add(box: VBoxContainer, hint: String, action: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = 38.0
	UiStyle.apply_button_theme(button, Color(0.26, 0.52, 0.94), 17)
	button.pressed.connect(func() -> void:
		action.call()
		Graphics.display.apply()
		Graphics.save()
		_show())
	box.add_child(button)
	var note := Label.new()
	note.text = hint
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(note, 12, UiStyle.TEXT_MUTED, 2)
	box.add_child(note)
	return button


static func _after(values: Array, now: float) -> float:
	for i in values.size():
		if is_equal_approx(values[i], now):
			return values[(i + 1) % values.size()]
	return values[0]


func _show() -> void:
	var display: DisplaySettings = Graphics.display
	_quality.text = "Kalite: %s" % ["Düşük", "Orta", "Yüksek"][Graphics.level]
	_scale.text = "Çözünürlük: %s" % ("Otomatik" if display.scale_wanted <= 0.0 else "%%%d" % roundi(display.scale_wanted * 100.0))
	_sync.text = "VSync: %s" % ("Açık" if display.vsync else "Kapalı")
	_limit.text = "FPS sınırı: %s" % ("Yok" if display.limit == 0 else str(display.limit))
	_measure.text = "FPS göstergesi: %s" % ("Açık" if display.measuring else "Kapalı")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
