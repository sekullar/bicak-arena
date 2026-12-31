extends CanvasLayer
## What a player sees over the match. Everything but the crosshair hangs on springs, see HudMotion.

const MAX_KILL_FEED := 5
const KILL_FEED_LIFETIME := 5.5
const KILL_FEED_FADE := 0.6
const KILL_FEED_ENTER := 0.22
const HIT_DURATION := 0.22
const KILL_HIT_DURATION := 0.45
const DAMAGE_DURATION := 0.85


class ReticleCanvas extends Control:
	var hit_timer := 0.0
	var hit_duration := 0.22
	var hit_killed := false
	var damage_arcs: Array[Dictionary] = []

	func _draw() -> void:
		var center := size * 0.5

		# Where damage came from: a thin blade on a circle (0 = front/top, + = right).
		for entry in damage_arcs:
			var share: float = clampf(float(entry["timer"]) / DAMAGE_DURATION, 0.0, 1.0)
			var middle: float = float(entry["angle"]) - PI * 0.5
			var radius := 96.0 + 16.0 * pow(share, 4.0)
			var points := PackedVector2Array()
			for i in 13:
				var part := i / 6.0 - 1.0
				points.append(center + Vector2.from_angle(middle + part * 0.42) * (radius + 9.0 * (1.0 - part * part)))
			for i in range(11, 0, -1):
				var part := i / 6.0 - 1.0
				points.append(center + Vector2.from_angle(middle + part * 0.42) * radius)
			draw_colored_polygon(points, Color(UiStyle.DANGER, share * 0.9))

		# Four thin ticks and a dot, dark behind so that they stay visible on snow.
		var dirs: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
		for d in dirs:
			draw_line(center + d * 5.0, center + d * 14.0, Color(0.0, 0.0, 0.0, 0.45), 4.0, true)
		for d in dirs:
			draw_line(center + d * 6.0, center + d * 13.0, Color(1.0, 1.0, 1.0, 0.92), 1.8, true)
		draw_circle(center, 2.4, Color(0.0, 0.0, 0.0, 0.45), true, -1.0, true)
		draw_circle(center, 1.3, Color.WHITE, true, -1.0, true)

		if hit_timer > 0.0:
			var t := clampf(hit_timer / maxf(hit_duration, 0.01), 0.0, 1.0)
			var gap := (9.0 if hit_killed else 8.0) + (1.0 - t) * (12.0 if hit_killed else 5.0)
			var length := 17.0 if hit_killed else 10.0
			var color := Color(1.0, 0.16, 0.18, t) if hit_killed else Color(1.0, 1.0, 1.0, t)
			if hit_killed:
				# A ring that opens fast and thins out.
				var open := 1.0 - pow(t, 3.0)
				draw_arc(center, 16.0 + 34.0 * open, 0.0, TAU, 48, Color(1.0, 0.16, 0.18, t * 0.8), 1.0 + 3.0 * t, true)
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var way := d.normalized()
				draw_line(center + way * (gap - 1.0), center + way * (gap + length + 1.0), Color(0.0, 0.0, 0.0, t * 0.5), 4.6, true)
				draw_line(center + way * gap, center + way * (gap + length), color, 2.6 if hit_killed else 2.0, true)


