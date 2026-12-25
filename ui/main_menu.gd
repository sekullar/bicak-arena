extends Control
## Cartoon FPS Main Menu with live 3D SubViewport character cards, map picker cards, and full keyboard focus.

signal host_requested(player_name: String, character: int, map: int)
signal join_requested(player_name: String, character: int, address: String)
signal practice_requested(player_name: String, character: int, map: int)
signal quit_requested

const CHARACTER_TRAITS: PackedStringArray = ["hızlı", "ağır", "hilebaz", "ateşli", "karanlık", "vampir", "elektrikli", "samuray", "gölge"]
const MAX_NAME_LENGTH := 16
const SETTINGS_PATH := "user://oyuncu.cfg"


class MenuBackdrop extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Vibrant sky-arena blue base.
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.11, 0.24, 0.48, 1.0))

		# Stylized angled cartoon graphic bands across the backdrop.
		var band_a := PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(w * 0.62, 0.0),
			Vector2(w * 0.42, h),
			Vector2(0.0, h),
		])
		draw_colored_polygon(band_a, Color(0.14, 0.36, 0.64, 1.0))

		var band_b := PackedVector2Array([
			Vector2(w * 0.56, 0.0),
			Vector2(w * 0.66, 0.0),
			Vector2(w * 0.46, h),
			Vector2(w * 0.36, h),
		])
		draw_colored_polygon(band_b, Color(0.16, 0.72, 0.74, 0.28))

		var band_c := PackedVector2Array([
			Vector2(w * 0.86, 0.0),
			Vector2(w, 0.0),
			Vector2(w, h),
			Vector2(w * 0.72, h),
		])
		draw_colored_polygon(band_c, Color(0.95, 0.38, 0.24, 0.22))

		# Crisp bottom horizon accent bar.
		draw_rect(Rect2(0.0, h - 8.0, w, 8.0), UiStyle.GOLD)


var _built := false
var _selected_character := 0
var _selected_map := 0
var _busy := false
## Combo rules for a game started here.
var combos_on := true
var _combo_button: Button
var _kills_box: SpinBox
var _minutes_box: SpinBox

var _char_cards: Array[Button] = []
var _char_badges: Array[Control] = []
var _char_models: Array[CharacterModel] = []
var _char_turntables: Array[Node3D] = []
var _char_viewports: Array[SubViewport] = []
var _char_accents: Array[Color] = []

var _map_cards: Array[Button] = []
var _map_badges: Array[Control] = []
var _map_name_labels: Array[Label] = []

var _lan_list: VBoxContainer
var _lan_games: Array[Dictionary] = []

var _name_input: LineEdit
var _address_input: LineEdit
var _host_btn: Button
var _join_btn: Button
var _practice_btn: Button
var _quit_btn: Button

var _guide_btn: Button
var _content: Control
var _screen := CharacterScreen.new()

var _message_panel: PanelContainer
var _message_label: Label


func _ready() -> void:
	_ensure_built()
	visibility_changed.connect(_on_seen)
	if _host_btn != null:
		_host_btn.grab_focus()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := MenuBackdrop.new()
	bg.name = "Backdrop"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 24)
	outer_margin.add_theme_constant_override("margin_right", 24)
	outer_margin.add_theme_constant_override("margin_top", 12)
	outer_margin.add_theme_constant_override("margin_bottom", 16)
	add_child(outer_margin)
	_content = outer_margin
	_screen.name = "CharacterScreen"
	_screen.build_studio = _build_card_3d_studio
	_screen.chosen.connect(_select_character.bind(true))
	_screen.closed.connect(_on_guide_closed)
	add_child(_screen)

	var center_shell := CenterContainer.new()
	center_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_margin.add_child(center_shell)

	var main_vbox := VBoxContainer.new()
	main_vbox.custom_minimum_size = Vector2(1210.0, 676.0)
	main_vbox.add_theme_constant_override("separation", 12)
	center_shell.add_child(main_vbox)

	# Compact title header banner.
	main_vbox.add_child(_build_title_header())

	# Main two-column workspace: left character + map pickers, right player & match actions.
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	main_vbox.add_child(columns)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 2.02
	left_col.add_theme_constant_override("separation", 12)
	columns.add_child(left_col)

	left_col.add_child(_build_character_section())
	left_col.add_child(_build_map_section())

	columns.add_child(_build_actions_section())

	_wire_focus_neighbors()
	_select_character(0, false)
	_select_map(0)


