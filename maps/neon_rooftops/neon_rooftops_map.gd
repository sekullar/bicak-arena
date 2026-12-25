class_name NeonRooftopsMap
extends ArenaMap
## Stylized night rooftops with bright high-visibility neon lighting, jumpable deadly gaps
## between buildings, water towers, HVAC vents, city silhouettes, and a giant rotating neon knife sign.

const UPPER_FLOOR := 4.0
const PERCH_FLOOR := 6.6

var _knife_spinner: Node3D
var _knife_halo: Node3D
var _time := 0.0


func _ready() -> void:
	kill_height = -14.0
	half_size = 38.0
	super._ready()


func _build_lighting() -> void:
	mood = {"sun": 0.9, "ambient": 0.9, "mist": 0.014, "mist_color": Color(0.62, 0.50, 0.90), "cover": 0.42, "clouds": Color(0.55, 0.45, 0.85), "stars": 1.0, "exposure": 1.35, "mirrors": true}
	# Bright moonlight + vivid purple-magenta twilight sky so enemies read clearly at night.
	var env := _add_lighting(
		Color(0.09, 0.08, 0.28),
		Color(0.38, 0.16, 0.52),
		Color(0.84, 0.90, 1.00),
		Vector3(-52.0, -38.0, 0.0),
		1.24,
		1.08
	)
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat != null:
		sky_mat.ground_bottom_color = Color(0.14, 0.06, 0.24)
		sky_mat.sky_curve = 0.24
	env.fog_enabled = true
	env.fog_light_color = Color(0.30, 0.14, 0.44)
	env.fog_light_energy = 0.9
	env.fog_density = 0.0032
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18


func _build() -> void:
	var shadow := Color(0.24, 0.18, 0.46, 1.0)
	var mat_roof := MapKit.mat_arch(Color(0.38, 0.42, 0.56), shadow, 0.028, 0.06, 0.24)
	var mat_roof_alt := MapKit.mat_arch(Color(0.32, 0.36, 0.50), shadow, 0.028, 0.06, 0.24)
	var mat_wall := MapKit.mat_arch(Color(0.26, 0.24, 0.42), shadow, 0.026, 0.08, 0.22)
	MapKit.with_surface(mat_roof, MapKit.Surface.CONCRETE, 0.3, 2.5, 1.0, 1.0)
	MapKit.with_surface(mat_roof_alt, MapKit.Surface.CONCRETE, 0.3, 2.5, 1.0, 1.0)
	MapKit.with_surface(mat_wall, MapKit.Surface.CONCRETE, 0.35)
	var mat_trim := MapKit.mat_arch(Color(0.68, 0.74, 0.88), shadow, 0.022, 0.06, 0.26)
	var mat_steel := MapKit.mat_metal(Color(0.46, 0.54, 0.68), 0.022)
	var mat_dark_steel := MapKit.mat_metal(Color(0.20, 0.22, 0.34), 0.022)
	var mat_wood := MapKit.mat_wood(Color(0.56, 0.34, 0.24), Color(0.28, 0.14, 0.12), 0.022)

	var mat_cyan := MapKit.mat_neon(Color(0.12, 0.96, 1.00), 2.2, 0.016)
	var mat_pink := MapKit.mat_neon(Color(1.00, 0.18, 0.68), 2.3, 0.016)
	var mat_purple := MapKit.mat_neon(Color(0.68, 0.28, 1.00), 2.0, 0.016)
	var mat_gold := MapKit.mat_neon(Color(1.00, 0.80, 0.20), 2.0, 0.016)
	var mat_pad_cyan := MapKit.mat_soft(Color(0.16, 0.88, 0.96), shadow, 0.25)
	var mat_pad_pink := MapKit.mat_soft(Color(0.96, 0.24, 0.68), shadow, 0.25)

	MapKit.begin_batch()
	_build_rooftop_buildings(mat_roof, mat_roof_alt, mat_wall, mat_trim, mat_steel, mat_cyan, mat_pink, mat_purple, mat_gold, mat_pad_cyan, mat_pad_pink)
	_build_penthouses_and_ramps(mat_roof, mat_roof_alt, mat_trim, mat_steel, mat_dark_steel, mat_cyan, mat_pink, mat_purple)
	_build_wall_jump_billboards(mat_wall, mat_dark_steel, mat_steel, mat_cyan, mat_pink, mat_purple, mat_gold)
	_build_water_towers_and_vents(mat_wood, mat_steel, mat_dark_steel, mat_trim, mat_cyan, mat_pink)
	MapKit.end_batch(self)
	_build_neon_knife_landmark(mat_dark_steel, mat_steel, mat_cyan, mat_pink, mat_purple, mat_gold)
	_build_city_skyline(shadow)
	_build_neon_fill_lights()
	_setup_spawns()


