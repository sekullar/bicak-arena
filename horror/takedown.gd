class_name HorrorTakedown
extends RefCounted
## A hunter with its prey as one scene of five seconds: both bodies move by clips made for one another
## (tools/models/takedown*.py), laid at the same spot, and whoever is in it sees it out of their own body.
## The wolf tears at it on the floor, the witch lifts it by the neck, the mimic holds it like a friend until its
## skin splits. Without the clips nothing here happens and the older poses play.

## Seconds of the scene at which something is felt: [when, what], by kind of hunter.
const MOMENTS := [
	[[0.31, "floor"], [0.73, "snap"], [0.97, "snap"], [1.47, "bite"], [1.87, "wrench"], [2.08, "wrench"], [2.29, "wrench"],
		[2.48, "wrench"], [2.66, "wrench"], [2.83, "wrench"], [3.08, "rip"], [3.3, "chew"], [3.5, "chew"], [3.7, "chew"], [4.17, "slash"],
		[4.65, "bite"], [4.95, "chew"]],
	[[0.03, "seize"], [0.62, "choke"], [1.04, "lift"], [1.55, "choke"], [1.97, "crack"], [2.24, "crack"], [2.65, "break"], [3.08, "shriek"], [3.9, "slam"],
		[4.44, "slash"], [4.78, "close"]],
	[[0.32, "hands"], [1.4, "crack"], [1.55, "split"], [1.64, "squeal"], [2.2, "bite"], [2.56, "wrench"], [2.92, "wrench"], [3.26, "wrench"], [3.41, "knees"],
		[3.62, "chew"], [3.84, "chew"], [4.02, "chew"], [4.14, "rip"], [4.58, "floor"], [4.78, "bite"], [5.02, "chew"]]]
## While the mouth is at the shoulder or the throat, there is no face to look at.
const BURIED := [
	[[0.0, 0.0], [1.3, 0.0], [1.46, 1.0], [2.95, 1.0], [3.14, 0.0], [4.5, 0.0], [4.64, 1.0], [5.4, 1.0]],
	[[0.0, 0.0], [5.4, 0.0]],
	[[0.0, 0.0], [2.08, 0.0], [2.24, 1.0], [4.12, 1.0], [4.24, 0.0], [4.6, 0.0], [4.76, 1.0], [5.4, 1.0]]]
## The part of the prey.
const PREY_CLIP := ["mauled", "lifted", "embraced"]
## Its part in the body it borrows, and when that splits.
const MASK_CLIP := "embrace"
const SPLIT := 1.55
## How far from the prey the hunter's part begins, and how much room it needs on that side.
const STARTS := [0.0, 1.12, 1.32]
const BEHIND := [0.8, 1.3, 0.9]
## Seconds until everybody is back where they really are.
const LEAVE := 0.4
## How near the eye of the prey may come to the bones of the hunter's head and neck.
const CLEAR := [0.33, 0.43, 0.27]
## Which ways are tried for the prey to fall when a wall is behind it.
## The wolf is framed as though it stood this far down the body: its face high in the view, the floor under it.
const FRAMED := 1.15
const WAYS := [0.0, 0.45, -0.45, 0.9, -0.9, 1.35, -1.35, 1.8, -1.8, 2.4, -2.4, PI]

var game: Node3D
## The own body, without its head: seen only from inside. A mimic has a second one.
var _own: HorrorCreature
var _own_mask: HorrorCreature
var _own_hunts := false
## prey -> {wolf, kind, at, lie, t, from, torch, masked}
var _scenes: Dictionary = {}
var _gaze := Quaternion.IDENTITY
var _eye := Vector3.ZERO
var _sense_was := 0.0
## Bodies on their way from where the scene had them to where they really are: id -> [from, seconds].
var _leaving: Dictionary = {}
## Those who stay lying as the scene has left them: prey -> heading.
var _laid: Dictionary = {}
## Those whom the long arm is drawing in.
var _drawn: Dictionary = {}
## Seconds since the own view has left the scene.
var _out := 9.0


func _init(of: Node3D) -> void:
	game = of


## At the start of a hunt, so that nothing has to be loaded in the middle of it.
func prepare(role: int, kind: int) -> void:
	clear()
	_own_hunts = role == HorrorRules.Role.WOLF
	_own = _inside(HorrorCreature.new(_own_hunts, kind if _own_hunts else HorrorRules.Kind.WOLF))
	if _own_hunts and kind == HorrorRules.Kind.MIMIC:
		_own_mask = _inside(HorrorCreature.new(false))
		_own_mask.scene_clip = MASK_CLIP