## During a match the figures on the cards must neither move nor be drawn.
func _on_seen() -> void:
	var seen := is_visible_in_tree()
	process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	if seen:
		_select_character(_selected_character, false)
	else:
		for viewport in _char_viewports:
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if not _built:
		return
	if _selected_character >= 0 and _selected_character < _char_turntables.size():
		var tt := _char_turntables[_selected_character]
		if tt != null:
			tt.rotation.y += delta * 0.72


func show_message(text: String, is_error: bool) -> void:
	_ensure_built()
	if text.strip_edges().is_empty():
		_message_panel.visible = false
		_message_label.text = ""
		return
	_message_panel.visible = true
	_message_label.text = text
	var bg := Color(0.42, 0.11, 0.15, 0.96) if is_error else Color(0.10, 0.34, 0.36, 0.96)
	var border := UiStyle.DANGER if is_error else UiStyle.TEAL
	_message_panel.add_theme_stylebox_override("panel", UiStyle.make_panel(bg, border, 12, 3, 3, 12, 8))


func set_busy(on: bool) -> void:
	_ensure_built()
	_busy = on
	for card in _char_cards:
		card.disabled = on
	for card in _map_cards:
		card.disabled = on
	_guide_btn.disabled = on
	if on:
		_screen.close()
	_combo_button.disabled = on
	_kills_box.editable = not on
	_minutes_box.editable = not on
	_name_input.editable = not on
	_address_input.editable = not on
	_host_btn.disabled = on
	for row in _lan_list.get_children():
		if row is Button:
			row.disabled = on or row.get_meta("unusable", false)
	_join_btn.disabled = on
	_practice_btn.disabled = on
	_quit_btn.disabled = on


func _build_title_header() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_SOLID, UiStyle.INK, 16, 4, 6, 22, 6
	))

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 16)
	panel.add_child(hbox)

	var badge_l := ColorRect.new()
	badge_l.custom_minimum_size = Vector2(48.0, 8.0)
	badge_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_l.color = UiStyle.TEAL
	hbox.add_child(badge_l)

	var title := Label.new()
	title.text = "BIÇAK ARENA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(title, 36, UiStyle.GOLD, 7)
	hbox.add_child(title)

	var badge_r := ColorRect.new()
	badge_r.custom_minimum_size = Vector2(48.0, 8.0)
	badge_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_r.color = UiStyle.CORAL
	hbox.add_child(badge_r)

	# Lies over the right end of the title.
	var quality := GraphicsButton.new()
	quality.name = "GraphicsButton"
	quality.size_flags_horizontal = Control.SIZE_SHRINK_END
	quality.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_child(quality)

	return panel


func _build_character_section() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.26
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_BG, UiStyle.INK, 16, 4, 6, 14, 10
	))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var header := Label.new()
	header.text = "KARAKTER SEÇ"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.style_label(header, 19, UiStyle.TEXT_WHITE, 4)
	var head_row := HBoxContainer.new()
	vbox.add_child(head_row)
	head_row.add_child(header)
	_guide_btn = Button.new()
	_guide_btn.name = "GuideButton"
	_guide_btn.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		_guide_btn.add_theme_stylebox_override(state, UiStyle.make_panel(
				UiStyle.TEAL.lightened(0.2) if state == "hover" else UiStyle.TEAL, UiStyle.INK, 9, 2, 2, 10, 2))
	_guide_btn.add_theme_stylebox_override("focus", UiStyle.make_panel(Color.TRANSPARENT, UiStyle.TEXT_WHITE, 9, 2, 0, 10, 2))
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		_guide_btn.add_theme_color_override(color, UiStyle.INK)
	_guide_btn.pressed.connect(_open_guide)
	head_row.add_child(_guide_btn)

	var cards_row := HBoxContainer.new()
	cards_row.name = "CharacterCardsRow"
	cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.add_theme_constant_override("separation", 8)
	vbox.add_child(cards_row)

	_char_cards.clear()
	_char_badges.clear()
	_char_models.clear()
	_char_turntables.clear()
	_char_viewports.clear()
	_char_accents.clear()

	for i in Match.CHARACTERS.size():
		var stats: CharacterStats = Match.CHARACTERS[i]
		var trait_text := CHARACTER_TRAITS[i] if i < CHARACTER_TRAITS.size() else ""
		var subtitle := "%d can\n%s" % [stats.max_health, trait_text] if not trait_text.is_empty() else "%d can" % stats.max_health
		var accent := stats.color
		var sky_top := accent.darkened(0.42)
		var sky_horizon := accent.lightened(0.42)
		var model_scene: PackedScene = load(stats.model_path) as PackedScene
		var is_heavy := stats.max_health >= 130
		var cam_y := 1.04 if is_heavy else 0.96
		var cam_z := 5.15 if is_heavy else 4.55
		var pack := _create_character_card(
			i, stats.display_name, subtitle, accent,
			sky_top, sky_horizon, model_scene, cam_y, cam_z
		)
		var btn: Button = pack["button"]
		_char_cards.append(btn)
		_char_badges.append(pack["badge"])
		_char_models.append(pack["model"])
		_char_turntables.append(pack["turntable"])
		_char_viewports.append(pack["viewport"])
		_char_accents.append(accent)
		cards_row.add_child(btn)

	return panel


