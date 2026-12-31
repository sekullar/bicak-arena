class_name Fighter
extends PlayerMotor
## A participant on any peer. The owner simulates the body; everyone else sees
## `visual`, which is played back from recent snapshots.

const HISTORY_SECONDS := 1.0
const DONKEY_MODEL := "res://art/characters/donkey_model.tscn"

var id := 0
var player_name := ""
var character := 0
var health := 0
var alive := false
## What ended the last life, on every peer.
var death_cause := ""
var kills := 0
var deaths := 0
## Increases with every respawn so that late packets of a past life are ignored.
var life := 0
var look_yaw := 0.0
var look_pitch := 0.0

## Punished: neither weapon nor abilities, see Referee.
var donkey := false

## Set for bots on the host.
var brain: BotBrain
var weapon_timer := WeaponTimer.new()
## Kind of the swing in progress, on every peer.
var swing_heavy := false

## Seconds left of each active effect, see Abilities.
var statuses: Dictionary[StringName, float] = {}
## Seconds left for C, Q and E, kept by the owner.
var cooldowns: Array[float] = [0.0, 0.0, 0.0]
## Damage-worth of ultimate charge.
var ultimate_charge := 0
var charge_ready := false
## Extra hooks of Foxi and hits collected for a free ultimate, see Combos.
var hook_charges := 0
var combo_count := 0
## Effects that follow this fighter.
var attached: Array = []

## Extra points that are lost before health, with the effect that shows them.
var shield := 0
var shield_effect: Node3D
## Who sees this fighter marked.
var marked_by := 0

# Host bookkeeping.
## The swing in progress started from invisibility.
var ambush := false
var ability_ready_at: Array[float] = [0.0, 0.0, 0.0]
var last_attacker := 0
var last_cause := ""
## Totals of this match, for the awards.
var damage_dealt := 0
var combos_done := 0
var last_hurt_at := -100.0
var next_character := 0
## Weapon race: not before this time.
var change_at := 0.0
var attack_ready_at := 0.0
var strike_at := -1.0
var strike_heavy := false
## The window of a parry, whether it met a blade, and how long the weapon hangs low after one that did not.
var parry_ready_at := 0.0
var parry_until := -1.0
var parry_met := false
var open_until := -1.0
var respawn_at := 0.0
var protected_until := 0.0

var _squash := 1.0
var visual: Node3D
var model: Node3D
var tag: Label3D
## The last push by a blow and its time, for the way the body falls.
var last_push := Vector3.ZERO
var last_push_at := -100.0
## Pitch currently shown to this peer.
var shown_pitch := 0.0
## Shown place on a course that every peer computes itself, for as long as
## `ride_left` lasts; afterwards the snapshots take over again.
var ride_at := Vector3.ZERO
var ride_yaw := 0.0
var ride_left := 0.0

var _history: Array[Dictionary] = []
var _shown_slide := false
## A struck body is shown where it was hit until this time, and is back in its true place a little later.
const CATCH_UP := 0.1
var _shown_time := 0.0
var _still_until := -100.0
var _still_at := Vector3.ZERO
var _blow_shown_msec := -10000


func has_status(status: StringName) -> bool:
	return statuses.has(status)


## Whether this peer sees the fighter slide.
func shows_slide() -> bool:
	return alive and (_shown_slide if visual != null else is_sliding())


## Cannot act at all.
func is_disabled() -> bool:
	return statuses.has(&"airborne") or statuses.has(&"stun")


## Both hands are needed for something else than the weapon.
func hands_busy() -> bool:
	return statuses.has(&"crouch") or statuses.has(&"cling") or statuses.has(&"lift") or statuses.has(&"leap") \
			or statuses.has(&"aim") or statuses.has(&"shadow") or statuses.has(&"slam") or statuses.has(&"beam") \
			or statuses.has(&"phase") or statuses.has(&"crow") or statuses.has(&"flurry") or statuses.has(&"soul_crow") \
			or statuses.has(&"claws") or statuses.has(&"pounce") or statuses.has(&"feast") \
			or statuses.has(&"spark") or statuses.has(&"bolt") or statuses.has(&"ride") \
			or statuses.has(&"iai") or statuses.has(&"twin_cut") or statuses.has(&"dragon") \
			or statuses.has(&"whirl") or statuses.has(&"hunt_windup") or statuses.has(&"umbra")


## Nothing can hurt the fighter: just spawned, or walking through the shadows.
func is_safe(clock: float) -> bool:
	return clock < protected_until or statuses.has(&"phase") or statuses.has(&"umbra")


