extends Node
## Weapon motion of every character: smooth changes between motions, a full
## inspection that ends at rest, and stable springs at low frame rates.

const STEP := 1.0 / 60.0

var _failed := false
## Fastest turn of a hand outside of attacks, and when it happened.
var _twist := 0.0
var _twist_at := ""


func _ready() -> void:
	# After `--`: names of characters, to check only those.
	var wanted := OS.get_cmdline_user_args()
	for stats: CharacterStats in Match.CHARACTERS:
		if wanted.is_empty() or wanted.has(stats.display_name.to_lower()):
			_check(stats)
	if wanted.is_empty() or wanted.has("hanz"):
		_check_scabbard()
		_check_dragon()
	if wanted.is_empty() or wanted.has("foxi"):
		_check_ring()
	print("motion tests %s" % ("FAILED" if _failed else "passed"))
	get_tree().quit(1 if _failed else 0)


## The ultimate of Hanz: no hand jumps or flips on the long way through all its poses.
func _check_dragon() -> void:
	var weapon: ViewmodelBase = load("res://art/weapons/hanz_viewmodel.tscn").instantiate()
	add_child(weapon)
	weapon.set_process(false)
	_run(weapon, 1.0)
	_twist = 0.0
	weapon.play_gesture(&"dragon", HanzWeapon.DRAGON_WINDUP + HanzWeapon.DRAGON_LEAP + HanzWeapon.DRAGON_CLIMB + 0.35)
	var jump := _run(weapon, 2.0)
	print("Hanz dragon: largest hand step %.3f, turn %.2f at %s" % [jump, _twist, _twist_at])
	_expect(jump < 0.16 and _twist < 1.0, "Hanz dragon is smooth")
	_expect(weapon._sending() == 0.0 and weapon._gesture == &"", "Hanz dragon ends")
	weapon.free()


## While Foxi's sickle turns on the finger, the ring stays there.
func _check_ring() -> void:
	var weapon: ViewmodelBase = load("res://art/weapons/foxi_viewmodel.tscn").instantiate()
	add_child(weapon)
	weapon.set_process(false)
	_run(weapon, 1.0)
	weapon.play_inspect()
	var worst := 0.0
	for i in 90:
		weapon._process(STEP)
		if weapon._on_ring(weapon._gesture_time) > 0.999:
			var ring: Vector3 = weapon._sickle_root.transform * weapon.RING
			var finger: Transform3D = weapon._right_hand.transform * (weapon._right_hand._joints[0][0] as Node3D).transform
			# The bone lies along -Z of its joint.
			var way := -finger.basis.z.normalized()
			worst = maxf(worst, (ring - finger.origin).cross(way).length())
	print("Foxi: ring %.4f m off the finger" % worst)
	_expect(worst < 0.02, "Foxi's ring stays on the finger")
	weapon.free()


## Hanz's katana never sticks out through the wall of its scabbard.
func _check_scabbard() -> void:
	for movement: StringName in [&"draw", &"inspect", &"iai", &"heavy"]:
		var weapon: ViewmodelBase = load("res://art/weapons/hanz_viewmodel.tscn").instantiate()
		add_child(weapon)
		weapon.set_process(false)
		# Drawing happens with a new weapon, the rest from the guard.
		if movement != &"draw":
			_run(weapon, 1.6)
		match movement:
			&"draw":
				weapon.play_equip()
			&"inspect":
				weapon.play_inspect()
			&"iai":
				weapon.play_gesture(&"iai", 0.55)
			&"heavy":
				weapon.play_attack(true)
		var worst := 0.0
		var worst_at := 0.0
		var together := 0
		for frame in 600:
			weapon._process(1.0 / 120.0)
			# Once it is drawn, the blade may pass by its scabbard.
			var now: float = weapon._attack_time if movement == &"heavy" else weapon._gesture_time
			if not weapon._scabbard.visible or now > weapon._slide_span().y:
				continue
			var inside: Transform3D = weapon._scabbard.transform.affine_inverse() * weapon._right_root.transform * weapon._right_dagger.transform
			var out := 0.0
			for i in 24:
				var p := HanzWeapon._profile(i / 23.0)
				for z: float in [p.y, p.z]:
					var point := inside * Vector3(0.0, p.x, z)
					var t := (point.y - 0.105) / 0.955
					if t < 0.0 or t > 1.0:
						continue
					var hull := HanzWeapon._profile(t * 0.99)
					var width := lerpf(0.034, 0.025, t)
					var off := Vector2(point.x, point.z - (hull.y + hull.z) * 0.5)
					# Farther away it only passes by.
					if off.length() < 0.12:
						together += 1
						out = maxf(out, maxf(absf(off.x) - width * 0.62, absf(off.y) - width * 1.1))
			if out > worst:
				worst = out
				worst_at = frame / 120.0
		print("Hanz %s: blade outside the scabbard %.4f m at %.2f s (%d points together)" % [movement, worst, worst_at, together])
		_expect(worst < 0.002, "Hanz %s: the blade stays in the scabbard" % movement)
		weapon.free()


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

	print("%s: largest hand step %.3f, turn %.2f at %s" % [who, jump, _twist, _twist_at])

	# Running, a jump and a stop.
	_twist = 0.0
	for leg: Array in [[4.0, true, true], [1.0, false, true], [2.0, true, false]]:
		var speed := 12.0 if leg[2] else 0.0
		weapon.set_motion(speed, leg[1], Vector3(0.0, 0.0, -speed), leg[2])
		_run(weapon, leg[0])
	_expect(_twist < 0.75, "%s wrists never flip on the run (%.2f rad in a frame)" % [who, _twist])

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
					_twist_at = "%s %.2f %s" % [weapon._gesture, weapon._gesture_time, hand.name]
			index += 1
		if before.size() == weapon._shown.size():
			worst = maxf(worst, _farthest(before, weapon._shown))
	return worst


func _farthest(a: Array[Transform3D], b: Array[Transform3D]) -> float:
	var worst := 0.0
	for i in a.size():
		worst = maxf(worst, a[i].origin.distance_to(b[i].origin))
	return worst