func _create_character_card(
	char_index: int,
	char_name: String,
	subtitle: String,
	accent: Color,
	sky_top: Color,
	sky_horizon: Color,
	model_scene: PackedScene,
	cam_y: float,
	cam_z: float
) -> Dictionary:
	var btn := Button.new()
	btn.name = "CharacterCard%d" % char_index
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_ALL
	btn.clip_contents = true
	btn.pressed.connect(_on_character_card_pressed.bind(char_index))

	var content := MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("margin_left", 7)
	content.add_theme_constant_override("margin_right", 7)
	content.add_theme_constant_override("margin_top", 6)
	content.add_theme_constant_override("margin_bottom", 12)
	btn.add_child(content)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4)
	content.add_child(vbox)

	# Centered character name above the 3D viewport.
	var name_lbl := Label.new()
	name_lbl.text = char_name.to_upper()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(name_lbl, 18, accent.lightened(0.35) if accent.get_luminance() < 0.3 else accent, 4)
	vbox.add_child(name_lbl)

	# 3D SubViewport frame with overlaid SEÇİLİ badge so text never overlaps on narrow cards.
	var vp_frame := PanelContainer.new()
	vp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp_frame.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.INK, UiStyle.INK, 10, 3, 2, 2, 2
	))
	vbox.add_child(vp_frame)

	var vp_stack := Control.new()
	vp_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_stack.clip_contents = true
	vp_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp_frame.add_child(vp_stack)

	var vp_container := SubViewportContainer.new()
	vp_container.stretch = true
	vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp_stack.add_child(vp_container)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.size_changed.connect(_on_character_viewport_resized.bind(char_index))
	vp_container.add_child(vp)

	var studio := _build_card_3d_studio(model_scene, sky_top, sky_horizon, accent, cam_y, cam_z)
	vp.add_child(studio["root"])

	var badge_box := PanelContainer.new()
	badge_box.anchor_left = 1.0
	badge_box.anchor_right = 1.0
	badge_box.anchor_top = 0.0
	badge_box.anchor_bottom = 0.0
	badge_box.offset_left = -64.0
	badge_box.offset_right = -4.0
	badge_box.offset_top = 4.0
	badge_box.offset_bottom = 25.0
	badge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_box.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.GOLD, UiStyle.INK, 7, 2, 1, 4, 1
	))
	vp_stack.add_child(badge_box)

	var badge_lbl := Label.new()
	badge_lbl.text = "SEÇİLİ"
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_lbl.add_theme_font_size_override("font_size", 11)
	badge_lbl.add_theme_color_override("font_color", UiStyle.INK)
	badge_box.add_child(badge_lbl)

	# Character stats caption (Turkish).
	var sub_lbl := Label.new()
	sub_lbl.text = subtitle
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(sub_lbl, 14, UiStyle.TEXT_WHITE, 3)
	vbox.add_child(sub_lbl)

	return {
		"button": btn,
		"badge": badge_box,
		"model": studio["model"],
		"turntable": studio["turntable"],
		"viewport": vp,
	}


