class_name BullArenaMap
extends ArenaMap
## Sandy orange sunset colosseum enclosed by tiered stadium walls with a cheering cartoon
## MultiMesh crowd, wooden barricades, fluttering flags, and a giant bull skull gate landmark.

const UPPER_FLOOR := 4.0
const PERCH_FLOOR := 6.6

var _crowd_body_mm: MultiMeshInstance3D
var _crowd_head_mm: MultiMeshInstance3D
var _crowd_body_base: Array[Transform3D] = []
var _crowd_head_base: Array[Transform3D] = []
var _crowd_phases: PackedFloat32Array = PackedFloat32Array()
var _flags_mm: MultiMeshInstance3D
var _flag_base: Array[Transform3D] = []
var _time := 0.0


func _ready() -> void:
	kill_height = -15.0
	half_size = 34.0
	corner_limit = 57.0
	super._ready()


func _build_lighting() -> void:
	mood = {"sun": 2.3, "ambient": 0.55, "mist": 0.0035, "mist_color": Color(1.0, 0.80, 0.62), "cover": 0.55, "clouds": Color(1.0, 0.72, 0.60), "exposure": 0.95, "contrast": 1.22}
	var env := _add_lighting(
		Color(0.24, 0.14, 0.48),
		Color(1.00, 0.50, 0.18),
		Color(1.00, 0.90, 0.76),
		Vector3(-28.0, 48.0, 0.0),
		0.95,
		0.72
	)
	# Mostly neutral ambient, so that the characters keep their own colours.
	env.ambient_light_color = Color(0.86, 0.80, 0.88)
	env.ambient_light_sky_contribution = 0.25
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat != null:
		sky_mat.ground_bottom_color = Color(0.58, 0.26, 0.18)
		sky_mat.sky_curve = 0.15
	env.fog_enabled = true
	env.fog_light_color = Color(0.96, 0.56, 0.30)
	env.fog_light_energy = 0.75
	env.fog_density = 0.0008


func _build() -> void:
	var shadow := Color(0.42, 0.22, 0.44, 1.0)
	var mat_sand := MapKit.mat_arch(Color(0.88, 0.64, 0.36), shadow, 0.022, 0.05, 0.15)
	var mat_sand_ring := MapKit.mat_soft(Color(0.82, 0.28, 0.18), shadow, 0.14)
	var mat_sand_gold := MapKit.mat_soft(Color(0.94, 0.72, 0.24), shadow, 0.16)
	var mat_stone := MapKit.mat_arch(Color(0.86, 0.66, 0.46), shadow, 0.028, 0.08, 0.18)
	var mat_terra := MapKit.mat_arch(Color(0.82, 0.38, 0.22), shadow, 0.028, 0.08, 0.20)
	MapKit.with_surface(mat_sand, MapKit.Surface.SAND, 0.35, 0.0, 1.2)
	MapKit.with_surface(mat_sand_ring, MapKit.Surface.SAND, 0.35)
	MapKit.with_surface(mat_sand_gold, MapKit.Surface.SAND, 0.35)
	MapKit.with_surface(mat_stone, MapKit.Surface.SANDSTONE, 0.4)
	MapKit.with_surface(mat_terra, MapKit.Surface.SANDSTONE, 0.4)
	var mat_red := MapKit.mat_arch(Color(0.84, 0.16, 0.16), Color(0.42, 0.12, 0.26, 1.0), 0.024, 0.08, 0.22)
	var mat_wood := MapKit.mat_wood(Color(0.64, 0.36, 0.16), Color(0.32, 0.16, 0.07), 0.024)
	var mat_iron := MapKit.mat_metal(Color(0.28, 0.28, 0.34), 0.022)
	var mat_brass := MapKit.mat_metal(Color(0.94, 0.72, 0.20), 0.022)
	var mat_bone := MapKit.mat_arch(Color(0.95, 0.90, 0.80), Color(0.48, 0.38, 0.54, 1.0), 0.032, 0.10, 0.22)
	var mat_horn := MapKit.mat_arch(Color(0.90, 0.78, 0.58), Color(0.48, 0.34, 0.46, 1.0), 0.030, 0.10, 0.20)
	var mat_ember := MapKit.mat_neon(Color(1.0, 0.48, 0.10), 2.6, 0.015)
	var mat_dark := MapKit.mat_soft(Color(0.12, 0.08, 0.12), shadow, 0.05)

	MapKit.begin_batch()
	_build_arena_floor(mat_sand, mat_sand_ring, mat_sand_gold)
	_build_colosseum_walls_and_stands(mat_stone, mat_terra, mat_red, mat_wood)
	_build_galleries_and_ramps(mat_wood, mat_stone, mat_terra, mat_iron, mat_red)
	_build_wall_jump_chutes(mat_stone, mat_terra, mat_wood, mat_red)
	_build_barricades(mat_wood, mat_iron, mat_stone, mat_red)
	_build_bull_skull_gate(mat_bone, mat_horn, mat_iron, mat_brass, mat_ember, mat_dark, mat_stone, mat_terra)
	MapKit.end_batch(self)
	_build_crowd_and_flags(shadow, mat_wood, mat_stone)
	_setup_spawns()


