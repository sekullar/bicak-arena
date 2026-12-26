extends Node
## No bone of a hand or a forearm runs through a weapon while it is inspected or swung.
## After `--`: names of characters to check, and `list` to print every moment at which something is wrong.

const STEP := 1.0 / 60.0
## Frames in a row in which something may touch, and all of them in one movement. A handle that is let go, spun and
## caught brushes along the fingers; nobody sees that for less than a tenth of a second.
const IN_A_ROW := 5
const ALLOWED := 24

var _failed := false


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	for stats: CharacterStats in Match.CHARACTERS:
		var wanted := arguments.is_empty() or arguments.has(stats.display_name.to_lower()) or arguments == PackedStringArray(["list"])
		if wanted:
			_check(stats, arguments.has("list"))
	print("clipping tests %s" % ("FAILED" if _failed else "passed"))
	get_tree().quit(1 if _failed else 0)


func _check(stats: CharacterStats, list: bool) -> void:
	var weapon: ViewmodelBase = (load(stats.viewmodel_path) as PackedScene).instantiate()
	add_child(weapon)
	weapon.set_process(false)
	var hands: Array[ViewHand] = []
	var arms: Array[Node3D] = []
	var solids: Array = []
	for node in weapon.find_children("*", "Node3D", true, false):
		if node is ViewHand:
			hands.append(node)
	for hand in hands:
		arms.append((weapon._left_arm if hand.side < 0.0 else weapon._right_arm).forearm)
	for mesh: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
		var own := true
		for body: Node in (hands as Array) + arms + [weapon._left_arm.upper, weapon._right_arm.upper]:
			own = own and not body.is_ancestor_of(mesh)
		if own and mesh.mesh is ArrayMesh:
			solids.append([mesh, mesh.mesh.generate_triangle_mesh()])
	for movement: String in ["inspect", "quick", "quick", "quick", "quick", "quick", "quick", "heavy"]:
		for i in 90:
			weapon._process(STEP)
		var length := 0.0
		match movement:
			"inspect":
				weapon.play_inspect()
				length = weapon._get_inspect_duration()
			_:
				weapon.play_attack(movement == "heavy")
				length = weapon._attack_duration
		var wrong := 0
		var row: Array[int] = [0, 0]
		var longest := 0
		var moments := {}
		for i in roundi(length / STEP):
			weapon._process(STEP)
			for h in hands.size():
				var where := _through(hands[h], arms[h], solids)
				row[h] = row[h] + 1 if where != "" else 0
				longest = maxi(longest, row[h])
				if where != "":
					wrong += 1
					var key := "%s %s" % [hands[h].name, where]
					moments[key] = moments.get(key, []) + [snappedf((i + 1) * STEP, 0.01)]
		if wrong > ALLOWED or longest > IN_A_ROW:
			_failed = true
			print("FAIL %s %s: %d frames, %d in a row" % [stats.display_name, movement, wrong, longest])
		if list:
			for key: String in moments:
				print("   %s: %s" % [key, str(moments[key]).left(150)])
	weapon.free()


## Whether a point can be on the screen; the eye is at the origin. Wider than any screen really shows.
func _in_view(point: Vector3) -> bool:
	return point.z < 0.0 and absf(point.y) < -point.z * 1.1 and absf(point.x) < -point.z * 1.95


## Name of the first part of a hand whose middle line runs through something solid, and of that thing.
func _through(hand: ViewHand, forearm: Node3D, solids: Array) -> String:
	var lines: Array = []
	var place := hand.global_transform
	var wrist := place * ViewHand.WRIST
	lines.append(["forearm", wrist, forearm.global_transform * Vector3(0.0, 0.0, 0.34)])
	for i in 4:
		var bone := place
		var from := wrist
		for j in 3:
			bone *= (hand._joints[i][j] as Node3D).transform
			lines.append(["palm" if j == 0 else "finger%d" % i, from, bone.origin])
			from = bone.origin
		lines.append(["finger%d" % i, from, bone * Vector3(0.0, 0.0, -0.016)])
	for solid: Array in solids:
		var mesh: MeshInstance3D = solid[0]
		if not mesh.is_visible_in_tree():
			continue
		var inside := mesh.global_transform.affine_inverse()
		for line: Array in lines:
			var hit := (solid[1] as TriangleMesh).intersect_segment(inside * (line[1] as Vector3), inside * (line[2] as Vector3))
			if not hit.is_empty() and _in_view(mesh.global_transform * (hit["position"] as Vector3)):
				return "%s in part %d at %.2v" % [line[0], solids.find(solid), snapped(hit["position"], Vector3.ONE * 0.04)]
	return ""