func _build_card_3d_studio(
	model_scene: PackedScene,
	sky_top: Color,
	sky_horizon: Color,
	accent: Color,
	cam_y: float,
	cam_z: float
) -> Dictionary:
	var stage := Node3D.new()

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = sky_top
	sky_mat.sky_horizon_color = sky_horizon
	sky_mat.ground_horizon_color = sky_horizon
	sky_mat.ground_bottom_color = sky_top.darkened(0.35)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	var world_env := WorldEnvironment.new()
	Graphics.follow(world_env, env)
	stage.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	sun.light_energy = 1.05
	stage.add_child(sun)

	var turntable := Node3D.new()
	turntable.rotation_degrees = Vector3(0.0, 156.0, 0.0)
	stage.add_child(turntable)

	var ped_mesh := CylinderMesh.new()
	ped_mesh.top_radius = 0.85
	ped_mesh.bottom_radius = 0.96
	ped_mesh.height = 0.22
	ped_mesh.radial_segments = 24
	var ped := MeshInstance3D.new()
	ped.mesh = ped_mesh
	ped.material_override = ToonMaterial.create(accent.darkened(0.22), 0.015, 0.0, 0.15)
	ped.position = Vector3(0.0, -0.11, 0.0)
	turntable.add_child(ped)

	var model: CharacterModel = null
	if model_scene != null:
		model = model_scene.instantiate() as CharacterModel
		if model != null:
			turntable.add_child(model)

	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.current = true
	stage.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, cam_y + 0.25, cam_z), Vector3(0.0, cam_y - 0.02, 0.0), Vector3.UP)

	return {
		"root": stage,
		"model": model,
		"turntable": turntable,
	}


func _build_map_section() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.0
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_BG, UiStyle.INK, 16, 4, 6, 14, 10
	))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	# Header bar: section title + clear note explaining map choice applies to Host & Practice.
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 10)
	vbox.add_child(head_row)

	var header := Label.new()
	header.text = "HARİTA SEÇ"
	UiStyle.style_label(header, 19, UiStyle.TEXT_WHITE, 4)
	head_row.add_child(header)

	_combo_button = Button.new()
	_combo_button.name = "ComboToggle"
	_combo_button.focus_mode = Control.FOCUS_ALL
	_combo_button.tooltip_text = "Karakterlerin vuruş ve yetenek kombolarını açar veya kapatır"
	_combo_button.add_theme_font_size_override("font_size", 14)
	_combo_button.pressed.connect(func() -> void:
		combos_on = not combos_on
		_style_combo_button())
	head_row.add_child(_combo_button)
	_style_combo_button()

	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(gap)
	_kills_box = _add_rule_box(head_row, "KAZANMAK İÇİN", "öldürme", 1, 100, "oldurme", 10)
	_minutes_box = _add_rule_box(head_row, "SÜRE", "dk", 1, 60, "dakika", 8)

	var cards_row := HBoxContainer.new()
	cards_row.name = "MapCardsRow"
	cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.add_theme_constant_override("separation", 10)
	vbox.add_child(cards_row)

	_map_cards.clear()
	_map_badges.clear()
	_map_name_labels.clear()

	for i in MapList.MAPS.size():
		var entry: Dictionary = MapList.MAPS[i]
		var pack := _create_map_card(i, entry)
		var btn: Button = pack["button"]
		_map_cards.append(btn)
		_map_badges.append(pack["badge"])
		_map_name_labels.append(pack["name_label"])
		cards_row.add_child(btn)

	return panel


## Number of the match rules, changed with the arrows, the wheel or by typing.
func _add_rule_box(row: Container, title: String, unit: String, lowest: int, highest: int, key: String, normal: int) -> SpinBox:
	var label := Label.new()
	label.text = title
	UiStyle.style_label(label, 13, UiStyle.TEXT_MUTED, 3)
	row.add_child(label)
	var box := SpinBox.new()
	box.name = "Rule_" + key
	box.min_value = lowest
	box.max_value = highest
	box.rounded = true
	box.suffix = unit
	box.value = clampi(int(_saved(key, normal)), lowest, highest)
	box.value_changed.connect(func(value: float) -> void: _save(key, int(value)))
	var edit := box.get_line_edit()
	_style_line_edit(edit)
	edit.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "focus", "read_only"]:
		edit.add_theme_stylebox_override(state, UiStyle.make_panel(Color(0.08, 0.11, 0.19), UiStyle.GOLD if state == "focus" else UiStyle.INK, 8, 2, 1, 8, 2))
	edit.custom_minimum_size.x = 118.0
	row.add_child(box)
	return box


func kills_to_win() -> int:
	_kills_box.apply()
	return int(_kills_box.value)


func match_minutes() -> int:
	_minutes_box.apply()
	return int(_minutes_box.value)


