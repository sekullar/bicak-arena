extends Control
## Cartoon FPS ability bar matching UiStyle: 3 ability slots (C, Q, E) + segmented ultimate (X).

const CHAR_WINDY := 0
const CHAR_BULLI := 1
const CHAR_FOXI := 2
const CHAR_FISMO := 3
const CHAR_MORVI := 4
const CHAR_DRAK := 5
const CHAR_ZAPPI := 6
const CHAR_HANZ := 7
const CHAR_SHAD := 8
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
	var _box_style := StyleBoxFlat.new()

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

		var shake_x := 0.0
		if shake_timer > 0.0:
			var decay := shake_timer / 0.28
			shake_x = sin(shake_timer * 58.0) * 6.5 * decay

		var rect := Rect2(Vector2(shake_x + 3.0, 3.0), Vector2(w - 6.0, h - 8.0))
		var pulse := 0.5 + 0.5 * sin(pulse_phase)
		var on_cd := (not is_ultimate) and cooldown_left > 0.001 and cooldown_total > 0.001
		var ready_highlight := (is_ultimate and ult_ready) or (not is_ultimate and is_active)

		# Outer radiant glow halo when active or ultimate ready.
		if is_ultimate and ult_ready:
			var glow_col := Color(UiStyle.GOLD.r, UiStyle.GOLD.g, UiStyle.GOLD.b, 0.30 + 0.24 * pulse)
			_draw_rounded_box(rect.grow(5.0 + 2.0 * pulse), 16.0, glow_col)
			var glow_col2 := Color(glow_color.r, glow_color.g, glow_color.b, 0.26 + 0.18 * pulse)
			_draw_rounded_box(rect.grow(2.5), 14.0, glow_col2)
		elif is_active:
			var glow_col := Color(glow_color.r, glow_color.g, glow_color.b, 0.34 + 0.22 * pulse)
			_draw_rounded_box(rect.grow(4.0 + 1.5 * pulse), 15.0, glow_col)

		# Chunky bottom ink drop-lip matching UiStyle panels.
		var shadow_rect := Rect2(rect.position + Vector2(0.0, 4.0), rect.size)
		_draw_rounded_box(shadow_rect, 12.0, UiStyle.INK)

		# Main card border & interior background.
		var border_col := UiStyle.INK
		if denied_flash > 0.01:
			border_col = UiStyle.DANGER
		elif flash_timer > 0.01:
			border_col = UiStyle.GOLD.lerp(Color.WHITE, clampf(flash_timer * 2.5, 0.0, 1.0))
		elif is_ultimate and ult_ready:
			border_col = UiStyle.GOLD.lerp(Color.WHITE, 0.25 + 0.35 * pulse)
		elif is_active:
			border_col = glow_color.lerp(Color.WHITE, 0.25 * pulse)

		_draw_rounded_box(rect, 12.0, border_col)

		var inner := rect.grow(-3.0)
		var bg_col := Color(0.14, 0.19, 0.31, 0.96)
		if on_cd:
			bg_col = Color(0.09, 0.11, 0.18, 0.94)
		elif is_ultimate and ult_ready:
			bg_col = Color(0.24, 0.22, 0.18, 0.98).lerp(accent_color.darkened(0.35), 0.38)
		elif is_active:
			bg_col = accent_color.darkened(0.52)
		_draw_rounded_box(inner, 9.0, bg_col)

		# Top glossy cartoon sheen strip inside the slot.
		var sheen := Rect2(inner.position + Vector2(4.0, 3.0), Vector2(inner.size.x - 8.0, inner.size.y * 0.24))
		_draw_rounded_box(sheen, 5.0, Color(1.0, 1.0, 1.0, 0.10 if not on_cd else 0.04))

		# Draw custom cartoon vector icon centered in the slot.
		if plain:
			_draw_ability_icon(inner.get_center(), minf(inner.size.x, inner.size.y) * 0.36, 1.0, false)
			return
		var icon_center := inner.get_center() + Vector2(0.0, -3.0 if is_ultimate else 2.0)
		var icon_radius := minf(inner.size.x, inner.size.y) * (0.31 if is_ultimate else 0.34)
		var icon_alpha := 0.38 if on_cd else (0.58 if (is_ultimate and not ult_ready) else 1.0)
		_draw_ability_icon(icon_center, icon_radius, icon_alpha, ready_highlight)

		# Radial cooldown sweep + bold centered seconds readout (slots 0..2).
		if on_cd:
			var frac := clampf(cooldown_left / cooldown_total, 0.0, 1.0)
			_draw_radial_sweep(inner, frac)
			var cd_text := "%.1f" % cooldown_left if cooldown_left < 3.0 else "%d" % int(ceilf(cooldown_left))
			_draw_outlined_text(
				inner.get_center() + Vector2(0.0, 10.0),
				cd_text,
				24,
				UiStyle.TEXT_WHITE,
				5
			)

		# Segmented ultimate charge bar along bottom of X slot.
		if is_ultimate:
			_draw_ultimate_segments(inner, pulse)

		# Ready flash pop overlay.
		if flash_timer > 0.01:
			var fa := clampf(flash_timer / 0.34, 0.0, 1.0)
			_draw_rounded_box(inner, 9.0, Color(1.0, 0.96, 0.72, fa * 0.58))

		# Denied brief red flash overlay.
		if denied_flash > 0.01:
			_draw_rounded_box(inner, 9.0, Color(1.0, 0.18, 0.22, denied_flash * 0.42))

		# Key letter badge (C, Q, E, X) at top-left corner of slot.
		_draw_keycap(rect.position + Vector2(3.0, 3.0), ready_highlight)

	func _draw_keycap(pos: Vector2, lit: bool) -> void:
		var cap := Rect2(pos, Vector2(22.0, 21.0))
		_draw_rounded_box(cap, 6.0, UiStyle.INK)
		var fill := UiStyle.GOLD if (is_ultimate and ult_ready) else (accent_color if lit else Color(0.20, 0.26, 0.40, 1.0))
		_draw_rounded_box(cap.grow(-2.0), 4.0, fill)
		var text_col := UiStyle.INK if (is_ultimate and ult_ready) else UiStyle.TEXT_WHITE
		var outline_w := 0 if (is_ultimate and ult_ready) else 3
		_draw_outlined_text(cap.get_center() + Vector2(0.0, 4.5), key_letter, 13, text_col, outline_w)

	func _draw_radial_sweep(inner: Rect2, frac: float) -> void:
		var center := inner.get_center()
		var max_r := inner.size.length() * 0.52
		var steps := maxi(int(ceilf(frac * 28.0)), 3)
		var start_a := -PI * 0.5
		var end_a := start_a + frac * TAU

		var pts := PackedVector2Array()
		pts.append(center)
		for i in steps + 1:
			var a := lerpf(start_a, end_a, float(i) / float(steps))
			var pt := center + Vector2(cos(a), sin(a)) * max_r
			pt.x = clampf(pt.x, inner.position.x, inner.end.x)
			pt.y = clampf(pt.y, inner.position.y, inner.end.y)
			pts.append(pt)
		draw_colored_polygon(pts, Color(0.04, 0.05, 0.10, 0.68))

		# Bright sweep clock-hand line along the cooldown front.
		var edge_pt := center + Vector2(cos(end_a), sin(end_a)) * (minf(inner.size.x, inner.size.y) * 0.48)
		edge_pt.x = clampf(edge_pt.x, inner.position.x + 2.0, inner.end.x - 2.0)
		edge_pt.y = clampf(edge_pt.y, inner.position.y + 2.0, inner.end.y - 2.0)
		draw_line(center, edge_pt, accent_color.lightened(0.25), 2.5, true)

	func _draw_ultimate_segments(inner: Rect2, pulse: float) -> void:
		var seg_area := Rect2(
			Vector2(inner.position.x + 5.0, inner.end.y - 14.0),
			Vector2(inner.size.x - 10.0, 10.0)
		)
		var total := maxi(ult_needed, 1)
		var filled := clampi(ult_points, 0, total)

		if total <= 10:
			var gap := 3.0
			var seg_w := (seg_area.size.x - gap * float(total - 1)) / float(total)
			for i in total:
				var sx := seg_area.position.x + float(i) * (seg_w + gap)
				var s_rect := Rect2(Vector2(sx, seg_area.position.y), Vector2(seg_w, seg_area.size.y))
				_draw_rounded_box(s_rect, 3.0, UiStyle.INK)
				var is_filled := ult_ready or i < filled
				var col := Color(0.20, 0.24, 0.34, 1.0)
				if ult_ready:
					col = UiStyle.GOLD.lerp(Color.WHITE, 0.20 + 0.35 * pulse)
				elif is_filled:
					col = accent_color.lerp(UiStyle.GOLD, 0.45)
				_draw_rounded_box(s_rect.grow(-1.5), 2.0, col)
		else:
			_draw_rounded_box(seg_area, 4.0, UiStyle.INK)
			var track := seg_area.grow(-1.5)
			_draw_rounded_box(track, 3.0, Color(0.20, 0.24, 0.34, 1.0))
			var ratio := 1.0 if ult_ready else clampf(float(filled) / float(total), 0.0, 1.0)
			if ratio > 0.005:
				var fill_rect := Rect2(track.position, Vector2(track.size.x * ratio, track.size.y))
				var col := UiStyle.GOLD.lerp(Color.WHITE, 0.2 + 0.3 * pulse) if ult_ready else accent_color.lerp(UiStyle.GOLD, 0.45)
				_draw_rounded_box(fill_rect, 3.0, col)

		# Compact top-right counter (e.g. "4/6") or "HAZIR" tag when ultimate is ready.
		var badge_pos := Vector2(inner.end.x - 19.0, inner.position.y + 15.0)
		if ult_ready:
			_draw_outlined_text(badge_pos + Vector2(-9.0, 0.0), "HAZIR", 11, UiStyle.GOLD, 4)
		else:
			_draw_outlined_text(badge_pos, "%d/%d" % [filled, total], 12, UiStyle.TEXT_MUTED, 3)

	func _draw_ability_icon(center: Vector2, r: float, alpha: float, lit: bool) -> void:
		var primary := accent_color.lightened(0.18 if lit else 0.05)
		primary.a = alpha
		var bright := Color(0.96, 0.99, 1.0, alpha)
		var warm := UiStyle.GOLD
		warm.a = alpha
		var ink := Color(UiStyle.INK.r, UiStyle.INK.g, UiStyle.INK.b, alpha)

		match character:
			CHAR_WINDY:
				match slot_index:
					0:
						_icon_windy_tornado(center, r, primary, bright, ink)
					1:
						_icon_windy_wall_bounce(center, r, primary, bright, warm, ink)
					2:
						_icon_windy_sprint(center, r, primary, bright, warm, ink)
					_:
						_icon_windy_big_tornado(center, r, primary, bright, warm, ink)
			CHAR_BULLI:
				match slot_index:
					0:
						_icon_bulli_charge_horns(center, r, primary, bright, warm, ink)
					1:
						_icon_bulli_rage_fist(center, r, primary, bright, warm, ink)
					2:
						_icon_bulli_rock(center, r, primary, bright, warm, ink)
					_:
						_icon_bulli_ground_slam(center, r, primary, bright, warm, ink)
			CHAR_FOXI:
				match slot_index:
					0:
						_icon_foxi_decoy_masks(center, r, primary, bright, ink)
					1:
						_icon_foxi_fading_eye(center, r, primary, bright, ink)
					2:
						_icon_foxi_chain_hook(center, r, primary, bright, ink)
					_:
						_icon_foxi_shadow_slashes(center, r, primary, bright, ink)
			CHAR_MORVI:
				match slot_index:
					0:
						if overridden:
							_icon_morvi_soul_step(center, r, primary, bright, ink)
						else:
							_icon_morvi_phase(center, r, primary, bright, ink)
					1:
						_draw_crow(center + Vector2(0.0, 0.05) * r, r, primary, bright, warm, ink)
					2:
						_icon_morvi_flurry(center, r, primary, bright, ink)
					_:
						_icon_morvi_giant_crow(center, r, primary, bright, warm, ink)
			CHAR_DRAK:
				match slot_index:
					0:
						_icon_drak_claws(center, r, primary, bright, ink)
					1:
						_icon_drak_pounce(center, r, primary, bright, ink)
					2:
						_icon_drak_cloud(center, r, primary, bright, ink)
					_:
						_icon_drak_fangs(center, r, primary, bright, ink)
			CHAR_ZAPPI:
				match slot_index:
					0:
						_icon_zappi_orb(center, r, primary, bright, ink)
					1:
						_icon_zappi_dash(center, r, primary, bright, ink)
					2:
						_icon_zappi_thunder(center, r, primary, bright, ink)
					_:
						_icon_zappi_bounce(center, r, primary, bright, ink)
			CHAR_HANZ:
				match slot_index:
					0:
						_icon_hanz_dash(center, r, primary, bright, ink)
					1:
						_icon_hanz_guard(center, r, primary, bright, ink)
					2:
						_icon_hanz_twin_cut(center, r, primary, bright, ink)
					_:
						_icon_hanz_dragon(center, r, primary, bright, ink)
			CHAR_SHAD:
				match slot_index:
					0:
						_icon_shad_whirl(center, r, primary, bright, ink)
					1:
						_icon_shad_shade(center, r, primary, bright, ink)
					2:
						_icon_shad_sharpen(center, r, primary, bright, ink)
					_:
						_icon_shad_hunt(center, r, primary, bright, ink)
			_:
				match slot_index:
					0:
						_icon_fismo_lava_splash(center, r, primary, bright, warm, ink)
					1:
						_icon_fismo_flame_shield(center, r, primary, bright, warm, ink)
					2:
						_icon_fismo_flame_scythe(center, r, primary, bright, warm, ink)
					_:
						_icon_fismo_fire_beam(center, r, primary, bright, warm, ink)

	## Zigzag from one point to another with an ink border.
	func _draw_bolt(c: Vector2, r: float, points: Array, fill: Color, ink: Color, width: float) -> void:
		var line := PackedVector2Array()
		for point: Vector2 in points:
			line.append(c + point * r)
		draw_polyline(line, ink, width + 4.0, true)
		draw_polyline(line, fill, width, true)

	func _icon_zappi_orb(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for i in 6:
			var way := Vector2.from_angle(i * TAU / 6.0 + 0.3)
			var across := way.orthogonal() * 0.13
			_draw_bolt(c, r, [way * 0.44, way * 0.62 + across, way * 0.72 - across, way * 0.95], hi, ink, 2.0)
		draw_circle(c, 0.50 * r, ink)
		draw_circle(c, 0.42 * r, col)
		draw_circle(c + Vector2(-0.10, -0.12) * r, 0.18 * r, hi)

	func _icon_zappi_dash(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for row in 3:
			var y := -0.42 + row * 0.42
			_draw_bolt(c, r, [Vector2(-0.95 + row % 2 * 0.2, y), Vector2(-0.32, y)], hi, ink, 2.0)
		_draw_shape(c, r, [Vector2(0.95, 0.0), Vector2(0.18, -0.72), Vector2(0.28, -0.22), Vector2(-0.22, -0.34), Vector2(0.02, 0.0),
				Vector2(-0.22, 0.34), Vector2(0.28, 0.22), Vector2(0.18, 0.72)], col, ink)

	func _icon_zappi_thunder(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		var ring := PackedVector2Array()
		for i in 25:
			ring.append(c + Vector2(cos(i * TAU / 24.0) * 0.80, 0.66 + sin(i * TAU / 24.0) * 0.24) * r)
		draw_polyline(ring, ink, 6.0, true)
		draw_polyline(ring, hi, 2.4, true)
		_draw_shape(c, r, [Vector2(0.22, -1.0), Vector2(-0.44, 0.0), Vector2(-0.06, 0.0), Vector2(-0.18, 0.72), Vector2(0.46, -0.24),
				Vector2(0.08, -0.24), Vector2(0.52, -1.0)], col, ink)

	func _icon_zappi_bounce(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		_draw_shape(c, r, [Vector2(0.72, -0.92), Vector2(0.94, -0.92), Vector2(0.94, 0.92), Vector2(0.72, 0.92)], hi, ink)
		_draw_bolt(c, r, [Vector2(-0.92, -0.66), Vector2(-0.34, -0.62), Vector2(-0.44, -0.32), Vector2(0.62, 0.0)], col, ink, 4.5)
		_draw_bolt(c, r, [Vector2(0.62, 0.0), Vector2(-0.24, 0.24), Vector2(-0.12, 0.50), Vector2(-0.60, 0.62)], col, ink, 4.5)
		_draw_shape(c, r, [Vector2(-0.98, 0.70), Vector2(-0.56, 0.34), Vector2(-0.46, 0.92)], col, ink)

	## Curved sword from the hilt at `from` to the point at `to`.
	func _draw_katana(c: Vector2, r: float, from: Vector2, to: Vector2, bend: float, fill: Color, ink: Color) -> void:
		var along := to - from
		var side := along.orthogonal().normalized()
		var shape: Array = []
		for i in 9:
			var t := i / 8.0
			shape.append(from + along * t + side * (sin(t * PI) * bend - 0.09 * (1.0 - t)))
		for i in 9:
			var t := 1.0 - i / 8.0
			shape.append(from + along * t + side * (sin(t * PI) * bend + 0.09 * (1.0 - t * 0.9)))
		_draw_shape(c, r, shape, fill, ink, 2.0)
		draw_line(c + (from - along * 0.22) * r, c + from * r, ink, 7.0, true)
		draw_line(c + (from - side * 0.2) * r, c + (from + side * 0.2) * r, ink, 6.0, true)
		draw_line(c + (from - side * 0.15) * r, c + (from + side * 0.15) * r, UiStyle.GOLD, 3.0, true)

	func _icon_hanz_dash(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for y: float in [-0.52, -0.16, 0.20]:
			draw_line(c + Vector2(-0.95, y + 0.36) * r, c + Vector2(-0.2, y) * r, ink, 7.0, true)
			draw_line(c + Vector2(-0.95, y + 0.36) * r, c + Vector2(-0.2, y) * r, col, 3.5, true)
		_draw_katana(c, r, Vector2(-0.30, 0.62), Vector2(0.92, -0.80), 0.16, hi, ink)

	func _icon_hanz_guard(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		_draw_shape(c, r, [Vector2(0.0, -0.98), Vector2(0.80, -0.62), Vector2(0.70, 0.30), Vector2(0.0, 0.98), Vector2(-0.70, 0.30), Vector2(-0.80, -0.62)], col, ink)
		_draw_katana(c, r, Vector2(-0.55, 0.42), Vector2(0.72, -0.52), 0.12, hi, ink)

	func _icon_hanz_twin_cut(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for part: Array in [[0.0, col], [PI * 0.5, hi]]:
			var shape: Array = []
			for i in 11:
				var x := lerpf(-1.0, 1.0, i / 10.0)
				shape.append(Vector2(x, -0.34 * (1.0 - x * x)).rotated(part[0]))
			for i in range(1, 10):
				var x := lerpf(1.0, -1.0, i / 10.0)
				shape.append(Vector2(x, 0.02 * (1.0 - x * x)).rotated(part[0]))
			_draw_shape(c, r, shape, part[1], ink, 2.2)

	## Coiled dragon with an open mouth.
	func _icon_hanz_dragon(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		var body := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			body.append(c + Vector2(cos(t * TAU * 1.15 + 1.9), sin(t * TAU * 1.15 + 1.9)) * lerpf(0.26, 0.80, t) * r)
		draw_polyline(body, ink, 15.0, true)
		draw_polyline(body, col, 9.5, true)
		var head := Vector2(cos(TAU * 1.15 + 1.9), sin(TAU * 1.15 + 1.9)) * 0.80
		_draw_shape(c, r, [head + Vector2(-0.24, 0.10), head + Vector2(-0.10, -0.26), head + Vector2(0.24, -0.26), head + Vector2(0.66, -0.06), head + Vector2(0.28, 0.02),
				head + Vector2(0.58, 0.20), head + Vector2(0.10, 0.24)], col, ink, 2.2)
		for x: float in [-0.12, 0.08]:
			_draw_shape(c, r, [head + Vector2(x, -0.22), head + Vector2(x - 0.24, -0.62), head + Vector2(x + 0.12, -0.26)], hi, ink, 1.6)
		draw_circle(c + (head + Vector2(0.14, -0.10)) * r, 0.07 * r, hi)

	func _icon_shad_whirl(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for i in 3:
			var shape: Array = []
			for k in 9:
				var a := k / 8.0 * 1.7
				shape.append(Vector2.from_angle(a) * lerpf(0.92, 0.98, k / 8.0))
			for k in range(1, 9):
				var a := (1.0 - k / 8.0) * 1.7
				shape.append(Vector2.from_angle(a) * lerpf(0.90, 0.44, sin(k / 8.0 * PI * 0.62)))
			_draw_shape(c, r, shape.map(func(p: Vector2) -> Vector2: return p.rotated(TAU * i / 3.0)), hi if i == 0 else col, ink, 2.0)

	func _draw_hooded(c: Vector2, r: float, fill: Color, eyes: Color, ink: Color) -> void:
		_draw_shape(c, r, [Vector2(0.0, -0.95), Vector2(0.34, -0.60), Vector2(0.32, -0.20), Vector2(0.72, 0.10), Vector2(0.60, 0.92), Vector2(-0.60, 0.92), Vector2(-0.72, 0.10),
				Vector2(-0.32, -0.20), Vector2(-0.34, -0.60)], fill, ink, 2.2)
		for side: float in [-1.0, 1.0]:
			_draw_shape(c, r, [Vector2(side * 0.04, -0.38), Vector2(side * 0.25, -0.54), Vector2(side * 0.22, -0.38)], eyes, eyes, 1.0)

	func _icon_shad_shade(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		if overridden:
			# Jump to the shadow.
			_draw_hooded(c + Vector2(0.34, 0.0) * r, r * 0.86, col, hi, ink)
			_draw_shape(c, r, [Vector2(-0.98, 0.16), Vector2(-0.50, 0.16), Vector2(-0.50, -0.06), Vector2(-0.12, 0.30), Vector2(-0.50, 0.66), Vector2(-0.50, 0.44), Vector2(-0.98, 0.44)], hi, ink, 2.0)
			return
		_draw_hooded(c + Vector2(-0.30, 0.0) * r, r * 0.88, hi, ink, ink)
		_draw_hooded(c + Vector2(0.30, 0.0) * r, r * 0.92, col.darkened(0.45), hi, ink)

	func _icon_shad_sharpen(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for side: float in [-1.0, 1.0]:
			_draw_shape(c, r, [Vector2(side * 0.72, 0.94), Vector2(side * 0.46, 0.62), Vector2(side * -0.42, -0.60), Vector2(side * -0.82, -0.98), Vector2(side * -0.18, -0.70),
					Vector2(side * 0.72, 0.44), Vector2(side * 0.94, 0.72)], col if side < 0.0 else hi, ink, 2.0)
		for i in 5:
			var way := Vector2.from_angle(-PI * 0.5 + (i - 2) * 0.42)
			draw_line(c + way * 0.36 * r, c + way * (0.70 if i % 2 == 0 else 0.54) * r, hi, 2.2, true)

	func _icon_shad_hunt(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		_draw_hooded(c + Vector2(-0.52, 0.12) * r, r * 0.68, col.darkened(0.55), hi, ink)
		_draw_hooded(c + Vector2(0.52, 0.12) * r, r * 0.68, col.darkened(0.55), hi, ink)
		_draw_hooded(c + Vector2(0.0, -0.22) * r, r * 0.68, col.darkened(0.35), hi, ink)
		_draw_hooded(c + Vector2(0.0, 0.22) * r, r * 0.74, col, ink, ink)

	func _draw_shape(c: Vector2, r: float, points: Array, fill: Color, ink: Color, width := 2.6) -> void:
		var shape := PackedVector2Array()
		for point: Vector2 in points:
			shape.append(c + point * r)
		draw_colored_polygon(shape, fill)
		shape.append(shape[0])
		draw_polyline(shape, ink, width, true)

	## Three claw marks inside a turning arrow.
	func _icon_drak_claws(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for pass_: Array in [[ink, 7.0], [col, 4.0]]:
			draw_arc(c, 0.92 * r, -0.3, TAU - 1.1, 40, pass_[0], pass_[1], true)
		_draw_shape(c, r, [Vector2(0.18, -0.98), Vector2(0.78, -0.86), Vector2(0.36, -0.42)], col, ink, 2.0)
		for i in 3:
			var x := -0.38 + i * 0.34
			_draw_shape(c, r, [Vector2(x + 0.24, -0.5), Vector2(x + 0.2, 0.05), Vector2(x - 0.12, 0.58), Vector2(x - 0.02, 0.0)], hi, ink, 1.8)

	## Flying bat with speed lines.
	func _icon_drak_pounce(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for y: float in [0.5, 0.72, 0.94]:
			draw_line(c + Vector2(-0.95 + y * 0.3, y) * r, c + Vector2(-0.15 + y * 0.2, y - 0.2) * r, Color(col, col.a * 0.8), 3.0, true)
		_draw_bat(c + Vector2(0.05, -0.12) * r, r, col, hi, ink)

	func _draw_bat(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for side: float in [-1.0, 1.0]:
			_draw_shape(c, r, [Vector2(side * 0.14, -0.1), Vector2(side * 0.5, -0.58), Vector2(side * 1.0, -0.42), Vector2(side * 0.96, 0.16),
					Vector2(side * 0.74, -0.04), Vector2(side * 0.56, 0.26), Vector2(side * 0.38, 0.06), Vector2(side * 0.16, 0.34)], col, ink)
		_draw_shape(c, r, [Vector2(-0.24, -0.62), Vector2(-0.1, -0.34), Vector2(0.1, -0.34), Vector2(0.24, -0.62), Vector2(0.24, 0.1),
				Vector2(0.0, 0.52), Vector2(-0.24, 0.1)], col.darkened(0.3), ink)
		for side: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(side * 0.1, -0.1) * r, 0.065 * r, hi)

	## Cloud that drips.
	func _icon_drak_cloud(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		var lumps := [Vector3(-0.5, -0.12, 0.38), Vector3(0.0, -0.4, 0.46), Vector3(0.5, -0.12, 0.38), Vector3(0.0, 0.02, 0.4)]
		for lump: Vector3 in lumps:
			draw_circle(c + Vector2(lump.x, lump.y) * r, lump.z * r + 2.6, ink)
		for lump: Vector3 in lumps:
			draw_circle(c + Vector2(lump.x, lump.y) * r, lump.z * r, col)
		draw_arc(c + Vector2(0.0, -0.4) * r, 0.3 * r, PI * 1.05, PI * 1.6, 12, hi, 3.0, true)
		for drop: Vector2 in [Vector2(-0.5, 0.5), Vector2(0.0, 0.66), Vector2(0.5, 0.5)]:
			_draw_shape(c + drop * r, r, [Vector2(0.0, -0.24), Vector2(0.14, 0.06), Vector2(0.08, 0.22), Vector2(-0.08, 0.22), Vector2(-0.14, 0.06)], hi, ink, 1.8)

	## Open mouth with two long fangs and a drop.
	func _icon_drak_fangs(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		_draw_shape(c, r, [Vector2(-1.0, -0.5), Vector2(-0.45, -0.82), Vector2(0.0, -0.62), Vector2(0.45, -0.82), Vector2(1.0, -0.5),
				Vector2(0.66, 0.34), Vector2(0.0, 0.62), Vector2(-0.66, 0.34)], col, ink)
		_draw_shape(c, r, [Vector2(-0.76, -0.4), Vector2(0.0, -0.36), Vector2(0.76, -0.4), Vector2(0.48, 0.16), Vector2(0.0, 0.34),
				Vector2(-0.48, 0.16)], col.darkened(0.72), ink, 1.8)
		for side: float in [-1.0, 1.0]:
			_draw_shape(c, r, [Vector2(side * 0.24, -0.4), Vector2(side * 0.58, -0.41), Vector2(side * 0.40, 0.3)], hi, ink, 1.8)
		_draw_shape(c, r, [Vector2(0.4, 0.42), Vector2(0.54, 0.76), Vector2(0.4, 0.96), Vector2(0.26, 0.76)], hi.lerp(col, 0.5), ink, 1.8)

	## Shadow figure stepping out of a wall.
	func _icon_morvi_phase(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		var wall := Color(0.55, 0.52, 0.66, col.a)
		_draw_shape(c, r, [Vector2(-0.2, -0.95), Vector2(0.28, -0.95), Vector2(0.28, 0.95), Vector2(-0.2, 0.95)], wall, ink)
		for y: float in [-0.48, 0.0, 0.48]:
			draw_line(c + Vector2(-0.2, y) * r, c + Vector2(0.28, y) * r, ink, 2.0)
		for y: float in [-0.35, 0.05, 0.45]:
			draw_line(c + Vector2(-0.98, y) * r, c + Vector2(-0.42, y) * r, Color(col, col.a * 0.7), 3.0, true)
		_draw_shape(c, r, [Vector2(-0.18, 0.9), Vector2(-0.12, -0.05), Vector2(0.12, -0.3), Vector2(0.5, -0.3),
				Vector2(0.78, 0.0), Vector2(0.86, 0.9), Vector2(0.6, 0.72), Vector2(0.36, 0.92), Vector2(0.1, 0.72)], col, ink)
		draw_circle(c + Vector2(0.32, -0.5) * r, 0.33 * r + 2.0, ink)
		draw_circle(c + Vector2(0.32, -0.5) * r, 0.33 * r, col)
		_draw_shape(c, r, [Vector2(0.52, -0.66), Vector2(0.98, -0.42), Vector2(0.56, -0.36)], hi, ink, 1.8)
		draw_circle(c + Vector2(0.4, -0.54) * r, 0.07 * r, hi)

	## Crow with spread wings, seen from the front.
	func _draw_crow(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		for side: float in [-1.0, 1.0]:
			_draw_shape(c, r, [Vector2(side * 0.12, -0.12), Vector2(side * 0.5, -0.62), Vector2(side * 1.0, -0.66),
					Vector2(side * 0.92, -0.22), Vector2(side * 0.74, -0.3), Vector2(side * 0.7, 0.08), Vector2(side * 0.5, -0.04),
					Vector2(side * 0.42, 0.32), Vector2(side * 0.14, 0.28)], col, ink)
			draw_line(c + Vector2(side * 0.24, -0.16) * r, c + Vector2(side * 0.84, -0.54) * r, hi, 1.6, true)
		_draw_shape(c, r, [Vector2(-0.22, 0.4), Vector2(-0.3, 0.92), Vector2(0.0, 0.76), Vector2(0.3, 0.92), Vector2(0.22, 0.4)], col, ink)
		_draw_shape(c, r, [Vector2(0.0, -0.74), Vector2(0.2, -0.5), Vector2(0.26, 0.1), Vector2(0.0, 0.62), Vector2(-0.26, 0.1),
				Vector2(-0.2, -0.5)], col.darkened(0.25), ink)
		_draw_shape(c, r, [Vector2(-0.1, -0.4), Vector2(0.1, -0.4), Vector2(0.0, -0.08)], gold, ink, 1.6)
		for side: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(side * 0.1, -0.5) * r, 0.055 * r, hi)

	## Three big crescent cuts, one behind the other, with speed lines.
	func _icon_morvi_flurry(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		for y: float in [-0.5, 0.0, 0.5]:
			draw_line(c + Vector2(-1.0, y) * r, c + Vector2(-0.6, y) * r, Color(col, col.a * 0.8), 3.0, true)
		for i in 3:
			var at := c + Vector2(-0.72 + i * 0.5, 0.0) * r
			var size := (0.7 + i * 0.13) * r
			var blade := PackedVector2Array()
			for k in 11:
				var angle := lerpf(-1.4, 1.4, k / 10.0)
				blade.append(at + Vector2(cos(angle) * 0.68, sin(angle)) * size)
			for k in range(9, 0, -1):
				var angle := lerpf(-1.4, 1.4, k / 10.0)
				blade.append(at + Vector2(cos(angle) * 0.68 - 0.42 * cos(angle * 1.1), sin(angle)) * size)
			draw_colored_polygon(blade, hi if i == 2 else col)
			blade.append(blade[0])
			draw_polyline(blade, ink, 2.2, true)

	## Crow head over crossed slashes.
	func _icon_morvi_giant_crow(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		for side: float in [-1.0, 1.0]:
			_draw_shape(c, r, [Vector2(side * 1.05, -0.95), Vector2(side * 0.16, 0.18), Vector2(-side * 1.0, 0.9),
					Vector2(-side * 0.16, -0.12)], hi, ink, 2.0)
		_draw_shape(c, r, [Vector2(-0.7, 0.66), Vector2(-0.74, 0.1), Vector2(-0.98, -0.12), Vector2(-0.62, -0.2), Vector2(-0.7, -0.56),
				Vector2(-0.3, -0.5), Vector2(0.06, -0.66), Vector2(0.36, -0.36), Vector2(0.36, 0.1), Vector2(0.06, 0.34), Vector2(0.0, 0.7),
				Vector2(-0.24, 0.52), Vector2(-0.42, 0.8)], col, ink)
		_draw_shape(c, r, [Vector2(0.28, -0.4), Vector2(0.7, -0.3), Vector2(1.05, 0.2), Vector2(0.6, 0.06), Vector2(0.28, 0.12)], gold, ink, 2.2)
		draw_circle(c + Vector2(0.06, -0.24) * r, 0.14 * r + 1.6, ink)
		draw_circle(c + Vector2(0.06, -0.24) * r, 0.14 * r, hi)

	## Teleport to the place of the kill.
	func _icon_morvi_soul_step(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		draw_arc(c + Vector2(0.0, 0.66) * r, 0.5 * r, 0.0, TAU, 28, ink, 5.0, true)
		draw_arc(c + Vector2(0.0, 0.66) * r, 0.5 * r, 0.0, TAU, 28, col, 2.6, true)
		_draw_shape(c, r, [Vector2(-0.18, 0.02), Vector2(0.18, 0.02), Vector2(0.18, 0.32), Vector2(0.42, 0.32), Vector2(0.0, 0.8),
				Vector2(-0.42, 0.32), Vector2(-0.18, 0.32)], hi, ink)
		_draw_crow(c + Vector2(0.0, -0.42) * r, r * 0.62, col, hi, hi, ink)

	func _icon_windy_tornado(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		# Chunky cartoon swirling funnel made of 4 stacked tapered bands + curved tip.
		var bands: Array = [
			[Vector2(0.0, -0.68), 0.95, 0.24],
			[Vector2(0.06, -0.26), 0.72, 0.22],
			[Vector2(-0.08, 0.16), 0.48, 0.20],
			[Vector2(0.04, 0.56), 0.24, 0.17],
		]
		for b in bands:
			var off: Vector2 = b[0]
			var bw: float = float(b[1]) * r
			var bh: float = float(b[2]) * r
			var pt := c + off * r
			_draw_capsule_h(pt, bw, bh, ink, 3.0)
			_draw_capsule_h(pt, bw - 2.0, bh - 2.0, col, 0.0)
			draw_line(
				pt + Vector2(-bw * 0.55, -bh * 0.22),
				pt + Vector2(bw * 0.45, -bh * 0.22),
				hi, 2.2, true
			)
		# Whipping funnel tail curl at bottom.
		var tail := PackedVector2Array([
			c + Vector2(0.05, 0.66) * r,
			c + Vector2(-0.18, 0.88) * r,
			c + Vector2(0.14, 0.96) * r,
		])
		draw_polyline(tail, ink, 5.5, true)
		draw_polyline(tail, hi, 2.5, true)

	func _icon_windy_wall_bounce(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		# Solid vertical wall bar on left side.
		var wall := Rect2(c + Vector2(-0.92, -0.82) * r, Vector2(0.32 * r, 1.64 * r))
		_draw_rounded_box(wall, 4.0, ink)
		_draw_rounded_box(wall.grow(-2.0), 3.0, Color(0.56, 0.66, 0.84, col.a))

		# Impact puff ring on the wall face.
		draw_arc(c + Vector2(-0.56, 0.05) * r, 0.34 * r, -PI * 0.42, PI * 0.42, 10, ink, 5.5, true)
		draw_arc(c + Vector2(-0.56, 0.05) * r, 0.34 * r, -PI * 0.42, PI * 0.42, 10, hi, 2.5, true)

		# Incoming & ricochet bounce chevron arrow springing off the wall.
		var path := PackedVector2Array([
			c + Vector2(0.45, 0.72) * r,
			c + Vector2(-0.44, 0.05) * r,
			c + Vector2(0.62, -0.62) * r,
		])
		draw_polyline(path, ink, 8.5, true)
		draw_polyline(path, col, 4.5, true)

		# Arrowhead pointing up-right away from wall.
		var tip := c + Vector2(0.84, -0.76) * r
		var head := PackedVector2Array([
			tip,
			c + Vector2(0.32, -0.78) * r,
			c + Vector2(0.68, -0.26) * r,
		])
		_draw_outlined_poly(head, gold, ink, 2.8)

	func _icon_windy_sprint(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		# Speed streaks trailing left.
		for sy in [-0.46, 0.0, 0.46]:
			var p0 := c + Vector2(-0.98, sy) * r
			var p1 := c + Vector2(-0.22, sy) * r
			draw_line(p0, p1, ink, 6.0, true)
			draw_line(p0 + Vector2(1.5, 0.0), p1 - Vector2(1.5, 0.0), hi, 2.8, true)

		# Double forward-charging wind chevrons.
		for ox in [-0.12, 0.38]:
			var chev := PackedVector2Array([
				c + Vector2(ox - 0.24, -0.74) * r,
				c + Vector2(ox + 0.32, 0.0) * r,
				c + Vector2(ox - 0.24, 0.74) * r,
				c + Vector2(ox + 0.02, 0.74) * r,
				c + Vector2(ox + 0.58, 0.0) * r,
				c + Vector2(ox + 0.02, -0.74) * r,
			])
			_draw_outlined_poly(chev, gold if ox > 0.0 else col, ink, 2.6)

	func _icon_windy_big_tornado(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		# Towering multi-tiered storm vortex with dark storm cloud crown + bright turquoise core.
		var dark_storm := Color(0.14, 0.32, 0.52, col.a)
		# Storm cloud crown puffs at top.
		for pt_data in [
			[Vector2(-0.54, -0.64), 0.34],
			[Vector2(0.54, -0.64), 0.34],
			[Vector2(0.0, -0.72), 0.42],
		]:
			var p := c + (pt_data[0] as Vector2) * r
			var pr := float(pt_data[1]) * r
			draw_circle(p, pr + 2.4, ink)
			draw_circle(p, pr, dark_storm)

		# Massive tapered cyclone silhouette + bright swirl bands.
		var body := PackedVector2Array([
			c + Vector2(-0.82, -0.44) * r,
			c + Vector2(0.82, -0.44) * r,
			c + Vector2(0.42, 0.32) * r,
			c + Vector2(0.08, 0.90) * r,
			c + Vector2(-0.14, 0.90) * r,
			c + Vector2(-0.46, 0.28) * r,
		])
		_draw_outlined_poly(body, col, ink, 3.0)

		# Bright diagonal storm bands cutting across the funnel.
		for b in [
			[Vector2(-0.68, -0.30), Vector2(0.66, -0.18)],
			[Vector2(-0.48, 0.06), Vector2(0.46, 0.16)],
			[Vector2(-0.26, 0.42), Vector2(0.28, 0.50)],
		]:
			draw_line(c + (b[0] as Vector2) * r, c + (b[1] as Vector2) * r, hi, 3.0, true)

		# Orbiting golden debris sparks around the cyclone.
		var sparks: Array[Vector2] = [Vector2(-0.92, -0.05), Vector2(0.88, -0.12), Vector2(0.68, 0.48)]
		for sp in sparks:
			var p := c + sp * r
			draw_circle(p, 3.6, ink)
			draw_circle(p, 2.0, gold)

	func _icon_bulli_charge_horns(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		var horn_ivory := Color(0.98, 0.92, 0.76, col.a)
		# Twin sweeping bull horns curving outward and upward.
		for side in [-1.0, 1.0]:
			var horn := PackedVector2Array([
				c + Vector2(side * 0.22, 0.12) * r,
				c + Vector2(side * 0.72, 0.06) * r,
				c + Vector2(side * 1.02, -0.34) * r,
				c + Vector2(side * 0.84, -0.82) * r,
				c + Vector2(side * 0.72, -0.40) * r,
				c + Vector2(side * 0.48, -0.16) * r,
				c + Vector2(side * 0.18, -0.14) * r,
			])
			_draw_outlined_poly(horn, horn_ivory, ink, 2.8)

		# Bold red-orange armored brow shield between the horns.
		var brow := PackedVector2Array([
			c + Vector2(-0.34, -0.22) * r,
			c + Vector2(0.34, -0.22) * r,
			c + Vector2(0.24, 0.42) * r,
			c + Vector2(0.0, 0.56) * r,
			c + Vector2(-0.24, 0.42) * r,
		])
		_draw_outlined_poly(brow, col, ink, 2.8)

		# Forward charge shockwave arc below the horns.
		draw_arc(c + Vector2(0.0, 0.22) * r, 0.62 * r, PI * 0.18, PI * 0.82, 12, ink, 6.0, true)
		draw_arc(c + Vector2(0.0, 0.22) * r, 0.62 * r, PI * 0.18, PI * 0.82, 12, gold, 3.0, true)
		draw_line(c + Vector2(-0.14, -0.02) * r, c + Vector2(0.14, -0.02) * r, hi, 2.2, true)

	func _icon_bulli_rage_fist(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		# Radiating fiery rage burst rays behind the fist.
		for i in 7:
			var a := -PI + PI * float(i) / 6.0
			var p0 := c + Vector2(cos(a), sin(a)) * (0.56 * r)
			var p1 := c + Vector2(cos(a), sin(a)) * (0.98 * r)
			draw_line(p0, p1, ink, 5.5, true)
			draw_line(p0, p1, gold, 2.6, true)

		# Chunky cartoon clenched fist silhouette.
		var fist := PackedVector2Array([
			c + Vector2(-0.56, -0.34) * r,
			c + Vector2(-0.42, -0.58) * r,
			c + Vector2(0.46, -0.58) * r,
			c + Vector2(0.58, -0.24) * r,
			c + Vector2(0.50, 0.36) * r,
			c + Vector2(0.28, 0.56) * r,
			c + Vector2(0.28, 0.84) * r,
			c + Vector2(-0.28, 0.84) * r,
			c + Vector2(-0.28, 0.56) * r,
			c + Vector2(-0.56, 0.28) * r,
		])
		_draw_outlined_poly(fist, col, ink, 3.0)

		# Knuckle crease lines + thumb tuck for instant fist readability.
		for kx in [-0.22, 0.04, 0.30]:
			draw_line(c + Vector2(kx, -0.54) * r, c + Vector2(kx, -0.08) * r, ink, 2.4, true)
		draw_line(c + Vector2(-0.48, 0.02) * r, c + Vector2(0.22, 0.02) * r, ink, 2.8, true)
		draw_line(c + Vector2(-0.34, -0.44) * r, c + Vector2(0.32, -0.44) * r, hi, 2.2, true)

	func _icon_bulli_rock(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		var stone := Color(0.68, 0.55, 0.44, col.a)
		var stone_dark := Color(0.46, 0.36, 0.30, col.a)

		# Motion swoosh trails on top-left showing hurled boulder.
		draw_arc(c, 0.92 * r, PI * 0.85, PI * 1.38, 10, ink, 5.0, true)
		draw_arc(c, 0.92 * r, PI * 0.85, PI * 1.38, 10, gold, 2.4, true)

		# Chunky octagonal faceted cartoon boulder.
		var rock := PackedVector2Array([
			c + Vector2(-0.34, -0.74) * r,
			c + Vector2(0.38, -0.70) * r,
			c + Vector2(0.78, -0.18) * r,
			c + Vector2(0.68, 0.48) * r,
			c + Vector2(0.14, 0.78) * r,
			c + Vector2(-0.54, 0.64) * r,
			c + Vector2(-0.78, 0.08) * r,
			c + Vector2(-0.64, -0.46) * r,
		])
		_draw_outlined_poly(rock, stone, ink, 3.0)

		# Shaded lower-right facet + bright upper highlight facet + crack line.
		var shade_poly := PackedVector2Array([
			c + Vector2(0.74, -0.14) * r,
			c + Vector2(0.64, 0.46) * r,
			c + Vector2(0.14, 0.74) * r,
			c + Vector2(-0.46, 0.58) * r,
			c + Vector2(0.08, 0.14) * r,
		])
		draw_colored_polygon(shade_poly, stone_dark)

		var crack := PackedVector2Array([
			c + Vector2(-0.32, -0.28) * r,
			c + Vector2(0.06, 0.06) * r,
			c + Vector2(-0.10, 0.42) * r,
		])
		draw_polyline(crack, ink, 2.6, true)
		draw_line(c + Vector2(-0.36, -0.48) * r, c + Vector2(0.22, -0.46) * r, hi, 2.6, true)

	func _icon_bulli_ground_slam(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		var stone := Color(0.68, 0.54, 0.44, col.a)
		# Downward slam impact arrow / shockwave cone at top center.
		var arrow := PackedVector2Array([
			c + Vector2(-0.18, -0.92) * r,
			c + Vector2(0.18, -0.92) * r,
			c + Vector2(0.18, -0.34) * r,
			c + Vector2(0.40, -0.34) * r,
			c + Vector2(0.0, 0.14) * r,
			c + Vector2(-0.40, -0.34) * r,
			c + Vector2(-0.18, -0.34) * r,
		])
		_draw_outlined_poly(arrow, gold, ink, 2.8)

		# Erupting jagged cartoon rock spikes flanking the slam crater!
		for spike_pts in [
			[Vector2(-0.96, 0.74), Vector2(-0.74, -0.12), Vector2(-0.42, 0.74)],
			[Vector2(-0.56, 0.74), Vector2(-0.34, 0.14), Vector2(-0.10, 0.74)],
			[Vector2(0.10, 0.74), Vector2(0.34, 0.14), Vector2(0.56, 0.74)],
			[Vector2(0.42, 0.74), Vector2(0.74, -0.12), Vector2(0.96, 0.74)],
		]:
			var poly := PackedVector2Array([
				c + (spike_pts[0] as Vector2) * r,
				c + (spike_pts[1] as Vector2) * r,
				c + (spike_pts[2] as Vector2) * r,
			])
			_draw_outlined_poly(poly, stone, ink, 2.6)

		# Fiery shock floor line across the base.
		draw_line(c + Vector2(-0.98, 0.74) * r, c + Vector2(0.98, 0.74) * r, ink, 6.0, true)
		draw_line(c + Vector2(-0.92, 0.74) * r, c + Vector2(0.92, 0.74) * r, col, 3.0, true)
		draw_circle(c + Vector2(0.0, 0.66) * r, 3.5, hi)

	func _draw_fox_mask_shape(mc: Vector2, mr: float, fill: Color, eye_col: Color, ink: Color, outline_w: float) -> void:
		var poly := PackedVector2Array([
			mc + Vector2(-0.66, -0.88) * mr,
			mc + Vector2(-0.18, -0.40) * mr,
			mc + Vector2(0.18, -0.40) * mr,
			mc + Vector2(0.66, -0.88) * mr,
			mc + Vector2(0.76, -0.06) * mr,
			mc + Vector2(0.46, 0.42) * mr,
			mc + Vector2(0.0, 0.88) * mr,
			mc + Vector2(-0.46, 0.42) * mr,
			mc + Vector2(-0.76, -0.06) * mr,
		])
		_draw_outlined_poly(poly, fill, ink, outline_w)
		# Mischievous fox-slit eyes.
		for side in [-1.0, 1.0]:
			var eye := PackedVector2Array([
				mc + Vector2(side * 0.14, 0.02) * mr,
				mc + Vector2(side * 0.46, -0.14) * mr,
				mc + Vector2(side * 0.36, 0.14) * mr,
			])
			draw_colored_polygon(eye, eye_col)
		# Cheek accent whisker dots & snout dot.
		draw_circle(mc + Vector2(0.0, 0.56) * mr, maxf(mr * 0.12, 1.6), ink)

	func _icon_foxi_decoy_masks(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		var orange := Color(1.0, 0.56, 0.14, col.a)
		# Back faded decoy fox mask clearly offset up-left.
		var ghost_fill := Color(col.r, col.g, col.b, col.a * 0.50)
		var ghost_eye := Color(orange.r, orange.g, orange.b, col.a * 0.56)
		var ghost_ink := Color(ink.r, ink.g, ink.b, col.a * 0.58)
		_draw_fox_mask_shape(c + Vector2(-0.40, -0.22) * r, r * 0.64, ghost_fill, ghost_eye, ghost_ink, 2.2)

		# Crisp foreground kitsune mask offset down-right.
		var mask_ivory := Color(0.96, 0.92, 1.0, col.a)
		_draw_fox_mask_shape(c + Vector2(0.28, 0.18) * r, r * 0.70, mask_ivory, orange, ink, 2.8)
		# Violet brow crest diamond on foreground mask.
		var fc := c + Vector2(0.28, 0.18) * r
		var fr := r * 0.70
		var crest := PackedVector2Array([
			fc + Vector2(0.0, -0.34) * fr,
			fc + Vector2(0.16, -0.14) * fr,
			fc + Vector2(0.0, 0.04) * fr,
			fc + Vector2(-0.16, -0.14) * fr,
		])
		draw_colored_polygon(crest, col)
		draw_circle(c + Vector2(-0.78, 0.52) * r, 2.4, hi)

	func _icon_foxi_fading_eye(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		var orange := Color(1.0, 0.56, 0.14, col.a)
		var ghost_col := Color(col.r, col.g, col.b, col.a * 0.44)
		var ghost_ink := Color(ink.r, ink.g, ink.b, col.a * 0.50)

		# Solid left half of the stylized almond fox eye.
		var left_eye := PackedVector2Array([
			c + Vector2(-0.96, 0.0) * r,
			c + Vector2(-0.46, -0.52) * r,
			c + Vector2(0.06, -0.58) * r,
			c + Vector2(0.06, 0.58) * r,
			c + Vector2(-0.46, 0.52) * r,
		])
		draw_colored_polygon(left_eye, hi)

		# Fading translucent right half dissolving into shadow mist.
		var right_eye := PackedVector2Array([
			c + Vector2(0.04, -0.58) * r,
			c + Vector2(0.50, -0.44) * r,
			c + Vector2(0.86, 0.0) * r,
			c + Vector2(0.50, 0.44) * r,
			c + Vector2(0.04, 0.58) * r,
		])
		draw_colored_polygon(right_eye, ghost_col)

		# Bold dark outline on left, broken/fading dashes on right.
		var left_lid := PackedVector2Array([
			c + Vector2(0.08, -0.58) * r,
			c + Vector2(-0.46, -0.52) * r,
			c + Vector2(-0.96, 0.0) * r,
			c + Vector2(-0.46, 0.52) * r,
			c + Vector2(0.08, 0.58) * r,
		])
		draw_polyline(left_lid, ink, 3.2, true)
		draw_line(c + Vector2(0.24, -0.52) * r, c + Vector2(0.56, -0.36) * r, ghost_ink, 2.6, true)
		draw_line(c + Vector2(0.24, 0.52) * r, c + Vector2(0.56, 0.36) * r, ghost_ink, 2.6, true)

		# Glowing violet iris + vertical orange fox-slit pupil.
		draw_circle(c + Vector2(-0.08, 0.0) * r, 0.38 * r, ink)
		draw_circle(c + Vector2(-0.08, 0.0) * r, 0.31 * r, col)
		var slit := PackedVector2Array([
			c + Vector2(-0.08, -0.28) * r,
			c + Vector2(0.02, 0.0) * r,
			c + Vector2(-0.08, 0.28) * r,
			c + Vector2(-0.18, 0.0) * r,
		])
		draw_colored_polygon(slit, orange)

		# Drifting vanish smoke wisps peeling off the right corner.
		for w_data in [
			[Vector2(0.68, -0.26), 0.14],
			[Vector2(0.90, 0.04), 0.16],
			[Vector2(0.64, 0.32), 0.12],
		]:
			var wp := c + (w_data[0] as Vector2) * r
			var wr := float(w_data[1]) * r
			draw_circle(wp, wr + 1.4, ghost_ink)
			draw_circle(wp, wr, ghost_col)

	func _icon_foxi_chain_hook(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		var steel := Color(0.72, 0.68, 0.88, col.a)
		var orange := Color(1.0, 0.56, 0.14, col.a)

		# Three distinct diagonal chain link ovals leading up-right to the sickle hook.
		var link_centers: Array[Vector2] = [
			Vector2(-0.72, 0.70),
			Vector2(-0.44, 0.42),
			Vector2(-0.16, 0.14),
		]
		for i in link_centers.size():
			var lc := c + link_centers[i] * r
			var p0 := lc + Vector2(-0.14, 0.14) * r
			var p1 := lc + Vector2(0.14, -0.14) * r
			var perp := Vector2(0.11, 0.11) * r
			var ring := PackedVector2Array([
				p0 - perp, p1 - perp, p1 + perp, p0 + perp, p0 - perp,
			])
			draw_polyline(ring, ink, 5.2, true)
			draw_polyline(ring, steel if (i % 2 == 0) else col, 2.4, true)
			draw_line(p0, p1, hi, 1.4, true)

		# Curved menacing sickle hook at top-right.
		var hook_blade := PackedVector2Array([
			c + Vector2(0.02, -0.04) * r,
			c + Vector2(0.24, -0.46) * r,
			c + Vector2(0.68, -0.78) * r,
			c + Vector2(0.96, -0.58) * r,
			c + Vector2(0.86, -0.10) * r,
			c + Vector2(0.62, 0.18) * r,
			c + Vector2(0.62, -0.14) * r,
			c + Vector2(0.54, -0.44) * r,
			c + Vector2(0.28, -0.26) * r,
			c + Vector2(0.16, 0.08) * r,
		])
		_draw_outlined_poly(hook_blade, steel, ink, 2.8)
		# Glowing violet-white cutting edge along outer crescent.
		var edge := PackedVector2Array([
			c + Vector2(0.24, -0.42) * r,
			c + Vector2(0.64, -0.70) * r,
			c + Vector2(0.86, -0.52) * r,
			c + Vector2(0.76, -0.12) * r,
		])
		draw_polyline(edge, col, 4.2, true)
		draw_polyline(edge, hi, 1.8, true)
		# Collar ring where chain meets sickle.
		draw_circle(c + Vector2(0.08, 0.02) * r, 0.16 * r, ink)
		draw_circle(c + Vector2(0.08, 0.02) * r, 0.10 * r, orange)

	func _icon_foxi_shadow_slashes(c: Vector2, r: float, col: Color, hi: Color, ink: Color) -> void:
		var orange := Color(1.0, 0.56, 0.14, col.a)
		var deep := Color(0.46, 0.18, 0.78, col.a)

		# Three sweeping curved crescent slashes crossing sharply across the center.
		var slash_a := PackedVector2Array([
			c + Vector2(-0.90, -0.62) * r,
			c + Vector2(-0.26, -0.44) * r,
			c + Vector2(0.36, -0.02) * r,
			c + Vector2(0.88, 0.66) * r,
			c + Vector2(0.18, 0.22) * r,
			c + Vector2(-0.42, -0.20) * r,
		])
		var slash_b := PackedVector2Array([
			c + Vector2(0.90, -0.62) * r,
			c + Vector2(0.42, -0.20) * r,
			c + Vector2(-0.18, 0.22) * r,
			c + Vector2(-0.88, 0.66) * r,
			c + Vector2(-0.36, -0.02) * r,
			c + Vector2(0.26, -0.44) * r,
		])
		var slash_c := PackedVector2Array([
			c + Vector2(-0.94, 0.22) * r,
			c + Vector2(-0.32, -0.14) * r,
			c + Vector2(0.34, -0.16) * r,
			c + Vector2(0.94, 0.12) * r,
			c + Vector2(0.28, 0.06) * r,
			c + Vector2(-0.30, 0.08) * r,
		])
		_draw_outlined_poly(slash_a, deep, ink, 2.8)
		_draw_outlined_poly(slash_b, col, ink, 2.8)
		_draw_outlined_poly(slash_c, col.lightened(0.20), ink, 2.6)

		# Bright glowing inner crescent curves.
		draw_polyline(PackedVector2Array([
			c + Vector2(-0.70, -0.48) * r,
			c + Vector2(0.0, -0.08) * r,
			c + Vector2(0.66, 0.46) * r,
		]), hi, 2.5, true)
		draw_polyline(PackedVector2Array([
			c + Vector2(0.70, -0.48) * r,
			c + Vector2(0.0, -0.06) * r,
			c + Vector2(-0.66, 0.46) * r,
		]), hi, 2.5, true)
		draw_polyline(PackedVector2Array([
			c + Vector2(-0.70, 0.12) * r,
			c + Vector2(0.0, -0.04) * r,
			c + Vector2(0.70, 0.06) * r,
		]), hi, 2.2, true)

		# Glowing orange fox-fire sparks flanking the crossing crescents.
		var slash_sparks: Array[Vector2] = [
			Vector2(0.0, -0.68), Vector2(0.0, 0.66), Vector2(-0.78, -0.18), Vector2(0.78, -0.18)
		]
		for sp in slash_sparks:
			var p := c + sp * r
			draw_circle(p, 3.6, ink)
			draw_circle(p, 2.1, orange)

	func _icon_fismo_lava_splash(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		var deep_red := Color(0.86, 0.14, 0.06, col.a)

		# Outer molten erupting crown splash.
		var crown := PackedVector2Array([
			c + Vector2(-0.88, 0.72) * r,
			c + Vector2(-0.92, 0.12) * r,
			c + Vector2(-0.64, -0.34) * r,
			c + Vector2(-0.46, 0.16) * r,
			c + Vector2(-0.22, -0.56) * r,
			c + Vector2(0.0, -0.10) * r,
			c + Vector2(0.24, -0.62) * r,
			c + Vector2(0.46, 0.14) * r,
			c + Vector2(0.68, -0.30) * r,
			c + Vector2(0.92, 0.16) * r,
			c + Vector2(0.88, 0.72) * r,
		])
		_draw_outlined_poly(crown, deep_red, ink, 3.0)

		# Stepped orange mid-layer inside splash.
		var mid := PackedVector2Array([
			c + Vector2(-0.68, 0.64) * r,
			c + Vector2(-0.56, 0.06) * r,
			c + Vector2(-0.20, -0.32) * r,
			c + Vector2(0.0, 0.08) * r,
			c + Vector2(0.22, -0.36) * r,
			c + Vector2(0.56, 0.08) * r,
			c + Vector2(0.68, 0.64) * r,
		])
		draw_colored_polygon(mid, col)

		# Hot yellow molten core at base center.
		var hot := PackedVector2Array([
			c + Vector2(-0.36, 0.60) * r,
			c + Vector2(-0.16, 0.16) * r,
			c + Vector2(0.16, 0.16) * r,
			c + Vector2(0.36, 0.60) * r,
		])
		draw_colored_polygon(hot, gold)

		# Flying lava droplets arcing above the splash.
		for d_data in [
			[Vector2(-0.74, -0.66), 0.14],
			[Vector2(0.0, -0.82), 0.17],
			[Vector2(0.74, -0.64), 0.14],
		]:
			var dp := c + (d_data[0] as Vector2) * r
			var dr := float(d_data[1]) * r
			draw_circle(dp, dr + 2.2, ink)
			draw_circle(dp, dr, gold)
			draw_circle(dp + Vector2(-1.0, -1.0), dr * 0.42, hi)

	func _icon_fismo_flame_shield(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		var deep_red := Color(0.86, 0.14, 0.06, col.a)

		# Outer licking flame silhouette framing the shield dome.
		var flame_aura := PackedVector2Array([
			c + Vector2(0.0, -0.96) * r,
			c + Vector2(0.36, -0.68) * r,
			c + Vector2(0.84, -0.64) * r,
			c + Vector2(0.88, -0.02) * r,
			c + Vector2(0.62, 0.56) * r,
			c + Vector2(0.0, 0.94) * r,
			c + Vector2(-0.62, 0.56) * r,
			c + Vector2(-0.88, -0.02) * r,
			c + Vector2(-0.84, -0.64) * r,
			c + Vector2(-0.36, -0.68) * r,
		])
		_draw_outlined_poly(flame_aura, deep_red, ink, 3.0)

		# Bold armored flame-shield body.
		var shield := PackedVector2Array([
			c + Vector2(0.0, -0.68) * r,
			c + Vector2(0.62, -0.44) * r,
			c + Vector2(0.58, 0.16) * r,
			c + Vector2(0.0, 0.72) * r,
			c + Vector2(-0.58, 0.16) * r,
			c + Vector2(-0.62, -0.44) * r,
		])
		_draw_outlined_poly(shield, col, ink, 2.8)

		# Stepped bright yellow inner flame emblem inside the shield.
		var inner_flame := PackedVector2Array([
			c + Vector2(0.0, -0.44) * r,
			c + Vector2(0.32, 0.04) * r,
			c + Vector2(0.22, 0.34) * r,
			c + Vector2(0.0, 0.48) * r,
			c + Vector2(-0.22, 0.34) * r,
			c + Vector2(-0.32, 0.04) * r,
		])
		draw_colored_polygon(inner_flame, gold)
		draw_line(c + Vector2(0.0, -0.26) * r, c + Vector2(0.0, 0.24) * r, hi, 2.8, true)

	func _icon_fismo_flame_scythe(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		var steel := Color(0.52, 0.48, 0.58, col.a)
		var deep_red := Color(0.86, 0.14, 0.06, col.a)

		# Blazing flame crest trailing off the outer curved spine of the scythe blade.
		var flame_plume := PackedVector2Array([
			c + Vector2(-0.78, -0.14) * r,
			c + Vector2(-0.88, -0.62) * r,
			c + Vector2(-0.32, -0.84) * r,
			c + Vector2(0.06, -0.96) * r,
			c + Vector2(0.44, -0.80) * r,
			c + Vector2(0.84, -0.58) * r,
			c + Vector2(0.52, -0.30) * r,
			c + Vector2(-0.22, -0.40) * r,
		])
		_draw_outlined_poly(flame_plume, deep_red, ink, 2.6)
		var flame_inner := PackedVector2Array([
			c + Vector2(-0.62, -0.24) * r,
			c + Vector2(-0.30, -0.68) * r,
			c + Vector2(0.18, -0.74) * r,
			c + Vector2(0.60, -0.48) * r,
			c + Vector2(0.0, -0.46) * r,
		])
		draw_colored_polygon(flame_inner, col)

		# Long diagonal dark-iron scythe shaft.
		var shaft_a := c + Vector2(-0.44, 0.86) * r
		var shaft_b := c + Vector2(0.52, -0.54) * r
		draw_line(shaft_a, shaft_b, ink, 9.5, true)
		draw_line(shaft_a, shaft_b, Color(0.32, 0.22, 0.20, col.a), 4.6, true)

		# Sweeping curved war-scythe blade arcing left from top of shaft.
		var blade := PackedVector2Array([
			c + Vector2(0.56, -0.52) * r,
			c + Vector2(0.16, -0.64) * r,
			c + Vector2(-0.42, -0.52) * r,
			c + Vector2(-0.84, -0.02) * r,
			c + Vector2(-0.64, 0.24) * r,
			c + Vector2(-0.34, -0.14) * r,
			c + Vector2(0.14, -0.30) * r,
			c + Vector2(0.42, -0.28) * r,
		])
		_draw_outlined_poly(blade, steel, ink, 2.8)
		# Hot golden glowing edge along cutting curve.
		var edge := PackedVector2Array([
			c + Vector2(-0.68, 0.14) * r,
			c + Vector2(-0.38, -0.24) * r,
			c + Vector2(0.14, -0.38) * r,
		])
		draw_polyline(edge, gold, 3.6, true)
		draw_polyline(edge, hi, 1.6, true)

	func _icon_fismo_fire_beam(c: Vector2, r: float, col: Color, hi: Color, gold: Color, ink: Color) -> void:
		var deep_red := Color(0.86, 0.14, 0.06, col.a)

		# Thick roaring anime energy beam shooting from cupped blast sphere on left to right edge.
		var outer_beam := PackedVector2Array([
			c + Vector2(-0.42, -0.18) * r,
			c + Vector2(0.96, -0.52) * r,
			c + Vector2(0.96, 0.52) * r,
			c + Vector2(-0.42, 0.18) * r,
		])
		_draw_outlined_poly(outer_beam, deep_red, ink, 2.8)

		var mid_beam := PackedVector2Array([
			c + Vector2(-0.42, -0.14) * r,
			c + Vector2(0.94, -0.36) * r,
			c + Vector2(0.94, 0.36) * r,
			c + Vector2(-0.42, 0.14) * r,
		])
		draw_colored_polygon(mid_beam, col)

		var core_beam := PackedVector2Array([
			c + Vector2(-0.42, -0.08) * r,
			c + Vector2(0.94, -0.17) * r,
			c + Vector2(0.94, 0.17) * r,
			c + Vector2(-0.42, 0.08) * r,
		])
		draw_colored_polygon(core_beam, gold)
		draw_line(c + Vector2(-0.36, 0.0) * r, c + Vector2(0.92, 0.0) * r, hi, 3.0, true)

		# Spiralling flame rings wrapping the beam shaft.
		for rx: float in [0.12, 0.52]:
			var h_span := 0.34 + rx * 0.24
			draw_line(
				c + Vector2(rx - 0.10, -h_span) * r,
				c + Vector2(rx + 0.10, h_span) * r,
				ink, 5.4, true
			)
			draw_line(
				c + Vector2(rx - 0.10, -h_span) * r,
				c + Vector2(rx + 0.10, h_span) * r,
				gold, 2.4, true
			)

		# Flared blast ball & cupped hand silhouette at left origin.
		var orig := c + Vector2(-0.56, 0.0) * r
		draw_circle(orig, 0.38 * r, ink)
		draw_circle(orig, 0.30 * r, gold)
		draw_circle(orig, 0.18 * r, hi)
		# Stylized gauntlet palms cupping behind the energy orb.
		for side in [-1.0, 1.0]:
			var palm := PackedVector2Array([
				c + Vector2(-0.96, side * 0.16) * r,
				c + Vector2(-0.68, side * 0.44) * r,
				c + Vector2(-0.54, side * 0.32) * r,
				c + Vector2(-0.78, side * 0.08) * r,
			])
			_draw_outlined_poly(palm, col, ink, 2.2)

	func _draw_outlined_poly(pts: PackedVector2Array, fill: Color, ink: Color, width: float) -> void:
		draw_colored_polygon(pts, fill)
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, ink, width, true)

	func _draw_capsule_h(center: Vector2, half_w: float, half_h: float, col: Color, pad: float) -> void:
		var rect := Rect2(
			center - Vector2(half_w + pad, half_h + pad),
			Vector2((half_w + pad) * 2.0, (half_h + pad) * 2.0)
		)
		_draw_rounded_box(rect, minf(rect.size.y * 0.5, rect.size.x * 0.5), col)

	func _draw_rounded_box(rect: Rect2, radius: float, col: Color) -> void:
		_box_style.bg_color = col
		var cr := int(minf(radius, minf(rect.size.x, rect.size.y) * 0.5))
		_box_style.corner_radius_top_left = cr
		_box_style.corner_radius_top_right = cr
		_box_style.corner_radius_bottom_left = cr
		_box_style.corner_radius_bottom_right = cr
		draw_style_box(_box_style, rect)

	func _draw_outlined_text(pos: Vector2, text: String, font_size: int, color: Color, outline: int) -> void:
		var font := ThemeDB.fallback_font
		if font == null:
			return
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var draw_pos := Vector2(pos.x - text_size.x * 0.5, pos.y)
		if outline > 0:
			draw_string_outline(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, UiStyle.INK)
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
	_dev_tag.add_theme_stylebox_override("panel", UiStyle.make_panel(
		Color(0.24, 0.16, 0.08, 0.96), UiStyle.GOLD, 8, 2, 2, 10, 2
	))
	add_child(_dev_tag)

	var dev_lbl := Label.new()
	dev_lbl.text = "DEV MODE"
	dev_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(dev_lbl, 12, UiStyle.GOLD, 3)
	_dev_tag.add_child(dev_lbl)

	# Chunky HUD-matched bar frame.
	_frame_panel = PanelContainer.new()
	_frame_panel.name = "BarFrame"
	_frame_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame_panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_BG, UiStyle.INK, 16, 3, 6, 8, 5
	))
	add_child(_frame_panel)

	var hbox := HBoxContainer.new()
	hbox.name = "SlotsRow"
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)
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
	set_character(CHAR_WINDY)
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
