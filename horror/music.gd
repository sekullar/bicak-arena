class_name HorrorMusic
extends Node
## The score. Mostly silent; a low dread when the wolf is near, a sting and the chase once it has seen
## its prey. Made of orchestral recordings by tools/make_horror_music.py.

enum Mood { QUIET, DREAD, CHASE }

## The chase goes on this long after the last sight of each other.
const HOLD := 6.0
## The sting does not return sooner than this after a chase.
const STING_PAUSE := 9.0

var mood := Mood.QUIET

var _sting := AudioStreamPlayer.new()
var _chase := AudioStreamPlayer.new()
var _dread := AudioStreamPlayer.new()
var _held := 0.0
var _calm := 100.0


func _ready() -> void:
	_sting.stream = load("res://horror/audio/mus_sting.ogg")
	_sting.volume_db = -1.0
	add_child(_sting)
	for pair: Array in [[_chase, "mus_chase"], [_dread, "mus_dread"]]:
		var player: AudioStreamPlayer = pair[0]
		var stream: AudioStreamOggVorbis = load("res://horror/audio/%s.ogg" % pair[1]).duplicate()
		stream.loop = true
		player.stream = stream
		player.volume_db = -60.0
		add_child(player)


## `seen`: the hunter has the prey in sight right now. `near`: it is close, seen or not.
## `soft`: for the hunter, whose ears are needed for the prey.
func follow(seen: bool, near: bool, delta: float, soft := false) -> void:
	_held = HOLD if seen else maxf(_held - delta, 0.0)
	if _held > 0.0:
		if mood != Mood.CHASE and _calm >= STING_PAUSE:
			_sting.volume_db = -14.0 if soft else -1.0
			_sting.play()
		mood = Mood.CHASE
		_calm = 0.0
	else:
		mood = Mood.DREAD if near else Mood.QUIET
		_calm += delta
	_fade(_chase, (-19.0 if soft else -5.0) if mood == Mood.CHASE else -60.0, 70.0 if mood == Mood.CHASE else 16.0, delta)
	_fade(_dread, -9.0 if mood == Mood.DREAD else -60.0, 14.0, delta)


func stop() -> void:
	_held = 0.0
	_calm = 100.0
	mood = Mood.QUIET
	for player: AudioStreamPlayer in [_sting, _chase, _dread]:
		player.stop()
		player.volume_db = -60.0 if player != _sting else -1.0


## `rate` is in decibels a second.
func _fade(player: AudioStreamPlayer, to: float, rate: float, delta: float) -> void:
	if to > -59.0 and not player.playing:
		player.volume_db = maxf(player.volume_db, -30.0)
		player.play()
	player.volume_db = move_toward(player.volume_db, to, rate * delta)
	if player.playing and player.volume_db <= -59.0:
		player.stop()