## Name, number and bar of the own health, without a box around them.
class HealthCanvas extends Control:
	const BAR := Rect2(0.0, 74.0, 330.0, 11.0)
	const FLASH := 0.35

	var title := ""
	var color := UiStyle.TEAL
	var current := 100
	var maximum := 100
	var shield := 0
	## Shares of the bar as drawn: they flow after the real value.
	var shown := 1.0
	var trail := 1.0
	var number := 100.0
	var flash := 0.0
	var gain := 0.0
	var _trail_wait := 0.0
	var _pulse := 0.0

	func share() -> float:
		return clampf(float(current) / maxf(maximum, 1.0), 0.0, 1.0)

	func change(to: int, of: int, other_body: bool) -> void:
		if other_body:
			shown = clampf(float(to) / of, 0.0, 1.0)
			trail = shown
			number = to
			flash = 0.0
			gain = 0.0
		elif to < current:
			flash = 1.0
			_trail_wait = 0.35
		elif to > current:
			gain = 1.0
		current = to
		maximum = of
		queue_redraw()

	func advance(delta: float) -> void:
		var wanted := share()
		var danger := wanted > 0.0 and wanted <= 0.3
		if is_equal_approx(shown, wanted) and is_equal_approx(trail, wanted) and flash <= 0.0 and gain <= 0.0 \
				and is_equal_approx(number, current) and not danger:
			return
		var rate := 1.0 - exp(-14.0 * delta)
		shown = wanted if absf(shown - wanted) < 0.002 else lerpf(shown, wanted, rate)
		number = float(current) if absf(number - current) < 0.5 else lerpf(number, current, rate)
		_trail_wait -= delta
		if trail < shown:
			trail = shown
		elif _trail_wait <= 0.0:
			trail = move_toward(trail, wanted, delta * (0.15 + (trail - wanted) * 4.0))
		flash = maxf(flash - delta / FLASH, 0.0)
		gain = maxf(gain - delta * 2.0, 0.0)
		_pulse += delta * 6.0
		queue_redraw()

	func _draw() -> void:
		var small := get_theme_default_font()
		var ratio := share()
		var low := ratio <= 0.3
		var bright := color.lightened(0.2) if color.get_luminance() < 0.3 else color
		var fill := UiStyle.DANGER.lightened(0.18 * (0.5 + 0.5 * sin(_pulse))) if low else bright
		_text(small, Vector2(18.0, 14.0), title, 19, bright)
		var big := UiStyle.HEAVY_FONT
		var text := str(roundi(number))
		var letters := UiStyle.TEXT_WHITE.lerp(UiStyle.DANGER, maxf(flash, 0.75 if low else 0.0)).lerp(UiStyle.SUCCESS, gain * 0.7)
		var grown := 1.0 + 0.16 * flash * flash
		draw_set_transform(Vector2(12.0, 66.0), 0.0, Vector2.ONE * grown)
		_text(big, Vector2.ZERO, text, 54, letters)
		var width := big.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
		draw_set_transform(Vector2.ZERO)
		var beside := 20.0 + width * grown
		_text(small, Vector2(beside, 65.0), "/ %d" % maximum, 21, UiStyle.TEXT_MUTED)
		if shield > 0:
			_text(big, Vector2(beside + 52.0, 65.0), "+%d" % shield, 34, Color(1.0, 0.72, 0.25))
		UiStyle.draw_strip(self, BAR.grow(2.0), Color(0.02, 0.02, 0.03, 0.42))
		UiStyle.draw_strip(self, BAR, Color(1.0, 0.93, 0.85, 0.85), shown, trail)
		UiStyle.draw_strip(self, BAR, fill.lerp(Color.WHITE, flash * 0.6), 0.0, shown)
		if shield > 0:
			var above := Rect2(BAR.position + Vector2(3.0, -7.0), Vector2(BAR.size.x, 4.0))
			UiStyle.draw_strip(self, above, Color(1.0, 0.72, 0.25, 0.95), 0.0, minf(float(shield) / maximum, 1.0))
		# One cut in the bar for every 25 points.
		for mark in range(25, maximum, 25):
			var x := BAR.position.x + (BAR.size.x - BAR.size.y * UiStyle.LEAN) * mark / maximum
			draw_line(Vector2(x + BAR.size.y * UiStyle.LEAN, BAR.position.y), Vector2(x, BAR.end.y), Color(0.0, 0.0, 0.0, 0.5), 1.5, true)

	func _text(font: Font, at: Vector2, text: String, font_size: int, tint: Color) -> void:
		draw_string_outline(font, at + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0.0, 0.0, 0.0, 0.38))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)


var motion := HudMotion.new()
## Controls of other layers that move along.
var companions: Array[Control] = []
var _built := false
var _root: Control
var _reticle: ReticleCanvas
## Dark red closing in from the edges: a short wave with each hit, breathing when little health is left.
var _edges: TextureRect
var _pain := 0.0
var _clock := 0.0