func _style_combo_button() -> void:
	_combo_button.text = "KOMBOLAR: AÇIK" if combos_on else "KOMBOLAR: KAPALI"
	var fill := UiStyle.GOLD if combos_on else UiStyle.CARD_BG
	var ink := UiStyle.INK if combos_on else UiStyle.TEXT_MUTED
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		_combo_button.add_theme_stylebox_override(state, UiStyle.make_panel(
				fill.lightened(0.15) if state == "hover" else fill, UiStyle.INK, 9, 2, 2, 10, 2))
	_combo_button.add_theme_stylebox_override("focus", UiStyle.make_panel(
			Color.TRANSPARENT, UiStyle.TEXT_WHITE, 9, 2, 0, 10, 2))
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		_combo_button.add_theme_color_override(color, ink)


func _create_map_card(map_index: int, entry: Dictionary) -> Dictionary:
	var map_name: String = entry.get("name", "Harita")
	var map_desc: String = entry.get("description", "")
	var accent: Color = entry.get("color", UiStyle.TEAL)
	var preview_path: String = entry.get("preview", "")

	var btn := Button.new()
	btn.name = "MapCard%d" % map_index
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_ALL
	btn.clip_contents = true
	btn.pressed.connect(_on_map_card_pressed.bind(map_index))

	var content := MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("margin_left", 7)
	content.add_theme_constant_override("margin_right", 7)
	content.add_theme_constant_override("margin_top", 7)
	content.add_theme_constant_override("margin_bottom", 14)
	btn.add_child(content)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 3)
	content.add_child(vbox)

	# Preview thumbnail with dark frame, accent bar, and SEÇİLİ pill overlay.
	var thumb_frame := PanelContainer.new()
	thumb_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thumb_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb_frame.custom_minimum_size = Vector2(0.0, 92.0)
	thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.INK, UiStyle.INK, 9, 2, 2, 2, 2
	))
	vbox.add_child(thumb_frame)

	var thumb_stack := Control.new()
	thumb_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thumb_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb_stack.clip_contents = true
	thumb_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.add_child(thumb_stack)

	var fallback := ColorRect.new()
	fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
	fallback.color = accent.darkened(0.25)
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_stack.add_child(fallback)

	var tex := _load_preview_texture(preview_path)
	if tex != null:
		var tr := TextureRect.new()
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_stack.add_child(tr)

	var accent_bar := ColorRect.new()
	accent_bar.anchor_left = 0.0
	accent_bar.anchor_right = 1.0
	accent_bar.anchor_top = 1.0
	accent_bar.anchor_bottom = 1.0
	accent_bar.offset_top = -4.0
	accent_bar.color = accent
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_stack.add_child(accent_bar)

	# Selected pill overlaid cleanly on top-right of preview.
	var badge_box := PanelContainer.new()
	badge_box.anchor_left = 1.0
	badge_box.anchor_right = 1.0
	badge_box.anchor_top = 0.0
	badge_box.anchor_bottom = 0.0
	badge_box.offset_left = -64.0
	badge_box.offset_right = -5.0
	badge_box.offset_top = 5.0
	badge_box.offset_bottom = 26.0
	badge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_box.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.GOLD, UiStyle.INK, 7, 2, 1, 5, 1
	))
	thumb_stack.add_child(badge_box)

	var badge_lbl := Label.new()
	badge_lbl.text = "SEÇİLİ"
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_lbl.add_theme_font_size_override("font_size", 11)
	badge_lbl.add_theme_color_override("font_color", UiStyle.INK)
	badge_box.add_child(badge_lbl)

	# Map title.
	var name_lbl := Label.new()
	name_lbl.text = map_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(name_lbl, 15, UiStyle.TEXT_WHITE, 4)
	vbox.add_child(name_lbl)

	# One-line map description from MapList.MAPS.
	var desc_lbl := Label.new()
	desc_lbl.text = map_desc
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(0.0, 28.0)
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(desc_lbl, 11, UiStyle.TEXT_MUTED, 3)
	vbox.add_child(desc_lbl)

	return {
		"button": btn,
		"badge": badge_box,
		"name_label": name_lbl,
	}


