extends CanvasLayer
## Cartoon FPS Arena HUD. Leaves bottom-centre clear for four future ability slots.

const MAX_KILL_FEED := 5
const KILL_FEED_LIFETIME := 5.5
const KILL_FEED_FADE := 1.2
const HIT_DURATION := 0.22
const KILL_HIT_DURATION := 0.34
const DAMAGE_DURATION := 0.85


class ReticleCanvas extends Control:
	var hit_timer := 0.0
	var hit_duration := 0.22
	var hit_killed := false
	var damage_arcs: Array[Dictionary] = []
	var damage_flash := 0.0

	func _draw() -> void:
		var center := size * 0.5

		# Subtle red screen-edge vignette on recent damage.
		if damage_flash > 0.01:
			var border := 26.0
			var col := Color(0.98, 0.16, 0.20, damage_flash * 0.28)
			draw_rect(Rect2(0.0, 0.0, size.x, border), col)
			draw_rect(Rect2(0.0, size.y - border, size.x, border), col)
			draw_rect(Rect2(0.0, border, border, size.y - border * 2.0), col)
			draw_rect(Rect2(size.x - border, border, border, size.y - border * 2.0), col)

		# Directional damage curved chevron arcs around crosshair (0 = front/top, + = right).
		var arc_radius := 98.0
		for entry in damage_arcs:
			var alpha: float = clampf(float(entry["timer"]) / DAMAGE_DURATION, 0.0, 1.0)
			var screen_angle: float = float(entry["angle"]) - PI * 0.5
			var spread := 0.36
			var inner_r := arc_radius - 6.0
			var outer_r := arc_radius + 7.0
			var pts := PackedVector2Array([
				center + Vector2(cos(screen_angle - spread), sin(screen_angle - spread)) * (inner_r + 3.0),
				center + Vector2(cos(screen_angle - spread * 0.48), sin(screen_angle - spread * 0.48)) * outer_r,
				center + Vector2(cos(screen_angle), sin(screen_angle)) * (outer_r + 11.0),
				center + Vector2(cos(screen_angle + spread * 0.48), sin(screen_angle + spread * 0.48)) * outer_r,
				center + Vector2(cos(screen_angle + spread), sin(screen_angle + spread)) * (inner_r + 3.0),
				center + Vector2(cos(screen_angle), sin(screen_angle)) * (inner_r + 1.0),
			])
			draw_colored_polygon(pts, Color(1.0, 0.16, 0.22, alpha * 0.94))
			var outline_pts := PackedVector2Array(pts)
			outline_pts.append(pts[0])
			draw_polyline(outline_pts, Color(0.08, 0.05, 0.10, alpha * 0.96), 2.8, true)

		# Chunky cartoon crosshair (thick dark ink outline + bright white inner ticks).
		var gap := 6.0
		var tick := 9.0
		var dirs: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
		for d in dirs:
			var p0 := center + d * gap
			var p1 := center + d * (gap + tick)
			draw_line(p0 - d * 1.5, p1 + d * 1.5, UiStyle.INK, 6.0, true)
		for d in dirs:
			var p0 := center + d * gap
			var p1 := center + d * (gap + tick)
			draw_line(p0, p1, Color.WHITE, 2.8, true)
		draw_circle(center, 3.3, UiStyle.INK)
		draw_circle(center, 1.8, Color.WHITE)

		# Hit / Kill marker diagonal X ticks.
		if hit_timer > 0.0:
			var t := clampf(hit_timer / maxf(hit_duration, 0.01), 0.0, 1.0)
			var pop := (1.0 - t) * (10.0 if hit_killed else 5.0)
			var h_gap := (10.0 if hit_killed else 8.0) + pop
			var h_len := 15.0 if hit_killed else 11.0
			var h_col := Color(1.0, 0.20, 0.24, t) if hit_killed else Color(1.0, 0.94, 0.35, t)
			var ink_col := Color(UiStyle.INK.r, UiStyle.INK.g, UiStyle.INK.b, t)
			var diags: Array[Vector2] = [
				Vector2(1.0, 1.0).normalized(),
				Vector2(-1.0, 1.0).normalized(),
				Vector2(1.0, -1.0).normalized(),
				Vector2(-1.0, -1.0).normalized(),
			]
			for dg in diags:
				var a := center + dg * h_gap
				var b := center + dg * (h_gap + h_len)
				draw_line(a - dg * 1.5, b + dg * 1.5, ink_col, 6.5 if hit_killed else 5.5, true)
				draw_line(a, b, h_col, 3.5 if hit_killed else 2.8, true)


