class_name Feel
## The feel of hitting and moving: click queue, hit window, lunge, directed reactions, momentum and slide.
## `weighty` adds the weight of every single hit: blade and victim stop together, a deep sound, a short flash and
## a stronger reaction to light blows. A swing that meets nothing pulls the view along, and a wall throws the
## weapon back. It is off unless practice switches it on, step by step to compare.

## Seconds for which blade and victim stop, from the lightest to the hardest push.
const STOP := Vector2(0.07, 0.15)
## Push of the hardest weapon.
const MOST_PUSH := 13.0
## How fast a swing through the air turns the view, in radians per second; 1 comes to about 3 degrees.
const PULL := Vector2(0.4, 1.45)
## Seconds for which the blade sticks to a wall.
const WALL_STOP := Vector2(0.07, 0.13)

static var on := true
static var weighty := false


static func reset() -> void:
	on = true
	weighty = false


## From new to old to heavy and round again.
static func next() -> void:
	if on and weighty:
		weighty = false
	else:
		on = not on
		weighty = on


static func label() -> String:
	return ("AĞIR" if weighty else "YENİ") if on else "ESKİ"


static func has_weight() -> bool:
	return on and weighty


static func stop_seconds(push: float) -> float:
	return lerpf(STOP.x, STOP.y, clampf(push / MOST_PUSH, 0.0, 1.0)) if has_weight() else 0.0


## Turn of the view when a swing goes through the air. `way` is the turn that the body makes with it, of length 1.
static func swing_pull(way: Vector3, push: float) -> Vector3:
	if not has_weight():
		return Vector3.ZERO
	return way * lerpf(PULL.x, PULL.y, clampf(push / MOST_PUSH, 0.0, 1.0))


## How strongly a body reacts to a push.
static func reaction(push: float) -> float:
	var strength := clampf(push / MOST_PUSH, 0.35, 1.0)
	return remap(strength, 0.35, 1.0, 0.7, 1.25) if has_weight() else strength