func _load_preview_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is Texture2D:
			return res as Texture2D
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _build_actions_section() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.0
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_SOLID, UiStyle.INK, 16, 4, 6, 18, 14
	))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Player name input (max 16 chars, not empty; kept first LineEdit in tree).
	var name_lbl := Label.new()
	name_lbl.text = "OYUNCU ADI"
	UiStyle.style_label(name_lbl, 15, UiStyle.GOLD, 4)
	vbox.add_child(name_lbl)

	_name_input = LineEdit.new()
	_name_input.name = "PlayerNameInput"
	_name_input.max_length = MAX_NAME_LENGTH
	_name_input.text = _saved_name()
	_name_input.placeholder_text = "Adını yaz (en fazla 16 karakter)"
	_style_line_edit(_name_input)
	_name_input.text_changed.connect(_on_input_changed)
	vbox.add_child(_name_input)

	# Host & Practice buttons.
	_host_btn = Button.new()
	_host_btn.name = "HostButton"
	_host_btn.text = "Oyun Kur"
	UiStyle.apply_button_theme(_host_btn, Color(0.14, 0.74, 0.66), 22)
	_host_btn.pressed.connect(_on_host_pressed)
	vbox.add_child(_host_btn)

	_practice_btn = Button.new()
	_practice_btn.name = "PracticeButton"
	_practice_btn.text = "Antrenman"
	UiStyle.apply_button_theme(_practice_btn, Color(0.92, 0.68, 0.14), 21)
	_practice_btn.pressed.connect(_on_practice_pressed)
	vbox.add_child(_practice_btn)

	# Join server section: address field + Katıl button + host-decides-map note.
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0.0, 3.0)
	sep.color = Color(0.26, 0.34, 0.50, 0.9)
	vbox.add_child(sep)

	var addr_lbl := Label.new()
	addr_lbl.text = "ADRESLE KATIL"
	UiStyle.style_label(addr_lbl, 15, UiStyle.TEXT_MUTED, 3)
	vbox.add_child(addr_lbl)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	vbox.add_child(join_row)

	_address_input = LineEdit.new()
	_address_input.name = "AddressInput"
	_address_input.text = "127.0.0.1"
	_address_input.placeholder_text = "127.0.0.1"
	_address_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_line_edit(_address_input)
	_address_input.text_submitted.connect(_on_address_submitted)
	join_row.add_child(_address_input)

	_join_btn = Button.new()
	_join_btn.name = "JoinButton"
	_join_btn.text = "Katıl"
	_join_btn.custom_minimum_size = Vector2(110.0, 0.0)
	UiStyle.apply_button_theme(_join_btn, Color(0.26, 0.52, 0.94), 20)
	_join_btn.pressed.connect(_on_join_pressed)
	join_row.add_child(_join_btn)

	var join_note := Label.new()
	join_note.text = "Katılırken haritayı ve kuralları oyunu kuran belirler."
	join_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyle.style_label(join_note, 12, UiStyle.TEXT_MUTED, 3)
	vbox.add_child(join_note)

	# Status / Error message pill.
	_message_panel = PanelContainer.new()
	_message_panel.visible = false
	vbox.add_child(_message_panel)

	_message_label = Label.new()
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_message_label, 15, UiStyle.TEXT_WHITE, 3)
	_message_panel.add_child(_message_label)

	# Games found on the same network fill the free space above quit.
	var lan_lbl := Label.new()
	lan_lbl.text = "AYNI AĞDAKİ OYUNLAR"
	UiStyle.style_label(lan_lbl, 15, UiStyle.GOLD, 4)
	vbox.add_child(lan_lbl)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	vbox.add_child(scroll)
	_lan_list = VBoxContainer.new()
	_lan_list.name = "LanGames"
	_lan_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_lan_list)
	set_lan_games([])

	_quit_btn = Button.new()
	_quit_btn.name = "QuitButton"
	_quit_btn.text = "Çıkış"
	UiStyle.apply_button_theme(_quit_btn, Color(0.86, 0.30, 0.24), 19)
	_quit_btn.pressed.connect(_on_quit_pressed)
	vbox.add_child(_quit_btn)

	return panel


## Shows the games of LanDiscovery; a click joins.
func set_lan_games(games: Array[Dictionary]) -> void:
	_ensure_built()
	_lan_games = games
	for row in _lan_list.get_children():
		_lan_list.remove_child(row)
		row.queue_free()
	if games.is_empty():
		var hint := Label.new()
		hint.text = "Aranıyor... Aynı Wi-Fi'daki arkadaşın \"Oyun Kur\"a basınca burada çıkar."
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiStyle.style_label(hint, 13, UiStyle.TEXT_MUTED, 3)
		_lan_list.add_child(hint)
		return
	for game in games:
		var row := Button.new()
		var note: String = "%d/%d" % [game.players, game.max]
		if not game.same_version:
			note = "farklı sürüm"
		elif game.players >= game.max:
			note = "dolu"
		row.text = "%s  •  %s  •  %s" % [game.name, MapList.MAPS[game.map].name, note]
		row.clip_text = true
		row.set_meta("unusable", not game.same_version or game.players >= game.max)
		row.disabled = _busy or row.get_meta("unusable")
		UiStyle.apply_button_theme(row, Color(0.26, 0.52, 0.94), 15)
		row.pressed.connect(_on_lan_game_pressed.bind(game.address))
		_lan_list.add_child(row)


