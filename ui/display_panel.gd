class_name DisplayPanel
extends CanvasLayer
## Settings of the picture, opened by the graphics button in the menu and in the pause.

static var _open: DisplayPanel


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
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var title := Label.new()
	title.text = "GÖRÜNTÜ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_headline(title, 32)
	box.add_child(title)
	box.add_child(DisplayOptions.new())
	var close := Button.new()
	close.text = "Tamam"
	close.custom_minimum_size.y = 44.0
	UiStyle.apply_button_theme(close, UiStyle.DANGER.darkened(0.12), 18)
	close.pressed.connect(queue_free)
	box.add_child(close)
	close.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
