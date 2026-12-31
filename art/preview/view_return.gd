extends Node3D
## Prints for every pair of first-person arms how long after the hit the blade is back at rest, and how fast it goes there.


func _ready() -> void:
	for key in ["windy", "bulli", "foxi", "fismo", "morvi", "drak", "zappi", "hanz", "shad"]:
		var path := "res://art/weapons/%s_viewmodel.tscn" % key
		var view: Node3D = load(path).instantiate() if ResourceLoader.exists(path) else load(path.replace(".tscn", ".gd")).new()
		add_child(view)
		await get_tree().process_frame
		var line: String = key + ":"
		for heavy: bool in [false, true]:
			for hit: bool in [false, true]:
				view.play_attack(heavy)
				view._connected = hit
				var length: float = view._get_attack_duration(heavy)
				var impact: float = view._get_impact_time(heavy)
				var rest := _middle(view, length)
				var back := 0.0
				var fastest := 0.0
				var before := _middle(view, impact + 0.15)
				var t := impact
				while t < length:
					var now := _middle(view, t)
					if now.distance_to(rest) > 0.06:
						back = t - impact
					if t > impact + 0.15:
						fastest = maxf(fastest, now.distance_to(before) * 100.0)
						before = now
					t += 0.01
				line += "  %s%s %.2f of %.2f, %.1f m/s" % ["heavy" if heavy else "quick", " hit" if hit else "", back, length - impact, fastest]
		print(line)
		view.queue_free()
	get_tree().quit()


func _middle(view: Node3D, time: float) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for edge: PackedVector3Array in view._blade_edges(time):
		for point in edge:
			sum += point
			count += 1
	return sum / maxi(count, 1)
