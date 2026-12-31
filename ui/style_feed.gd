class_name StyleFeed
extends CanvasLayer
## One word below the crosshair for a hit with style, with a sound that rises with every kind that comes together.

const SHOW_SECONDS := 0.9
const PAUSE := 0.25
const WORDS := {Rewards.Style.AIR: "HAVADAN", Rewards.Style.SLIDE: "KAYARAK", Rewards.Style.BEHIND: "ARKADAN"}
const SOUNDS: Array[AudioStream] = [preload("res://audio/style_1.wav"), preload("res://audio/style_2.wav"), preload("res://audio/style_3.wav")]
const RUSH: AudioStream = preload("res://audio/rush_1.wav")

var _word := Label.new()
var _left := 0.0
var _quiet := 0.0
var _player := AudioStreamPlayer.new()
var _breath := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 1
	_word.set_anchors_preset(Control.PRESET_CENTER)
	_word.anchor_top = 0.575
	_word.anchor_bottom = 0.575
	_word.offset_left = -300.0
	_word.offset_right = 300.0
	_word.offset_bottom = 36.0
	_word.pivot_offset = Vector2(300.0, 18.0)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_label(_word, 24, UiStyle.TEAL, 6)
	_word.modulate.a = 0.0
	add_child(_word)
	_breath.stream = RUSH
	_breath.volume_db = -8.0
	for player: AudioStreamPlayer in [_player, _breath]:
		add_child(player)


func watch(rewards: Rewards) -> void:
	rewards.styled.connect(show_styles)
	rewards.rushed.connect(_breath.play)


func show_styles(styles: int) -> void:
	var words: Array[String] = []
	for style: int in WORDS:
		if styles & style:
			words.append(WORDS[style])
	if words.is_empty():
		return
	_word.text = "  +  ".join(words)
	_left = SHOW_SECONDS
	# Blows from behind in a row are one thing, not five.
	if _quiet <= 0.0:
		_player.stream = SOUNDS[mini(words.size(), SOUNDS.size()) - 1]
		_player.volume_db = -7.0
		_player.play()
	_quiet = PAUSE


## The clang of the blades is the sound of this one.
func show_parry() -> void:
	_word.text = "SAVUŞTURDUN"
	_left = SHOW_SECONDS


func clear() -> void:
	_left = 0.0


func _process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	_left = maxf(_left - delta, 0.0)
	var age := SHOW_SECONDS - _left
	_word.modulate.a = minf(_left / 0.3, 1.0)
	_word.scale = Vector2.ONE * (1.0 + 0.35 * maxf(1.0 - age / 0.12, 0.0))