func _inside(body: HorrorCreature) -> HorrorCreature:
	body.visible = false
	body.process_priority = -1
	game.add_child(body)
	body.behead()
	body.empty_hands()
	return body


## The own body of the wolf, or null.
func own_wolf() -> HorrorCreature:
	return _own if _own_hunts and _own.kind == HorrorRules.Kind.WOLF else null


func clear() -> void:
	for prey: int in _scenes:
		(_scenes[prey].torch as Node).queue_free()
	for body: HorrorCreature in [_own, _own_mask]:
		if body != null and is_instance_valid(body):
			body.queue_free()
	_own = null
	_own_mask = null
	_scenes.clear()
	_leaving.clear()
	_laid.clear()
	_drawn.clear()
	_out = 9.0
	_sense_was = 0.0


## Whether the own player is in such a scene.
func mine() -> bool:
	return _my_scene() != 0


## The prey of the scene the own player is in, as either of the two.
func _my_scene() -> int:
	var me: int = game.multiplayer.get_unique_id()
	return me if _scenes.has(me) else _scene_of(me)


func holds(prey: int) -> bool:
	return _scenes.has(prey)


func _scene_of(hunter: int) -> int:
	for prey: int in _scenes:
		if _scenes[prey].wolf == hunter:
			return prey
	return 0


## Held by somebody who still looks like a friend.
func gentle(prey: int) -> bool:
	return _scenes.has(prey) and _scenes[prey].masked and _scenes[prey].t < SPLIT


## Whether this hunter's catch brings its own sounds and shocks, instead of the thud and the roar of being thrown down.
func tells(hunter: int) -> bool:
	if not game._bodies.has(hunter) or game._bodies[hunter].kind == HorrorRules.Kind.WOLF:
		return false
	var body := _body_of(hunter)
	var own_part: bool = _own != null and _own.has_scene(PREY_CLIP[game._bodies[hunter].kind])
	return own_part and body != null and body.has_scene()


## Seconds before anybody can know that this catch is one.
func quiet_for(hunter: int) -> float:
	var entry: Dictionary = game._bodies.get(hunter, {})
	if entry.is_empty() or entry.kind != HorrorRules.Kind.MIMIC:
		return 0.0
	var body := _body_of(hunter)
	return SPLIT if _wears_mask(hunter) and body != null and body.has_scene() else 0.0


## Whether the mimic is seen in the body it borrows: as it wants, but with somebody in its arms as the scene wants it.
func wears_mask(hunter: int, wanted: bool) -> bool:
	var prey := _scene_of(hunter)
	if prey != 0:
		return _scenes[prey].masked and _scenes[prey].t < SPLIT
	if wanted or not game._bodies[hunter].worn or game._bodies[hunter].left <= 0.0:
		return wanted
	# The skin stays on until the scene, a moment from now, takes over.
	for other: int in game._bodies:
		if game._bodies[other].state == HorrorRules.State.PINNED and _captor(other) == hunter:
			return game._bodies[other].get("held", 0.0) < 0.3
	return false


## Where the hunter is: in a scene beside its prey, wherever the network has it.
func stands(hunter: int, otherwise: Vector3) -> Vector3:
	var prey := _scene_of(hunter)
	return otherwise if prey == 0 else _scenes[prey].at - _scenes[prey].lie * 0.4


func _wears_mask(hunter: int) -> bool:
	if game._bodies[hunter].kind != HorrorRules.Kind.MIMIC:
		return false
	return game.powers.masked() if hunter == game.multiplayer.get_unique_id() else game._bodies[hunter].worn


func follow(delta: float) -> void:
	var me: int = game.multiplayer.get_unique_id()
	var seen: Dictionary = {}
	for prey: int in game._bodies:
		if game._bodies[prey].state != HorrorRules.State.PINNED:
			continue
		var wolf := _captor(prey)
		if wolf == 0 or not _able(wolf, prey):
			continue
		var t: float = maxf(game._pinned_for, 0.0) if prey == me else game._bodies[prey].get("held", 0.0)
		seen[prey] = true
		if not _scenes.has(prey):
			_begin(prey, wolf, t)
		_play(prey, t, me)
	for prey: int in _scenes.keys():
		if not seen.has(prey):
			_end(prey)
	if _own != null:
		var first: bool = mine() and _own_mask != null and gentle(_my_scene())
		_own.visible = mine() and not first
		if _own_mask != null:
			_own_mask.visible = first
	_draw_in(me)
	_settle(delta)


