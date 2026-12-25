extends Node3D
## Visual verification showcase for all 12 Foxi & Fismo ability effects across deterministic camera shots.

const FOXI_MODEL: PackedScene = preload("res://art/characters/foxi_model.tscn")
const FISMO_MODEL: PackedScene = preload("res://art/characters/fismo_model.tscn")
const BULLI_MODEL: PackedScene = preload("res://art/characters/bulli_model.tscn")

const DECOY_BURST: PackedScene = preload("res://art/effects/decoy_burst.tscn")
const VANISH_PUFF: PackedScene = preload("res://art/effects/vanish_puff.tscn")
const CHAIN_HOOK: PackedScene = preload("res://art/effects/chain_hook.tscn")
const SHADOW_MARK: PackedScene = preload("res://art/effects/shadow_mark.tscn")
const SHADOW_SLASH: PackedScene = preload("res://art/effects/shadow_slash.tscn")

const LAVA_BURST: PackedScene = preload("res://art/effects/lava_burst.tscn")
const LAVA_POOL: PackedScene = preload("res://art/effects/lava_pool.tscn")
const BURNING: PackedScene = preload("res://art/effects/burning.tscn")
const FIRE_SHIELD: PackedScene = preload("res://art/effects/fire_shield.tscn")
const SCYTHE_QUAKE: PackedScene = preload("res://art/effects/scythe_quake.tscn")
const BEAM_CHARGE: PackedScene = preload("res://art/effects/beam_charge.tscn")
const FIRE_BEAM: PackedScene = preload("res://art/effects/fire_beam.tscn")

var _camera: Camera3D
var _stage: Node3D
var _frame := 0
var _shot_dir := ""

var _chain_fx: Node3D
var _chain_from := Vector3.ZERO
var _chain_to := Vector3.ZERO
var _shield_fx: Node3D
var _beam_fx: Node3D
var _beam_from := Vector3.ZERO
var _beam_to := Vector3.ZERO


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot-dir="):
			_shot_dir = arg.trim_prefix("--shot-dir=")

	_build_base_arena()

	_stage = Node3D.new()
	_stage.name = "Stage"
	add_child(_stage)

	_camera = Camera3D.new()
	_camera.fov = 55.0
	_camera.near = 0.05
	_camera.far = 200.0
	_camera.current = true
	add_child(_camera)

	_setup_shot_1_foxi_smoke()


func _build_base_arena() -> void:
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(140.0, 0.4, 140.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.72, 0.50)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var fl := MeshInstance3D.new()
	fl.mesh = floor_mesh
	fl.position = Vector3(0.0, -0.2, 0.0)
	add_child(fl)


func _clear_stage() -> void:
	_chain_fx = null
	_shield_fx = null
	_beam_fx = null
	for c in _stage.get_children():
		_stage.remove_child(c)
		c.queue_free()


func _add_marker_post(pos: Vector3, height := 1.1, color := Color(0.20, 0.95, 0.88)) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3(0.10, height, 0.10)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = Vector3(pos.x, height * 0.5, pos.z)
	_stage.add_child(mi)


func _setup_shot_1_foxi_smoke() -> void:
	_clear_stage()

	# Left: decoy_burst (radius 1.6) with marker posts at exact +/-1.6m.
	var burst := DECOY_BURST.instantiate() as Node3D
	burst.position = Vector3(-2.6, 0.0, 0.0)
	_stage.add_child(burst)
	burst.call("play", 0.0, 1.6)

	for off in [Vector3(-1.6, 0.0, 0.0), Vector3(1.6, 0.0, 0.0), Vector3(0.0, 0.0, 1.6)]:
		_add_marker_post(Vector3(-2.6, 0.0, 0.0) + off, 0.7, Color(1.0, 0.92, 0.25))

	# Right: Foxi model with vanish_puff swirl.
	var foxi := FOXI_MODEL.instantiate() as Node3D
	foxi.position = Vector3(2.4, 0.0, 0.0)
	foxi.rotation_degrees = Vector3(0.0, 165.0, 0.0)
	_stage.add_child(foxi)

	var vanish := VANISH_PUFF.instantiate() as Node3D
	vanish.position = foxi.position
	_stage.add_child(vanish)
	vanish.call("play", 0.0, 1.0)

	_camera.fov = 50.0
	_camera.look_at_from_position(Vector3(0.0, 2.4, 7.6), Vector3(0.0, 1.05, 0.0), Vector3.UP)