func _on_lan_game_pressed(address: String) -> void:
	_address_input.text = address
	_on_join_pressed()


func _style_line_edit(edit: LineEdit) -> void:
	edit.add_theme_stylebox_override("normal", UiStyle.make_panel(
		Color(0.08, 0.11, 0.19, 1.0), UiStyle.INK, 10, 3, 2, 10, 8
	))
	edit.add_theme_stylebox_override("focus", UiStyle.make_panel(
		Color(0.10, 0.15, 0.26, 1.0), UiStyle.GOLD, 10, 3, 2, 10, 8
	))
	edit.add_theme_stylebox_override("read_only", UiStyle.make_panel(
		Color(0.15, 0.18, 0.25, 0.8), UiStyle.INK, 10, 3, 2, 10, 8
	))
	edit.add_theme_font_size_override("font_size", 19)
	edit.add_theme_color_override("font_color", UiStyle.TEXT_WHITE)
	edit.add_theme_color_override("font_placeholder_color", Color(0.55, 0.62, 0.74))
	edit.add_theme_color_override("caret_color", UiStyle.GOLD)


func _wire_focus_neighbors() -> void:
	var char_count := _char_cards.size()
	var map_count := _map_cards.size()
	var right_char := _char_cards[char_count - 1] if char_count > 0 else _host_btn
	var right_map := _map_cards[map_count - 1] if map_count > 0 else right_char

	for i in char_count:
		var card := _char_cards[i]
		if i > 0:
			card.focus_neighbor_left = _char_cards[i - 1].get_path()
		if i + 1 < char_count:
			card.focus_neighbor_right = _char_cards[i + 1].get_path()
		else:
			card.focus_neighbor_right = _name_input.get_path()
		if map_count > 0:
			var target_map := mini(i * map_count / maxi(char_count, 1), map_count - 1)
			card.focus_neighbor_bottom = _map_cards[target_map].get_path()

	if char_count > 0:
		_guide_btn.focus_neighbor_bottom = _char_cards[char_count - 1].get_path()
		for card in _char_cards:
			card.focus_neighbor_top = _guide_btn.get_path()

	for i in map_count:
		var card := _map_cards[i]
		if char_count > 0:
			var target_char := mini(i * char_count / maxi(map_count, 1), char_count - 1)
			card.focus_neighbor_top = _char_cards[target_char].get_path()
		if i > 0:
			card.focus_neighbor_left = _map_cards[i - 1].get_path()
		if i + 1 < map_count:
			card.focus_neighbor_right = _map_cards[i + 1].get_path()
		else:
			card.focus_neighbor_right = _practice_btn.get_path()

	_name_input.focus_neighbor_left = right_char.get_path()
	_name_input.focus_neighbor_bottom = _host_btn.get_path()

	_host_btn.focus_neighbor_left = right_char.get_path()
	_host_btn.focus_neighbor_top = _name_input.get_path()
	_host_btn.focus_neighbor_bottom = _practice_btn.get_path()

	_practice_btn.focus_neighbor_left = right_map.get_path()
	_practice_btn.focus_neighbor_top = _host_btn.get_path()
	_practice_btn.focus_neighbor_bottom = _address_input.get_path()

	_address_input.focus_neighbor_left = right_map.get_path()
	_address_input.focus_neighbor_top = _practice_btn.get_path()
	_address_input.focus_neighbor_right = _join_btn.get_path()
	_address_input.focus_neighbor_bottom = _quit_btn.get_path()

	_join_btn.focus_neighbor_left = _address_input.get_path()
	_join_btn.focus_neighbor_top = _practice_btn.get_path()
	_join_btn.focus_neighbor_bottom = _quit_btn.get_path()

	_quit_btn.focus_neighbor_left = right_map.get_path()
	_quit_btn.focus_neighbor_top = _join_btn.get_path()


func _on_character_viewport_resized(char_index: int) -> void:
	if char_index < 0 or char_index >= _char_viewports.size():
		return
	if char_index != _selected_character:
		_char_viewports[char_index].render_target_update_mode = SubViewport.UPDATE_ONCE