## Drawn over the floor by the long arm: already bent as the scene begins, toes scraping.
func _draw_in(me: int) -> void:
	var held: Dictionary = game.powers.drawn_in()
	for prey: int in _drawn.keys():
		if not held.has(prey) or _scenes.has(prey):
			_drawn.erase(prey)
			if game._bodies.has(prey) and game._bodies[prey].creature != null and not _scenes.has(prey):
				game._bodies[prey].creature.scene = -1.0
	for prey: int in held:
		if prey == me or _scenes.has(prey) or not game._bodies.has(prey) or not game._bodies.has(held[prey]):
			continue
		var body: HorrorCreature = game._bodies[prey].creature
		if body == null or not body.has_scene(PREY_CLIP[HorrorRules.Kind.WITCH]):
			continue
		_drawn[prey] = true
		body.scene_clip = PREY_CLIP[HorrorRules.Kind.WITCH]
		body.scene = 0.07 + 0.07 * sin(Time.get_ticks_msec() * 0.013)
		body.heading = -game._lie_of(_place(held[prey]), _place(prey))


## After the scene: nobody jumps to another place or turns around on the floor.
func _settle(delta: float) -> void:
	for id: int in _leaving.keys():
		var way: Array = _leaving[id]
		way[1] += delta
		var body: HorrorCreature = game._bodies[id].creature if game._bodies.has(id) else null
		if body == null or way[1] >= LEAVE or body.pounce >= 0.0:
			_leaving.erase(id)
			continue
		body.global_position = (way[0] as Vector3).lerp(body.global_position, smoothstep(0.0, LEAVE, way[1]))
	for id: int in _laid.keys():
		var entry: Dictionary = game._bodies.get(id, {})
		if entry.is_empty() or entry.creature == null or not entry.state in [HorrorRules.State.DOWNED, HorrorRules.State.DEAD] \
				or entry.state == HorrorRules.State.DOWNED and entry.creature.speed > 0.35:
			_laid.erase(id)
			continue
		entry.creature.heading = _laid[id]
		entry.creature.snap()


## Who holds this prey, as the host says.
func _captor(prey: int) -> int:
	var by: int = game._bodies[prey].get("with", 0)
	return by if game._bodies.has(by) else 0


## A player who came back has a new number.
func rename(old: int, new: int) -> void:
	for held: Dictionary in [_scenes, _leaving, _laid, _drawn]:
		if held.has(old):
			held[new] = held[old]
			held.erase(old)
	for scene: Dictionary in _scenes.values():
		if scene.wolf == old:
			scene.wolf = new


func _place(id: int) -> Vector3:
	return game._body.global_position if id == game.multiplayer.get_unique_id() else game._bodies[id].pos


## The body that is seen of somebody: of a mimic the one it wears.
func _body_of(id: int) -> HorrorCreature:
	if id != game.multiplayer.get_unique_id():
		return game._bodies[id].creature
	return _own_mask if _own_mask != null and gentle(_scene_of(id)) else _own


func _able(wolf: int, prey: int) -> bool:
	var kind: int = game._bodies[wolf].kind
	var hunted := _body_of(prey)
	if hunted == null or not hunted.has_scene(PREY_CLIP[kind]):
		return false
	var hunter: HorrorCreature = _own if wolf == game.multiplayer.get_unique_id() else game._bodies[wolf].get("true_form", game._bodies[wolf].creature)
	if hunter == null or not hunter.has_scene():
		return false
	var mask: HorrorCreature = _own_mask if hunter == _own else game._bodies[wolf].get("mask")
	return kind != HorrorRules.Kind.MIMIC or mask != null and mask.has_scene(MASK_CLIP)


func _begin(prey: int, wolf: int, t: float) -> void:
	var me: int = game.multiplayer.get_unique_id()
	var kind: int = game._bodies[wolf].kind
	var at := _place(prey)
	var lie := _room_for(at, game._lie_of(_place(wolf), at), BEHIND[kind])
	if wolf == me:
		_sense(true, kind)
	_scenes[prey] = {"wolf": wolf, "kind": kind, "at": at, "lie": lie, "t": t, "from": _place(wolf) + lie * STARTS[kind],
			"torch": _drop_torch(at, lie, kind), "masked": _wears_mask(wolf)}
	_drawn.erase(prey)
	var hunted := _body_of(prey)
	hunted.scene_clip = PREY_CLIP[kind]
	hunted.empty_hands()
	_eye = game._camera.global_position
	_gaze = game._camera.global_basis.get_rotation_quaternion()
	if wolf != me and kind == HorrorRules.Kind.MIMIC:
		var mask: HorrorCreature = game._bodies[wolf].mask
		mask.scene_clip = MASK_CLIP
		mask.empty_hands()
	if _own != null and me in [prey, wolf]:
		_own.take_scene()
		if wolf == me and _own_mask != null:
			_own_mask.take_scene()


