class_name Announcer
extends CanvasLayer
## Big text and sound for series and other news. A file with the name of the news in
## the player's sound folder replaces the built-in boom.

const BOOM := preload("res://audio/announce_1.wav")
const SHOW_SECONDS := 1.9
## Pitch of the built-in boom by news; everything else is played as it is.
const PITCHES := {&"seri_bitti": 0.8, &"son_dakika": 0.9}
const COLORS := {&"ilk_kan": UiStyle.DANGER, &"intikam": UiStyle.DANGER, 
		&"seri_bitti": UiStyle.TEAL, &"son_dakika": UiStyle.TEXT_WHITE}
## Steps of others are worth a sound for everybody from here on.
const LOUD_STEP := 5
const HOT_STEP := 5
## Names from before every kill had a sound.
const OLD_NAMES := {&"ikili": &"kill2", &"uclu": &"kill3", &"dortlu": &"kill4", &"besli": &"kill5"}

const BUS := &"Announcer"
const MAX_VOLUME := 1.5

@export var story: MatchStory

## 0 is silent, 1 is normal, more is louder than everything else.
var volume := 1.0:
	set(value):
		volume = clampf(value, 0.0, MAX_VOLUME)
		var bus := AudioServer.get_bus_index(BUS)
		AudioServer.set_bus_mute(bus, volume < 0.01)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.01)))

var _title := Label.new()
var _note := Label.new()
var _left := 0.0
var _age := 0.0
var _own_until := 0.0
var _sounds: Dictionary[StringName, AudioStream] = {}
var _player := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 2
	_place(_title, 0.17, 58, 15)
	_place(_note, 0.265, 22, 6)
	OwnAudio.make_bus(BUS)
	_player.bus = BUS
	add_child(_player)
	var settings := ConfigFile.new()
	settings.load(VoiceLines.SETTINGS_PATH)
	volume = float(settings.get_value("ses", "anons", 1.0))
	OwnAudio.prepare()
	for path in OwnAudio.files(OwnAudio.SOUNDS):
		var stream := OwnAudio.read(path)
		if stream != null:
			_sounds[kind_of(path)] = stream
	story.told.connect(_on_told)
	story.match_.session_reset.connect(clear)


## "01_first_blood.wav" is the sound of the first kill; other files are named after their news.
static func kind_of(path: String) -> StringName:
	var file := path.get_file().get_basename().to_lower()
	if file.left(1).is_valid_int():
		return StringName("kill%d" % file.get_slice("_", 0).to_int())
	return OLD_NAMES.get(StringName(file), StringName(file))


static func _step(kind: StringName) -> int:
	return kind.trim_prefix("kill").to_int() if kind.begins_with("kill") else 0


func save() -> void:
	var settings := ConfigFile.new()
	settings.load(VoiceLines.SETTINGS_PATH)
	settings.set_value("ses", "anons", volume)
	settings.save(VoiceLines.SETTINGS_PATH)


## Something to hear while the volume is being set.
func play_sample() -> void:
	_play(&"kill2", true)


## Seconds until the current sound of the player's own news is over.
func remaining() -> float:
	return _player.stream.get_length() - _player.get_playback_position() if _player.playing and volume >= 0.01 else 0.0


func _place(label: Label, height: float, size: int, outline: int) -> void:
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.anchor_top = height
	label.anchor_bottom = height
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(label, size, UiStyle.TEXT_WHITE, outline)
	label.modulate.a = 0.0
	add_child(label)


func clear() -> void:
	_left = 0.0
	_own_until = 0.0


func _on_told(kind: StringName, title: String, note: String, mine: bool) -> void:
	# News about others never covers the player's own.
	if not mine and _own_until > 0.0:
		return
	_play(kind, mine)
	if title.is_empty():
		return
	_title.text = title
	_note.text = note
	_title.add_theme_color_override("font_color", UiStyle.CORAL if _step(kind) >= HOT_STEP else COLORS.get(kind, UiStyle.GOLD))
	_title.add_theme_font_size_override("font_size", 58 if mine else 30)
	_left = SHOW_SECONDS
	_age = 0.0
	if mine:
		_own_until = SHOW_SECONDS


func _play(kind: StringName, mine: bool) -> void:
	var step := _step(kind)
	if not mine and step < LOUD_STEP and kind != &"ilk_kan":
		return
	# First blood, revenge and the end of a series are first kills of a life, too.
	if not _sounds.has(kind) and kind in [&"ilk_kan", &"intikam", &"seri_bitti"] and _sounds.has(&"kill1"):
		kind = &"kill1"
	var own := _sounds.has(kind)
	if not own and step == 1:
		return
	_player.stream = _sounds[kind] if own else BOOM
	_player.pitch_scale = 1.0 if own else PITCHES.get(kind, 1.0 + 0.05 * step)
	_player.volume_db = 1.0 if mine else -9.0
	_player.play()


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	_own_until = maxf(_own_until - delta, 0.0)
	_age += delta
	var shown := minf(_left / 0.35, 1.0)
	_title.modulate.a = shown
	_note.modulate.a = shown
	# Slams in large and settles.
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * (1.0 + 0.9 * exp(-_age * 16.0))
