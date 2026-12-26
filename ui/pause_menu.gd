class_name PauseMenu
extends Control
## The page behind Esc: a column of big words on the left, the chosen settings beside it. The match goes on behind
## the blurred picture.

signal resumed
signal left

const OPEN_SECONDS := 0.2
const PAGES: Array[String] = ["Ses", "Görüntü", "Kontroller"]

## Sliders by name: Shake, Voice, Announcer, Music, Sensitivity.
var sliders: Dictionary[String, HSlider] = {}
var sensitivity_number := SpinBox.new()
var _values: Dictionary[String, Label] = {}
var _blur := ColorRect.new()
var _column := VBoxContainer.new()
var _place := Label.new()
var _status := Label.new()
var _address := Label.new()
var _resume: Button
var _page_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _holder := MarginContainer.new()
var _opening: Tween


func _init() -> void:
	name = "Pause"
	hide()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material_ := ShaderMaterial.new()
	material_.shader = preload("res://ui/blur.gdshader")
	_blur.material = material_
	_blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_blur)

	_column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_column.offset_left = 84.0
	_column.offset_right = 424.0
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.add_theme_constant_override("separation", 2)
	add_child(_column)
	UiStyle.style_label(_place, 20, UiStyle.TEXT_WHITE, 3)
	_column.add_child(_place)
	UiStyle.style_label(_status, 16, UiStyle.TEXT_MUTED, 3)
	_column.add_child(_status)
	_column.add_child(_gap(18.0))
	_resume = _add_word("Devam", resumed.emit)
	for i in PAGES.size():
		var button := _add_word(PAGES[i], show_page.bind(i))
		button.toggle_mode = true
		_page_buttons.append(button)
	_column.add_child(_gap(10.0))
	_add_word("Menüye dön", left.emit, 25)
	_column.add_child(_gap(14.0))
	UiStyle.style_label(_address, 14, UiStyle.TEXT_MUTED, 3)
	_column.add_child(_address)

	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_holder.offset_left = 500.0
	_holder.offset_right = -70.0
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	for page: Control in [_build_sound(), _build_picture(), _build_controls()]:
		page.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		page.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		page.offset_transform_enabled = true
		_holder.add_child(page)
		_pages.append(page)
	show_page(0)


func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	return gap


func _add_word(text: String, action: Callable, font_size := 38) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.custom_minimum_size.x = 250.0
	button.add_theme_font_override("font", UiStyle.HEAVY_FONT)
	button.add_theme_font_size_override("font_size", font_size)
	var empty := UiStyle.make_strip(Color.TRANSPARENT, Color.TRANSPARENT, 16, 3)
	var lit := UiStyle.make_strip(Color(1.0, 1.0, 1.0, 0.10), UiStyle.TEXT_WHITE, 16, 3)
	var chosen := UiStyle.make_strip(Color(UiStyle.DANGER, 0.82), Color.TRANSPARENT, 16, 3)
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", lit)
	button.add_theme_stylebox_override("focus", lit)
	button.add_theme_stylebox_override("pressed", chosen)
	button.add_theme_stylebox_override("hover_pressed", chosen)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, UiStyle.TEXT_WHITE)
	button.pressed.connect(action)
	_column.add_child(button)
	return button


#region Pages

func _new_page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.custom_minimum_size.x = DisplayOptions.WIDTH
	page.add_theme_constant_override("separation", 20)
	return page


func _build_sound() -> Control:
	var page := _new_page()
	_add_slider(page, "Announcer", "Anons", 1.5, 0.1)
	_add_slider(page, "Voice", "Laflar", 1.0, 0.1)
	_add_slider(page, "Music", "Müzik", 1.0, 0.1)
	var own := Button.new()
	own.text = "Kendi müziğini ekle"
	own.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiStyle.apply_button_theme(own, UiStyle.CARD_BG, 17)
	own.pressed.connect(OwnAudio.open_folder)
	page.add_child(own)
	return page


func _build_picture() -> Control:
	return DisplayOptions.new()


func _build_controls() -> Control:
	var page := _new_page()
	var slider := _add_slider(page, "Sensitivity", "Fare hassasiyeti", LocalPlayer.SENSITIVITY_RANGE.y, 0.01)
	slider.min_value = LocalPlayer.SENSITIVITY_RANGE.x
	# Fine steps where most people play.
	slider.exp_edit = true
	sensitivity_number.tooltip_text = "Sayıyı elle de yazabilirsin. Normal hız 1."
	_values["Sensitivity"].add_sibling(sensitivity_number)
	_values["Sensitivity"].hide()
	slider.share(sensitivity_number)
	_add_slider(page, "Shake", "Sarsıntı", 1.5, 0.1)
	var note := Label.new()
	note.text = "Sarsıntı hem kamerayı hem de ekrandaki yazıları oynatır.\nYeteneklerin için maçta H'ye basılı tut."
	UiStyle.style_label(note, 14, UiStyle.TEXT_MUTED, 2)
	page.add_child(note)
	return page


func _add_slider(page: Control, key: String, title: String, most: float, step: float) -> HSlider:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 4)
	page.add_child(block)
	var line := HBoxContainer.new()
	block.add_child(line)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.style_label(label, 20, UiStyle.TEXT_WHITE, 3)
	line.add_child(label)
	var value := Label.new()
	UiStyle.style_headline(value, 24, UiStyle.TEXT_WHITE, 3)
	line.add_child(value)
	_values[key] = value
	var slider := HSlider.new()
	slider.max_value = most
	slider.step = step
	slider.custom_minimum_size.y = 26.0
	UiStyle.apply_slider_theme(slider)
	block.add_child(slider)
	sliders[key] = slider
	return slider

#endregion


func show_page(index: int) -> void:
	for i in _pages.size():
		_pages[i].visible = i == index
		_page_buttons[i].set_pressed_no_signal(i == index)
	if visible:
		_glide(_pages[index], Vector2(26.0, 0.0), 0.16)


## Sets a slider without telling anyone, and the number beside it.
func show_share(key: String, value: float) -> void:
	sliders[key].set_value_no_signal(value)
	_values[key].text = "Kapalı" if value < 0.01 else "%%%d" % roundi(value * 100.0)


func text_of(key: String) -> String:
	return _values[key].text


func set_place(place: String, status: String) -> void:
	_place.text = place
	_status.text = status


func set_address(text: String) -> void:
	_address.text = text


func open() -> void:
	if visible:
		return
	show()
	for row in find_children("*", "DisplayOptions", true, false):
		row.refresh()
	_resume.grab_focus(true)
	if _opening != null:
		_opening.kill()
	_opening = create_tween().set_parallel()
	modulate.a = 0.0
	_opening.tween_property(self, "modulate:a", 1.0, OPEN_SECONDS * 0.6)
	_opening.tween_method(func(amount: float) -> void: _blur.material.set_shader_parameter("amount", amount), 0.0, 1.0, OPEN_SECONDS)
	_column.offset_transform_enabled = true
	_glide(_column, Vector2(-50.0, 0.0), OPEN_SECONDS)


func _glide(control: Control, from: Vector2, seconds: float) -> void:
	control.offset_transform_position = from
	create_tween().tween_property(control, "offset_transform_position", Vector2.ZERO, seconds) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
