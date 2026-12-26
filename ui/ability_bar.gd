extends Control
## Ability bar over the match: 3 ability slots (C, Q, E) + segmented ultimate (X).

const BAR_WIDTH := 420.0
const BAR_HEIGHT := 90.0
const KEY_LABELS: PackedStringArray = ["C", "Q", "E", "X"]

const WINDY_ACCENT := UiStyle.TEAL
const WINDY_GLOW := Color(0.32, 1.0, 0.94, 1.0)
const BULLI_ACCENT := UiStyle.CORAL
const BULLI_GLOW := Color(1.0, 0.62, 0.20, 1.0)
const FOXI_ACCENT := Color(0.72, 0.42, 0.98, 1.0)
const FOXI_GLOW := Color(0.88, 0.62, 1.0, 1.0)
const FISMO_ACCENT := Color(1.0, 0.55, 0.12, 1.0)
const FISMO_GLOW := Color(1.0, 0.86, 0.28, 1.0)
const MORVI_ACCENT := Color(0.52, 0.24, 0.92, 1.0)
const MORVI_GLOW := Color(0.95, 0.40, 1.0, 1.0)
const DRAK_ACCENT := Color(0.88, 0.10, 0.18, 1.0)
const DRAK_GLOW := Color(1.0, 0.42, 0.38, 1.0)
const ZAPPI_ACCENT := Color(0.98, 0.76, 0.06, 1.0)
const ZAPPI_GLOW := Color(1.0, 0.94, 0.40, 1.0)
const HANZ_ACCENT := Color(0.16, 0.46, 1.0, 1.0)
const HANZ_GLOW := Color(0.48, 0.80, 1.0, 1.0)
const SHAD_ACCENT := Color(0.16, 0.72, 0.42, 1.0)
const SHAD_GLOW := Color(0.48, 1.0, 0.66, 1.0)
const ACCENTS: Array[Color] = [WINDY_ACCENT, BULLI_ACCENT, FOXI_ACCENT, FISMO_ACCENT, MORVI_ACCENT, DRAK_ACCENT, ZAPPI_ACCENT,
		HANZ_ACCENT, SHAD_ACCENT]
const GLOWS: Array[Color] = [WINDY_GLOW, BULLI_GLOW, FOXI_GLOW, FISMO_GLOW, MORVI_GLOW, DRAK_GLOW, ZAPPI_GLOW,
		HANZ_GLOW, SHAD_GLOW]