## The torch has slipped out of the hand: it lies on the floor beside them and shines across. With a friend it
## stays in the hand until he is none.
func _drop_torch(at: Vector3, lie: Vector3, kind: int) -> SpotLight3D:
	var torch := SpotLight3D.new()
	torch.spot_range = 7.0
	torch.spot_angle = 48.0
	torch.spot_angle_attenuation = 0.7
	torch.light_energy = 1.5
	torch.light_color = Color(1.0, 0.9, 0.74)
	torch.shadow_enabled = true
	torch.shadow_blur = 1.6
	game.add_child(torch)
	# On the side away from the bite.
	var aside := lie.cross(Vector3.UP)
	var along := 1.1 if kind == HorrorRules.Kind.WOLF else 0.35
	var from := at + lie * along + Vector3.UP * 0.3
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + aside * 1.5, 1))
	var far: float = 1.35 if hit.is_empty() else maxf(from.distance_to(hit.position) - 0.12, 0.45)
	if kind == HorrorRules.Kind.WOLF:
		torch.global_position = at + lie * 1.75 + aside * far + Vector3.UP * 0.12
		torch.look_at(at + lie * 0.75 + Vector3.UP * 0.75)
	else:
		# Standing, they are lit from below.
		torch.global_position = at + lie * 0.35 + aside * far + Vector3.UP * 0.12
		torch.look_at(at - lie * 0.4 + Vector3.UP * 1.5)
	torch.set_meta("lying", torch.global_transform)
	return torch


## Where the torch is and what it shines on, as the scene goes on.
func _carry_torch(scene: Dictionary, t: float) -> void:
	var torch: SpotLight3D = scene.torch
	var lying: Transform3D = torch.get_meta("lying")
	var aside: Vector3 = (scene.lie as Vector3).cross(Vector3.UP)
	match scene.kind:
		HorrorRules.Kind.WITCH:
			# Thrown down, they bring it to roll.
			var on := smoothstep(3.92, 4.25, t)
			torch.look_at((scene.at - scene.lie * 0.4 + Vector3.UP * 1.5 as Vector3).lerp(scene.at + scene.lie * 1.25 + Vector3.UP * 0.45, on))
		HorrorRules.Kind.MIMIC:
			var dropped := smoothstep(SPLIT, SPLIT + 0.32, t) if scene.masked else 1.0
			var hand: Vector3 = scene.at - scene.lie * 0.16 + aside * 0.34 + Vector3.UP * 1.08
			torch.global_position = hand.lerp(lying.origin, dropped)
			torch.global_position.y = lerpf(hand.y, lying.origin.y, dropped * dropped)
			var goal: Vector3 = scene.at - scene.lie * 0.66 + Vector3.UP * 1.5
			goal = goal.lerp(scene.at + scene.lie * 0.9 + Vector3.UP * 0.45, smoothstep(4.3, 4.7, t))
			torch.look_at(goal + aside * sin(dropped * PI) * 1.6)
			torch.light_energy = lerpf(0.9, 1.5, dropped)


## The way the prey can fall without lying in a wall: as near to being thrown straight back as there is room.
func _room_for(at: Vector3, thrown: Vector3, behind := 0.8) -> Vector3:
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var best := thrown
	var most := -1.0
	for angle: float in WAYS:
		var way := thrown.rotated(Vector3.UP, angle)
		var aside := way.cross(Vector3.UP) * 0.35
		var free := 1.0
		for ray: Array in [[aside, way * 2.0], [-aside, way * 2.0], [aside, way * -behind], [-aside, way * -behind]]:
			var from: Vector3 = at + Vector3.UP * 0.45
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ray[0] + ray[1], 1))
			if not hit.is_empty():
				free = minf(free, from.distance_to(hit.position) / (ray[0] + ray[1] as Vector3).length())
		if free > 0.99:
			return way
		if free > most:
			most = free
			best = way
	return best


