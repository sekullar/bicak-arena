class_name HorrorHaunt
extends Node
## What the ward does by itself, for each survivor alone: a lamp that bursts, steps behind the back, iron
## struck somewhere far off. It comes only while nothing hunts, so that it never covers a real warning, and
## it never uses a sound of the wolf.

const FIRST := Vector2(22.0, 38.0)
const PAUSE := Vector2(20.0, 48.0)

## The game: plays sounds and knows the map.
var game: Node
var _wait := randf_range(FIRST.x, FIRST.y)
var _last := ""


## `calm`: alive, on the feet, and nothing near.
func follow(delta: float, calm: bool, eye: Transform3D) -> void:
	if not calm:
		# Some breath after a chase.
		_wait = maxf(_wait, 9.0)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(PAUSE.x, PAUSE.y)
	var kinds: Array[String] = ["lamp", "steps", "iron"]
	kinds.erase(_last)
	_last = kinds.pick_random()
	play(_last, eye)


func play(kind: String, eye: Transform3D) -> void:
	var back := eye.basis.z
	back.y = 0.0
	back = back.normalized()
	match kind:
		"lamp":
			var at: Vector3 = game.map.burst_lamp(eye.origin, -back)
			if at != Vector3.INF:
				game._play_at("shatter", at, 26.0, -4.0)
			else:
				play("iron", eye)
		"steps":
			# Four steps that come closer and stop when one listens.
			for i in 4:
				get_tree().create_timer(i * randf_range(0.42, 0.5)).timeout.connect(func() -> void:
					if game._in_hunt and game.map != null:
						game._play_at("step", eye.origin + back * (6.5 - i * 1.2) - Vector3.UP * 1.6, 16.0, -4.0 - (3 - i) * 1.5))
		"iron":
			var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			game._play_at(["chain", "ring"].pick_random(), eye.origin + way * randf_range(14.0, 22.0), 60.0, -7.0)