class AbilitySlot extends Control:
	var slot_index := 0
	var key_letter := "C"
	var character := 0
	var accent_color := UiStyle.TEAL
	var glow_color := Color(0.32, 1.0, 0.94, 1.0)
	var is_ultimate := false
	## Only the picture, without key, timer and charge.
	var plain := false
	## Another icon while the key does something else.
	var overridden := false

	# Cooldown / active state (slots 0..2).
	var cooldown_left := 0.0
	var cooldown_total := 0.0
	var is_active := false

	# Ultimate state (slot 3).
	var ult_points := 0
	var ult_needed := 6
	var ult_ready := false

	# Transient animation state.
	var flash_timer := 0.0
	var shake_timer := 0.0
	var denied_flash := 0.0
	var pulse_phase := 0.0

	func is_animating() -> bool:
		return (
			flash_timer > 0.0
			or shake_timer > 0.0
			or denied_flash > 0.0
			or is_active
			or (is_ultimate and ult_ready)
		)

	func tick_animation(delta: float) -> void:
		var changed := false
		if flash_timer > 0.0:
			flash_timer = maxf(flash_timer - delta, 0.0)
			changed = true
		if shake_timer > 0.0:
			shake_timer = maxf(shake_timer - delta, 0.0)
			changed = true
		if denied_flash > 0.0:
			denied_flash = maxf(denied_flash - delta * 3.4, 0.0)
			changed = true
		if is_active or (is_ultimate and ult_ready):
			pulse_phase += delta * (7.5 if (is_ultimate and ult_ready) else 6.0)
			changed = true
		if changed:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

		var shake_x := 0.0
		if shake_timer > 0.0:
			var decay := shake_timer / 0.28
			shake_x = sin(shake_timer * 58.0) * 6.5 * decay

		var rect := Rect2(Vector2(shake_x + 3.0, 3.0), Vector2(w - 6.0, h - 8.0))
		var pulse := 0.5 + 0.5 * sin(pulse_phase)
		var on_cd := (not is_ultimate) and cooldown_left > 0.001 and cooldown_total > 0.001
		var ready_highlight := (is_ultimate and ult_ready) or (not is_ultimate and is_active)
		var bright := accent_color.lightened(0.3) if accent_color.get_luminance() < 0.3 else accent_color

		# A leaning pane of dark glass; the line below carries the colour.
		var line := Color(bright, 0.9)
		var pane := Color(0.03, 0.035, 0.05, 0.36)
		if is_ultimate and ult_ready:
			line = UiStyle.GOLD.lerp(Color.WHITE, 0.4 * pulse)
			pane = Color(UiStyle.GOLD.darkened(0.45), 0.42 + 0.14 * pulse)
			UiStyle.draw_strip(self, rect.grow(3.0), Color(UiStyle.GOLD, 0.10 + 0.12 * pulse))
		elif is_active:
			line = glow_color.lerp(Color.WHITE, 0.3 * pulse)
			pane = Color(accent_color.darkened(0.3), 0.5)
			UiStyle.draw_strip(self, rect.grow(3.0), Color(glow_color, 0.12 + 0.12 * pulse))
		elif on_cd or is_ultimate:
			line = Color(1.0, 1.0, 1.0, 0.22)
		if denied_flash > 0.01:
			line = line.lerp(UiStyle.DANGER, denied_flash)
		UiStyle.draw_strip(self, rect, pane)
		var inner := rect.grow(-3.0)
		if not is_ultimate:
			var foot := Rect2(rect.position.x, rect.end.y - 4.0, rect.size.x - rect.size.y * UiStyle.LEAN, 4.0)
			UiStyle.draw_strip(self, foot, Color(1.0, 1.0, 1.0, 0.16))
			UiStyle.draw_strip(self, foot, line, 0.0, 1.0 - clampf(cooldown_left / cooldown_total, 0.0, 1.0) if on_cd else 1.0)

		# The symbol in the middle of the slot.
		if plain:
			_draw_ability_icon(inner.get_center(), minf(inner.size.x, inner.size.y) * 0.36, 1.0, false)
			return
		var icon_center := inner.get_center() + Vector2(0.0, -3.0 if is_ultimate else 2.0)
		var icon_radius := minf(inner.size.x, inner.size.y) * (0.31 if is_ultimate else 0.34)
		var icon_alpha := 0.3 if on_cd else (0.58 if (is_ultimate and not ult_ready) else 1.0)
		_draw_ability_icon(icon_center, icon_radius, icon_alpha, ready_highlight)

		# Radial cooldown sweep + bold centered seconds readout (slots 0..2).
		if on_cd:
			var cd_text := "%.1f" % cooldown_left if cooldown_left < 3.0 else "%d" % int(ceilf(cooldown_left))
			_draw_outlined_text(
				inner.get_center() + Vector2(0.0, 10.0),
				cd_text,
				30,
				UiStyle.TEXT_WHITE,
				6,
				UiStyle.HEAVY_FONT
			)

		# Segmented ultimate charge bar along bottom of X slot.
		if is_ultimate:
			_draw_ultimate_segments(rect, pulse)

		# Ready flash pop overlay.
		if flash_timer > 0.01:
			var fa := clampf(flash_timer / 0.34, 0.0, 1.0)
			UiStyle.draw_strip(self, rect, Color(1.0, 0.97, 0.85, fa * 0.6))

		# Denied brief red flash overlay.
		if denied_flash > 0.01:
			UiStyle.draw_strip(self, rect, Color(UiStyle.DANGER, denied_flash * 0.42))

		# Key letter badge (C, Q, E, X) at top-left corner of slot.
		_draw_keycap(rect.position + Vector2(3.0, 3.0), ready_highlight)

	func _draw_keycap(pos: Vector2, lit: bool) -> void:
		var tint := UiStyle.GOLD if (is_ultimate and ult_ready) else (glow_color if lit else UiStyle.TEXT_WHITE)
		_draw_outlined_text(pos + Vector2(20.0, 14.0), key_letter, 18, tint, 4)

	func _draw_ultimate_segments(rect: Rect2, pulse: float) -> void:
		var total := maxi(ult_needed, 1)
		var filled := clampi(ult_points, 0, total)
		var foot := Rect2(rect.position.x, rect.end.y - 6.0, rect.size.x - rect.size.y * UiStyle.LEAN, 6.0)
		UiStyle.draw_strip(self, foot, Color(1.0, 1.0, 1.0, 0.16))
		var share := 1.0 if ult_ready else float(filled) / total
		var bright := accent_color.lightened(0.3) if accent_color.get_luminance() < 0.3 else accent_color
		UiStyle.draw_strip(self, foot, UiStyle.GOLD.lerp(Color.WHITE, 0.5 * pulse) if ult_ready else bright, 0.0, share)
		if total <= 12 and not ult_ready:
			for i in range(1, total):
				var x := foot.position.x + foot.size.x * i / total
				draw_line(Vector2(x + 1.0, foot.position.y), Vector2(x, foot.end.y), Color(0.0, 0.0, 0.0, 0.6), 2.0)
		if ult_ready:
			_draw_outlined_text(Vector2(rect.end.x - 26.0, rect.position.y + 17.0), "HAZIR", 15, UiStyle.GOLD, 4)
		else:
			_draw_outlined_text(Vector2(rect.end.x - 20.0, rect.position.y + 17.0), "%d/%d" % [filled, total], 15, UiStyle.TEXT_MUTED, 3)

	## White, or glowing in the colour of the character while the ability runs, with a soft shadow below.
	func _draw_ability_icon(center: Vector2, r: float, alpha: float, lit: bool) -> void:
		var picture := AbilityIcons.of(character, slot_index, overridden)
		var rect := Rect2(center - Vector2.ONE * r * 1.12, Vector2.ONE * r * 2.24)
		var tint := Color.WHITE.lerp(glow_color, 0.16)
		if lit:
			tint = UiStyle.GOLD.lightened(0.25) if is_ultimate else glow_color
		draw_texture_rect(picture, Rect2(rect.position + Vector2(1.0, 2.0), rect.size), false, Color(0.0, 0.0, 0.0, 0.5 * alpha))
		draw_texture_rect(picture, rect, false, Color(tint, alpha))

	func _draw_outlined_text(pos: Vector2, text: String, font_size: int, color: Color, outline: int,
			font: Font = get_theme_default_font()) -> void:
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var draw_pos := Vector2(pos.x - text_size.x * 0.5, pos.y)
		if outline > 0:
			draw_string_outline(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color(0.0, 0.0, 0.0, 0.5))
		draw_string(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


var _built := false
var _character := -1
var _dev_mode := false
var _dev_tag: PanelContainer
var _frame_panel: PanelContainer
var _slots: Array[AbilitySlot] = []


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -BAR_WIDTH * 0.5
	offset_right = BAR_WIDTH * 0.5
	offset_top = -BAR_HEIGHT - 20.0
	offset_bottom = -20.0
	custom_minimum_size = Vector2(BAR_WIDTH, BAR_HEIGHT)

	# Small "DEV MODE" badge floating cleanly above the bar.
	_dev_tag = PanelContainer.new()
	_dev_tag.name = "DevModeTag"
	_dev_tag.visible = false
	_dev_tag.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_dev_tag.offset_left = -58.0
	_dev_tag.offset_right = 58.0
	_dev_tag.offset_top = -30.0
	_dev_tag.offset_bottom = -4.0
	_dev_tag.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_dev_tag)

	var dev_lbl := Label.new()
	dev_lbl.text = "DEV MODE"
	dev_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(dev_lbl, 12, UiStyle.GOLD, 3)
	_dev_tag.add_child(dev_lbl)

	_frame_panel = PanelContainer.new()
	_frame_panel.name = "BarFrame"
	_frame_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_frame_panel)

	var hbox := HBoxContainer.new()
	hbox.name = "SlotsRow"
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 0)
	_frame_panel.add_child(hbox)

	_slots.clear()
	for i in 4:
		var slot := AbilitySlot.new()
		slot.name = "Slot_%s" % KEY_LABELS[i]
		slot.slot_index = i
		slot.key_letter = KEY_LABELS[i]
		slot.is_ultimate = (i == 3)
		slot.custom_minimum_size = Vector2(114.0 if i == 3 else 84.0, 74.0)
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hbox.add_child(slot)
		_slots.append(slot)

	UiStyle.ignore_mouse_recursive(self)
	set_character(0)
	set_process(false)