var _built := false
var _root: Control
var _reticle: ReticleCanvas

# Top-centre timer.
var _timer_panel: PanelContainer
var _timer_label: Label

# Top-left compact top-3 leaderboard.
var _top3_list: VBoxContainer

# Top-right kill feed.
var _kill_feed_box: VBoxContainer
var _kill_entries: Array[Dictionary] = []

# Bottom-left character & health (bottom-centre intentionally left clear).
var _char_swatch: Panel
var _char_name_label: Label
var _hp_value_label: Label
var _hp_fill_bar: ColorRect
var _hp_trail_bar: ColorRect
var _hp_bar_holder: Control
var _hp_current := 100
var _hp_max := 100
var _shield := 0
var _hp_trail_ratio := 1.0
var _char_color := UiStyle.TEAL

# Full scoreboard overlay.
var _scoreboard_overlay: PanelContainer
var _scoreboard_rows_box: VBoxContainer
var _cached_rows: Array = []

# Respawn overlay.
var _respawn_overlay: Control
var _respawn_time_label: Label
var _killer_label: Label
var _cause_label: Label

# Match end overlay.
var _match_end_overlay: Control
var podium: Podium
var _match_winner_label: Label
var _match_time_label: Label


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Fullscreen reticle / hit-marker / directional damage canvas.
	_reticle = ReticleCanvas.new()
	_reticle.name = "ReticleCanvas"
	_reticle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_reticle)

	_build_timer_widget()
	_build_top3_widget()
	_build_kill_feed_widget()
	_build_health_widget()
	_build_scoreboard_overlay()
	_build_respawn_overlay()
	_build_match_end_overlay()

	UiStyle.ignore_mouse_recursive(_root)
	_refresh_health_visuals()
	_refresh_scores_visuals()


func _process(delta: float) -> void:
	if not _built:
		return

	# Smooth damage-trail bar behind health bar.
	var target_ratio := clampf(float(_hp_current) / float(maxi(_hp_max, 1)), 0.0, 1.0)
	if _hp_trail_ratio > target_ratio:
		_hp_trail_ratio = maxf(target_ratio, _hp_trail_ratio - delta * 0.85)
		_update_hp_bar_widths()
	elif _hp_trail_ratio < target_ratio:
		_hp_trail_ratio = target_ratio
		_update_hp_bar_widths()

	# Reticle animations (hit marker + directional damage wedges).
	var need_redraw := false
	if _reticle.hit_timer > 0.0:
		_reticle.hit_timer = maxf(_reticle.hit_timer - delta, 0.0)
		need_redraw = true

	if _reticle.damage_flash > 0.0:
		_reticle.damage_flash = maxf(_reticle.damage_flash - delta * 2.4, 0.0)
		need_redraw = true

	for i in range(_reticle.damage_arcs.size() - 1, -1, -1):
		var entry := _reticle.damage_arcs[i]
		entry["timer"] = float(entry["timer"]) - delta
		if float(entry["timer"]) <= 0.0:
			_reticle.damage_arcs.remove_at(i)
		need_redraw = true

	if need_redraw:
		_reticle.queue_redraw()

	# Fade & prune kill feed lines.
	for i in range(_kill_entries.size() - 1, -1, -1):
		var item := _kill_entries[i]
		item["time"] = float(item["time"]) - delta
		var rem: float = float(item["time"])
		var node := item["node"] as Control
		if rem <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			_kill_entries.remove_at(i)
		elif rem < KILL_FEED_FADE and is_instance_valid(node):
			node.modulate.a = clampf(rem / KILL_FEED_FADE, 0.0, 1.0)


func set_health(current: int, maximum: int) -> void:
	_ensure_built()
	_hp_max = maxi(maximum, 1)
	_hp_current = clampi(current, 0, _hp_max)
	_refresh_health_visuals()


## Points on top of the health, shown behind the number.
func set_shield(points: int) -> void:
	_ensure_built()
	if points != _shield:
		_shield = points
		_refresh_health_visuals()


func set_character(display_name: String, color: Color) -> void:
	_ensure_built()
	_char_color = color
	_char_name_label.text = display_name.to_upper()
	var sw := UiStyle.make_panel(color, UiStyle.INK, 8, 2, 2, 0, 0)
	_char_swatch.add_theme_stylebox_override("panel", sw)
	_refresh_health_visuals()