func _build_rooftop_buildings(
	mat_roof: Material,
	mat_roof_alt: Material,
	mat_wall: Material,
	mat_trim: Material,
	mat_steel: Material,
	mat_cyan: Material,
	mat_pink: Material,
	mat_purple: Material,
	mat_gold: Material,
	mat_pad_cyan: Material,
	mat_pad_pink: Material
) -> void:
	# 1. Central Plaza Roof (32 x 32 m, y = 0.0).
	_building_block(Vector3(0.0, 0.0, 0.0), Vector2(32.0, 32.0), mat_roof, mat_wall, mat_cyan)

	# Painted helipad / brawl arena markings on Central Roof (flush, no collision).
	MapKit.decor_box(self, Vector3(0.0, 0.016, 0.0), Vector3(13.0, 0.03, 13.0), mat_pad_cyan, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.024, 0.0), Vector3(10.6, 0.03, 10.6), mat_roof, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.030, 0.0), Vector3(1.5, 0.03, 11.0), mat_pad_pink, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(0.0, 0.030, 0.0), Vector3(11.0, 0.03, 1.5), mat_pad_pink, 0.01, Basis(Vector3.UP, PI * 0.25), Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# 2. West & East Side Rooftops (16 x 34 m each, exact 3.8 m jumpable deadly gap from center!).
	_building_block(Vector3(-27.8, 0.0, 0.0), Vector2(16.0, 34.0), mat_roof_alt, mat_wall, mat_pink)
	_building_block(Vector3(27.8, 0.0, 0.0), Vector2(16.0, 34.0), mat_roof_alt, mat_wall, mat_cyan)

	# 3. South Billboard Roof (32 x 14 m, exact 3.8 m jumpable deadly gap from center!).
	_building_block(Vector3(0.0, 0.0, 26.8), Vector2(32.0, 14.0), mat_roof_alt, mat_wall, mat_purple)

	# Sturdy steel sky-bridges across the 3.8 m gaps (so both safe routes and leap shortcuts exist).
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-11.5, 11.5]:
			MapKit.solid_box(self, Vector3(sx * 17.9, -0.25, sz), Vector3(4.2, 0.5, 4.4), mat_steel, 0.05)
			MapKit.decor_box(self, Vector3(sx * 17.9, 0.04, sz - 2.05), Vector3(4.0, 0.08, 0.22), mat_gold, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			MapKit.decor_box(self, Vector3(sx * 17.9, 0.04, sz + 2.05), Vector3(4.0, 0.08, 0.22), mat_gold, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# South central sky-bridge.
	MapKit.solid_box(self, Vector3(0.0, -0.25, 17.9), Vector3(5.2, 0.5, 4.2), mat_steel, 0.05)
	MapKit.decor_box(self, Vector3(-2.45, 0.04, 17.9), Vector3(0.22, 0.08, 4.0), mat_gold, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(2.45, 0.04, 17.9), Vector3(0.22, 0.08, 4.0), mat_gold, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Central rooftop HVAC cover blocks (clean jumpable cover around mid without blocking ramps).
	for sx: float in [-1.0, 1.0]:
		MapKit.solid_box(self, Vector3(sx * 7.2, 0.9, 0.0), Vector3(2.2, 1.8, 4.6), mat_trim, 0.08)
		MapKit.decor_box(self, Vector3(sx * 7.2, 1.88, 0.0), Vector3(1.8, 0.16, 4.0), mat_steel, 0.04)
		MapKit.decor_box(self, Vector3(sx * 7.2, 1.45, 0.0), Vector3(2.34, 0.18, 4.7), mat_cyan if sx > 0.0 else mat_pink, 0.03)
	for sz: float in [-1.0, 1.0]:
		MapKit.solid_box(self, Vector3(0.0, 0.85, sz * 8.2), Vector3(4.8, 1.7, 2.0), mat_trim, 0.08)
		MapKit.decor_box(self, Vector3(0.0, 1.78, sz * 8.2), Vector3(4.2, 0.16, 1.6), mat_steel, 0.04)
		MapKit.decor_box(self, Vector3(0.0, 1.38, sz * 8.2), Vector3(4.9, 0.18, 2.14), mat_purple, 0.03)


func _building_block(
	top_center: Vector3,
	footprint: Vector2,
	mat_roof: Material,
	mat_wall: Material,
	mat_edge_neon: Material
) -> void:
	# Solid playable roof slab (1.4 m thick, top flush at top_center.y).
	MapKit.solid_box(
		self,
		top_center + Vector3(0.0, -0.7, 0.0),
		Vector3(footprint.x, 1.4, footprint.y),
		mat_roof,
		0.08
	)
	# Deep non-colliding skyscraper shaft extending down into the neon chasm below.
	MapKit.decor_box(
		self,
		top_center + Vector3(0.0, -19.4, 0.0),
		Vector3(footprint.x - 0.5, 36.0, footprint.y - 0.5),
		mat_wall,
		0.14
	)
	# Bright glowing neon roof-edge safety coping on all 4 edges for instant drop-off readability!
	var hx := footprint.x * 0.5 - 0.24
	var hz := footprint.y * 0.5 - 0.24
	var ey := top_center.y + 0.035
	MapKit.decor_box(self, Vector3(top_center.x, ey, top_center.z - hz), Vector3(footprint.x, 0.07, 0.42), mat_edge_neon, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(top_center.x, ey, top_center.z + hz), Vector3(footprint.x, 0.07, 0.42), mat_edge_neon, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(top_center.x - hx, ey, top_center.z), Vector3(0.42, 0.07, footprint.y), mat_edge_neon, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	MapKit.decor_box(self, Vector3(top_center.x + hx, ey, top_center.z), Vector3(0.42, 0.07, footprint.y), mat_edge_neon, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_penthouses_and_ramps(
	mat_roof: Material,
	mat_roof_alt: Material,
	mat_trim: Material,
	mat_steel: Material,
	mat_dark_steel: Material,
	mat_cyan: Material,
	mat_pink: Material,
	mat_purple: Material
) -> void:
	# 4. North Landmark Penthouse Roof (y = 4.0 m, 32 x 14.2 m, 3.8 m jumpable gap from Center!).
	_building_block(Vector3(0.0, UPPER_FLOOR, -26.9), Vector2(32.0, 14.2), mat_roof, mat_dark_steel, mat_pink)
	# Two wide 20.8-degree steel ramps linking Central Roof up to North Penthouse across the chasm.
	for sx: float in [-1.0, 1.0]:
		var rx := sx * 10.2
		MapKit.solid_ramp(self, Vector3(rx, 0.0, -9.3), Vector3(rx, UPPER_FLOOR, -19.8), 4.6, mat_steel, null)
		# Low steel support pier tucked cleanly underneath the high end on Central Roof (zero poke-through!).
		MapKit.solid_box(self, Vector3(rx, 0.65, -15.1), Vector3(4.2, 1.3, 1.6), mat_dark_steel, 0.06)
		# Penthouse cover block with neon trim (solid collision matching visual).
		MapKit.solid_box(self, Vector3(rx, UPPER_FLOOR + 0.9, -23.0), Vector3(3.4, 1.8, 1.4), mat_trim, 0.07)
		MapKit.decor_box(self, Vector3(rx, UPPER_FLOOR + 1.45, -23.0), Vector3(3.55, 0.18, 1.54), mat_cyan, 0.03, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# West & East Elevated Penthouses (y = 4.0 m) atop the north ends of the West & East buildings.
	for sx: float in [-1.0, 1.0]:
		# Penthouse roof (width 13.4 m, depth 10.5 m) solid block resting cleanly on the main roof.
		var px := sx * 28.6
		var pz := -10.5
		MapKit.solid_box(self, Vector3(px, UPPER_FLOOR * 0.5, pz), Vector3(13.4, UPPER_FLOOR, 10.5), mat_roof_alt, 0.10)
		# Bright neon roof edge coping around penthouse top.
		var neon := mat_cyan if sx < 0.0 else mat_pink
		MapKit.decor_box(self, Vector3(px, UPPER_FLOOR + 0.035, pz + 5.02), Vector3(13.4, 0.07, 0.36), neon, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		MapKit.decor_box(self, Vector3(px, UPPER_FLOOR + 0.035, pz - 5.02), Vector3(13.4, 0.07, 0.36), neon, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		MapKit.decor_box(self, Vector3(sx * 22.12, UPPER_FLOOR + 0.035, pz), Vector3(0.36, 0.07, 10.5), neon, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

		# Outer 21.8-degree ramp (run = 10.0 m, rise = 4.0 m) rising cleanly up to the penthouse.
		var ramp_x := sx * 32.4
		MapKit.solid_ramp(self, Vector3(ramp_x, 0.0, 4.75), Vector3(ramp_x, UPPER_FLOOR, -5.25), 4.5, mat_steel, mat_dark_steel)

		# Elevated sky-bridge linking West/East Penthouse to the North Penthouse (optional jump or sprint-loop).
		# Gap between West/East roof (x = +/-19.8) and North Penthouse (x = +/-16.0) is 3.8 m diagonal!
		# Adding an upper neon catwalk bridge from (+/-22.0, 4.0, -14.5) to (+/-16.0, 4.0, -21.5)?
		# Even cleaner: a crisp straight elevated bridge from (+/-22.0, 4.0, -15.5) -> (+/-16.0, 4.0, -20.5) via corner ledge!
		MapKit.solid_box(self, Vector3(sx * 19.0, UPPER_FLOOR - 0.25, -20.8), Vector3(6.4, 0.5, 4.2), mat_steel, 0.05)
		MapKit.solid_box(self, Vector3(sx * 22.0, UPPER_FLOOR - 0.25, -18.2), Vector3(4.2, 0.5, 6.2), mat_steel, 0.05)
		MapKit.decor_box(self, Vector3(sx * 19.0, UPPER_FLOOR + 0.04, -22.75), Vector3(6.2, 0.08, 0.22), mat_purple, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_wall_jump_billboards(
	mat_wall: Material,
	mat_dark_steel: Material,
	mat_steel: Material,
	mat_cyan: Material,
	mat_pink: Material,
	mat_purple: Material,
	mat_gold: Material
) -> void:
	# West & East parallel billboard wall-jump alleys (exact 3.5 m clear inner gap: 25.2 - 21.7 = 3.5 m!).
	for sx: float in [-1.0, 1.0]:
		var x_in := sx * 21.2
		var x_out := sx * 25.7
		var neon_a := mat_pink if sx < 0.0 else mat_cyan
		var neon_b := mat_cyan if sx < 0.0 else mat_pink
		MapKit.solid_box(self, Vector3(x_in, 4.2, 7.0), Vector3(1.0, 8.4, 12.0), mat_wall, 0.07)
		MapKit.solid_box(self, Vector3(x_out, 4.2, 7.0), Vector3(1.0, 8.4, 12.0), mat_wall, 0.07)
		# Bold neon billboard frames on the tall parallel walls!
		MapKit.decor_box(self, Vector3(x_in, 6.4, 7.0), Vector3(1.22, 2.8, 10.6), neon_a, 0.04)
		MapKit.decor_box(self, Vector3(x_in, 6.4, 7.0), Vector3(1.28, 2.0, 9.6), mat_dark_steel, 0.03)
		MapKit.decor_box(self, Vector3(x_in, 6.4, 7.0), Vector3(1.34, 0.55, 7.6), neon_b, 0.03)
		MapKit.decor_box(self, Vector3(x_out, 6.4, 7.0), Vector3(1.22, 2.8, 10.6), neon_b, 0.04)
		MapKit.decor_box(self, Vector3(x_out, 6.4, 7.0), Vector3(1.28, 2.0, 9.6), mat_dark_steel, 0.03)
		MapKit.decor_box(self, Vector3(x_out, 6.4, 7.0), Vector3(1.34, 0.55, 7.6), mat_gold, 0.03)

		# High Neon Catwalk Perch at the north end of each billboard alley (y = 6.6 m) overlooking the Penthouse!
		MapKit.solid_box(self, Vector3(sx * 23.45, PERCH_FLOOR - 0.3, -1.2), Vector3(5.6, 0.6, 5.2), mat_steel, 0.06)
		MapKit.decor_box(self, Vector3(sx * 23.45, PERCH_FLOOR + 0.03, -3.65), Vector3(5.6, 0.06, 0.25), mat_gold, 0.02, Basis.IDENTITY, Basis.IDENTITY, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# South Roof parallel neon wall-jump alley (exact 3.5 m clear inner gap: 27.0 - 23.5 = 3.5 m!).
	MapKit.solid_box(self, Vector3(0.0, 4.2, 23.0), Vector3(14.0, 8.4, 1.0), mat_wall, 0.07)
	MapKit.solid_box(self, Vector3(0.0, 4.2, 27.5), Vector3(14.0, 8.4, 1.0), mat_wall, 0.07)
	MapKit.decor_box(self, Vector3(0.0, 6.5, 23.0), Vector3(12.2, 2.6, 1.24), mat_purple, 0.04)
	MapKit.decor_box(self, Vector3(0.0, 6.5, 23.0), Vector3(11.0, 1.8, 1.30), mat_dark_steel, 0.03)
	MapKit.decor_box(self, Vector3(0.0, 6.5, 23.0), Vector3(8.5, 0.55, 1.36), mat_cyan, 0.03)
	MapKit.decor_box(self, Vector3(0.0, 6.5, 27.5), Vector3(12.2, 2.6, 1.24), mat_pink, 0.04)
	MapKit.decor_box(self, Vector3(0.0, 6.5, 27.5), Vector3(11.0, 1.8, 1.30), mat_dark_steel, 0.03)
	MapKit.decor_box(self, Vector3(0.0, 6.5, 27.5), Vector3(8.5, 0.55, 1.36), mat_gold, 0.03)


func _build_water_towers_and_vents(
	mat_wood: Material,
	mat_steel: Material,
	mat_dark_steel: Material,
	mat_trim: Material,
	mat_cyan: Material,
	mat_pink: Material
) -> void:
	# Iconic wooden rooftop Water Towers on the West & East Penthouses (solid box matching leg footprint!).
	var tank_mesh := ToonSculpt.sculpted_lathe([
		[2.1, 2.1, 0.0, 0.0, 0.85],
		[2.25, 2.25, 0.4, 0.0, 0.96],
		[2.25, 2.25, 3.8, 0.0, 1.04],
		[2.15, 2.15, 4.1, 0.0, 0.96],
	], 14)
	var roof_cone := ToonSculpt.sculpted_lathe([
		[2.55, 2.55, 0.0, 0.0, 0.92],
		[1.45, 1.45, 1.15, 0.0, 1.02],
		[0.18, 0.18, 2.25, 0.0, 1.10],
	], 14)
	var band_mesh := ToonSculpt.sculpted_lathe([
		[2.32, 2.32, 0.0, 0.0, 1.0],
		[2.32, 2.32, 0.24, 0.0, 1.0],
	], 14)

	for sx: float in [-1.0, 1.0]:
		var base := Vector3(sx * 32.0, UPPER_FLOOR, -12.6)
		# Clean solid collider matching the water tower tower-legs + tank footprint.
		MapKit.collider_box(self, base + Vector3(0.0, 4.4, 0.0), Vector3(3.8, 8.8, 3.8))
		# 4 steel legs + cross deck.
		for lx: float in [-1.45, 1.45]:
			for lz: float in [-1.45, 1.45]:
				MapKit.decor_box(self, base + Vector3(lx, 2.0, lz), Vector3(0.42, 4.0, 0.42), mat_dark_steel, 0.04)
		MapKit.decor_box(self, base + Vector3(0.0, 3.9, 0.0), Vector3(4.2, 0.36, 4.2), mat_steel, 0.05)

		var tank := MeshInstance3D.new()
		tank.mesh = tank_mesh
		tank.material_override = mat_wood
		tank.position = base + Vector3(0.0, 4.0, 0.0)
		add_child(tank)

		var cap := MeshInstance3D.new()
		cap.mesh = roof_cone
		cap.material_override = mat_steel
		cap.position = base + Vector3(0.0, 8.05, 0.0)
		add_child(cap)

		for by: float in [5.0, 6.2, 7.3]:
			var band := MeshInstance3D.new()
			band.mesh = band_mesh
			band.material_override = mat_dark_steel
			band.position = base + Vector3(0.0, by, 0.0)
			add_child(band)

		# Glowing neon beacon ring atop each water tower!
		MapKit.decor_box(self, base + Vector3(0.0, 10.4, 0.0), Vector3(0.65, 0.65, 0.65), mat_cyan if sx < 0.0 else mat_pink, 0.08)

	# MultiMesh rooftop ventilation ducts & AC fan hoods around the outer ledges (decoration only).
	var vent_mesh := MapKit.beveled_box_mesh(Vector3(1.6, 1.2, 1.4), 0.08)
	var vent_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-14.0, 0.6, -14.0)),
		Transform3D(Basis.IDENTITY, Vector3(14.0, 0.6, -14.0)),
		Transform3D(Basis.IDENTITY, Vector3(-14.2, 0.6, 14.2)),
		Transform3D(Basis.IDENTITY, Vector3(14.2, 0.6, 14.2)),
		Transform3D(Basis.IDENTITY, Vector3(-34.0, 0.6, 14.8)),
		Transform3D(Basis.IDENTITY, Vector3(34.0, 0.6, 14.8)),
		Transform3D(Basis.IDENTITY, Vector3(-14.2, UPPER_FLOOR + 0.6, -32.2)),
		Transform3D(Basis.IDENTITY, Vector3(14.2, UPPER_FLOOR + 0.6, -32.2)),
		Transform3D(Basis.IDENTITY, Vector3(-14.2, 0.6, 32.0)),
		Transform3D(Basis.IDENTITY, Vector3(14.2, 0.6, 32.0)),
	]
	MapKit.add_multimesh(self, vent_mesh, mat_trim, vent_xforms)
	# Matching box collision for those rooftop vents so players can jump on them cleanly.
	for xf in vent_xforms:
		MapKit.collider_box(self, xf.origin, Vector3(1.6, 1.2, 1.4))


func _build_neon_knife_landmark(
	mat_dark_steel: Material,
	mat_steel: Material,
	mat_cyan: Material,
	mat_pink: Material,
	mat_purple: Material,
	mat_gold: Material
) -> void:
	# Towering steel truss gantry at the back of the North Penthouse (z = -32.4).
	var base := Vector3(0.0, UPPER_FLOOR, -32.4)
	for sx: float in [-1.0, 1.0]:
		MapKit.solid_box(self, base + Vector3(sx * 4.5, 4.0, 0.0), Vector3(1.4, 8.0, 1.4), mat_dark_steel, 0.06)
		MapKit.decor_box(self, base + Vector3(sx * 4.5, 10.0, 0.0), Vector3(1.1, 4.5, 1.1), mat_steel, 0.05)
	MapKit.decor_box(self, base + Vector3(0.0, 7.6, 0.0), Vector3(10.6, 1.0, 1.6), mat_dark_steel, 0.06)
	MapKit.decor_box(self, base + Vector3(0.0, 8.3, 0.0), Vector3(10.8, 0.3, 1.75), mat_purple, 0.04)

	# Outer glowing neon halo ring framing the giant rotating knife sign!
	_knife_halo = Node3D.new()
	_knife_halo.position = base + Vector3(0.0, 15.8, 0.0)
	add_child(_knife_halo)

	var ring_pts := PackedVector3Array()
	var ring_r := PackedFloat32Array()
	for i in 25:
		var a := TAU * float(i) / 24.0
		ring_pts.append(Vector3(cos(a) * 8.2, sin(a) * 8.2, 0.0))
		ring_r.append(0.36)
	var halo_a := MeshInstance3D.new()
	halo_a.mesh = ToonMesh.curved_tube(ring_pts, ring_r, 10)
	halo_a.material_override = mat_pink
	_knife_halo.add_child(halo_a)

	var ring2_pts := PackedVector3Array()
	var ring2_r := PackedFloat32Array()
	for i in 25:
		var a := TAU * float(i) / 24.0
		ring2_pts.append(Vector3(cos(a) * 7.2, sin(a) * 7.2, 0.0))
		ring2_r.append(0.24)
	var halo_b := MeshInstance3D.new()
	halo_b.mesh = ToonMesh.curved_tube(ring2_pts, ring2_r, 10)
	halo_b.material_override = mat_cyan
	_knife_halo.add_child(halo_b)

	# === BIG ROTATING NEON KNIFE SIGN (spins smoothly around Y!) ===
	_knife_spinner = Node3D.new()
	_knife_spinner.position = base + Vector3(0.0, 15.8, 0.0)
	add_child(_knife_spinner)

	var knife_tilt := Node3D.new()
	knife_tilt.rotation_degrees = Vector3(0.0, 0.0, -24.0)
	_knife_spinner.add_child(knife_tilt)

	# Giant sculpted glowing cartoon knife blade (z runs 0 -> -11.2 for outward normals, rotated +90 X to point up!).
	var blade_sections: Array = [
		[0.0, -1.5, -0.3, 0.85, 1.75, 0.58, 0.34, 0.96],
		[-3.2, -1.65, -0.25, 1.05, 2.05, 0.62, 0.36, 1.04],
		[-6.4, -1.45, -0.15, 0.95, 1.85, 0.54, 0.30, 1.08],
		[-9.0, -0.85, 0.0, 0.65, 1.20, 0.38, 0.20, 1.12],
		[-11.2, 0.0, 0.15, 0.25, 0.35, 0.16, 0.08, 1.15],
	]
	var blade_mi := MeshInstance3D.new()
	blade_mi.mesh = ToonSculpt.ridged_knife_blade(blade_sections)
	blade_mi.material_override = mat_cyan
	# Rotate blade +90 around X so -Z points upward along +Y!
	blade_mi.position = Vector3(0.0, -2.0, 0.0)
	blade_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	knife_tilt.add_child(blade_mi)

	# Hot-pink glowing neon blade edge accent strip!
	var edge_pts := PackedVector3Array([
		Vector3(1.75, -2.0, 0.0),
		Vector3(2.05, 1.2, 0.0),
		Vector3(1.85, 4.4, 0.0),
		Vector3(1.20, 7.0, 0.0),
		Vector3(0.30, 9.2, 0.0),
		Vector3(-0.85, 7.0, 0.0),
		Vector3(-1.50, -2.0, 0.0),
	])
	var edge_r := PackedFloat32Array([0.24, 0.24, 0.24, 0.22, 0.20, 0.20, 0.22])
	var edge_mi := MeshInstance3D.new()
	edge_mi.mesh = ToonMesh.curved_tube(edge_pts, edge_r, 8)
	edge_mi.material_override = mat_pink
	knife_tilt.add_child(edge_mi)

	# Chunky glowing gold crossguard + purple neon wrapped handle + pommel.
	MapKit.decor_box(knife_tilt, Vector3(0.0, -2.4, 0.0), Vector3(5.6, 1.05, 1.35), mat_gold, 0.14)
	MapKit.decor_box(knife_tilt, Vector3(0.0, -4.8, 0.0), Vector3(1.55, 3.8, 1.25), mat_purple, 0.14)
	MapKit.decor_box(knife_tilt, Vector3(0.0, -7.1, 0.0), Vector3(2.2, 1.1, 1.45), mat_pink, 0.18)


func _build_city_skyline(shadow: Color) -> void:
	# MultiMesh surrounding city skyscraper silhouettes + glowing neon window strips (2 draw calls!).
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001337
	var bldg_xforms: Array[Transform3D] = []
	var bldg_colors := PackedColorArray()
	var win_xforms: Array[Transform3D] = []
	var win_colors := PackedColorArray()

	var neon_win_palette: Array[Color] = [
		Color(0.15, 0.96, 1.00, 1.0),
		Color(1.00, 0.22, 0.72, 1.0),
		Color(0.72, 0.34, 1.00, 1.0),
		Color(1.00, 0.82, 0.26, 1.0),
	]

	for i in 60:
		var a := TAU * float(i) / 60.0 + rng.randf_range(-0.04, 0.04)
		var ring := 0 if i % 2 == 0 else 1
		var dist := rng.randf_range(54.0, 78.0) if ring == 0 else rng.randf_range(82.0, 120.0)
		var w := rng.randf_range(8.0, 18.0)
		var d := rng.randf_range(8.0, 18.0)
		var top_y := rng.randf_range(6.0, 42.0) if ring == 0 else rng.randf_range(18.0, 62.0)
		var base_y := -48.0
		var h := top_y - base_y
		var cx := cos(a) * dist
		var cz := sin(a) * dist
		var rot := Basis(Vector3.UP, rng.randf_range(-0.25, 0.25))
		bldg_xforms.append(Transform3D(rot.scaled(Vector3(w, h, d)), Vector3(cx, base_y + h * 0.5, cz)))

		var shade := rng.randf_range(0.78, 1.15)
		bldg_colors.append(Color(0.16 * shade, 0.12 * shade, 0.30 * shade, 1.0))

		# Add 3-5 bright glowing neon window bands on the inward-facing side of each skyline tower.
		var to_center := Vector3(-cx, 0.0, -cz).normalized()
		var face_rot := Basis(Vector3.UP, atan2(to_center.x, to_center.z))
		var accent := neon_win_palette[rng.randi() % neon_win_palette.size()]
		var rows := rng.randi_range(3, 5)
		for r in rows:
			var wy := top_y - 3.5 - float(r) * rng.randf_range(4.2, 6.8)
			if wy < -24.0:
				break
			var band_w := w * rng.randf_range(0.55, 0.82)
			var pos := Vector3(cx, wy, cz) + to_center * (maxf(w, d) * 0.52)
			win_xforms.append(Transform3D(face_rot.scaled(Vector3(band_w, 0.85, 0.25)), pos))
			win_colors.append(accent)

	# Also add glowing window strips along the deep shafts of our 5 playable buildings!
	var shafts: Array = [
		[Vector3(0.0, 0.0, 0.0), Vector2(32.0, 32.0), Color(0.15, 0.96, 1.0, 1.0)],
		[Vector3(-27.8, 0.0, 0.0), Vector2(16.0, 34.0), Color(1.0, 0.22, 0.72, 1.0)],
		[Vector3(27.8, 0.0, 0.0), Vector2(16.0, 34.0), Color(0.15, 0.96, 1.0, 1.0)],
		[Vector3(0.0, UPPER_FLOOR, -26.9), Vector2(32.0, 14.2), Color(1.0, 0.22, 0.72, 1.0)],
		[Vector3(0.0, 0.0, 26.8), Vector2(32.0, 14.0), Color(0.72, 0.34, 1.0, 1.0)],
	]
	for sh in shafts:
		var c: Vector3 = sh[0]
		var fp: Vector2 = sh[1]
		var col: Color = sh[2]
		for row in 4:
			var wy := c.y - 4.0 - float(row) * 5.2
			win_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(fp.x * 0.76, 0.7, 0.2)), Vector3(c.x, wy, c.z + fp.y * 0.5 - 0.12)))
			win_colors.append(col)
			win_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(fp.x * 0.76, 0.7, 0.2)), Vector3(c.x, wy, c.z - fp.y * 0.5 + 0.12)))
			win_colors.append(col)
			win_xforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(fp.y * 0.76, 0.7, 0.2)), Vector3(c.x + fp.x * 0.5 - 0.12, wy, c.z)))
			win_colors.append(col)
			win_xforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(fp.y * 0.76, 0.7, 0.2)), Vector3(c.x - fp.x * 0.5 + 0.12, wy, c.z)))
			win_colors.append(col)

	var unit_box := MapKit.beveled_box_mesh(Vector3.ONE, 0.04)
	var mat_skyline := MapKit.mat_soft(Color.WHITE, shadow, 0.14)
	MapKit.add_multimesh(self, unit_box, mat_skyline, bldg_xforms, bldg_colors, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# Unshaded per-instance colored neon window strips for crisp city glow.
	var win_std := StandardMaterial3D.new()
	win_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	win_std.vertex_color_use_as_albedo = true
	win_std.albedo_color = Color(1.35, 1.35, 1.35)
	MapKit.add_multimesh(self, unit_box, win_std, win_xforms, win_colors, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_neon_fill_lights() -> void:
	# 5 non-shadow omni fill lights (strictly <= 6) to make night combat vivid and crystal clear.
	MapKit.add_omni_light(self, Vector3(0.0, 11.5, 0.0), Color(0.70, 0.94, 1.00), 1.25, 34.0)
	MapKit.add_omni_light(self, Vector3(0.0, 16.0, -25.0), Color(1.00, 0.44, 0.82), 1.50, 32.0)
	MapKit.add_omni_light(self, Vector3(-27.0, 10.0, 0.0), Color(0.55, 0.90, 1.00), 1.15, 28.0)
	MapKit.add_omni_light(self, Vector3(27.0, 10.0, 0.0), Color(1.00, 0.48, 0.86), 1.15, 28.0)
	MapKit.add_omni_light(self, Vector3(0.0, 10.0, 26.0), Color(0.78, 0.56, 1.00), 1.10, 28.0)


func _setup_spawns() -> void:
	spawn_points = [
		Vector3(-6.0, UPPER_FLOOR + 0.1, -26.0),
		Vector3(6.0, UPPER_FLOOR + 0.1, -26.0),
		Vector3(-25.5, UPPER_FLOOR + 0.1, -10.5),
		Vector3(25.5, UPPER_FLOOR + 0.1, -10.5),
		Vector3(-29.5, 0.1, 12.5),
		Vector3(29.5, 0.1, 12.5),
		Vector3(-12.0, 0.1, 11.5),
		Vector3(12.0, 0.1, 11.5),
		Vector3(-12.5, 0.1, 27.0),
		Vector3(12.5, 0.1, 27.0),
		Vector3(-12.5, 0.1, -1.0),
		Vector3(12.5, 0.1, -1.0),
	]


func _process(delta: float) -> void:
	_time += delta
	if _knife_spinner != null:
		_knife_spinner.rotation.y += delta * 1.05
	if _knife_halo != null:
		_knife_halo.rotation.z = sin(_time * 0.7) * 0.18