var _waited := 0.0


func _process(delta: float) -> void:
	# Drawing the symbols is expensive, and nobody sees more than this.
	_waited += delta
	if _waited < 0.04:
		return
	delta = _waited
	_waited = 0.0
	var any_anim := false
	for slot in _slots:
		if slot.is_animating():
			slot.tick_animation(delta)
			if slot.is_animating():
				any_anim = true
	if not any_anim:
		set_process(false)


static func accent_of(character: int) -> Color:
	return ACCENTS[character]


func set_character(character: int) -> void:
	_ensure_built()
	var clamped := clampi(character, 0, ACCENTS.size() - 1)
	if clamped == _character:
		return
	_character = clamped
	var accent := accent_of(clamped)
	var glow: Color = GLOWS[clamped]
	for slot in _slots:
		slot.character = clamped
		slot.accent_color = accent
		slot.glow_color = glow
		slot.queue_redraw()


func set_slot(slot: int, cooldown_left: float, cooldown: float, active: bool) -> void:
	_ensure_built()
	if slot < 0 or slot > 2:
		return
	var s := _slots[slot]
	var cd_left := maxf(cooldown_left, 0.0)
	var cd_total := maxf(cooldown, 0.0)

	# Early exit when nothing changed so per-frame callers cost near-zero CPU.
	var was_on_cd := s.cooldown_left > 0.001
	var now_on_cd := cd_left > 0.001
	if (
		s.is_active == active
		and is_equal_approx(s.cooldown_total, cd_total)
		and was_on_cd == now_on_cd
		and ((not now_on_cd) or absf(s.cooldown_left - cd_left) < 0.008)
	):
		return

	# Trigger short bright ready flash when cooldown finishes.
	if was_on_cd and not now_on_cd:
		s.flash_timer = 0.34
		set_process(true)

	s.cooldown_left = cd_left
	s.cooldown_total = cd_total
	s.is_active = active
	if active:
		set_process(true)
	s.queue_redraw()


