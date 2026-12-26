class_name PerformanceLog
extends Node
## Measures the running match and writes it down as a text that a player can copy and send, see `report`.
## Holds nothing personal: no names of players or of the computer, no addresses. Nothing is sent by itself.

## Loading and the first pictures would spoil the numbers.
const SKIPPED_SECONDS := 3.0
## A frame this much longer than the usual one, and at least so many milliseconds, is a hitch.
const HITCH_FACTOR := 3.0
const HITCH_MS := 50.0
## An event so long before a hitch is named next to it.
const EVENT_MS := 400
const KEPT_HITCHES := 8
const KEPT_MINUTES := 12
const LONGEST := 1000

var _match: Match
var _was_active := false
var _before := 0
var _skip := 0.0
## Frames by their length in whole milliseconds.
var _lengths := PackedInt32Array()
var _frames := 0
var _seconds := 0.0
var _usual := 16.0
var _card := 0.0
var _card_frames := 0
var _draw := 0.0
var _program := 0.0
var _samples := 0
var _calls := 0.0
var _most_fighters := 0
var _away := 0.0
var _map := ""
## [seconds, frames, setting] each.
var _minutes: Array[Array] = []
## [length in ms, second of the match, what happened] each, longest first.
var _hitches: Array[Array] = []
var _hitch_count := 0
## The latest events: [text, time in ms].
var _events: Array[Array] = []
var _fighters := 0
var _since_sample := 0.0


func _init() -> void:
	name = "Performance"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_clear()


func watch(game: Match, abilities: Abilities) -> void:
	_match = game
	game.fighter_died.connect(func(victim: Fighter, _attacker: Fighter) -> void: note("%s öldü" % victim.stats.display_name))
	game.fighter_respawned.connect(func(fighter: Fighter) -> void: note("%s doğdu" % fighter.stats.display_name))
	game.fighter_transformed.connect(func(fighter: Fighter) -> void: note("%s karakterine geçildi" % ("Eşek" if fighter.donkey else fighter.stats.display_name)))
	game.match_restarted.connect(func() -> void: note("yeni maç başladı"))
	abilities.performed.connect(func(fighter: Fighter, action: int) -> void:
		var slot: int = Abilities.LOADOUT[fighter.character].find(action)
		note("%s: %s" % [fighter.stats.display_name, CharacterGuide.abilities(fighter.character)[slot][0] if slot >= 0 else "yeteneğin devamı"]))
	Graphics.changed.connect(func() -> void: note("kalite ayarı değişti"))


func note(what: String) -> void:
	_events.append([what, Time.get_ticks_msec()])
	if _events.size() > 3:
		_events.pop_front()


func _just_happened(length: float) -> String:
	var since := Time.get_ticks_msec() - EVENT_MS - int(length)
	return " + ".join(_events.filter(func(event: Array) -> bool: return event[1] >= since).map(func(event: Array) -> String: return event[0]))


func _clear() -> void:
	_lengths.resize(LONGEST + 1)
	_lengths.fill(0)
	_frames = 0
	_seconds = 0.0
	_usual = 16.0
	_card = 0.0
	_card_frames = 0
	_draw = 0.0
	_program = 0.0
	_samples = 0
	_calls = 0.0
	_most_fighters = 0
	_away = 0.0
	_minutes.clear()
	_hitches.clear()
	_hitch_count = 0
	_since_sample = 0.0


func _process(_delta: float) -> void:
	# The clock on the wall: the delta of the engine is slowed down by the last blow.
	var now := Time.get_ticks_usec()
	var length := (now - _before) / 1000.0
	_before = now
	var active := is_instance_valid(_match) and _match.active
	if active and not _was_active:
		_clear()
		_skip = SKIPPED_SECONDS
	_was_active = active
	if not active:
		return
	if _skip > 0.0:
		# Loading itself is one very long frame.
		_skip -= minf(length, 50.0) / 1000.0
		return
	# In the background the system itself slows the game down.
	if not get_tree().root.has_focus() and DisplayServer.get_name() != "headless":
		_away += length / 1000.0
		return
	if _match.fighters.size() != _fighters:
		_fighters = _match.fighters.size()
		note("oyuncu sayısı %d oldu" % _fighters)
	add_frame(length)
	var screen := get_tree().root.get_viewport_rid()
	var card := RenderingServer.viewport_get_measured_render_time_gpu(screen)
	if card > 0.0:
		_card += card
		_card_frames += 1
	_draw += RenderingServer.viewport_get_measured_render_time_cpu(screen) + RenderingServer.get_frame_setup_time_cpu()
	_since_sample += length
	if _since_sample >= 1000.0:
		_since_sample = 0.0
		_samples += 1
		_program += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_most_fighters = maxi(_most_fighters, _match.fighters.size())
		_map = MapList.MAPS[_match.arena.map_index].name