var _timer_label: Label
var _timer_line: ColorRect
var _timer_box: Control
var _top3_list: VBoxContainer

var _kill_feed_box: VBoxContainer
var _kill_entries: Array[Dictionary] = []

var _health: HealthCanvas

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
var _votes := ""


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

	_edges = TextureRect.new()
	_edges.name = "Edges"
	_edges.texture = _make_edges()
	_edges.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edges.hide()
	_root.add_child(_edges)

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
	_refresh_scores_visuals()


static func _make_edges() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	texture.width = 256
	texture.height = 256
	return texture


## Lets the interface follow the view; see HudMotion.advance.
func follow_view(delta: float, look: Vector2, falling: float, tremble: Vector3) -> void:
	_ensure_built()
	motion.advance(delta, look, falling, tremble)
	var screen := _root.size
	for part: Control in [_timer_box, _top3_list, _kill_feed_box, _health]:
		motion.carry(part, screen)
	for part in companions:
		motion.carry(part, screen, 1.15)


func _process(delta: float) -> void:
	if not _built or not visible:
		return
	_clock += delta
	_health.advance(delta)

	_pain = maxf(_pain - delta * 1.9, 0.0)
	var left := _health.share()
	var breath := 0.0
	if left > 0.0 and left <= 0.3:
		breath = lerpf(0.34, 0.16, left / 0.3) * (0.75 + 0.25 * sin(_clock * 5.0))
	var red := maxf(_pain * _pain * 0.62, breath)
	_edges.visible = red > 0.01
	_edges.modulate = Color(0.72, 0.02, 0.05, red)

	var need_redraw := false
	if _reticle.hit_timer > 0.0:
		_reticle.hit_timer = maxf(_reticle.hit_timer - delta, 0.0)
		need_redraw = true
	for i in range(_reticle.damage_arcs.size() - 1, -1, -1):
		var entry := _reticle.damage_arcs[i]
		entry["timer"] = float(entry["timer"]) - delta
		if float(entry["timer"]) <= 0.0:
			_reticle.damage_arcs.remove_at(i)
		need_redraw = true
	if need_redraw:
		_reticle.queue_redraw()

	# Lines of the kill feed glide in from the edge and fade out.
	for i in range(_kill_entries.size() - 1, -1, -1):
		var item := _kill_entries[i]
		item["time"] = float(item["time"]) - delta
		var rem: float = float(item["time"])
		var node := item["node"] as Control
		if rem <= 0.0:
			node.queue_free()
			_kill_entries.remove_at(i)
			continue
		var entered := clampf((KILL_FEED_LIFETIME - rem) / KILL_FEED_ENTER, 0.0, 1.0)
		node.offset_transform_position = Vector2(90.0 * pow(1.0 - entered, 3.0), 0.0)
		node.modulate.a = minf(entered, clampf(rem / KILL_FEED_FADE, 0.0, 1.0))


func set_health(current: int, maximum: int) -> void:
	_ensure_built()
	var most := maxi(maximum, 1)
	var now := clampi(current, 0, most)
	if now == _health.current and most == _health.maximum:
		return
	if now < _health.current and most == _health.maximum:
		motion.push(Vector2(randf_range(-160.0, 160.0), 260.0))
	_health.change(now, most, most != _health.maximum or _health.current == 0)


## Points on top of the health, shown behind the number.
func set_shield(points: int) -> void:
	_ensure_built()
	if points != _health.shield:
		_health.shield = points
		_health.queue_redraw()


func set_character(display_name: String, color: Color) -> void:
	_ensure_built()
	_health.title = display_name.to_upper()
	_health.color = color
	_health.queue_redraw()