func set_time_left(seconds: float) -> void:
	_ensure_built()
	var clamped := maxf(seconds, 0.0)
	var total_sec := int(ceilf(clamped))
	var mins := total_sec / 60
	var secs := total_sec % 60
	var urgent := clamped <= 15.0 and clamped > 0.0
	var text := "%02d:%02d" % [mins, secs]
	# Every change of the colour would lay out the whole panel again.
	if _timer_label.text == text and _timer_label.get_meta("urgent", not urgent) == urgent:
		return
	_timer_label.text = text
	_timer_label.set_meta("urgent", urgent)
	_timer_label.add_theme_color_override("font_color", UiStyle.DANGER if urgent else UiStyle.TEXT_WHITE)


func set_scores(rows: Array) -> void:
	_ensure_built()
	_cached_rows = rows.slice(0, mini(rows.size(), 12))
	_refresh_scores_visuals()


func set_scoreboard_visible(on: bool) -> void:
	_ensure_built()
	_scoreboard_overlay.visible = on


func show_hit_marker(killed: bool) -> void:
	_ensure_built()
	_reticle.hit_killed = killed
	_reticle.hit_duration = KILL_HIT_DURATION if killed else HIT_DURATION
	_reticle.hit_timer = _reticle.hit_duration
	_reticle.queue_redraw()


func show_damage(from_angle: float) -> void:
	_ensure_built()
	_reticle.damage_arcs.append({
		"angle": from_angle,
		"timer": DAMAGE_DURATION,
	})
	if _reticle.damage_arcs.size() > 6:
		_reticle.damage_arcs.remove_at(0)
	_reticle.damage_flash = 1.0
	_reticle.queue_redraw()


func add_kill(killer: String, victim: String) -> void:
	_ensure_built()
	while _kill_entries.size() >= MAX_KILL_FEED:
		var oldest := _kill_entries[0]
		var old_node := oldest["node"] as Control
		if is_instance_valid(old_node):
			if old_node.get_parent() != null:
				old_node.get_parent().remove_child(old_node)
			old_node.queue_free()
		_kill_entries.remove_at(0)

	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	pill.add_theme_stylebox_override("panel", UiStyle.make_panel(
		Color(0.11, 0.14, 0.23, 0.88), UiStyle.INK, 10, 2, 3, 12, 5
	))
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	pill.add_child(hbox)

	var k_lbl := Label.new()
	k_lbl.text = killer
	UiStyle.style_label(k_lbl, 16, UiStyle.GOLD, 4)
	hbox.add_child(k_lbl)

	var sep_lbl := Label.new()
	sep_lbl.text = "»"
	UiStyle.style_label(sep_lbl, 18, UiStyle.CORAL, 4)
	hbox.add_child(sep_lbl)

	var v_lbl := Label.new()
	v_lbl.text = victim
	UiStyle.style_label(v_lbl, 16, UiStyle.TEXT_WHITE, 4)
	hbox.add_child(v_lbl)

	UiStyle.ignore_mouse_recursive(pill)
	_kill_feed_box.add_child(pill)
	_kill_entries.append({
		"node": pill,
		"time": KILL_FEED_LIFETIME,
	})


func show_respawn(seconds_left: float) -> void:
	_ensure_built()
	_respawn_overlay.visible = true
	_respawn_time_label.text = "Yeniden doğuş: %.1f sn" % maxf(seconds_left, 0.0)


## Who ended this life and how. `killer` is empty when nobody did.
func show_killer(killer: String, note: String) -> void:
	_ensure_built()
	_killer_label.text = killer if not killer.is_empty() else "Kendi kendine..."
	_cause_label.text = note


func hide_respawn() -> void:
	_ensure_built()
	_respawn_overlay.visible = false


func show_match_end(winner: String, seconds_left: float) -> void:
	_ensure_built()
	_match_end_overlay.visible = true
	_match_winner_label.text = "KAZANAN: %s" % winner
	_match_time_label.text = "Yeni maç: %d sn" % int(ceilf(maxf(seconds_left, 0.0)))


func hide_match_end() -> void:
	_ensure_built()
	_match_end_overlay.visible = false


