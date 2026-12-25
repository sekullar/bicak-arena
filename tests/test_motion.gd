extends Node
## Weapon motion of every character: smooth changes between motions, a full
## inspection that ends at rest, and stable springs at low frame rates.

const STEP := 1.0 / 60.0

var _failed := false
## Fastest turn of a hand outside of attacks, and when it happened.
var _twist := 0.0
var _twist_at := ""


func _ready() -> void:
	for stats: CharacterStats in Match.CHARACTERS:
		_check(stats)
	print("motion tests %s" % ("FAILED" if _failed else "passed"))
	get_tree().quit(1 if _failed else 0)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		print("FAIL ", what)


func _check(stats: CharacterStats) -> void:
	var weapon: ViewmodelBase = (load(stats.viewmodel_path) as PackedScene).instantiate()
	add_child(weapon)
	weapon.set_process(false)
	_run(weapon, 1.0)
	var rest := weapon._shown.duplicate()
	_twist = 0.0
	_expect(weapon.find_children("*Hand", "", true, false).filter(func(node: Node) -> bool: return node is ViewHand).size() == 2, "two hands")
	var who := stats.display_name
	for hand: ViewHand in weapon.find_children("*Hand", "", true, false).filter(func(node: Node) -> bool: return node is ViewHand and node._loose == 0.0):
		_expect(hand.overlap() < 0.003, "%s fingers stay out of the handle (%.4f)" % [who, hand.overlap()])
		print("%s %s overlap %.4f" % [who, hand.name, hand.overlap()])

	_expect(weapon.play_inspect(), who + " can be inspected at rest")
	_expect(not weapon.play_inspect(), who + " does not restart an inspection")
	var jump := _run(weapon, weapon._get_inspect_duration() - 0.05)
	_expect(weapon._gesture == &"inspect", who + " inspection lasts its full time")
	jump = maxf(jump, _run(weapon, 0.3))
	_expect(weapon._gesture == &"", who + " inspection ends")
	for i in rest.size():
		_expect(weapon._shown[i].origin.distance_to(rest[i].origin) < 0.02, who + " returns to rest")

	# Interrupted half way, by a cut and by an ability.
	for moment: float in [0.5, 1.4, 2.0]:
		weapon.play_inspect()
		_run(weapon, moment)
		var before := weapon._shown.duplicate()
		weapon.play_attack(false)
		weapon._process(0.001)
		_expect(_farthest(before, weapon._shown) < 0.06, "%s cut flows out of the inspection at %.1f s" % [who, moment])
		_expect(not weapon.play_inspect(), who + " cannot inspect while cutting")
		_run(weapon, 1.5)
		weapon.play_inspect()
		jump = maxf(jump, _run(weapon, moment))
		weapon.cancel_gesture()
		jump = maxf(jump, _run(weapon, 0.5))
	_expect(_twist < 0.75, "%s wrists never flip (%.2f rad in a frame)" % [who, _twist])
	_expect(jump < 0.16, "%s hands never jump (%.3f)" % [who, jump])

	# Sprinting, then a sudden stop, turns and a landing at 10 frames per second.
	for i in 40:
		weapon.set_motion(13.0, i % 7 > 2, Vector3(6.0 * sin(i), -15.0 if i % 2 else 9.0, -13.0), true)
		weapon.set_view(i * 0.9, sin(i) * 1.4)
		weapon._process(0.1)
		var sway: Transform3D = weapon._sway.transform
		_expect(sway.is_finite() and weapon._sway_at.length() < 0.17 and weapon._sway_turn.length() < 0.43,
				who + " sway stays bounded")
	weapon.set_motion(0.0, true)
	_run(weapon, 2.0)
	_expect(weapon._sway_at.length() < 0.004 and weapon._sway_turn.length() < 0.01, who + " sway settles")
	print("%s: largest hand step %.3f, turn %.2f at %s" % [who, jump, _twist, _twist_at])
	weapon.free()


## Advances the weapon and returns the farthest a hand moved in one frame.
func _run(weapon: ViewmodelBase, seconds: float) -> float:
	var worst := 0.0
	for i in roundi(seconds / STEP):
		var before := weapon._shown.duplicate()
		var hands: Array[Quaternion] = []
		for hand: ViewHand in weapon.find_children("*Hand", "", true, false).filter(func(node: Node) -> bool: return node is ViewHand):
			hands.append(hand.basis.orthonormalized().get_rotation_quaternion())
		weapon._process(STEP)
		var index := 0
		for hand: ViewHand in weapon.find_children("*Hand", "", true, false).filter(func(node: Node) -> bool: return node is ViewHand):
			var turned := hands[index].angle_to(hand.basis.orthonormalized().get_rotation_quaternion())
			_expect(hand.transform.is_finite(), "hand is somewhere")
			if not weapon._attack_active:
				if turned > _twist:
					_twist = turned
					_twist_at = "%s %.2f" % [weapon._gesture, weapon._gesture_time]
			index += 1
		if before.size() == weapon._shown.size():
			worst = maxf(worst, _farthest(before, weapon._shown))
	return worst


func _farthest(a: Array[Transform3D], b: Array[Transform3D]) -> float:
	var worst := 0.0
	for i in a.size():
		worst = maxf(worst, a[i].origin.distance_to(b[i].origin))
	return worst