func _end(prey: int) -> void:
	var scene: Dictionary = _scenes[prey]
	var me: int = game.multiplayer.get_unique_id()
	if scene.wolf == me:
		_sense(false, scene.kind)
	(scene.torch as Node).queue_free()
	for id: int in [prey, scene.wolf]:
		var body: HorrorCreature = _body_of(id) if game._bodies.has(id) else null
		if body != null:
			var from: Vector3 = scene.at
			if scene.kind != HorrorRules.Kind.WOLF:
				# From where it hung or stood, not from the middle of the scene.
				var hips := body.joint("hips").origin
				if id == scene.wolf:
					from = Vector3(hips.x, scene.at.y, hips.z)
				elif scene.kind == HorrorRules.Kind.WITCH:
					from.y += maxf(minf(body.joint("foot_L").origin.y, body.joint("foot_R").origin.y) - scene.at.y - 0.12, 0.0)
			body.scene = -1.0
			body.process_priority = -1 if id == me else 0
			if id == me:
				_out = 0.0
				continue
			_leaving[id] = [from, 0.0]
			if id == prey:
				body.empty_hands(false)
				# On its back the head lies away from where it faces, on its belly before it.
				_laid[prey] = -scene.lie
				if game._bodies[prey].state == HorrorRules.State.DOWNED:
					_laid[prey] = scene.lie
					body.turn_over(scene.lie)
	_scenes.erase(prey)
	for body: HorrorCreature in [_own, _own_mask, game._bodies[scene.wolf].get("mask") if game._bodies.has(scene.wolf) else null]:
		if body != null and body.scene_clip == MASK_CLIP:
			body.scene = -1.0
			if body != _own_mask:
				body.empty_hands(false)
				body.process_priority = 0
		elif body == _own and body != null and me in [prey, scene.wolf]:
			body.scene = -1.0


func _play(prey: int, t: float, me: int) -> void:
	var scene: Dictionary = _scenes[prey]
	var before: float = scene.t
	scene.t = t
	if scene.masked and scene.wolf != me and before < SPLIT and t >= SPLIT:
		# Out of the borrowed body, in the pose it stands in.
		game.powers._wear(scene.wolf, me)
		game._bodies[scene.wolf].creature.take_scene()
	var wolf := _body_of(scene.wolf)
	var hunted := _body_of(prey)
	for body: HorrorCreature in [wolf, hunted]:
		var fresh := body.scene < 0.0
		body.scene = t
		body.process_priority = -1
		if fresh and t >= SPLIT and body == wolf:
			body._process(0.0)
	_lay(scene, wolf, hunted, me)
	wolf.mauling = wolf.wolf
	wolf.roaring = false
	wolf.stunned = false
	wolf.slam = 0.0
	hunted.struggling = true
	_carry_torch(scene, t)
	for moment: Array in MOMENTS[scene.kind]:
		if before < moment[0] and t >= moment[0]:
			_feel(moment[1], prey, scene, me)


## Both at their spot, whatever the network says of where they are.
func _lay(scene: Dictionary, wolf: HorrorCreature, hunted: HorrorCreature, me: int) -> void:
	for body: HorrorCreature in [wolf, hunted]:
		body.surface = Vector3.UP
		body.heading = scene.lie if body == wolf else -scene.lie
		body.snap()
		body.global_position = scene.at
	if scene.t < 0.2 and scene.wolf != me:
		# It arrives from where it was.
		var arrived := smoothstep(0.0, 0.2, scene.t)
		wolf.global_position = (scene.from as Vector3).lerp(scene.at, arrived)
		wolf.global_position.y = scene.at.y