func _setup_shot_2_chain_and_mark() -> void:
	_clear_stage()

	# Caster on left throwing chain_hook to victim on right (10m span).
	var foxi := FOXI_MODEL.instantiate() as Node3D
	foxi.position = Vector3(-5.0, 0.0, 0.0)
	foxi.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	_stage.add_child(foxi)

	var victim := BULLI_MODEL.instantiate() as Node3D
	victim.position = Vector3(5.0, 0.0, 0.0)
	victim.rotation_degrees = Vector3(0.0, 145.0, 0.0)
	_stage.add_child(victim)

	_chain_from = Vector3(-4.3, 1.2, 0.0)
	_chain_to = Vector3(2.8, 1.15, 0.0)
	_chain_fx = CHAIN_HOOK.instantiate() as Node3D
	_stage.add_child(_chain_fx)
	_chain_fx.call("play", 2.0, 1.0)
	_chain_fx.call("stretch", _chain_from, _chain_to)

	# Victim carries shadow_mark (duration 0.72s) so we inspect mid-close and near-lock.
	var mark := SHADOW_MARK.instantiate() as Node3D
	mark.position = victim.position
	_stage.add_child(mark)
	mark.call("play", 0.72, 1.15)

	_camera.fov = 52.0
	_camera.look_at_from_position(Vector3(0.4, 3.2, 10.2), Vector3(0.4, 1.1, 0.0), Vector3.UP)


func _setup_shot_3_shadow_slash() -> void:
	_clear_stage()

	var victim := BULLI_MODEL.instantiate() as Node3D
	victim.position = Vector3.ZERO
	victim.rotation_degrees = Vector3(0.0, 145.0, 0.0)
	_stage.add_child(victim)

	var slash := SHADOW_SLASH.instantiate() as Node3D
	slash.position = Vector3.ZERO
	# Rotate so -Z runs diagonally right-to-left across the frame for a clear side-3/4 view of the leaping fox.
	slash.rotation_degrees = Vector3(0.0, 62.0, 0.0)
	_stage.add_child(slash)
	slash.call("play", 0.0, 1.55)

	_camera.fov = 50.0
	_camera.look_at_from_position(Vector3(0.0, 2.2, 6.2), Vector3(-0.3, 1.15, 0.0), Vector3.UP)


func _setup_shot_4_lava_burst_and_pool() -> void:
	_clear_stage()

	# Left: lava_burst (exact radius 5.0) with marker posts at +/-5.0m.
	var burst_origin := Vector3(-3.8, 0.0, 0.0)
	var burst := LAVA_BURST.instantiate() as Node3D
	burst.position = burst_origin
	_stage.add_child(burst)
	burst.call("play", 0.0, 5.0)

	for off in [Vector3(-5.0, 0.0, 0.0), Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 0.0, -5.0)]:
		_add_marker_post(burst_origin + off, 0.9, Color(0.20, 0.95, 0.88))

	# Right: lava_pool (duration 0.72s, radius 2.5) to inspect bubbling + cooling shrink.
	var pool_origin := Vector3(4.2, 0.0, 1.0)
	var pool := LAVA_POOL.instantiate() as Node3D
	pool.position = pool_origin
	_stage.add_child(pool)
	pool.call("play", 0.72, 2.5)

	for off in [Vector3(2.5, 0.0, 0.0), Vector3(-2.5, 0.0, 0.0)]:
		_add_marker_post(pool_origin + off, 0.7, Color(1.0, 0.92, 0.25))

	_camera.fov = 54.0
	_camera.look_at_from_position(Vector3(0.2, 6.8, 12.8), Vector3(0.2, 0.6, 0.3), Vector3.UP)


func _setup_shot_5_burning_and_shield() -> void:
	_clear_stage()

	# Left: 1.8m character with burning (radius ignored, body must stay visible).
	var victim := FOXI_MODEL.instantiate() as Node3D
	victim.position = Vector3(-2.4, 0.0, 0.0)
	victim.rotation_degrees = Vector3(0.0, 165.0, 0.0)
	_stage.add_child(victim)

	var burn := BURNING.instantiate() as Node3D
	burn.position = victim.position
	_stage.add_child(burn)
	burn.call("play", 3.0, 4.0)

	# Right: Fismo with fire_shield (radius 1.1); will call stop() mid-shot to verify pop!
	var fismo := FISMO_MODEL.instantiate() as Node3D
	fismo.position = Vector3(2.4, 0.0, 0.0)
	fismo.rotation_degrees = Vector3(0.0, 195.0, 0.0)
	_stage.add_child(fismo)

	_shield_fx = FIRE_SHIELD.instantiate() as Node3D
	_shield_fx.position = fismo.position
	_stage.add_child(_shield_fx)
	_shield_fx.call("play", 3.0, 1.1)

	_camera.fov = 48.0
	_camera.look_at_from_position(Vector3(0.0, 2.1, 7.2), Vector3(0.0, 1.05, 0.0), Vector3.UP)