func _build_timer_widget() -> void:
	_timer_panel = PanelContainer.new()
	_timer_panel.name = "TimerPanel"
	_timer_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_panel.offset_left = -82.0
	_timer_panel.offset_right = 82.0
	_timer_panel.offset_top = 14.0
	_timer_panel.offset_bottom = 78.0
	_timer_panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_BG, UiStyle.INK, 14, 3, 5, 16, 6
	))
	_root.add_child(_timer_panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", -2)
	_timer_panel.add_child(vbox)

	var cap := Label.new()
	cap.text = "SÜRE"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(cap, 12, UiStyle.GOLD, 3)
	vbox.add_child(cap)

	_timer_label = Label.new()
	_timer_label.text = "05:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_timer_label, 28, UiStyle.TEXT_WHITE, 5)
	vbox.add_child(_timer_label)


func _build_top3_widget() -> void:
	var panel := PanelContainer.new()
	panel.name = "Top3Panel"
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 18.0
	panel.offset_top = 16.0
	panel.offset_right = 266.0
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_BG, UiStyle.INK, 14, 3, 5, 12, 8
	))
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "LİDERLİK"
	UiStyle.style_label(title, 13, UiStyle.GOLD, 3)
	vbox.add_child(title)

	_top3_list = VBoxContainer.new()
	_top3_list.add_theme_constant_override("separation", 4)
	vbox.add_child(_top3_list)


func _build_kill_feed_widget() -> void:
	_kill_feed_box = VBoxContainer.new()
	_kill_feed_box.name = "KillFeed"
	_kill_feed_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_kill_feed_box.offset_left = -360.0
	_kill_feed_box.offset_right = -18.0
	_kill_feed_box.offset_top = 16.0
	_kill_feed_box.offset_bottom = 260.0
	_kill_feed_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_kill_feed_box.add_theme_constant_override("separation", 6)
	_root.add_child(_kill_feed_box)


func _build_health_widget() -> void:
	# Positioned bottom-left so bottom-centre stays completely free for four future ability slots.
	var panel := PanelContainer.new()
	panel.name = "HealthPanel"
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 20.0
	panel.offset_right = 336.0
	panel.offset_top = -114.0
	panel.offset_bottom = -20.0
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_BG, UiStyle.INK, 16, 3, 6, 14, 10
	))
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vbox.add_child(top_row)

	_char_swatch = Panel.new()
	_char_swatch.custom_minimum_size = Vector2(22.0, 22.0)
	_char_swatch.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.TEAL, UiStyle.INK, 7, 2, 2, 0, 0))
	top_row.add_child(_char_swatch)

	_char_name_label = Label.new()
	_char_name_label.text = "WINDY"
	_char_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.style_label(_char_name_label, 19, UiStyle.TEXT_WHITE, 4)
	top_row.add_child(_char_name_label)

	_hp_value_label = Label.new()
	_hp_value_label.text = "100 / 100"
	_hp_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyle.style_label(_hp_value_label, 22, UiStyle.TEXT_WHITE, 5)
	top_row.add_child(_hp_value_label)

	# Chunky framed health bar with damage trail.
	var bar_frame := PanelContainer.new()
	bar_frame.custom_minimum_size = Vector2(0.0, 28.0)
	bar_frame.add_theme_stylebox_override("panel", UiStyle.make_panel(
		Color(0.06, 0.08, 0.14, 1.0), UiStyle.INK, 9, 3, 2, 3, 3
	))
	vbox.add_child(bar_frame)

	_hp_bar_holder = Control.new()
	_hp_bar_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hp_bar_holder.clip_contents = true
	bar_frame.add_child(_hp_bar_holder)

	_hp_trail_bar = ColorRect.new()
	_hp_trail_bar.color = Color(1.0, 0.92, 0.45, 0.92)
	_hp_trail_bar.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_hp_bar_holder.add_child(_hp_trail_bar)

	_hp_fill_bar = ColorRect.new()
	_hp_fill_bar.color = UiStyle.TEAL
	_hp_fill_bar.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_hp_bar_holder.add_child(_hp_fill_bar)