func _feel(what: String, prey: int, scene: Dictionary, me: int) -> void:
	var hunted := _body_of(prey)
	var wolf := _body_of(scene.wolf)
	var at := hunted.joint("neck").origin
	var victim := prey == me
	var hunter: bool = scene.wolf == me
	var near: bool = game._camera.global_position.distance_to(at) < 3.5
	var entry: Dictionary = game._bodies[prey]
	match what:
		"floor":
			game._play_at("paw", at, 22.0, 4.0)
			if victim and scene.kind != HorrorRules.Kind.WOLF:
				game.punch(0.4)
		"snap":
			game._play_at("bite", at, 18.0, -7.0)
			if victim:
				game.punch(0.12)
		"bite":
			_wound(at, Vector3.UP, 1.1, entry, 0.12)
			game._play_at("bite", at, 30.0, 5.0)
			game._play_at("splat", at, 24.0, 2.0)
			_shock(victim, hunter, 1.0, 4)
			if victim and scene.kind == HorrorRules.Kind.MIMIC and scene.t < 3.0:
				game._voice(&"scream", -4.0, true).play()
		"wrench":
			var aside: Vector3 = (scene.lie as Vector3).cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
			_wound(at, aside + Vector3.UP * 0.6, 0.5, entry, 0.02)
			game._play_at("splat", at, 18.0, -6.0)
			if victim:
				game.ui.hud.flash_red(0.35)
				game.ui.hud.splash(1)
		"rip":
			_wound(at + Vector3.UP * 0.15, Vector3.UP - (scene.lie as Vector3) * 0.7, 1.8, entry, 0.14)
			game._play_at("splat", at, 34.0, 6.0)
			game._play_at("shatter", at, 14.0, -9.0)
			if near:
				game.punch(0.3)
			_shock(victim, hunter, 1.0, 5)
		"chew":
			game._play_at("bite", at, 14.0, -13.0)
			game.blood.drip(at, 0.35)
		"slash":
			_wound(hunted.joint("chest").origin + Vector3.UP * 0.12, (scene.lie as Vector3).cross(Vector3.UP) + Vector3.UP * 0.5, 1.2, entry, 0.1)
			game._play_at("claw", at, 26.0, 3.0)
			game._play_at("paw", at, 22.0, 2.0)
			_shock(victim, hunter, 0.9, 3)
		"seize":
			# The long arm folds into the short one.
			game._play_at("snap", at, 26.0, 4.0)
			game._play_at("flesh", at, 20.0, 0.0)
			if victim:
				game.punch(0.45)
				game._voice(&"scream", -4.0, true).play()
		"choke":
			if victim:
				game._voice(&"gasp", -2.0, true).play()
				game.ui.hud.flash_red(0.25)
			else:
				game._play_at("gasp", at, 16.0, 2.0)
		"lift":
			game._play_at("creak", at, 20.0, 2.0)
			game._play_at("hiss", wolf.joint("head").origin, 22.0, 0.0)
		"crack", "break":
			var hard := what == "break"
			game._play_at("snap", wolf.joint("neck").origin, 24.0, 5.0 if hard else 2.0)
			if hard:
				game._play_at("creak", wolf.joint("neck").origin, 20.0, 3.0)
			if victim:
				game.punch(0.16 if hard else 0.08)
		"shriek":
			game._play_at("shriek", wolf.joint("head").origin, 60.0, 6.0)
			if victim:
				game.ui.hud.flash_red(0.7)
				game.punch(0.5)
			elif near:
				game.punch(0.2)
		"slam":
			game._play_at("paw", at, 40.0, 9.0)
			game._play_at("shatter", at, 24.0, -5.0)
			game._play_at("splat", at, 22.0, 0.0)
			_wound(at, Vector3.UP, 1.0, entry, 0.25)
			if near and not victim:
				game.punch(0.45)
			if victim:
				game.ui.hud.blackout(0.07)
			_shock(victim, hunter, 1.0, 3)
			if victim:
				game.punch(1.0)
		"close":
			# The hand shuts, the hood comes down over its face.
			game._play_at("snap", at, 26.0, 3.0)
			game._play_at("splat", at, 20.0, -2.0)
			game._play_at("whisper", wolf.joint("head").origin, 14.0, 6.0)
			_wound(at, Vector3.UP, 0.7, entry, 0.1)
			if victim:
				game.ui.hud.flash_red(0.8)
				game.punch(0.2)
		"hands":
			game._play_at("step", at, 12.0, 0.0)
			if victim:
				game.punch(0.1)
		"split":
			# Everybody else's copy tears the skin in HorrorPowers.
			if hunter and scene.masked:
				game.powers.bare()
				game._play_at("flesh", at, 24.0, 4.0)
				game.blood.hit(at + Vector3.UP * 0.1, scene.lie, 0.6)
			if victim:
				game.punch(0.6)
				game.ui.hud.splash(4)
				game.ui.hud.flash_red(1.0)
		"squeal":
			game._play_at("squeal", wolf.joint("head").origin, 50.0, 6.0)
			if victim:
				game._voice(&"scream", -3.0, true).play()
			elif not hunter:
				game._play_at("scream", at, 60.0, 2.0)
		"knees":
			game._play_at("paw", scene.at, 20.0, 0.0)
			if victim:
				game.punch(0.3)


func _wound(at: Vector3, way: Vector3, strength: float, entry: Dictionary, more: float) -> void:
	# Right before the own eyes a full burst would hide everything behind it.
	var close: bool = game._camera.global_position.distance_to(at) < 0.7
	game.blood.hit(at, way, minf(strength, 0.6) if close else strength)
	entry["bloody"] = minf(entry.get("bloody", 0.0) + more, 1.0)


