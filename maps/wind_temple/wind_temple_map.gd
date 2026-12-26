class_name WindTempleMap
extends ArenaMap
## Floating white-and-turquoise sky temple at bright noon with open cliff edges,
## animated wind banners, drifting clouds below, and a giant rotating wind wheel.

const UPPER_FLOOR := 4.0
const PERCH_FLOOR := 6.8

var _wind_wheel: Node3D
var _side_wheels: Array[Node3D] = []
var _clouds_mm: MultiMeshInstance3D
var _cloud_base: Array[Transform3D] = []
var _cloud_speeds: PackedFloat32Array = PackedFloat32Array()
var _time := 0.0


func _ready() -> void:
	kill_height = -12.0
	half_size = 38.0
	super._ready()


func _build_lighting() -> void:
	mood = {"sun": 2.745, "ambient": 0.6, "mist": 0.003, "mist_color": Color(0.80, 0.90, 1.0), "cover": 0.5, "exposure": 0.95, "contrast": 1.2}
	var env := _add_lighting(
		Color(0.10, 0.44, 0.90),
		Color(0.68, 0.90, 0.99),
		Color(1.00, 0.97, 0.90),
		Vector3(-56.0, 34.0, 0.0),
		# White marble soon loses every line in the cartoon look; `mood` makes up for it in the other one.
		0.62,
		0.24
	)
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat != null:
		sky_mat.ground_bottom_color = Color(0.42, 0.74, 0.94)
		sky_mat.sky_curve = 0.28
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.88, 0.98)
	env.fog_light_energy = 0.8
	env.fog_density = 0.0010


func _build() -> void:
	var shadow := Color(0.30, 0.44, 0.72, 1.0)
	var mat_marble := MapKit.mat_arch(Color(0.84, 0.87, 0.91), shadow, 0.028, 0.06, 0.20)
	var mat_cream := MapKit.mat_arch(Color(0.80, 0.76, 0.68), shadow, 0.026, 0.08, 0.18)
	var mat_turq := MapKit.mat_arch(Color(0.12, 0.72, 0.78), Color(0.16, 0.40, 0.62, 1.0), 0.026, 0.08, 0.22)
	var mat_teal := MapKit.mat_arch(Color(0.08, 0.46, 0.58), Color(0.12, 0.28, 0.48, 1.0), 0.024, 0.10, 0.18)
	var mat_gold := MapKit.mat_metal(Color(0.94, 0.74, 0.20), 0.022)
	var mat_wood := MapKit.mat_wood(Color(0.68, 0.44, 0.24), Color(0.38, 0.22, 0.10), 0.022)
	MapKit.with_surface(mat_marble, MapKit.Surface.MARBLE, 0.3, 2.0)
	MapKit.with_surface(mat_cream, MapKit.Surface.SANDSTONE, 0.4)
	var mat_edge := MapKit.mat_soft(Color(0.08, 0.74, 0.80), shadow, 0.20)
	var mat_inlay := MapKit.mat_soft(Color(0.18, 0.76, 0.80), shadow, 0.16)
	var mat_gold_soft := MapKit.mat_soft(Color(0.94, 0.74, 0.22), shadow, 0.18)
	var mat_belly := MapKit.mat_arch(Color(0.66, 0.74, 0.84), shadow, 0.022, 0.14, 0.10)
	MapKit.with_surface(mat_belly, MapKit.Surface.ROCK, 0.14, 0.0, 1.6)
	var mat_banner_a := MapKit.mat_banner(Color(0.10, 0.74, 0.82), Color(0.98, 0.80, 0.22), shadow, 3.6, 0.26)
	var mat_banner_b := MapKit.mat_banner(Color(0.92, 0.40, 0.28), Color(0.98, 0.84, 0.34), shadow, 3.2, 0.24)

	MapKit.begin_batch()
	_build_island_floor(mat_marble, mat_cream, mat_edge, mat_inlay, mat_gold_soft, mat_belly)
	_build_center_cover(mat_cream, mat_turq, mat_gold)
	_build_upper_decks_and_ramps(mat_marble, mat_cream, mat_turq, mat_teal, mat_edge, mat_gold)
	_build_wall_jump_corridors(mat_marble, mat_turq, mat_teal, mat_gold, mat_banner_a, mat_banner_b)
	_build_giant_wind_wheel(mat_marble, mat_turq, mat_gold, mat_wood, mat_banner_a)
	MapKit.end_batch(self)
	_build_columns_and_banners(mat_marble, mat_gold, mat_banner_a, mat_banner_b)
	_build_clouds_and_islets(shadow, mat_belly, mat_turq)
	_setup_spawns()