## Nothing can push or stun the fighter off its course.
func is_unstoppable() -> bool:
	return statuses.has(&"flurry") or statuses.has(&"ride") or statuses.has(&"dragon") or statuses.has(&"umbra")


func stop_attached() -> void:
	for effect: Variant in attached:
		if is_instance_valid(effect):
			effect.stop()
	attached.clear()


func clear_effects() -> void:
	stop_attached()
	statuses.clear()
	parry_ready_at = 0.0
	parry_until = -1.0
	open_until = -1.0
	shield = 0
	shield_effect = null
	ambush = false
	charge_ready = false
	speed_scale = 1.0
	sprint_scale = 1.0
	control_scale = 1.0
	gravity_scale = 1.0
	drag_rate = 0.0
	ride_left = 0.0
	cancel_travel()
	stop_forced()


func setup_visual(show_model: bool) -> void:
	if visual != null:
		visual.queue_free()
		visual = null
		model = null
	if not show_model:
		return
	visual = Node3D.new()
	visual.top_level = true
	visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(visual)
	model = (load(DONKEY_MODEL if donkey else stats.model_path) as PackedScene).instantiate()
	model.thrifty = true
	visual.add_child(model)
	tag = make_tag(("Eşek " if donkey else "") + player_name)
	visual.add_child(tag)
	visual.global_position = global_position


static func make_tag(text: String) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position.y = 2.35
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.outline_size = 14
	label.pixel_size = 0.005
	return label


func record(time: float, position_: Vector3, velocity_: Vector3, yaw: float, pitch: float,
		on_floor: bool, sliding := false) -> void:
	_history.append({
		"time": time, "position": position_, "velocity": velocity_,
		"yaw": yaw, "pitch": pitch, "on_floor": on_floor, "sliding": sliding,
	})
	while _history.size() > 2 and _history[0].time < time - HISTORY_SECONDS:
		_history.pop_front()


func clear_history() -> void:
	_history.clear()
	_still_until = -100.0


## The body leans away from a blow. With `stop` it stands still that long, together with the blade that hit it;
## this only concerns the picture.
func show_blow(push: Vector3, stop := 0.0) -> void:
	if model == null or not alive:
		return
	model.play_hit(Feel.reaction(push.length()) if push != Vector3.ZERO else 0.35, push if Feel.on else Vector3.ZERO)
	if stop <= 0.0:
		return
	model.hold_still(stop)
	_still_at = visual.global_position
	_still_until = _shown_time + stop
	_blow_shown_msec = Time.get_ticks_msec()


## Whether the blow that the host reports now was shown before; asked once.
func has_shown_blow() -> bool:
	var shown := Time.get_ticks_msec() - _blow_shown_msec < 500
	_blow_shown_msec = -10000
	return shown


## State at `time`, interpolated between snapshots. Empty when nothing is known.
func sample(time: float) -> Dictionary:
	if _history.is_empty():
		return {}
	for i in range(_history.size() - 1, -1, -1):
		var from := _history[i]
		if from.time > time:
			continue
		if i == _history.size() - 1:
			return from
		var to := _history[i + 1]
		var weight: float = (time - from.time) / maxf(to.time - from.time, 0.0001)
		var state := from.duplicate()
		state.position = (from.position as Vector3).lerp(to.position, weight)
		state.yaw = lerp_angle(from.yaw, to.yaw, weight)
		state.pitch = lerpf(from.pitch, to.pitch, weight)
		return state
	return _history[0]


func show_at(time: float) -> void:
	if visual == null or not alive:
		return
	var state := sample(time)
	if state.is_empty():
		return
	_shown_time = time
	var ride := clampf(ride_left / 0.1, 0.0, 1.0)
	_squash = lerpf(_squash, 0.65 if has_status(&"crouch") else 1.0, 0.3)
	# All at once: every single change would run through all the joints of the body.
	var place := Transform3D(Basis(Vector3.UP, lerp_angle(state.yaw, ride_yaw, ride)).scaled_local(Vector3(1.0, _squash, 1.0)),
			(state.position as Vector3).lerp(ride_at, ride))
	if time < _still_until + CATCH_UP and ride <= 0.0:
		place.origin = _still_at.lerp(place.origin, smoothstep(_still_until, _still_until + CATCH_UP, time))
	if not place.is_equal_approx(visual.transform):
		visual.transform = place
	var flat: Vector3 = state.velocity
	model.set_motion(Vector2(flat.x, flat.z).length(), state.on_floor)
	_shown_slide = state.sliding
	model.set_sliding(_shown_slide)
	shown_pitch = state.pitch
	model.set_look_pitch(state.pitch)
	model.set_struggling(has_status(&"caught") or has_status(&"airborne"))