func set_ultimate(points: int, needed: int, ready: bool) -> void:
	_ensure_built()
	var s := _slots[3]
	var safe_needed := maxi(needed, 1)
	var safe_points := clampi(points, 0, safe_needed)
	if s.ult_points == safe_points and s.ult_needed == safe_needed and s.ult_ready == ready:
		return

	if ready and not s.ult_ready:
		s.flash_timer = 0.42
	s.ult_points = safe_points
	s.ult_needed = safe_needed
	s.ult_ready = ready
	if ready or s.flash_timer > 0.0:
		set_process(true)
	s.queue_redraw()


func set_dev_mode(on: bool) -> void:
	_ensure_built()
	if _dev_mode == on:
		return
	_dev_mode = on
	_dev_tag.visible = on


func show_denied(slot: int) -> void:
	_ensure_built()
	if slot < 0 or slot > 3:
		return
	var s := _slots[slot]
	s.shake_timer = 0.28
	s.denied_flash = 1.0
	set_process(true)
	s.queue_redraw()


## Shows that the key currently does something else.
func set_icon_override(slot: int, on: bool) -> void:
	_ensure_built()
	if _slots[slot].overridden == on:
		return
	_slots[slot].overridden = on
	_slots[slot].flash_timer = 0.34 if on else 0.0
	set_process(true)
	_slots[slot].queue_redraw()