func _shock(victim: bool, hunter: bool, red: float, drops: int) -> void:
	if victim:
		game.ui.hud.flash_red(red)
		game.ui.hud.splash(drops)
		game.punch(0.35)
		_own.blood = minf(_own.blood + 0.35, 1.0)
	elif hunter:
		game.ui.hud.splash(2)
		game.punch(0.2)
		if game._claws != null:
			game._claws.blood = 1.0
		if _own.kind != HorrorRules.Kind.WOLF:
			_own.blood = minf(_own.blood + 0.4, 1.0)


## The dull light a hunter sees by: from over its shoulders in the scene, so that near hands do not glare and the prey
## at arm's length is still seen.
func _sense(over: bool, kind: int) -> void:
	var glow := game._camera.get_node_or_null("Sense") as OmniLight3D
	if glow == null:
		return
	if over:
		_sense_was = glow.light_energy
		glow.position = Vector3(0.0, 0.55, 0.6)
		glow.light_energy = _sense_was * [2.6, 1.7, 2.4][kind]
	elif _sense_was > 0.0:
		glow.position = Vector3.ZERO
		glow.light_energy = _sense_was
		_sense_was = 0.0


## Puts the camera into the own body's head. False while there is no scene.
func look(camera: Camera3D, delta: float) -> bool:
	var me: int = game.multiplayer.get_unique_id()
	var prey := _my_scene()
	if prey == 0:
		_out += delta
		if _out < LEAVE:
			# Back to the own eyes without a cut.
			var back := smoothstep(0.0, LEAVE, _out)
			camera.global_position = _eye.lerp(camera.global_position, back)
			camera.global_basis = Basis(_gaze.slerp(camera.global_basis.get_rotation_quaternion(), back))
		return false
	var scene: Dictionary = _scenes[prey]
	var t: float = scene.t
	# The camera comes before the bodies are laid: until then they stand where the network has them.
	_lay(scene, _body_of(scene.wolf), _body_of(prey), me)
	var seen := _through_prey(scene, t) if prey == me else _through_hunter(scene, prey, t)
	var blend := smoothstep(0.0, 0.16, t)
	_eye = _eye.lerp(seen.eye, maxf(blend, 0.35) if prey == me else 1.0 - exp(-30.0 * delta))
	_gaze = _gaze.slerp(seen.goal, 1.0 - exp(-seen.follow * delta))
	camera.global_position = _eye
	camera.global_basis = Basis(_gaze) * Basis.from_euler(game._punch * 0.6 + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (0.001 if gentle(prey) else 0.004))
	return true


## Out of the head of the prey: {eye, goal, follow}.
func _through_prey(scene: Dictionary, t: float) -> Dictionary:
	var skull := _own.joint("head")
	var face := skull.basis * Vector3.BACK
	var crown := skull.basis * Vector3.UP
	var buried: float = HorrorMoves.along(BURIED[scene.kind], t)
	var wolf := _body_of(scene.wolf)
	var shift := Vector3.ZERO
	if scene.kind == HorrorRules.Kind.WOLF:
		shift = scene.at - scene.lie * FRAMED - wolf.global_position
	# Pressed away from the head at the shoulder.
	var aside := (skull.origin - wolf.joint("head").origin - shift).slide(face).normalized()
	var eye := skull.origin + face * (0.12 + buried * 0.05) + crown * 0.06 + aside * buried * 0.1
	var mouth := wolf.head_point() + shift
	var target := mouth.lerp(wolf.joint("chest").origin + shift + Vector3.UP * 0.1, buried * 0.5)
	var clear_of: float = CLEAR[scene.kind]
	var own_way := 0.22
	var follow_ := 17.0
	match scene.kind:
		HorrorRules.Kind.WOLF:
			# Hauled up by the shoulder, its own collar comes up before the eyes.
			# At its face, and while that is buried in the shoulder, past the ear at the back heaving over it.
			var hauled := smoothstep(2.88, 2.98, t) * (1.0 - smoothstep(3.14, 3.3, t))
			eye += (crown * 0.14 + face * 0.12) * hauled
		HorrorRules.Kind.WITCH:
			# Her eyes hold its own; thrown, it sees what the head sees.
			eye += crown * 0.07
			# Hauled up against her: not through her sleeves before she has it at arm's length.
			eye += scene.lie * 0.4 * (1.0 - smoothstep(0.08, 0.36, t))
			own_way = 0.03 + 0.69 * smoothstep(3.64, 3.74, t) * (1.0 - smoothstep(3.95, 4.15, t))
			follow_ = 13.0
			# The hood is open in front: face to face she may come nearer than with her head bowed.
			var seen_from := (eye - mouth).normalized().dot(wolf.joint("head").basis * Vector3.BACK)
			clear_of -= 0.14 * smoothstep(0.6, 0.9, seen_from) * smoothstep(4.62, 4.8, t)
		HorrorRules.Kind.MIMIC:
			# The head at the neck is felt more than seen: over the back that heaves there.
			target = mouth.lerp(wolf.joint("chest").origin + Vector3.UP * 0.12, buried * 0.85)
			own_way = lerpf(0.15, 0.24, buried)
			follow_ = 7.0 if gentle(scene_prey(scene)) else 13.0
	# Never inside its head or neck, however close they come.
	for part: String in ["head", "neck"]:
		var off := eye - wolf.joint(part).origin - shift
		if off.length() < clear_of:
			eye += off.normalized() * (clear_of - off.length())
	eye.y = maxf(eye.y, scene.at.y + 0.17)
	var way := (target - eye).normalized().lerp(face, own_way).normalized()
	return {"eye": eye, "goal": _turned(way, (crown + Vector3.UP * 0.25).normalized()), "follow": follow_}