## One frame of the match, in milliseconds.
func add_frame(length: float) -> void:
	_frames += 1
	_lengths[clampi(roundi(length), 0, LONGEST)] += 1
	var minute := int(_seconds / 60.0)
	_seconds += length / 1000.0
	if minute < KEPT_MINUTES:
		if _minutes.size() <= minute:
			_minutes.append([0.0, 0, ""])
		_minutes.back()[0] += length / 1000.0
		_minutes.back()[1] += 1
		_minutes.back()[2] = _setting()
	if length >= maxf(_usual * HITCH_FACTOR, HITCH_MS):
		_hitch_count += 1
		_hitches.append([length, _seconds, _just_happened(length)])
		_hitches.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		_hitches.resize(mini(_hitches.size(), KEPT_HITCHES))
	else:
		_usual = lerpf(_usual, length, 0.05)


static func _setting() -> String:
	return "%s, %%%d" % [["düşük", "orta", "yüksek"][Graphics.level], roundi(Graphics.display.share_now() * 100.0)]


## Length in ms which only the given share of all frames exceeds.
func slowest(share: float) -> float:
	var left := maxi(ceili(_frames * share), 1)
	for length in range(LONGEST, 0, -1):
		left -= _lengths[length]
		if left <= 0:
			return float(length)
	return 1.0


## What holds the game back, as far as the numbers tell. `cap` is the highest rate the settings allow, 0 for none.
static func verdict(rate: float, card: float, cap: float, vsync: bool) -> String:
	if rate <= 0.0:
		return "ölçüm yok"
	if vsync and absf(rate - 30.0) < 2.0 and card > 0.0 and card < 15.0:
		return "FPS 30'da kilitli gibi: VSync ya da pil tasarrufu olabilir"
	if cap > 0.0 and rate >= cap * 0.93:
		return "FPS, ayarların izin verdiği sınırda"
	if card <= 0.0:
		return "ekran kartı ölçülemedi, belli değil"
	var frame := 1000.0 / rate
	# With vsync a card that just misses the beat waits for the next one.
	if card >= frame * 0.8 or (vsync and cap > 0.0 and card >= 900.0 / cap):
		return "ekran kartı yetişemiyor"
	return "ekran kartı bekliyor; işlemci ya da oyunun kendisi yavaşlatıyor"


## The whole text for the clipboard.
func report() -> String:
	var display := Graphics.display
	var screen := get_tree().root
	var refresh := DisplayServer.screen_get_refresh_rate()
	var memory := OS.get_memory_info()
	var lines: PackedStringArray = [
		"BIÇAK ARENA PERFORMANS RAPORU",
		"Sürüm %s, %s %s" % [ProjectSettings.get_setting("application/config/version"), OS.get_name(), OS.get_version()],
		"İşlemci: %s (%d çekirdek)" % [OS.get_processor_name().strip_edges(), OS.get_processor_count()],
		"Ekran kartı: %s (%s)" % [RenderingServer.get_video_adapter_name(), "ayrı kart"
				if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else "tümleşik ya da bilinmiyor"],
		"RAM: %.1f GB, boş %.1f GB" % [float(memory.get("physical", 0)) / 1073741824.0, float(memory.get("free", 0)) / 1073741824.0],
		"Ayar: %s%s, pencere %d×%d, VSync %s, FPS sınırı %s, ekran %s" % [_setting(), " otomatik" if display.scale_wanted <= 0.0 else "",
				screen.size.x, screen.size.y, "açık" if display.vsync else "kapalı", str(display.limit) if display.limit > 0 else "yok",
				"%d Hz" % roundi(refresh) if refresh > 0.0 else "bilinmiyor"],
		"",
	]
	if _seconds < 5.0:
		lines.append("Maç ölçümü yok: önce en az 10 saniye oyna, sonra kopyala.")
		return "\n".join(lines)
	var rate := _frames / _seconds
	var card := _card / _card_frames if _card_frames > 0 else 0.0
	var cap := float(display.limit)
	if display.vsync and refresh > 0.0:
		cap = minf(cap, refresh) if cap > 0.0 else refresh
	lines.append("Son maç: %s, en çok %d kişi, %s ölçüldü" % [_map, _most_fighters, _time(_seconds)])
	lines.append("FPS: ortalama %d, en yavaş %%1: %d" % [roundi(rate), roundi(1000.0 / slowest(0.01))])
	lines.append("Kare başına: toplam %.1f ms, oyun en çok %.1f, çizim hazırlığı %.1f, ekran kartı %s, %d çizim" % [1000.0 / rate,
			_program / maxi(_samples, 1), _draw / _frames, "%.1f" % card if card > 0.0 else "ölçülemedi", roundi(_calls / maxi(_samples, 1))])
	lines.append("Tahmin: %s" % verdict(rate, card, cap, display.vsync))
	lines.append("")
	lines.append("Dakika dakika FPS:")
	for i in _minutes.size():
		lines.append("%d. dk: %d (%s)" % [i + 1, roundi(_minutes[i][1] / maxf(_minutes[i][0], 0.001)), _minutes[i][2]])
	lines.append("")
	lines.append("Takılma: %d kez%s" % [_hitch_count, ", en uzunları:" if _hitch_count > 0 else ""])
	for hitch in _hitches:
		lines.append("%d ms, %s%s" % [roundi(hitch[0]), _time(hitch[1]), ", hemen önce: " + hitch[2] if hitch[2] != "" else ""])
	if _away > 1.0:
		lines.append("Oyun %s arka planda kaldı, o süre sayılmadı." % _time(_away))
	return "\n".join(lines)


static func _time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