func _build_island_floor(
	mat_marble: Material,
	mat_cream: Material,
	mat_edge: Material,
	mat_inlay: Material,
	mat_gold_soft: Material,
	mat_belly: Material
) -> void:
	# Main central floating slab (54 x 54 m) + 4 protruding wings -> 70 x 70 m cruciform sky temple.
	MapKit.solid_box(self, Vector3(0.0, -0.8, 0.0), Vector3(54.0, 1.6, 54.0), mat_marble, 0.12)
	MapKit.solid_box(self, Vector3(-31.0, -0.8, 0.0), Vector3(8.0, 1.6, 36.0), mat_cream, 0.12)
	MapKit.solid_box(self, Vector3(31.0, -0.8, 0.0), Vector3(8.0, 1.6, 36.0), mat_cream, 0.12)
	MapKit.solid_box(self, Vector3(0.0, -0.8, -31.0), Vector3(32.0, 1.6, 8.0), mat_cream, 0.12)
	MapKit.solid_box(self, Vector3(0.0, -0.8, 31.0), Vector3(32.0, 1.6, 8.0), mat_cream, 0.12)

	# Tapered underside island tiers (no collision) so the floating temple looks chunky from below.
	MapKit.decor_box(self, Vector3(0.0, -2.8, 0.0), Vector3(46.0, 2.4, 46.0), mat_belly, 0.25)
	MapKit.decor_box(self, Vector3(0.0, -5.0, 0.0), Vector3(32.0, 2.6, 32.0), mat_belly, 0.35)
	MapKit.decor_box(self, Vector3(0.0, -7.2, 0.0), Vector3(16.0, 2.6, 16.0), mat_belly, 0.40)

	# Bright turquoise coping strips along every open cliff edge for instant edge readability.
	var edge_h := 0.05
	var edge_y := 0.025
	for s: float in [-1.0, 1.0]:
		# North & South wing front edges and side returns.
		MapKit.decor_box(self, Vector3(0.0, edge_y, s * 34.55), Vector3(32.0, edge_h, 0.9), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		MapKit.decor_box(self, Vector3(s * 15.55, edge_y, -31.0), Vector3(0.9, edge_h, 8.0), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		MapKit.decor_box(self, Vector3(s * 15.55, edge_y, 31.0), Vector3(0.9, edge_h, 8.0), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# West & East wing outer edges and north/south returns.
		MapKit.decor_box(self, Vector3(s * 34.55, edge_y, 0.0), Vector3(0.9, edge_h, 36.0), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		MapKit.decor_box(self, Vector3(-31.0, edge_y, s * 17.55), Vector3(8.0, edge_h, 0.9), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		MapKit.decor_box(self, Vector3(31.0, edge_y, s * 17.55), Vector3(8.0, edge_h, 0.9), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# Corner cutout open edges on the 54 x 54 core.
		for t: float in [-1.0, 1.0]:
			MapKit.decor_box(self, Vector3(s * 21.5, edge_y, t * 26.55), Vector3(11.0, edge_h, 0.9), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			MapKit.decor_box(self, Vector3(s * 26.55, edge_y, t * 22.5), Vector3(0.9, edge_h, 9.0), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Decorative wind-compass inlay in the open central brawling court (flush, no collision).
	MapKit.decor_box(self, Vector3(0.0, 0.015, 0.0), Vector3(14.0, 0.03, 14.0), mat_inlay, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.025, 0.0), Vector3(10.5, 0.03, 10.5), mat_marble, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.035, 0.0), Vector3(4.6, 0.03, 4.6), mat_gold_soft, 0.01, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.035, 0.0), Vector3(4.6, 0.03, 4.6), mat_gold_soft, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Cardinal sightline runner bands.
	MapKit.decor_box(self, Vector3(0.0, 0.018, 0.0), Vector3(2.4, 0.03, 40.0), mat_inlay, 0.01, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.018, 0.0), Vector3(40.0, 0.03, 2.4), mat_inlay, 0.01, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_center_cover(mat_cream: Material, mat_turq: Material, mat_gold: Material) -> void:
	# 4 corner sanctuary shrines framing the open centre.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var px := sx * 10.5
			var pz := sz * 10.5
			MapKit.solid_box(self, Vector3(px, 1.05, pz), Vector3(2.8, 2.1, 2.8), mat_cream, 0.10)
			MapKit.decor_box(self, Vector3(px, 2.22, pz), Vector3(3.1, 0.26, 3.1), mat_turq, 0.06)
			MapKit.decor_box(self, Vector3(px, 2.45, pz), Vector3(1.6, 0.24, 1.6), mat_gold, 0.05)

	# 4 low flanking barriers along the cardinal approaches.
	for s: float in [-1.0, 1.0]:
		MapKit.solid_box(self, Vector3(s * 14.8, 0.9, 0.0), Vector3(1.4, 1.8, 5.2), mat_turq, 0.08)
		MapKit.decor_box(self, Vector3(s * 14.8, 1.88, 0.0), Vector3(1.6, 0.2, 5.4), mat_gold, 0.04)
		MapKit.solid_box(self, Vector3(0.0, 0.9, s * 14.2), Vector3(5.2, 1.8, 1.4), mat_turq, 0.08)
		MapKit.decor_box(self, Vector3(0.0, 1.88, s * 14.2), Vector3(5.4, 0.2, 1.6), mat_gold, 0.04)


func _build_upper_decks_and_ramps(
	mat_marble: Material,
	mat_cream: Material,
	mat_turq: Material,
	mat_teal: Material,
	mat_edge: Material,
	mat_gold: Material
) -> void:
	# East and West elevated sanctuary terraces at y = 4.0 m.
	for sx: float in [-1.0, 1.0]:
		var deck_x := sx * 27.5
		MapKit.solid_box(self, Vector3(deck_x, UPPER_FLOOR - 0.4, 0.0), Vector3(12.0, 0.8, 30.0), mat_marble, 0.10)
		# Readable turquoise border along the outer drop-off and inner drop-off edges.
		MapKit.decor_box(self, Vector3(sx * 33.05, UPPER_FLOOR + 0.025, 0.0), Vector3(0.9, 0.05, 30.0), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		MapKit.decor_box(self, Vector3(sx * 21.95, UPPER_FLOOR + 0.025, 0.0), Vector3(0.9, 0.05, 30.0), mat_edge, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# Mid cover block on the upper terrace.
		MapKit.solid_box(self, Vector3(sx * 26.2, UPPER_FLOOR + 0.85, 0.0), Vector3(1.6, 1.7, 5.0), mat_cream, 0.08)
		MapKit.decor_box(self, Vector3(sx * 26.2, UPPER_FLOOR + 1.8, 0.0), Vector3(1.8, 0.22, 5.2), mat_turq, 0.05)

		# Two 20.8-degree wide ramps (north and south) connecting ground to each upper deck.
		var ramp_x := sx * 24.2
		MapKit.solid_ramp(self, Vector3(ramp_x, 0.0, -25.5), Vector3(ramp_x, UPPER_FLOOR, -15.0), 4.8, mat_cream, mat_marble)
		MapKit.solid_ramp(self, Vector3(ramp_x, 0.0, 25.5), Vector3(ramp_x, UPPER_FLOOR, 15.0), 4.8, mat_cream, mat_marble)

		# Decorative side temple gate + small spinning wind ring overlooking the open sky.
		var arch_x := sx * 33.2
		MapKit.decor_box(self, Vector3(arch_x, UPPER_FLOOR + 6.4, 0.0), Vector3(2.0, 1.0, 12.6), mat_turq, 0.08)
		MapKit.decor_box(self, Vector3(arch_x, UPPER_FLOOR + 7.2, 0.0), Vector3(2.6, 0.5, 13.8), mat_gold, 0.06)
		var mini_wheel := _make_wind_wheel_assembly(3.6, 6, mat_gold, mat_turq, mat_cream)
		mini_wheel.position = Vector3(sx * 34.4, UPPER_FLOOR + 9.2, 0.0)
		mini_wheel.rotation.y = PI * 0.5
		add_child(mini_wheel)
		_side_wheels.append(mini_wheel)


func _build_wall_jump_corridors(
	mat_marble: Material,
	mat_turq: Material,
	mat_teal: Material,
	mat_gold: Material,
	_mat_banner_a: Material,
	_mat_banner_b: Material
) -> void:
	# North & South parallel wall-jump corridors with exact 3.5 m clear inner gap (24.5 - 21.0 = 3.5).
	for sz: float in [-1.0, 1.0]:
		var z_inner := sz * 20.5
		var z_outer := sz * 25.0
		MapKit.solid_box(self, Vector3(0.0, 4.25, z_inner), Vector3(14.0, 8.5, 1.0), mat_marble, 0.08)
		MapKit.solid_box(self, Vector3(0.0, 4.25, z_outer), Vector3(14.0, 8.5, 1.0), mat_marble, 0.08)
		# Turquoise accent ribs & gold caps so the wall-jump chute reads loudly from afar.
		MapKit.decor_box(self, Vector3(0.0, 8.72, z_inner), Vector3(14.6, 0.45, 1.45), mat_turq, 0.06)
		MapKit.decor_box(self, Vector3(0.0, 8.72, z_outer), Vector3(14.6, 0.45, 1.45), mat_turq, 0.06)
		MapKit.decor_box(self, Vector3(0.0, 4.4, z_inner), Vector3(14.2, 0.55, 1.18), mat_teal, 0.04)
		MapKit.decor_box(self, Vector3(0.0, 4.4, z_outer), Vector3(14.2, 0.55, 1.18), mat_teal, 0.04)
		for ex: float in [-6.8, 6.8]:
			MapKit.decor_box(self, Vector3(ex, 9.25, z_inner), Vector3(1.1, 0.7, 1.1), mat_gold, 0.06)
			MapKit.decor_box(self, Vector3(ex, 9.25, z_outer), Vector3(1.1, 0.7, 1.1), mat_gold, 0.06)

		# Flanking High Wind Perches (y = 6.8 m) at both ends of each wall-jump corridor.
		for sx: float in [-1.0, 1.0]:
			var px := sx * 10.6
			var pz := sz * 22.75
			MapKit.solid_box(self, Vector3(px, PERCH_FLOOR - 0.35, pz), Vector3(7.2, 0.7, 6.4), mat_turq, 0.08)
			MapKit.decor_box(self, Vector3(px, PERCH_FLOOR + 0.02, pz), Vector3(6.4, 0.04, 5.6), mat_marble, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			# Single sturdy support pillar under the outer corner (ample 6.1 m open clearance below).
			MapKit.solid_box(self, Vector3(sx * 13.0, (PERCH_FLOOR - 0.7) * 0.5, pz), Vector3(1.3, PERCH_FLOOR - 0.7, 1.3), mat_marble, 0.06)


func _build_giant_wind_wheel(
	mat_marble: Material,
	mat_turq: Material,
	mat_gold: Material,
	mat_wood: Material,
	mat_banner: Material
) -> void:
	# Twin monumental sky pylons beyond the North edge supporting the Giant Wind Wheel.
	var z_pylon := -38.5
	for sx: float in [-1.0, 1.0]:
		var px := sx * 11.5
		MapKit.decor_box(self, Vector3(px, 6.0, z_pylon), Vector3(4.2, 24.0, 4.2), mat_marble, 0.16)
		MapKit.decor_box(self, Vector3(px, 18.8, z_pylon), Vector3(5.6, 1.6, 5.6), mat_turq, 0.12)
		MapKit.decor_box(self, Vector3(px, 20.6, z_pylon), Vector3(3.8, 2.2, 3.8), mat_marble, 0.10)
		MapKit.decor_box(self, Vector3(px, 22.4, z_pylon), Vector3(4.8, 0.9, 4.8), mat_gold, 0.08)
		MapKit.decor_box(self, Vector3(px, 24.2, z_pylon), Vector3(1.2, 3.0, 1.2), mat_gold, 0.06)

	# Cross-beam axle bridge linking the two pylons at y = 18.5 m.
	MapKit.decor_box(self, Vector3(0.0, 18.5, z_pylon), Vector3(23.0, 2.0, 2.2), mat_wood, 0.10)
	MapKit.decor_box(self, Vector3(0.0, 18.5, z_pylon + 1.4), Vector3(3.8, 3.8, 3.4), mat_gold, 0.14)

	# Rotating Giant Wind Wheel (diameter 27 m, unmistakable landmark from everywhere).
	_wind_wheel = _make_wind_wheel_assembly(13.5, 8, mat_gold, mat_turq, mat_marble)
	_wind_wheel.position = Vector3(0.0, 18.5, z_pylon + 2.6)
	add_child(_wind_wheel)

	# Two giant ceremonial banners hanging from the pylons.
	var b_mesh := MapKit.banner_mesh(2.6, 9.5, 0.25)
	for sx: float in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = b_mesh
		mi.material_override = mat_banner
		mi.position = Vector3(sx * 11.5, 16.5, z_pylon + 2.3)
		mi.scale = Vector3(1.0, 9.5, 1.0)
		add_child(mi)


func _make_wind_wheel_assembly(
	radius: float,
	blade_count: int,
	mat_gold: Material,
	mat_turq: Material,
	mat_sail: Material
) -> Node3D:
	var hub := Node3D.new()

	# Central carved hub disc.
	var hub_r := radius * 0.19
	var hub_mesh := ToonMesh.lathe(PackedVector2Array([
		Vector2(hub_r * 0.8, -0.7),
		Vector2(hub_r, -0.45),
		Vector2(hub_r, 0.45),
		Vector2(hub_r * 0.8, 0.7),
	]), 16)
	var hub_mi := MeshInstance3D.new()
	hub_mi.mesh = hub_mesh
	hub_mi.material_override = mat_gold
	hub_mi.rotation.x = PI * 0.5
	hub.add_child(hub_mi)

	# Outer octagonal-smooth wheel rim built from curved_tube ring.
	var ring_segs := 24
	var ring_pts := PackedVector3Array()
	var ring_r := PackedFloat32Array()
	for i in ring_segs + 1:
		var a := TAU * float(i) / float(ring_segs)
		ring_pts.append(Vector3(cos(a) * radius * 0.72, sin(a) * radius * 0.72, 0.0))
		ring_r.append(radius * 0.042)
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ToonMesh.curved_tube(ring_pts, ring_r, 10)
	ring_mi.material_override = mat_gold
	hub.add_child(ring_mi)

	# Radial spokes and wide angled sail vanes.
	var spoke_len := radius * 1.02
	var spoke_thick := maxf(radius * 0.048, 0.22)
	var spoke_mesh := MapKit.beveled_box_mesh(Vector3(spoke_thick, spoke_len, spoke_thick), spoke_thick * 0.2)
	var sail_w := radius * 0.28
	var sail_len := radius * 0.66
	var sail_mesh := MapKit.beveled_box_mesh(Vector3(sail_w, sail_len, maxf(radius * 0.022, 0.12)), 0.05)

	for i in blade_count:
		var angle := TAU * float(i) / float(blade_count)
		var arm := Node3D.new()
		arm.rotation.z = angle
		hub.add_child(arm)

		var sp := MeshInstance3D.new()
		sp.mesh = spoke_mesh
		sp.material_override = mat_gold
		sp.position = Vector3(0.0, spoke_len * 0.5, 0.0)
		arm.add_child(sp)

		var sail := MeshInstance3D.new()
		sail.mesh = sail_mesh
		sail.material_override = mat_turq if (i % 2 == 0) else mat_sail
		sail.position = Vector3(sail_w * 0.56, radius * 0.66, 0.0)
		sail.rotation.y = 0.28
		arm.add_child(sail)

	return hub


func _build_columns_and_banners(
	mat_marble: Material,
	mat_gold: Material,
	mat_banner_a: Material,
	mat_banner_b: Material
) -> void:
	# MultiMesh for structural ground columns under the East & West upper decks (matching box collision!).
	var col_lower_mesh := MapKit.column_mesh(0.62, UPPER_FLOOR - 0.8)
	var col_lower_xforms: Array[Transform3D] = []
	for sx: float in [-1.0, 1.0]:
		for cx: float in [23.0, 32.0]:
			for cz: float in [-12.0, 0.0, 12.0]:
				var pos := Vector3(sx * cx, 0.0, cz)
				col_lower_xforms.append(Transform3D(Basis.IDENTITY, pos))
				MapKit.collider_box(self, Vector3(pos.x, (UPPER_FLOOR - 0.8) * 0.5, pos.z), Vector3(1.3, UPPER_FLOOR - 0.8, 1.3))
	MapKit.add_multimesh(self, col_lower_mesh, mat_marble, col_lower_xforms)

	# MultiMesh for tall upper temple columns along East/West rims and North/South overlooks.
	var col_tall_mesh := MapKit.column_mesh(0.58, 6.2)
	var col_tall_xforms: Array[Transform3D] = []
	var banner_poles: Array[Transform3D] = []
	for sx: float in [-1.0, 1.0]:
		# Upper deck outer colonnade (with matching collision boxes, wide 6 m+ gaps between).
		for cz: float in [-12.0, -5.2, 5.2, 12.0]:
			var pos := Vector3(sx * 32.6, UPPER_FLOOR, cz)
			col_tall_xforms.append(Transform3D(Basis.IDENTITY, pos))
			MapKit.collider_box(self, Vector3(pos.x, UPPER_FLOOR + 3.1, pos.z), Vector3(1.25, 6.2, 1.25))
		# North & South overlook flanking sanctuary columns.
		for sz: float in [-1.0, 1.0]:
			var pos := Vector3(sx * 13.5, 0.0, sz * 32.5)
			col_tall_xforms.append(Transform3D(Basis.IDENTITY, pos))
			MapKit.collider_box(self, Vector3(pos.x, 3.1, pos.z), Vector3(1.25, 6.2, 1.25))
			banner_poles.append(Transform3D(Basis.IDENTITY, Vector3(pos.x, 5.8, pos.z)))
	MapKit.add_multimesh(self, col_tall_mesh, mat_marble, col_tall_xforms)

	# Animated wind banners fluttering across the temple.
	var b_mesh := MapKit.banner_mesh(1.35, 4.4, 0.24)
	var pole_mesh := MapKit.beveled_box_mesh(Vector3(1.7, 0.16, 0.16), 0.04)
	var pole_xforms: Array[Transform3D] = []
	var banner_specs: Array = [
		[Vector3(-4.2, 8.2, -19.8), 0.0, 0],
		[Vector3(4.2, 8.2, -19.8), 0.0, 1],
		[Vector3(-4.2, 8.2, 19.8), PI, 1],
		[Vector3(4.2, 8.2, 19.8), PI, 0],
		[Vector3(-31.8, UPPER_FLOOR + 5.6, -8.5), PI * 0.5, 0],
		[Vector3(-31.8, UPPER_FLOOR + 5.6, 8.5), PI * 0.5, 1],
		[Vector3(31.8, UPPER_FLOOR + 5.6, -8.5), -PI * 0.5, 1],
		[Vector3(31.8, UPPER_FLOOR + 5.6, 8.5), -PI * 0.5, 0],
		[Vector3(-13.5, 5.8, -31.5), 0.0, 0],
		[Vector3(13.5, 5.8, -31.5), 0.0, 1],
		[Vector3(-13.5, 5.8, 31.5), PI, 1],
		[Vector3(13.5, 5.8, 31.5), PI, 0],
	]
	for spec in banner_specs:
		var p: Vector3 = spec[0]
		var yaw: float = spec[1]
		var kind: int = spec[2]
		var b_node := MeshInstance3D.new()
		b_node.mesh = b_mesh
		b_node.material_override = mat_banner_a if kind == 0 else mat_banner_b
		b_node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(1.0, 4.4, 1.0)), p)
		b_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b_node)
		pole_xforms.append(Transform3D(Basis(Vector3.UP, yaw), p))
	MapKit.add_multimesh(self, pole_mesh, mat_gold, pole_xforms, PackedColorArray(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_clouds_and_islets(_shadow: Color, mat_belly: Material, mat_turq: Material) -> void:
	# MultiMesh sea of stylized cartoon clouds drifting beneath the temple.
	var rng := RandomNumberGenerator.new()
	rng.seed = 481516
	var cloud_mat := MapKit.mat_arch(Color(0.94, 0.97, 1.0), Color(0.46, 0.68, 0.92, 1.0), 0.024, 0.14, 0.14)
	var cloud_colors := PackedColorArray()
	_cloud_base.clear()
	_cloud_speeds = PackedFloat32Array()

	for i in 68:
		var angle := TAU * float(i) / 68.0 + rng.randf_range(-0.16, 0.16)
		var ring := 0 if i < 24 else (1 if i < 48 else 2)
		var dist := rng.randf_range(22.0, 44.0) if ring == 0 else (rng.randf_range(46.0, 74.0) if ring == 1 else rng.randf_range(76.0, 118.0))
		var y := rng.randf_range(-13.5, -5.5) if ring == 0 else (rng.randf_range(-10.5, -2.5) if ring == 1 else rng.randf_range(-5.0, 14.0))
		var sx := rng.randf_range(2.2, 5.0)
		var sy := rng.randf_range(1.2, 2.5)
		var sz := rng.randf_range(2.0, 4.2)
		var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		var xform := Transform3D(rot.scaled(Vector3(sx, sy, sz)), Vector3(cos(angle) * dist, y, sin(angle) * dist))
		_cloud_base.append(xform)
		_cloud_speeds.append(rng.randf_range(0.45, 1.35))
		var tint := rng.randf_range(0.90, 1.0)
		cloud_colors.append(Color(tint, minf(tint + 0.03, 1.0), 1.0, 1.0))

	_clouds_mm = MapKit.add_multimesh(
		self, MapKit.cloud_mesh(), cloud_mat, _cloud_base, cloud_colors,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	# Distant floating temple rock islets around the sky horizon (1 MultiMesh, no collision).
	var islet_xforms: Array[Transform3D] = []
	var cap_xforms: Array[Transform3D] = []
	for i in 14:
		var a := TAU * float(i) / 14.0 + 0.22
		if absf(sin(a) + 1.0) < 0.08:
			continue
		var d := rng.randf_range(58.0, 88.0)
		var iy := rng.randf_range(-3.0, 11.0)
		var w := rng.randf_range(4.5, 9.0)
		var h := rng.randf_range(5.0, 11.0)
		var pos := Vector3(cos(a) * d, iy, sin(a) * d)
		var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		islet_xforms.append(Transform3D(rot.scaled(Vector3(w, h, w)), pos))
		cap_xforms.append(Transform3D(rot.scaled(Vector3(w * 1.08, 0.8, w * 1.08)), pos + Vector3(0.0, h * 0.52, 0.0)))
	var unit_box := MapKit.beveled_box_mesh(Vector3.ONE, 0.10)
	MapKit.add_multimesh(self, unit_box, mat_belly, islet_xforms, PackedColorArray(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.add_multimesh(self, unit_box, mat_turq, cap_xforms, PackedColorArray(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Subtle sky-turquoise bounce fill at center (1 non-shadow light, well under limit of 6).
	MapKit.add_omni_light(self, Vector3(0.0, 12.0, 0.0), Color(0.75, 0.96, 1.0), 0.7, 38.0)


func _setup_spawns() -> void:
	spawn_points = [
		Vector3(-28.0, UPPER_FLOOR + 0.1, -6.0),
		Vector3(-28.0, UPPER_FLOOR + 0.1, 6.0),
		Vector3(28.0, UPPER_FLOOR + 0.1, -6.0),
		Vector3(28.0, UPPER_FLOOR + 0.1, 6.0),
		Vector3(-16.0, 0.1, -16.0),
		Vector3(16.0, 0.1, -16.0),
		Vector3(-16.0, 0.1, 16.0),
		Vector3(16.0, 0.1, 16.0),
		Vector3(0.0, 0.1, -30.5),
		Vector3(0.0, 0.1, 30.5),
		Vector3(-18.5, 0.1, 0.0),
		Vector3(18.5, 0.1, 0.0),
	]


func _process(delta: float) -> void:
	_time += delta
	if _wind_wheel != null:
		_wind_wheel.rotation.z -= delta * 0.42
	for w in _side_wheels:
		w.rotation.z += delta * 0.95
	if _clouds_mm != null and _clouds_mm.multimesh != null:
		var mm := _clouds_mm.multimesh
		for i in _cloud_base.size():
			var xform := _cloud_base[i]
			var drift := sin(_time * 0.18 * _cloud_speeds[i] + float(i)) * 3.5
			var bob := cos(_time * 0.35 + float(i) * 0.7) * 0.45
			xform.origin.x += drift
			xform.origin.y += bob
			mm.set_instance_transform(i, xform)