func _build_scoreboard_overlay() -> void:
	_scoreboard_overlay = PanelContainer.new()
	_scoreboard_overlay.name = "ScoreboardOverlay"
	_scoreboard_overlay.visible = false
	_scoreboard_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_scoreboard_overlay.offset_left = -310.0
	_scoreboard_overlay.offset_right = 310.0
	_scoreboard_overlay.offset_top = -245.0
	_scoreboard_overlay.offset_bottom = 265.0
	_scoreboard_overlay.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_SOLID, UiStyle.INK, 18, 4, 8, 20, 16
	))
	_root.add_child(_scoreboard_overlay)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_scoreboard_overlay.add_child(vbox)

	var title := Label.new()
	title.text = "SKOR TABLOSU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(title, 26, UiStyle.GOLD, 5)
	vbox.add_child(title)

	# Column header row.
	var hdr := _make_score_row("#", "OYUNCU", "ÖLDÜRME", "ÖLÜM", true, false)
	vbox.add_child(hdr)

	_scoreboard_rows_box = VBoxContainer.new()
	_scoreboard_rows_box.add_theme_constant_override("separation", 4)
	vbox.add_child(_scoreboard_rows_box)


func _build_respawn_overlay() -> void:
	_respawn_overlay = Control.new()
	_respawn_overlay.name = "RespawnOverlay"
	_respawn_overlay.visible = false
	_respawn_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_respawn_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.04, 0.08, 0.2)
	_respawn_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	# Below the middle, so that the killer stays in sight.
	card.offset_left = -240.0
	card.offset_right = 240.0
	card.offset_top = 40.0
	card.offset_bottom = 205.0
	card.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_SOLID, UiStyle.CORAL, 18, 4, 8, 24, 18
	))
	_respawn_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "ELENDİN!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(title, 20, UiStyle.CORAL, 5)
	vbox.add_child(title)

	_killer_label = Label.new()
	_killer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_killer_label, 30, UiStyle.TEXT_WHITE, 6)
	vbox.add_child(_killer_label)

	_cause_label = Label.new()
	_cause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_cause_label, 19, UiStyle.GOLD, 4)
	vbox.add_child(_cause_label)

	_respawn_time_label = Label.new()
	_respawn_time_label.text = "Yeniden doğuş: 3.0 sn"
	_respawn_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_respawn_time_label, 17, UiStyle.TEXT_WHITE, 4)
	vbox.add_child(_respawn_time_label)


func _build_match_end_overlay() -> void:
	_match_end_overlay = Control.new()
	_match_end_overlay.name = "MatchEndOverlay"
	_match_end_overlay.visible = false
	_match_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_match_end_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.08, 0.16, 0.55)
	_match_end_overlay.add_child(dim)
	podium = Podium.new()
	_match_end_overlay.add_child(podium)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.offset_left = -280.0
	card.offset_right = 280.0
	card.offset_top = 18.0
	card.offset_bottom = 158.0
	card.add_theme_stylebox_override("panel", UiStyle.make_panel(
		UiStyle.PANEL_SOLID, UiStyle.GOLD, 20, 4, 8, 28, 20
	))
	_match_end_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "MAÇ BİTTİ!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(title, 30, UiStyle.GOLD, 6)
	vbox.add_child(title)

	_match_winner_label = Label.new()
	_match_winner_label.text = "KAZANAN: -"
	_match_winner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_match_winner_label, 26, UiStyle.TEXT_WHITE, 5)
	vbox.add_child(_match_winner_label)

	_match_time_label = Label.new()
	_match_time_label.text = "Yeni maç: 5 sn"
	_match_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_match_time_label, 19, UiStyle.TEAL, 4)
	vbox.add_child(_match_time_label)


func _refresh_health_visuals() -> void:
	_hp_value_label.text = "%d / %d" % [_hp_current, _hp_max]
	var ratio := clampf(float(_hp_current) / float(maxi(_hp_max, 1)), 0.0, 1.0)
	if ratio <= 0.25:
		_hp_fill_bar.color = UiStyle.DANGER
	elif ratio <= 0.50:
		_hp_fill_bar.color = UiStyle.GOLD
	else:
		_hp_fill_bar.color = _char_color
	_update_hp_bar_widths()
	if _shield > 0:
		_hp_value_label.text += "  +%d" % _shield
	_hp_value_label.modulate = Color(1.0, 0.72, 0.25) if _shield > 0 else Color.WHITE


func _update_hp_bar_widths() -> void:
	var ratio := clampf(float(_hp_current) / float(maxi(_hp_max, 1)), 0.0, 1.0)
	_hp_fill_bar.anchor_right = ratio
	_hp_trail_bar.anchor_right = _hp_trail_ratio