func _build_arena_floor(mat_sand: Material, mat_ring: Material, mat_gold: Material) -> void:
	# Solid sandy colosseum pit extending under all outer walls.
	MapKit.solid_box(self, Vector3(0.0, -0.8, 0.0), Vector3(74.0, 1.6, 74.0), mat_sand, 0.08)

	# Painted circular arena ring and central bull-brand floor lines (flush, no collision).
	var ring_segs := 16
	var seg_mesh := MapKit.beveled_box_mesh(Vector3(5.4, 0.03, 1.1), 0.01)
	var ring_xforms: Array[Transform3D] = []
	for i in ring_segs:
		var a := TAU * float(i) / float(ring_segs)
		var pos := Vector3(cos(a) * 13.5, 0.016, sin(a) * 13.5)
		ring_xforms.append(Transform3D(Basis(Vector3.UP, -a + PI * 0.5), pos))
	MapKit.add_multimesh(self, seg_mesh, mat_ring, ring_xforms, PackedColorArray(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Inner golden cross & diamond mark at center.
	MapKit.decor_box(self, Vector3(0.0, 0.018, 0.0), Vector3(6.2, 0.03, 6.2), mat_gold, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.025, 0.0), Vector3(4.2, 0.03, 4.2), mat_sand, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.028, 0.0), Vector3(1.4, 0.03, 24.0), mat_ring, 0.01, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.028, 0.0), Vector3(24.0, 0.03, 1.4), mat_ring, 0.01, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_colosseum_walls_and_stands(
	mat_stone: Material,
	mat_terra: Material,
	mat_red: Material,
	mat_wood: Material
) -> void:
	# 8 octagonal arena boundary walls (solid up to y = 14 m so nobody leaves the colosseum).
	# Straight walls at +/-34 (length 48) and 45-degree corner walls at midpoint (+/-28.5, +/-28.5).
	var sides: Array = [
		[Vector3(0.0, 0.0, -34.0), 0.0, 48.0, true],   # North (bull skull gate)
		[Vector3(0.0, 0.0, 34.0), PI, 48.0, false],    # South
		[Vector3(-34.0, 0.0, 0.0), PI * 0.5, 48.0, false],  # West
		[Vector3(34.0, 0.0, 0.0), -PI * 0.5, 48.0, false],  # East
		[Vector3(-28.5, 0.0, -28.5), PI * 0.25, 19.0, false],
		[Vector3(28.5, 0.0, -28.5), -PI * 0.25, 19.0, false],
		[Vector3(-28.5, 0.0, 28.5), PI * 0.75, 19.0, false],
		[Vector3(28.5, 0.0, 28.5), -PI * 0.75, 19.0, false],
	]

	var pilaster_xforms: Array[Transform3D] = []
	var banner_xforms: Array[Transform3D] = []
	for s in sides:
		var anchor: Vector3 = s[0]
		var yaw: float = s[1]
		var span: float = s[2]
		var is_north: bool = s[3]
		var rot := Basis(Vector3.UP, yaw)
		var out_dir := rot * Vector3(0.0, 0.0, -1.0)

		# Visible 5.2 m lower colosseum retaining wall + invisible upper boundary collider up to 16 m
		# so all 4 stepped spectator tiers and cheering cartoon crowd above y = 5.5 m are fully visible!
		MapKit.solid_box_oriented(self, anchor + out_dir * 0.75 + Vector3(0.0, 2.6, 0.0), Vector3(span, 5.2, 1.5), mat_stone, rot)
		MapKit.collider_box_oriented(self, anchor + out_dir * 0.75 + Vector3(0.0, 10.6, 0.0), Vector3(span, 10.8, 1.5), rot)

		# Terracotta trim band along the arena rim at y = 5.4 m.
		MapKit.decor_box_oriented(self, anchor + out_dir * 0.2 + Vector3(0.0, 5.4, 0.0), Vector3(span, 0.75, 0.8), mat_terra, rot, 0.06, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# Red festival drape band along y = 4.75 m.
		MapKit.decor_box_oriented(self, anchor + out_dir * 0.1 + Vector3(0.0, 4.75, 0.0), Vector3(span - 1.0, 0.45, 0.4), mat_red, rot, 0.04, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

		# 4 stepped stadium seating tiers rising openly behind the 5.2 m retaining wall.
		for tier in 4:
			var t_out := 2.4 + float(tier) * 2.5
			var t_y := 6.0 + float(tier) * 2.0
			var t_span := span + float(tier) * 2.2
			MapKit.decor_box_oriented(self, anchor + out_dir * t_out + Vector3(0.0, t_y, 0.0), Vector3(t_span, 2.0, 2.6), mat_stone if tier % 2 == 0 else mat_terra, rot, 0.08, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			# Wooden bench planks on each tier.
			MapKit.decor_box_oriented(self, anchor + out_dir * (t_out - 0.55) + Vector3(0.0, t_y + 1.05, 0.0), Vector3(t_span - 0.6, 0.22, 1.1), mat_wood, rot, 0.04, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

		# Tall outer colosseum crown wall behind the top tier.
		MapKit.decor_box_oriented(self, anchor + out_dir * 12.2 + Vector3(0.0, 15.5, 0.0), Vector3(span + 9.0, 7.5, 1.8), mat_terra, rot, 0.10, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		MapKit.decor_box_oriented(self, anchor + out_dir * 11.8 + Vector3(0.0, 19.4, 0.0), Vector3(span + 9.5, 0.9, 2.4), mat_stone, rot, 0.08, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

		# Collect crown pilasters along the upper colosseum arcade.
		var count := 6 if span > 30.0 else 3
		for i in count:
			var u := (float(i) + 0.5) / float(count) - 0.5
			var along := rot * Vector3(u * (span + 4.0), 0.0, 0.0)
			var p_pos := anchor + along + out_dir * 11.1 + Vector3(0.0, 12.0, 0.0)
			pilaster_xforms.append(Transform3D(rot, p_pos))
			if not (is_north and absf(u) < 0.22):
				var b_pos := anchor + along + out_dir * 0.05 + Vector3(0.0, 3.8, 0.0)
				banner_xforms.append(Transform3D(rot, b_pos))

	# MultiMesh for upper colosseum arcade columns + wall shield medallions.
	var pil_mesh := MapKit.column_mesh(0.55, 7.2)
	MapKit.add_multimesh(self, pil_mesh, mat_stone, pilaster_xforms, PackedColorArray(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var shield_mesh := MapKit.beveled_box_mesh(Vector3(1.6, 1.8, 0.22), 0.06)
	MapKit.add_multimesh(self, shield_mesh, mat_red, banner_xforms, PackedColorArray(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_galleries_and_ramps(
	mat_wood: Material,
	mat_stone: Material,
	mat_terra: Material,
	mat_iron: Material,
	mat_red: Material
) -> void:
	# East & West second-level wooden gladiator galleries at y = 4.0 m.
	for sx: float in [-1.0, 1.0]:
		MapKit.solid_box(self, Vector3(sx * 29.0, UPPER_FLOOR - 0.4, 0.0), Vector3(9.0, 0.8, 30.0), mat_wood, 0.08)
		# Crisp crimson-trimmed readable inner ledge.
		MapKit.decor_box(self, Vector3(sx * 24.65, UPPER_FLOOR + 0.02, 0.0), Vector3(0.45, 0.06, 30.0), mat_red, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# Support piers under gallery (clear 10+ m walk-through archways below).
		for cz: float in [-13.0, 0.0, 13.0]:
			MapKit.solid_box(self, Vector3(sx * 25.4, (UPPER_FLOOR - 0.8) * 0.5, cz), Vector3(1.5, UPPER_FLOOR - 0.8, 1.5), mat_stone, 0.07)
		# Low wooden cover on the gallery.
		MapKit.solid_box(self, Vector3(sx * 26.8, UPPER_FLOOR + 0.85, 0.0), Vector3(1.3, 1.7, 4.4), mat_wood, 0.07)
		MapKit.decor_box(self, Vector3(sx * 26.8, UPPER_FLOOR + 0.85, 0.0), Vector3(1.42, 0.25, 4.5), mat_iron, 0.04)

		# Two 21.8-degree ramps (run = 10.0 m, rise = 4.0 m) reaching East/West galleries.
		var rx := sx * 26.5
		MapKit.solid_ramp(self, Vector3(rx, 0.0, -25.0), Vector3(rx, UPPER_FLOOR, -15.0), 4.6, mat_wood, mat_stone)
		MapKit.solid_ramp(self, Vector3(rx, 0.0, 25.0), Vector3(rx, UPPER_FLOOR, 15.0), 4.6, mat_wood, mat_stone)

	# South Gladiator Balcony at y = 4.0 m with two 20.8-degree side ramps.
	MapKit.solid_box(self, Vector3(0.0, UPPER_FLOOR - 0.4, 29.75), Vector3(24.0, 0.8, 7.5), mat_wood, 0.08)
	MapKit.decor_box(self, Vector3(0.0, UPPER_FLOOR + 0.02, 26.15), Vector3(24.0, 0.06, 0.45), mat_red, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for cx: float in [-10.0, 0.0, 10.0]:
		MapKit.solid_box(self, Vector3(cx, (UPPER_FLOOR - 0.8) * 0.5, 26.8), Vector3(1.5, UPPER_FLOOR - 0.8, 1.5), mat_stone, 0.07)
	# Side ramps rising along +/-X into the South Balcony (20.8-degree slope).
	MapKit.solid_ramp(self, Vector3(-22.5, 0.0, 28.5), Vector3(-12.0, UPPER_FLOOR, 28.5), 4.6, mat_wood, mat_terra)
	MapKit.solid_ramp(self, Vector3(22.5, 0.0, 28.5), Vector3(12.0, UPPER_FLOOR, 28.5), 4.6, mat_wood, mat_terra)


func _build_wall_jump_chutes(
	mat_stone: Material,
	mat_terra: Material,
	mat_wood: Material,
	mat_red: Material
) -> void:
	# NW and NE parallel wall-jump chutes (exact 3.5 m inner gap: 18.5 - 15.0 = 3.5 m).
	# Leaves the entire central North axis wide open to view the Giant Bull Skull Gate!
	for sx: float in [-1.0, 1.0]:
		var x_in := sx * 14.5
		var x_out := sx * 19.0
		MapKit.solid_box(self, Vector3(x_in, 4.1, -19.0), Vector3(1.0, 8.2, 12.0), mat_stone, 0.08)
		MapKit.solid_box(self, Vector3(x_out, 4.1, -19.0), Vector3(1.0, 8.2, 12.0), mat_stone, 0.08)
		MapKit.decor_box(self, Vector3(x_in, 8.38, -19.0), Vector3(1.35, 0.42, 12.4), mat_terra, 0.06)
		MapKit.decor_box(self, Vector3(x_out, 8.38, -19.0), Vector3(1.35, 0.42, 12.4), mat_terra, 0.06)
		MapKit.decor_box(self, Vector3(x_in, 4.2, -19.0), Vector3(1.18, 0.5, 12.1), mat_red, 0.04)
		MapKit.decor_box(self, Vector3(x_out, 4.2, -19.0), Vector3(1.18, 0.5, 12.1), mat_red, 0.04)

		# Elevated wooden perch at the south exit of each chute (y = 6.6 m) overlooking mid & gallery.
		var px := sx * 16.75
		MapKit.solid_box(self, Vector3(px, PERCH_FLOOR - 0.35, -10.5), Vector3(5.8, 0.7, 5.2), mat_wood, 0.07)
		MapKit.solid_box(self, Vector3(sx * 19.0, (PERCH_FLOOR - 0.7) * 0.5, -8.8), Vector3(1.2, PERCH_FLOOR - 0.7, 1.2), mat_stone, 0.06)

	# South central parallel wall-jump chute (exact 3.5 m inner gap: 23.0 - 19.5 = 3.5 m).
	MapKit.solid_box(self, Vector3(0.0, 4.1, 19.0), Vector3(13.0, 8.2, 1.0), mat_stone, 0.08)
	MapKit.solid_box(self, Vector3(0.0, 4.1, 23.5), Vector3(13.0, 8.2, 1.0), mat_stone, 0.08)
	MapKit.decor_box(self, Vector3(0.0, 8.38, 19.0), Vector3(13.4, 0.42, 1.35), mat_terra, 0.06)
	MapKit.decor_box(self, Vector3(0.0, 8.38, 23.5), Vector3(13.4, 0.42, 1.35), mat_terra, 0.06)
	MapKit.decor_box(self, Vector3(0.0, 4.2, 19.0), Vector3(13.1, 0.5, 1.18), mat_red, 0.04)
	MapKit.decor_box(self, Vector3(0.0, 4.2, 23.5), Vector3(13.1, 0.5, 1.18), mat_red, 0.04)


func _build_barricades(
	mat_wood: Material,
	mat_iron: Material,
	mat_stone: Material,
	mat_red: Material
) -> void:
	# Chunky timber-and-iron gladiatorial barricades framing the open sandy brawl pit.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bx := sx * 11.0
			var bz := sz * 7.0
			MapKit.solid_box(self, Vector3(bx, 1.05, bz), Vector3(1.3, 2.1, 4.8), mat_wood, 0.07)
			MapKit.decor_box(self, Vector3(bx, 0.55, bz), Vector3(1.44, 0.24, 4.9), mat_iron, 0.03)
			MapKit.decor_box(self, Vector3(bx, 1.65, bz), Vector3(1.44, 0.24, 4.9), mat_iron, 0.03)
			for dz: float in [-2.2, 2.2]:
				MapKit.decor_box(self, Vector3(bx, 1.25, bz + dz), Vector3(0.45, 2.5, 0.45), mat_wood, 0.05)

	# Low sandstone & timber cover bunkers North and South of center (jumpable!).
	for sz: float in [-1.0, 1.0]:
		var bz := sz * 13.0
		MapKit.solid_box(self, Vector3(0.0, 0.85, bz), Vector3(5.6, 1.7, 1.5), mat_stone, 0.08)
		MapKit.decor_box(self, Vector3(0.0, 1.8, bz), Vector3(5.8, 0.24, 1.7), mat_red, 0.04)


func _build_bull_skull_gate(
	mat_bone: Material,
	mat_horn: Material,
	mat_iron: Material,
	mat_brass: Material,
	mat_ember: Material,
	mat_dark: Material,
	mat_stone: Material,
	mat_terra: Material
) -> void:
	# Monumental North Gate framing the Giant Bull Skull landmark at z = -33.6.
	var gz := -33.2
	# Heavy flanking gate buttresses.
	for sx: float in [-1.0, 1.0]:
		MapKit.decor_box(self, Vector3(sx * 7.8, 6.8, gz), Vector3(3.6, 13.6, 3.2), mat_terra, 0.14)
		MapKit.decor_box(self, Vector3(sx * 7.8, 14.0, gz), Vector3(4.4, 1.2, 3.8), mat_stone, 0.10)
		# Blazing gladiator braziers atop twin pedestals in front of the gate.
		var br_pos := Vector3(sx * 9.8, 0.0, -31.0)
		MapKit.solid_box(self, br_pos + Vector3(0.0, 2.2, 0.0), Vector3(2.4, 4.4, 2.4), mat_stone, 0.10)
		MapKit.decor_box(self, br_pos + Vector3(0.0, 4.7, 0.0), Vector3(2.8, 0.7, 2.8), mat_iron, 0.08)
		var flame := MeshInstance3D.new()
		flame.mesh = ToonSculpt.sculpted_lathe([
			[0.95, 0.95, 0.0, 0.0, 1.0],
			[1.05, 1.05, 0.8, 0.0, 1.08],
			[0.62, 0.62, 2.1, 0.0, 1.12],
			[0.10, 0.10, 3.3, 0.0, 1.15],
		], 10, true, true, 0.16, 4.0)
		flame.material_override = mat_ember
		flame.position = br_pos + Vector3(0.0, 4.9, 0.0)
		add_child(flame)
		# 2 warm brazier lights without shadows.
		MapKit.add_omni_light(self, br_pos + Vector3(0.0, 6.8, 2.5), Color(1.0, 0.56, 0.22), 1.8, 28.0)

	# Dark iron portcullis archway recess + vertical bars.
	MapKit.decor_box(self, Vector3(0.0, 4.5, gz - 0.5), Vector3(11.6, 9.0, 0.8), mat_dark, 0.05)
	MapKit.decor_box(self, Vector3(0.0, 9.4, gz + 0.1), Vector3(15.2, 1.6, 2.4), mat_stone, 0.10)
	var bar_mesh := MapKit.beveled_box_mesh(Vector3(0.32, 8.6, 0.32), 0.04)
	var bar_xforms: Array[Transform3D] = []
	for i in 9:
		var bx := -5.2 + float(i) * 1.3
		bar_xforms.append(Transform3D(Basis.IDENTITY, Vector3(bx, 4.4, gz + 0.2)))
	MapKit.add_multimesh(self, bar_mesh, mat_iron, bar_xforms)
	MapKit.decor_box(self, Vector3(0.0, 3.0, gz + 0.25), Vector3(11.6, 0.4, 0.45), mat_iron, 0.04)
	MapKit.decor_box(self, Vector3(0.0, 6.2, gz + 0.25), Vector3(11.6, 0.4, 0.45), mat_iron, 0.04)

	# === HUGE SCULPTED BULL SKULL crowning the North Gate ===
	var skull := Node3D.new()
	skull.position = Vector3(0.0, 13.8, gz + 1.8)
	add_child(skull)

	# Broad cranium dome & fierce brow ridge.
	var cranium := MeshInstance3D.new()
	cranium.mesh = ToonSculpt.sculpted_lathe([
		[3.1, 2.3, -1.6, 0.0, 0.88],
		[4.2, 2.8, 0.4, 0.2, 1.00],
		[4.6, 2.6, 2.2, 0.1, 1.06],
		[3.6, 2.1, 3.4, -0.2, 1.04],
		[1.8, 1.2, 4.0, -0.3, 0.98],
	], 14)
	cranium.material_override = mat_bone
	skull.add_child(cranium)

	# Tapered bull snout extending downward over the gate arch.
	var snout := MeshInstance3D.new()
	snout.mesh = ToonSculpt.chamfered_block(Vector3(4.0, 4.8, 3.2), 0.48, 0.82, 1.0)
	snout.material_override = mat_bone
	snout.position = Vector3(0.0, -2.8, 1.1)
	snout.rotation_degrees = Vector3(14.0, 0.0, 0.0)
	skull.add_child(snout)

	# Fierce V-shaped brow plates & cheekbones.
	for sx: float in [-1.0, 1.0]:
		var brow := MeshInstance3D.new()
		brow.mesh = ToonSculpt.chamfered_block(Vector3(3.4, 1.25, 1.8), 0.22)
		brow.material_override = mat_bone
		brow.position = Vector3(sx * 2.1, 1.55, 2.25)
		brow.rotation_degrees = Vector3(0.0, 0.0, -sx * 18.0)
		skull.add_child(brow)

		# Deep dark eye socket + glowing fiery amber eye orb.
		var socket := MeshInstance3D.new()
		socket.mesh = MapKit.beveled_box_mesh(Vector3(1.65, 1.35, 0.9), 0.25)
		socket.material_override = mat_dark
		socket.position = Vector3(sx * 2.05, 0.15, 2.25)
		socket.rotation_degrees = Vector3(0.0, sx * 12.0, -sx * 12.0)
		skull.add_child(socket)

		var eye := MeshInstance3D.new()
		eye.mesh = ToonMesh.beveled_box(Vector3(0.85, 0.72, 0.65), 0.22)
		eye.material_override = mat_ember
		eye.position = Vector3(sx * 2.05, 0.15, 2.65)
		skull.add_child(eye)

		# Dark nostril slit on the lower snout.
		var nostril := MeshInstance3D.new()
		nostril.mesh = MapKit.beveled_box_mesh(Vector3(0.75, 1.1, 0.55), 0.16)
		nostril.material_override = mat_dark
		nostril.position = Vector3(sx * 1.0, -3.55, 2.55)
		nostril.rotation_degrees = Vector3(14.0, 0.0, sx * 12.0)
		skull.add_child(nostril)

		# Colossal sweeping curved ivory bull horns reaching 12 m outward and up!
		var horn_pts := PackedVector3Array([
			Vector3(sx * 3.2, 2.1, 0.2),
			Vector3(sx * 6.4, 2.3, 1.0),
			Vector3(sx * 9.5, 3.6, 2.2),
			Vector3(sx * 11.4, 6.2, 3.0),
			Vector3(sx * 11.0, 9.2, 2.9),
			Vector3(sx * 9.2, 11.2, 2.3),
		])
		var horn_r := PackedFloat32Array([1.35, 1.22, 1.02, 0.76, 0.44, 0.14])
		var horn_sh := PackedFloat32Array([0.84, 0.94, 1.00, 1.04, 1.08, 1.12])
		var horn_mi := MeshInstance3D.new()
		horn_mi.mesh = ToonSculpt.curved_tube_shaded(horn_pts, horn_r, horn_sh, 12, Vector2.ONE, true, true, 1.0, 0.05, 8.0)
		horn_mi.material_override = mat_horn
		skull.add_child(horn_mi)

	# Giant golden-brass bull nose ring hanging beneath the snout.
	var ring_pts := PackedVector3Array()
	var ring_r := PackedFloat32Array()
	for i in 19:
		var a := TAU * float(i) / 18.0
		ring_pts.append(Vector3(cos(a) * 1.65, -5.6 + sin(a) * 1.65, 2.7))
		ring_r.append(0.32)
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ToonMesh.curved_tube(ring_pts, ring_r, 10)
	ring_mi.material_override = mat_brass
	skull.add_child(ring_mi)

	# Warm sunset key bounce light in the pit (total extra lights = 3 <= 6).
	MapKit.add_omni_light(self, Vector3(0.0, 14.0, -8.0), Color(1.0, 0.74, 0.44), 0.75, 42.0)


func _build_crowd_and_flags(shadow: Color, mat_wood: Material, _mat_stone: Material) -> void:
	# MultiMesh cheering cartoon spectators seated on all 4 tiers around the colosseum (2 draw calls total!).
	var rng := RandomNumberGenerator.new()
	rng.seed = 202607
	var shirt_palette: Array[Color] = [
		Color(0.92, 0.24, 0.22, 1.0),
		Color(0.98, 0.78, 0.18, 1.0),
		Color(0.18, 0.74, 0.78, 1.0),
		Color(0.95, 0.50, 0.18, 1.0),
		Color(0.68, 0.34, 0.86, 1.0),
		Color(0.96, 0.92, 0.82, 1.0),
	]
	var skin_palette: Array[Color] = [
		Color(0.98, 0.82, 0.68, 1.0),
		Color(0.88, 0.66, 0.48, 1.0),
		Color(0.70, 0.48, 0.34, 1.0),
		Color(0.96, 0.76, 0.58, 1.0),
	]

	var body_colors := PackedColorArray()
	var head_colors := PackedColorArray()
	_crowd_body_base.clear()
	_crowd_head_base.clear()
	_crowd_phases = PackedFloat32Array()

	var stand_sides: Array = [
		[Vector3(0.0, 0.0, -34.0), 0.0, 44.0, true],
		[Vector3(0.0, 0.0, 34.0), PI, 44.0, false],
		[Vector3(-34.0, 0.0, 0.0), PI * 0.5, 44.0, false],
		[Vector3(34.0, 0.0, 0.0), -PI * 0.5, 44.0, false],
		[Vector3(-28.5, 0.0, -28.5), PI * 0.25, 16.0, false],
		[Vector3(28.5, 0.0, -28.5), -PI * 0.25, 16.0, false],
		[Vector3(-28.5, 0.0, 28.5), PI * 0.75, 16.0, false],
		[Vector3(28.5, 0.0, 28.5), -PI * 0.75, 16.0, false],
	]

	var pole_xforms: Array[Transform3D] = []
	var flag_colors := PackedColorArray()
	_flag_base.clear()

	for s in stand_sides:
		var anchor: Vector3 = s[0]
		var yaw: float = s[1]
		var span: float = s[2]
		var is_north: bool = s[3]
		var rot := Basis(Vector3.UP, yaw)
		var out_dir := rot * Vector3(0.0, 0.0, -1.0)

		for tier in 4:
			var t_out := 2.0 + float(tier) * 2.5
			var t_y := 7.15 + float(tier) * 2.0
			var seats := int(span / 3.4)
			for i in seats:
				var u := (float(i) + 0.5) / float(seats) - 0.5
				if is_north and absf(u * span) < 12.5:
					continue
				if rng.randf() < 0.14:
					continue
				var along := rot * Vector3(u * span + rng.randf_range(-0.45, 0.45), 0.0, 0.0)
				var pos := anchor + along + out_dir * (t_out + rng.randf_range(-0.2, 0.2)) + Vector3(0.0, t_y, 0.0)
				var sc := rng.randf_range(0.92, 1.18)
				var xform := Transform3D(rot.scaled(Vector3.ONE * sc), pos)
				_crowd_body_base.append(xform)
				_crowd_head_base.append(xform)
				_crowd_phases.append(rng.randf_range(0.0, TAU))
				body_colors.append(shirt_palette[rng.randi() % shirt_palette.size()])
				head_colors.append(skin_palette[rng.randi() % skin_palette.size()])

		# Flagpoles & crimson/gold pennants ringing the top of the colosseum!
		var flag_n := 5 if span > 30.0 else 2
		for f in flag_n:
			var u := (float(f) + 0.5) / float(flag_n) - 0.5
			if is_north and absf(u * span) < 11.0:
				continue
			var along := rot * Vector3(u * (span + 5.0), 0.0, 0.0)
			var base_p := anchor + along + out_dir * 11.8 + Vector3(0.0, 19.6, 0.0)
			pole_xforms.append(Transform3D(Basis.IDENTITY, base_p + Vector3(0.0, 2.4, 0.0)))
			_flag_base.append(Transform3D(rot, base_p + Vector3(0.0, 4.1, 0.0)))
			flag_colors.append(Color(0.92, 0.18, 0.16, 1.0) if (f % 2 == 0) else Color(1.0, 0.78, 0.18, 1.0))

	var mat_crowd := MapKit.mat_arch(Color.WHITE, shadow, 0.018, 0.06, 0.16)
	_crowd_body_mm = MapKit.add_multimesh(self, MapKit.crowd_body_mesh(), mat_crowd, _crowd_body_base, body_colors, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_crowd_head_mm = MapKit.add_multimesh(self, MapKit.crowd_head_mesh(), mat_crowd, _crowd_head_base, head_colors, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var pole_mesh := MapKit.beveled_box_mesh(Vector3(0.26, 4.8, 0.26), 0.04)
	MapKit.add_multimesh(self, pole_mesh, mat_wood, pole_xforms, PackedColorArray(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var mat_flag := MapKit.mat_arch(Color.WHITE, shadow, 0.016, 0.04, 0.22)
	_flags_mm = MapKit.add_multimesh(self, MapKit.pennant_mesh(3.2, 1.25), mat_flag, _flag_base, flag_colors, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _setup_spawns() -> void:
	spawn_points = [
		Vector3(-29.0, UPPER_FLOOR + 0.1, -6.0),
		Vector3(-29.0, UPPER_FLOOR + 0.1, 6.0),
		Vector3(29.0, UPPER_FLOOR + 0.1, -6.0),
		Vector3(29.0, UPPER_FLOOR + 0.1, 6.0),
		Vector3(0.0, UPPER_FLOOR + 0.1, 29.5),
		Vector3(-7.0, 0.1, -28.0),
		Vector3(7.0, 0.1, -28.0),
		Vector3(-16.0, 0.1, 0.0),
		Vector3(16.0, 0.1, 0.0),
		Vector3(-15.5, 0.1, 14.5),
		Vector3(15.5, 0.1, 14.5),
		Vector3(0.0, 0.1, -19.5),
	]


func _process(delta: float) -> void:
	_time += delta
	if _crowd_body_mm != null and _crowd_head_mm != null:
		var mb := _crowd_body_mm.multimesh
		var mh := _crowd_head_mm.multimesh
		for i in _crowd_body_base.size():
			var hop := maxf(sin(_time * 4.2 + _crowd_phases[i]), 0.0) * 0.24
			var xb := _crowd_body_base[i]
			xb.origin.y += hop
			mb.set_instance_transform(i, xb)
			var xh := _crowd_head_base[i]
			xh.origin.y += hop
			mh.set_instance_transform(i, xh)
	if _flags_mm != null:
		var mf := _flags_mm.multimesh
		for i in _flag_base.size():
			var xf := _flag_base[i]
			var sway := sin(_time * 3.8 + float(i) * 0.9) * 0.22
			xf.basis = xf.basis * Basis(Vector3.UP, sway)
			mf.set_instance_transform(i, xf)