func _select_character(char_index: int, play_flourish: bool) -> void:
	if _char_cards.is_empty():
		_selected_character = 0
		return
	_selected_character = clampi(char_index, 0, _char_cards.size() - 1)
	_guide_btn.text = "%s: YETENEKLER VE KOMBOLAR" % Match.CHARACTERS[_selected_character].display_name.to_upper()
	for i in _char_cards.size():
		var selected := (i == _selected_character)
		_apply_card_style(_char_cards[i], selected, _char_accents[i])
		_char_badges[i].visible = selected
		# Only the selected card's 3D view renders every frame; the others render once.
		_char_viewports[i].render_target_update_mode = (
			SubViewport.UPDATE_ALWAYS if selected else SubViewport.UPDATE_ONCE
		)

	if play_flourish:
		var model := _char_models[_selected_character]
		if model != null:
			model.play_attack(false)


func _select_map(map_index: int) -> void:
	if MapList.MAPS.is_empty():
		_selected_map = 0
		return
	_selected_map = clampi(map_index, 0, MapList.MAPS.size() - 1)
	for i in _map_cards.size():
		var selected := (i == _selected_map)
		var accent: Color = MapList.MAPS[i].get("color", UiStyle.TEAL)
		_apply_card_style(_map_cards[i], selected, accent)
		_map_badges[i].visible = selected
		var title_col := UiStyle.GOLD if selected else UiStyle.TEXT_WHITE
		_map_name_labels[i].add_theme_color_override("font_color", title_col)


func _apply_card_style(btn: Button, selected: bool, accent: Color) -> void:
	var bg := UiStyle.CARD_BG.lightened(0.10) if selected else UiStyle.CARD_BG
	var border := UiStyle.GOLD if selected else UiStyle.INK
	var hover_bg := bg.lightened(0.08)
	var bw := 5 if selected else 3
	var normal := UiStyle.make_panel(bg, border, 14, bw, 5, 0, 0)
	var hover := UiStyle.make_panel(hover_bg, accent if not selected else UiStyle.GOLD, 14, bw, 5, 0, 0)
	var pressed := UiStyle.make_panel(bg.darkened(0.06), UiStyle.GOLD, 14, 5, 2, 0, 0)
	var focus_border := UiStyle.GOLD if selected else UiStyle.TEXT_WHITE
	var focus := UiStyle.make_panel(hover_bg, focus_border, 14, 5, 5, 0, 0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_stylebox_override("disabled", normal)


func _validated_player_name() -> String:
	var cleaned := _name_input.text.strip_edges()
	if cleaned.length() > MAX_NAME_LENGTH:
		cleaned = cleaned.substr(0, MAX_NAME_LENGTH)
	if cleaned.is_empty():
		show_message("Lütfen bir oyuncu adı girin.", true)
		_name_input.grab_focus()
		return ""
	_save("ad", cleaned)
	return cleaned


func _saved_name() -> String:
	return str(_saved("ad", "Oyuncu")).strip_escapes().left(MAX_NAME_LENGTH)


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


func _on_character_card_pressed(char_index: int) -> void:
	if _busy:
		return
	# The second press on the same card asks for more.
	if char_index == _selected_character:
		_open_guide()
	else:
		_select_character(char_index, true)


func _open_guide() -> void:
	if _busy:
		return
	_content.hide()
	_screen.open(_selected_character)


func _on_guide_closed() -> void:
	_content.show()
	_char_cards[_selected_character].grab_focus()


func _on_map_card_pressed(map_index: int) -> void:
	if _busy:
		return
	_select_map(map_index)


func _on_input_changed(_new_text: String) -> void:
	if _message_panel.visible:
		_message_panel.visible = false


func _on_host_pressed() -> void:
	if _busy:
		return
	var pname := _validated_player_name()
	if pname.is_empty():
		return
	host_requested.emit(pname, _selected_character, _selected_map)


func _on_practice_pressed() -> void:
	if _busy:
		return
	var pname := _validated_player_name()
	if pname.is_empty():
		return
	practice_requested.emit(pname, _selected_character, _selected_map)


func _on_join_pressed() -> void:
	if _busy:
		return
	var pname := _validated_player_name()
	if pname.is_empty():
		return
	var addr := _address_input.text.strip_edges()
	if addr.is_empty():
		show_message("Lütfen geçerli bir sunucu adresi girin.", true)
		_address_input.grab_focus()
		return
	join_requested.emit(pname, _selected_character, addr)


func _on_address_submitted(_text: String) -> void:
	_on_join_pressed()


func _on_quit_pressed() -> void:
	if _busy:
		return
	quit_requested.emit()