## Out of the head of the hunter: {eye, goal, follow}.
func _through_hunter(scene: Dictionary, prey: int, t: float) -> Dictionary:
	var body := _body_of(scene.wolf)
	var hunted := _body_of(prey)
	var skull := body.joint("head")
	var crown := skull.basis * Vector3.UP
	var buried: float = HorrorMoves.along(BURIED[scene.kind], t)
	var snout := (body.head_point() - skull.origin).normalized() if body.wolf else skull.basis * Vector3.BACK
	# A little above and behind the brow, so that the hands pushing at the muzzle stay in front of it.
	var eye := skull.origin + crown * 0.2 - snout * 0.04
	var target := hunted.joint("neck").origin.lerp(hunted.joint("head").origin, 0.5)
	if scene.kind != HorrorRules.Kind.WOLF:
		eye = skull.origin + crown * 0.1 + snout * 0.06
		target = hunted.joint("head").origin + Vector3.UP * 0.05
	if scene.kind == HorrorRules.Kind.MIMIC:
		# With the mouth at the neck the hood of the prey would be all there is: past it, down at the wound.
		var past := (skull.origin - hunted.joint("head").origin).slide(Vector3.UP).normalized()
		eye += (past * 0.16 + Vector3.UP * 0.16) * buried
		target = target.lerp(hunted.joint("neck").origin.lerp(hunted.joint("chest").origin, 0.5), clampf(buried, 0.0, 1.0))
	var way := (target - eye).normalized().lerp(snout, 0.45 if buried > 0.5 else 0.2).normalized()
	# The wrenching throws the view about less than the head: it has to be bearable.
	return {"eye": eye, "goal": _turned(way, Vector3.UP.lerp(crown, 0.3).normalized()), "follow": 10.0}


func scene_prey(scene: Dictionary) -> int:
	return _scene_of(scene.wolf)


## The own claws come up again only once the view is nearly back.
func hides_claws() -> bool:
	if mine():
		return true
	if _out < LEAVE * 0.6:
		game._claws.rise()
		return true
	return false


## How wide the own view is in the scene: close in on the face when it draws back.
func view(t := -1.0) -> float:
	var me: int = game.multiplayer.get_unique_id()
	if not _scenes.has(me):
		return 82.0
	t = _scenes[me].t if t < 0.0 else t
	match _scenes[me].kind:
		HorrorRules.Kind.WITCH:
			# In on her as her head goes over; torn open by the scream.
			return 78.0 - 18.0 * smoothstep(1.6, 2.7, t) * (1.0 - smoothstep(3.02, 3.1, t)) + 8.0 * smoothstep(3.02, 3.1, t)
		HorrorRules.Kind.MIMIC:
			return 76.0 - 20.0 * smoothstep(0.5, 1.5, t) * (1.0 - smoothstep(SPLIT, SPLIT + 0.08, t)) + 8.0 * smoothstep(SPLIT, SPLIT + 0.08, t)
	return 78.0 - 16.0 * smoothstep(3.2, 3.8, t) * (1.0 - smoothstep(4.05, 4.2, t))


func _turned(way: Vector3, up: Vector3) -> Quaternion:
	if absf(way.dot(up)) > 0.98:
		up = up.cross(Vector3.RIGHT)
	return Basis.looking_at(way, up).get_rotation_quaternion()
