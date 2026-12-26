class_name DisplaySettings
extends CanvasLayer
## How the picture reaches the screen: size of the 3D picture, vertical sync, limit of frames, and a line of
## measurements (F10) that tells whether program, graphics card or system hold the game back.

const SCALES: Array[float] = [0.0, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
const LIMITS: Array[int] = [0, 60, 120, 144, 240]
## The automatic size starts with about so many lines, however dense the screen is.
const LINES := 1100.0
## Milliseconds of the graphics card per frame: above the first the picture gets smaller, and it only
## grows if it would stay below the second.
const HEAVY := 13.0
const LIGHT := 9.0
const STEP := 0.1
const PAUSE := 3.0

## Share of the full size; 0 finds it by itself.
var scale_wanted := 1.0
var vsync := true
## Frames per second, 0 for no limit.
var limit := 0
var measuring := false
var _scale_now := 1.0
var _label := Label.new()
var _passed := 0.0
var _frames := 0
var _card := 0.0
var _wait := PAUSE
## Without a clock in the graphics card: frames per second before the last try, and whether trying helps.
var _before_try := 0.0
var _hopeless := false


func _ready() -> void:
	layer = 65
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Below the table of the leaders.
	_label.position = Vector2(12, 170)
	_label.add_theme_stylebox_override("normal", UiStyle.make_panel(Color(0.05, 0.07, 0.13, 0.78), UiStyle.INK, 8, 0, 0, 8, 4))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(_label, 14, UiStyle.TEXT_WHITE, 5)
	add_child(_label)
	_label.hide()


func read(settings: ConfigFile) -> void:
	# Small computers and dense screens need the smaller picture.
	var modest := RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	scale_wanted = clampf(float(settings.get_value("goruntu", "olcek", 0.0 if modest else 1.0)), 0.0, 1.0)
	vsync = settings.get_value("goruntu", "vsync", true) == true
	limit = maxi(int(settings.get_value("goruntu", "sinir", 0)), 0)
	measuring = settings.get_value("goruntu", "olcum", false) == true


func write(settings: ConfigFile) -> void:
	settings.set_value("goruntu", "olcek", scale_wanted)
	settings.set_value("goruntu", "vsync", vsync)
	settings.set_value("goruntu", "sinir", limit)
	settings.set_value("goruntu", "olcum", measuring)


func apply() -> void:
	_label.visible = measuring
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var screen := get_tree().root
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = limit
	var dense := DisplayServer.screen_get_scale() > 1.5
	screen.msaa_3d = Viewport.MSAA_2X if dense or Graphics.level == Graphics.MEDIUM else Viewport.MSAA_4X
	# The performance report needs it in every match.
	RenderingServer.viewport_set_measure_render_time(screen.get_viewport_rid(), true)
	_hopeless = false
	_before_try = 0.0
	_resize(scale_wanted if scale_wanted > 0.0 else clampf(snappedf(LINES / maxf(screen.size.y, 1.0), STEP), SCALES[1], 1.0))


func _resize(share: float) -> void:
	_scale_now = share
	_wait = PAUSE
	var screen := get_tree().root
	screen.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if share < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	screen.scaling_3d_scale = share


## Share of the full size in use.
func share_now() -> float:
	return _scale_now


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		measuring = not measuring
		apply()
		Graphics.save()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" or not measuring and scale_wanted > 0.0:
		return
	_passed += delta
	_frames += 1
	_wait -= delta
	var screen := get_tree().root.get_viewport_rid()
	_card += RenderingServer.viewport_get_measured_render_time_gpu(screen)
	if _passed < 0.5:
		return
	var rate := _frames / _passed
	var card := _card / _frames
	_passed = 0.0
	_frames = 0
	_card = 0.0
	if scale_wanted <= 0.0 and _wait <= 0.0:
		var next := next_scale(rate, card)
		if not is_equal_approx(next, _scale_now):
			_resize(next)
	if measuring:
		var draw := RenderingServer.viewport_get_measured_render_time_cpu(screen) + RenderingServer.get_frame_setup_time_cpu()
		_label.text = report(rate, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, draw, card)


## The size for the next seconds.
func next_scale(rate: float, card: float) -> float:
	var smaller := maxf(_scale_now - STEP, SCALES[1])
	var larger := minf(_scale_now + STEP, 1.0)
	if card > 0.0:
		if card > HEAVY:
			return smaller
		return larger if card * pow(larger / _scale_now, 2.0) < LIGHT else _scale_now
	# This card has no clock. A smaller picture is only worth it if it really brings frames.
	if _before_try > 0.0:
		var before := _before_try
		_before_try = 0.0
		if rate < before * 1.08:
			_hopeless = true
			return larger
	if _hopeless or rate > 55.0 or is_equal_approx(smaller, _scale_now):
		return _scale_now
	_before_try = rate
	return smaller


func report(rate: float, program: float, draw: float, card: float) -> String:
	var screen := get_tree().root
	var seen := Vector2i(Vector2(screen.size) * _scale_now)
	var text := "%d FPS   oyun %.1f ms   çizim hazırlığı %.1f ms   ekran kartı %s\n%d×%d (%%%d%s)   %s   VSync %s   sınır %s   ekran %d Hz   %d çizim" % [
			roundi(rate), program, draw, "%.1f ms" % card if card > 0.0 else "ölçülemiyor", seen.x, seen.y, roundi(_scale_now * 100.0),
			" otomatik" if scale_wanted <= 0.0 else "", ["DÜŞÜK", "ORTA", "YÜKSEK"][Graphics.level], "açık" if vsync else "kapalı",
			str(limit) if limit > 0 else "yok", roundi(DisplayServer.screen_get_refresh_rate()),
			roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
	if is_locked(rate, program + draw, card):
		text += "\nOyun hızlı ama ekran 30'a kilitli: Düşük Güç Modu'nu kapat ya da VSync'i kapat."
	return text


## 30 frames although all the work of a frame would fit into half of the time.
static func is_locked(rate: float, program: float, card: float) -> bool:
	return absf(rate - 30.0) < 2.0 and card > 0.0 and maxf(program, card) < 15.0