func _setup_shot_6_scythe_quake_and_charge() -> void:
	_clear_stage()

	# Left/Center: Fismo unleashing scythe_quake along -Z (140-deg fan to exact radius 7.0).
	var quake_origin := Vector3(-1.4, 0.0, 3.2)
	var fismo := FISMO_MODEL.instantiate() as Node3D
	fismo.position = quake_origin
	fismo.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_stage.add_child(fismo)

	var quake := SCYTHE_QUAKE.instantiate() as Node3D
	quake.position = quake_origin
	_stage.add_child(quake)
	quake.call("play", 0.0, 7.0)

	# Exact 7.0m markers along -70 deg, 0 deg, +70 deg fan edges!
	for deg in [-70.0, 0.0, 70.0]:
		var rad := deg_to_rad(deg)
		var pt := quake_origin + Vector3(sin(rad) * 7.0, 0.0, -cos(rad) * 7.0)
		_add_marker_post(pt, 1.1, Color(0.20, 0.95, 0.88))

	# Right foreground: Fismo charging beam_charge at hand height (root = ball center).
	var charger := FISMO_MODEL.instantiate() as Node3D
	charger.position = Vector3(6.6, 0.0, 2.8)
	charger.rotation_degrees = Vector3(0.0, 150.0, 0.0)
	_stage.add_child(charger)

	var charge := BEAM_CHARGE.instantiate() as Node3D
	charge.position = Vector3(6.25, 1.25, 3.45)
	_stage.add_child(charge)
	charge.call("play", 0.75, 0.48)

	_camera.fov = 54.0
	_camera.look_at_from_position(Vector3(1.6, 7.0, 11.4), Vector3(0.8, 0.7, -0.4), Vector3.UP)


func _setup_shot_7_fire_beam_third_person() -> void:
	_clear_stage()

	var fismo := FISMO_MODEL.instantiate() as Node3D
	fismo.position = Vector3(-7.0, 0.0, 0.0)
	fismo.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	_stage.add_child(fismo)

	# Target wall + dummy fighter at 16m away (`to`).
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(0.6, 5.0, 6.0)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.55, 0.52, 0.62)
	wall_mat.roughness = 1.0
	wall_mesh.material = wall_mat
	var wall := MeshInstance3D.new()
	wall.mesh = wall_mesh
	wall.position = Vector3(9.4, 2.5, 0.0)
	_stage.add_child(wall)

	var target := BULLI_MODEL.instantiate() as Node3D
	target.position = Vector3(8.2, 0.0, 0.0)
	target.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	_stage.add_child(target)

	_beam_from = Vector3(-6.2, 1.25, 0.0)
	_beam_to = Vector3(9.05, 1.25, 0.0)
	_beam_fx = FIRE_BEAM.instantiate() as Node3D
	_stage.add_child(_beam_fx)
	_beam_fx.call("play", 2.0, 0.8)
	_beam_fx.call("set_beam", _beam_from, _beam_to)

	_camera.fov = 54.0
	_camera.look_at_from_position(Vector3(0.8, 3.8, 13.8), Vector3(1.2, 1.35, 0.0), Vector3.UP)


func _setup_shot_8_fire_beam_first_person() -> void:
	# Keep the live beam running and move camera to exact shooter eye position: 0.4m above `from`!
	_camera.fov = 85.0
	var eye_pos := _beam_from + Vector3(0.0, 0.4, 0.0)
	_camera.look_at_from_position(eye_pos, _beam_to, Vector3.UP)


func _save_shot(filename: String) -> void:
	if _shot_dir.is_empty():
		return
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(_shot_dir.path_join(filename))


func _process(delta: float) -> void:
	_frame += 1

	# Keep dynamic world-space effects updated every frame (real-gameplay contract).
	if _chain_fx != null and is_instance_valid(_chain_fx):
		_chain_to.x = minf(_chain_to.x + delta * 1.4, 3.6)
		_chain_fx.call("stretch", _chain_from, _chain_to)
	if _beam_fx != null and is_instance_valid(_beam_fx):
		_beam_fx.call("set_beam", _beam_from, _beam_to)

	# Shot captures & transitions at deterministic 60 FPS ticks.
	match _frame:
		14:
			_save_shot("01_foxi_decoy_vanish.png")
		36:
			_setup_shot_2_chain_and_mark()
		54:
			_save_shot("02a_foxi_chain_mark_mid.png")
		74:
			_save_shot("02b_foxi_chain_mark_close.png")
		84:
			_setup_shot_3_shadow_slash()
		97:
			_save_shot("03_foxi_shadow_slash.png")
		116:
			_setup_shot_4_lava_burst_and_pool()
		134:
			_save_shot("04a_fismo_lava_burst_pool.png")
		162:
			_save_shot("04b_fismo_lava_pool_cooling.png")
		166:
			_setup_shot_5_burning_and_shield()
		184:
			_save_shot("05a_fismo_burning_shield.png")
		192:
			if _shield_fx != null and is_instance_valid(_shield_fx):
				_shield_fx.call("stop")
		197:
			_save_shot("05b_fismo_shield_pop.png")
		216:
			_setup_shot_6_scythe_quake_and_charge()
		242:
			_save_shot("06_fismo_scythe_quake_charge.png")
		266:
			_setup_shot_7_fire_beam_third_person()
		282:
			_save_shot("07_fismo_fire_beam_3p.png")
		296:
			_setup_shot_8_fire_beam_first_person()
		312:
			_save_shot("08_fismo_fire_beam_1p_aim.png")
			if not _shot_dir.is_empty():
				get_tree().quit(0)