func set_time_left(seconds: float) -> void:
	_ensure_built()
	var clamped := maxf(seconds, 0.0)
	var total_sec := int(ceilf(clamped))
	var urgent := clamped <= 15.0 and clamped > 0.0
	var text := "%d:%02d" % [total_sec / 60, total_sec % 60]
	# Every change of the colour would lay out the whole panel again.
	if _timer_label.text == text and _timer_label.get_meta("urgent", not urgent) == urgent:
		return
	_timer_label.text = text
	_timer_label.set_meta("urgent", urgent)
	_timer_label.add_theme_color_override("font_color", UiStyle.DANGER.lightened(0.2) if urgent else UiStyle.TEXT_WHITE)
	_timer_line.color = UiStyle.DANGER if urgent else Color(UiStyle.TEXT_WHITE, 0.45)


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
	_pain = 1.0
	# Thrown away from the blow.
	motion.push(Vector2(-sin(from_angle), cos(from_angle)) * 520.0)
	_reticle.queue_redraw()


func clear_kill_feed() -> void:
	for item in _kill_entries:
		item["node"].queue_free()
	_kill_entries.clear()


func add_kill(killer: String, victim: String) -> void:
	_ensure_built()
	while _kill_entries.size() >= MAX_KILL_FEED:
		var oldest: Control = _kill_entries.pop_front()["node"]
		_kill_feed_box.remove_child(oldest)
		oldest.queue_free()

	var line := PanelContainer.new()
	line.size_flags_horizontal = Control.SIZE_SHRINK_END
	line.offset_transform_enabled = true
	line.modulate.a = 0.0
	line.add_theme_stylebox_override("panel", UiStyle.make_strip(UiStyle.GLASS, UiStyle.DANGER, 14, 1))
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	line.add_child(hbox)
	for part: Array in [[killer, UiStyle.GOLD], ["»", UiStyle.DANGER.lightened(0.15)], [victim, UiStyle.TEXT_WHITE]]:
		var label := Label.new()
		label.text = part[0]
		UiStyle.style_label(label, 17, part[1], 3)
		hbox.add_child(label)
	UiStyle.ignore_mouse_recursive(line)
	_kill_feed_box.add_child(line)
	_kill_entries.append({
		"node": line,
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
	_match_time_label.text = "Yeni maç: %d sn  •  %s" % [int(ceilf(maxf(seconds_left, 0.0))), _votes if not _votes.is_empty() else "Enter: hemen başla"]


## Who is ready for the next match; nothing to tell as long as nobody is.
func set_votes(voted: int, needed: int) -> void:
	_votes = "" if voted == 0 else "Hazır: %d/%d" % [voted, needed]


func hide_match_end() -> void:
	_ensure_built()
	_match_end_overlay.visible = false


func _build_timer_widget() -> void:
	var box := VBoxContainer.new()
	box.name = "Timer"
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.offset_left = -70.0
	box.offset_right = 70.0
	box.offset_top = 8.0
	box.offset_bottom = 70.0
	box.add_theme_constant_override("separation", -4)
	_root.add_child(box)
	_timer_box = box

	_timer_label = Label.new()
	_timer_label.text = "5:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_headline(_timer_label, 42, UiStyle.TEXT_WHITE, 6)
	box.add_child(_timer_label)

	_timer_line = ColorRect.new()
	_timer_line.custom_minimum_size = Vector2(54.0, 2.0)
	_timer_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_timer_line.color = Color(UiStyle.TEXT_WHITE, 0.45)
	box.add_child(_timer_line)


func _build_top3_widget() -> void:
	_top3_list = VBoxContainer.new()
	_top3_list.name = "Leaders"
	_top3_list.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_top3_list.offset_left = 26.0
	_top3_list.offset_top = 18.0
	_top3_list.offset_right = 236.0
	_top3_list.add_theme_constant_override("separation", 3)
	_root.add_child(_top3_list)


func _build_kill_feed_widget() -> void:
	_kill_feed_box = VBoxContainer.new()
	_kill_feed_box.name = "KillFeed"
	_kill_feed_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_kill_feed_box.offset_left = -380.0
	_kill_feed_box.offset_right = -26.0
	_kill_feed_box.offset_top = 18.0
	_kill_feed_box.offset_bottom = 260.0
	_kill_feed_box.add_theme_constant_override("separation", 4)
	_root.add_child(_kill_feed_box)


func _build_health_widget() -> void:
	_health = HealthCanvas.new()
	_health.name = "Health"
	_health.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_health.offset_left = 30.0
	_health.offset_right = 366.0
	_health.offset_top = -118.0
	_health.offset_bottom = -28.0
	_root.add_child(_health)


func _build_scoreboard_overlay() -> void:
	_scoreboard_overlay = PanelContainer.new()
	_scoreboard_overlay.name = "ScoreboardOverlay"
	_scoreboard_overlay.visible = false
	_scoreboard_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_scoreboard_overlay.custom_minimum_size.x = 600.0
	_scoreboard_overlay.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_scoreboard_overlay.grow_vertical = Control.GROW_DIRECTION_BOTH
	# Above the abilities even with twelve players.
	_scoreboard_overlay.offset_top = -36.0
	_scoreboard_overlay.offset_bottom = -36.0
	_scoreboard_overlay.add_theme_stylebox_override("panel", UiStyle.make_panel(
		Color(UiStyle.PANEL_SOLID, 0.82), UiStyle.INK, 18, 4, 8, 20, 16
	))
	_root.add_child(_scoreboard_overlay)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_scoreboard_overlay.add_child(vbox)

	var title := Label.new()
	title.text = "SKOR TABLOSU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_headline(title, 32, UiStyle.TEXT_WHITE)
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
		UiStyle.PANEL_BG, UiStyle.INK, 18, 4, 8, 24, 18
	))
	_respawn_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "ELENDİN!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_headline(title, 24, UiStyle.DANGER.lightened(0.2))
	vbox.add_child(title)

	_killer_label = Label.new()
	_killer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_headline(_killer_label, 40)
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
		UiStyle.PANEL_BG, UiStyle.INK, 20, 4, 8, 28, 20
	))
	_match_end_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "MAÇ BİTTİ!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_headline(title, 38, UiStyle.GOLD)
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

		var strip := PanelContainer.new()
		strip.add_theme_stylebox_override("panel", UiStyle.make_strip(
				Color(UiStyle.GOLD, 0.24) if is_self else UiStyle.GLASS, UiStyle.GOLD if is_self else Color.TRANSPARENT, 12, 0))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		strip.add_child(hbox)

		var rank_lbl := Label.new()
		rank_lbl.text = str(i + 1)
		rank_lbl.custom_minimum_size = Vector2(14.0, 0.0)
		UiStyle.style_label(rank_lbl, 16, UiStyle.GOLD if i == 0 else UiStyle.TEXT_MUTED, 3)
		hbox.add_child(rank_lbl)

		var name_lbl := Label.new()
		name_lbl.text = pname
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		UiStyle.style_label(name_lbl, 16, UiStyle.TEXT_WHITE, 3)
		hbox.add_child(name_lbl)

		var score_lbl := Label.new()
		score_lbl.text = str(kills)
		UiStyle.style_headline(score_lbl, 20, UiStyle.TEXT_WHITE, 3)
		hbox.add_child(score_lbl)

		UiStyle.ignore_mouse_recursive(strip)
		_top3_list.add_child(strip)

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
	var bg := Color.TRANSPARENT if is_header else (Color(UiStyle.GOLD, 0.2) if is_self else Color(1.0, 1.0, 1.0, 0.05))
	panel.add_theme_stylebox_override("panel", UiStyle.make_strip(bg, UiStyle.GOLD if is_self else Color.TRANSPARENT, 14, 3))
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	var text_col := UiStyle.TEXT_MUTED if is_header else UiStyle.TEXT_WHITE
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
	UiStyle.style_label(kills_lbl, fsize, UiStyle.TEXT_WHITE if not is_header else UiStyle.TEXT_MUTED, 3)
	hbox.add_child(kills_lbl)

	var deaths_lbl := Label.new()
	deaths_lbl.text = deaths_text
	deaths_lbl.custom_minimum_size = Vector2(78.0, 0.0)
	deaths_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyle.style_label(deaths_lbl, fsize, UiStyle.TEXT_MUTED, 3)
	hbox.add_child(deaths_lbl)

	return panel