func _refresh_scores_visuals() -> void:
	for child in _top3_list.get_children():
		_top3_list.remove_child(child)
		child.queue_free()
	for child in _scoreboard_rows_box.get_children():
		_scoreboard_rows_box.remove_child(child)
		child.queue_free()

	var top_count := mini(_cached_rows.size(), 3)
	for i in top_count:
		var r: Dictionary = _cached_rows[i]
		var pname: String = str(r.get("name", ""))
		var kills: int = int(r.get("kills", 0))
		var is_self: bool = bool(r.get("is_self", false))

		var row_panel := PanelContainer.new()
		var bg := Color(0.24, 0.34, 0.46, 0.92) if is_self else Color(0.16, 0.20, 0.32, 0.72)
		row_panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
			bg, UiStyle.GOLD if is_self else UiStyle.INK, 8, 2, 1, 8, 4
		))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		row_panel.add_child(hbox)

		var rank_lbl := Label.new()
		rank_lbl.text = "%d." % (i + 1)
		rank_lbl.custom_minimum_size = Vector2(22.0, 0.0)
		UiStyle.style_label(rank_lbl, 15, UiStyle.GOLD if i == 0 else UiStyle.TEXT_MUTED, 3)
		hbox.add_child(rank_lbl)

		var name_lbl := Label.new()
		name_lbl.text = pname
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		UiStyle.style_label(name_lbl, 15, UiStyle.GOLD if is_self else UiStyle.TEXT_WHITE, 3)
		hbox.add_child(name_lbl)

		var score_lbl := Label.new()
		score_lbl.text = str(kills)
		score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		score_lbl.custom_minimum_size = Vector2(30.0, 0.0)
		UiStyle.style_label(score_lbl, 16, UiStyle.TEAL, 3)
		hbox.add_child(score_lbl)

		UiStyle.ignore_mouse_recursive(row_panel)
		_top3_list.add_child(row_panel)

	if top_count == 0:
		var empty_lbl := Label.new()
		empty_lbl.text = "Skor yok"
		UiStyle.style_label(empty_lbl, 14, UiStyle.TEXT_MUTED, 3)
		UiStyle.ignore_mouse_recursive(empty_lbl)
		_top3_list.add_child(empty_lbl)

	# Full scoreboard up to 12 rows.
	for i in _cached_rows.size():
		var r: Dictionary = _cached_rows[i]
		var pname: String = str(r.get("name", ""))
		var kills: int = int(r.get("kills", 0))
		var deaths: int = int(r.get("deaths", 0))
		var is_self: bool = bool(r.get("is_self", false))
		var row := _make_score_row(str(i + 1), pname, str(kills), str(deaths), false, is_self)
		UiStyle.ignore_mouse_recursive(row)
		_scoreboard_rows_box.add_child(row)


func _make_score_row(
	rank_text: String,
	name_text: String,
	kills_text: String,
	deaths_text: String,
	is_header: bool,
	is_self: bool
) -> Control:
	var panel := PanelContainer.new()
	var bg := Color(0.08, 0.10, 0.17, 0.95) if is_header else (
		Color(0.24, 0.34, 0.48, 0.96) if is_self else Color(0.16, 0.21, 0.33, 0.85)
	)
	panel.add_theme_stylebox_override("panel", UiStyle.make_panel(
		bg, UiStyle.GOLD if is_self else UiStyle.INK, 8, 2, 1, 12, 4
	))
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	var text_col := UiStyle.GOLD if (is_header or is_self) else UiStyle.TEXT_WHITE
	var fsize := 14 if is_header else 16

	var rank_lbl := Label.new()
	rank_lbl.text = rank_text
	rank_lbl.custom_minimum_size = Vector2(36.0, 0.0)
	UiStyle.style_label(rank_lbl, fsize, text_col, 3)
	hbox.add_child(rank_lbl)

	var name_lbl := Label.new()
	name_lbl.text = name_text
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.clip_text = true
	UiStyle.style_label(name_lbl, fsize, text_col, 3)
	hbox.add_child(name_lbl)

	var kills_lbl := Label.new()
	kills_lbl.text = kills_text
	kills_lbl.custom_minimum_size = Vector2(96.0, 0.0)
	kills_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyle.style_label(kills_lbl, fsize, UiStyle.TEAL if not is_header else UiStyle.GOLD, 3)
	hbox.add_child(kills_lbl)

	var deaths_lbl := Label.new()
	deaths_lbl.text = deaths_text
	deaths_lbl.custom_minimum_size = Vector2(78.0, 0.0)
	deaths_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyle.style_label(deaths_lbl, fsize, UiStyle.CORAL if not is_header else UiStyle.GOLD, 3)
	hbox.add_child(deaths_lbl)

	return panel
