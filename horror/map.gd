class_name HorrorMap
extends Node3D
## The test map of the first slice: narrow corridors on a grid, lamps that flicker, chained seals and one gate.
## # wall, . floor, S seal place, L lamp, P survivor start, W wolf start, G gate, E beyond the gate.

const CELL := 3.0
const HEIGHT := 3.2
const PLAN: Array[String] = [
	"###################",
	"#S..L....#......S.#",
	"#.###.##.#.####.#.#",
	"#.#......L......#.#",
	"#.#.##.#####.##.#.#",
	"#L..#..#...#..#..L#",
	"###.#.##.W.##.#.###",
	"#...#....L....#...#",
	"#.#####.#.#.#####.#",
	"#S......#.#......S#",
	"#.###.#.....#.###.#",
	"#...#.#.###.#.#...#",
	"###.#...#L#...#.###",
	"#L....#.......#..S#",
	"#.##.####.####.##.#",
	"#S......PLP.......#",
	"#########G#########",
	"#########E#########",
	"###################",
]

var seals: Array[Node3D] = []

var _lamps: Array[OmniLight3D] = []
var _gate: StaticBody3D
var _time := 0.0


## Middle of every cell with this letter, on the floor.
static func places(letter: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for row in PLAN.size():
		for column in PLAN[row].length():
			if PLAN[row][column] == letter:
				found.append(place(column, row))
	return found


static func place(column: int, row: int) -> Vector3:
	return Vector3((column - PLAN[0].length() / 2) * CELL, 0.0, (row - PLAN.size() / 2) * CELL)


static func past_gate(at: Vector3) -> bool:
	var exit := places("E")[0]
	return at.z > exit.z - CELL * 0.4 and absf(at.x - exit.x) < CELL


func _ready() -> void:
	var walls := StaticBody3D.new()
	add_child(walls)
	var spots: Array[Transform3D] = []
	var block := BoxShape3D.new()
	block.size = Vector3(CELL, HEIGHT, CELL)
	for spot in places("#"):
		var shape := CollisionShape3D.new()
		shape.shape = block
		shape.position = spot + Vector3.UP * HEIGHT / 2
		walls.add_child(shape)
		spots.append(Transform3D(Basis.IDENTITY, shape.position))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	cube.size = block.size
	cube.material = _grime(Color(0.23, 0.22, 0.20), 0.85, 0.35)
	many.mesh = cube
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	add_child(shown)

	var size := Vector3(PLAN[0].length() * CELL, 1.0, PLAN.size() * CELL)
	_slab(Vector3(0, -0.5, 0), size, _grime(Color(0.14, 0.13, 0.12), 0.35, 0.22))
	_slab(Vector3(0, HEIGHT + 0.5, 0), size, _grime(Color(0.10, 0.10, 0.10), 0.9, 0.3))

	_gate = _slab(places("G")[0] + Vector3.UP * HEIGHT / 2, Vector3(CELL, HEIGHT, 0.6),
			_grime(Color(0.20, 0.09, 0.05), 0.5, 0.6))

	for spot in places("L"):
		var lamp := OmniLight3D.new()
		lamp.position = spot + Vector3.UP * (HEIGHT - 0.4)
		lamp.light_color = Color(1.0, 0.72, 0.42)
		lamp.omni_range = 5.5
		lamp.light_energy = 0.7
		add_child(lamp)
		_lamps.append(lamp)


## Puts a seal on each of these places (numbers into the S cells).
func place_seals(chosen: PackedInt32Array) -> void:
	for seal in seals:
		seal.queue_free()
	seals.clear()
	var spots := places("S")
	for i in chosen:
		seals.append(_make_seal(spots[i]))


func show_chains(seal: int, left: int) -> void:
	var chains: Array = seals[seal].get_meta("chains")
	for i in chains.size():
		chains[i].visible = i < left
	var glow: OmniLight3D = seals[seal].get_meta("glow")
	# Only a seal that was touched shows itself.
	glow.visible = left < HorrorRules.CHAINS and left > 0
	if left == 0:
		(seals[seal].get_meta("core") as Node3D).hide()


func open_gate() -> void:
	var tween := create_tween()
	tween.tween_property(_gate, "position:y", HEIGHT * 1.5, 2.5)


func _process(delta: float) -> void:
	_time += delta
	for i in _lamps.size():
		var beat := sin(_time * (7.0 + i) + i * 4.0) * sin(_time * (2.3 + i * 0.4) + i)
		_lamps[i].light_energy = 0.08 if beat > 0.55 else 0.6 + 0.15 * beat


func _slab(at: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	add_child(body)
	return body


func _make_seal(at: Vector3) -> Node3D:
	var seal := Node3D.new()
	seal.position = at
	add_child(seal)
	var core := MeshInstance3D.new()
	# Few segments: a rough-cut stone.
	var stone := SphereMesh.new()
	stone.radius = 0.3
	stone.height = 0.95
	stone.radial_segments = 6
	stone.rings = 3
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.02, 0.03)
	dark.emission_enabled = true
	dark.emission = Color(0.45, 0.02, 0.05)
	dark.emission_energy_multiplier = 0.35
	dark.roughness = 0.25
	var veins := FastNoiseLite.new()
	veins.noise_type = FastNoiseLite.TYPE_CELLULAR
	veins.frequency = 0.03
	var cracks := NoiseTexture2D.new()
	cracks.noise = veins
	dark.emission_texture = cracks
	dark.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	stone.material = dark
	core.mesh = stone
	core.position.y = 1.15
	seal.add_child(core)
	var iron := _grime(Color(0.32, 0.30, 0.28), 0.4, 1.5)
	iron.metallic = 0.8
	var chains: Array[Node3D] = []
	for i in HorrorRules.CHAINS:
		var chain := Node3D.new()
		chain.position.y = 1.15
		chain.rotation.y = TAU * i / HorrorRules.CHAINS
		for link in 9:
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.06
			torus.outer_radius = 0.11
			torus.material = iron
			ring.mesh = torus
			ring.position = Vector3(0.0, -link * 0.13, 0.3 + link * 0.085)
			ring.rotation = Vector3(0.55, 0.0, PI / 2 if link % 2 == 0 else 0.0)
			chain.add_child(ring)
		seal.add_child(chain)
		chains.append(chain)
	var glow := OmniLight3D.new()
	glow.position.y = 1.4
	glow.light_color = Color(0.8, 0.1, 0.15)
	glow.omni_range = 4.0
	glow.light_energy = 0.8
	glow.visible = false
	seal.add_child(glow)
	seal.set_meta("chains", chains)
	seal.set_meta("glow", glow)
	seal.set_meta("core", core)
	return seal


## Dirty surface: patches of darker colour that also roughen the light.
static func _grime(color: Color, roughness: float, scale: float) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.35, 0.33, 0.30))
	ramp.set_color(1, Color(1.25, 1.2, 1.1))
	var patches := NoiseTexture2D.new()
	patches.width = 512
	patches.height = 512
	patches.seamless = true
	patches.noise = noise
	patches.color_ramp = ramp
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = patches
	material.roughness = roughness
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	return material
