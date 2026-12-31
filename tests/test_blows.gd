extends Node3D
## What blows leave behind: a theme for everybody, light that outlives the next swing, and marks on the ground that
## neither hang in the air nor pile up.

const STEP := 1.0 / 60.0

var _failed := false


func _ready() -> void:
	for stats: CharacterStats in Match.CHARACTERS:
		var key := stats.display_name.to_lower()
		_expect(BlowTheme.THEMES.has(key), "%s has a theme" % key)
		_check_light(key)
		_check_model(key)
	await _check_ground()
	print("blow tests %s" % ("FAILED" if _failed else "passed"))
	get_tree().quit(1 if _failed else 0)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		print("FAIL: ", what)


## First person: the light stays with the blade past the hit, and a new blow does not wipe it out.
func _check_light(key: String) -> void:
	var weapon: ViewmodelBase = load("res://art/weapons/%s_viewmodel.tscn" % key).instantiate()
	add_child(weapon)
	weapon.set_process(false)
	_expect(BlowTheme.of_script(weapon) == BlowTheme.THEMES[key], "%s weapon finds its theme" % key)
	for heavy: bool in [false, true]:
		for i in 60:
			weapon._process(STEP)
		weapon.play_attack(heavy)
		var impact := weapon._get_impact_time(heavy)
		while weapon._attack_time < impact + 0.05:
			weapon._process(STEP)
		_expect(not weapon._drawn.is_empty(), "%s draws light after the hit" % key)
		_expect(weapon._trail_end > impact + 0.05 and weapon._trail_end < weapon._attack_duration, "%s light ends within the blow (%.2f)" % [key, weapon._trail_end])
		weapon.play_attack(false)
		weapon._process(STEP)
		_expect(not weapon._fading.is_empty(), "%s keeps the light of the last blow" % key)
		for i in 30:
			weapon._process(STEP)
		_expect(weapon._fading.is_empty(), "%s old light goes out" % key)
	weapon.free()


## Third person: a hit holds the weapon for a blink only.
func _check_model(key: String) -> void:
	var model: CharacterModel = load("res://art/characters/%s_model.tscn" % key).instantiate()
	add_child(model)
	model.set_process(false)
	_expect(model.swing_clock() == INF, "%s rests" % key)
	model.play_attack(true)
	while model.swing_clock() < 0.0:
		model._process(STEP)
	var at := model._attack_time
	model.land_blow(true)
	model._process(STEP)
	_expect(model.is_stuck() and model._attack_time == at, "%s sticks in what it hit" % key)
	for i in 120:
		model._process(STEP)
	_expect(not model._attack_active and not model.is_stuck(), "%s finishes the blow" % key)
	model.free()


func _check_ground() -> void:
	var theme := BlowTheme.of("bulli")
	var ground := StaticBody3D.new()
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10, 1, 10)
	form.shape = box
	form.position.y = -0.5
	ground.add_child(form)
	add_child(ground)
	for i in 3:
		await get_tree().physics_frame
	_expect(GroundBlow.land(self, Vector3(30, 0, 0), Vector3.FORWARD, 1.5, theme) == null, "nothing over an abyss")
	_expect(GroundBlow.land(self, Vector3(0, 2.5, 0), Vector3.FORWARD, 1.5, theme) == null, "nothing from high in the air")
	_expect(GroundBlow.land(self, Vector3(0, 0, -3.45), Vector3.FORWARD, 1.5, theme) == null, "no cracks hang over an edge")
	for i in GroundBlow.MOST + 6:
		var blow := GroundBlow.land(self, Vector3.ZERO, Vector3.FORWARD, 1.5, theme)
		_expect(blow != null and absf(blow.global_position.y) < 0.01, "cracks lie on the ground")
	await get_tree().process_frame
	_expect(_marks() == GroundBlow.MOST, "no more than %d at once (%d)" % [GroundBlow.MOST, _marks()])
	await get_tree().create_timer(GroundBlow.SECONDS + 0.3).timeout
	_expect(_marks() == 0, "all of them fade")


func _marks() -> int:
	return get_children().filter(func(node: Node) -> bool: return node is GroundBlow).size()
