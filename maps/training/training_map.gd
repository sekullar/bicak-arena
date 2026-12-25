class_name TrainingMap
extends ArenaMap
## Blockout arena for up to 12 players: open centre for brawling, tall narrow
## walls and a second floor at the edges. One quarter is described here and
## repeated four times.

const HALF_SIZE := 40.0
const WALL_HEIGHT := 14.0
const UPPER_FLOOR := 4.0

const FLOOR_COLOR := Color(0.42, 0.74, 0.5)
const BORDER_COLOR := Color(0.35, 0.45, 0.75)
const CORRIDOR_COLOR := Color(0.98, 0.72, 0.3)
const PLATFORM_COLOR := Color(0.7, 0.5, 0.88)
const COVER_COLOR := Color(0.97, 0.5, 0.55)

const QUARTER_SPAWNS: Array[Vector3] = [
	Vector3(28, UPPER_FLOOR + 0.1, 28),
	Vector3(17, 0.1, 33),
	Vector3(23, 0.1, 5),
]


func _build() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(HALF_SIZE * 2, 1, HALF_SIZE * 2), FLOOR_COLOR)
	for quarter in 4:
		_build_quarter(Basis(Vector3.UP, quarter * PI / 2))


func _build_quarter(turn: Basis) -> void:
	_box(Vector3(0, WALL_HEIGHT / 2, HALF_SIZE + 0.5),
			Vector3(HALF_SIZE * 2 + 2, WALL_HEIGHT, 1), BORDER_COLOR, turn)

	# Two parallel walls to bounce between.
	_box(Vector3(0, 4, 30), Vector3(14, 8, 1), CORRIDOR_COLOR, turn)
	_box(Vector3(0, 4, 34.5), Vector3(14, 8, 1), CORRIDOR_COLOR, turn)

	# Second floor with a ramp, plus a perch only reachable by wall jumps.
	_box(Vector3(28, UPPER_FLOOR - 0.3, 28), Vector3(14, 0.6, 14), PLATFORM_COLOR, turn)
	_box(Vector3(37, 7.7, 37), Vector3(6, 0.6, 6), PLATFORM_COLOR, turn)
	_ramp(Vector3(28, 0, 11), Vector3(28, UPPER_FLOOR, 21), 5.0, PLATFORM_COLOR, turn)

	# Low cover around the open centre.
	_box(Vector3(12, 1, 12), Vector3(3, 2, 3), COVER_COLOR, turn)
	_box(Vector3(17, 1.5, -2), Vector3(1.5, 3, 6), COVER_COLOR, turn)

	for point in QUARTER_SPAWNS:
		spawn_points.append(turn * point)
