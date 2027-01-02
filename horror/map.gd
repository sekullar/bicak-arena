class_name HorrorMap
extends Node3D
## The test map of the first slice: narrow corridors on a grid, lamps that flicker, chained seals and one gate.
## # wall, . floor, S seal place, L lamp, P survivor start, W wolf start, G gate, E beyond the gate.

const CELL := 3.0
const HEIGHT := 3.2
## Metres between any two seals, where the map allows it.
const APART := 85.0
## The blocks of the asylum, two across and three down: paint on the tiles, plaster above, light of the lamps.
const BLOCKS: Array[Array] = [
	[Color(0.62, 0.68, 0.64), Color(0.55, 0.56, 0.50), Color(0.72, 0.88, 0.80)],
	[Color(0.66, 0.56, 0.34), Color(0.56, 0.49, 0.36), Color(1.00, 0.78, 0.45)],
	[Color(0.36, 0.48, 0.62), Color(0.44, 0.49, 0.56), Color(0.55, 0.74, 1.00)],
	[Color(0.58, 0.30, 0.27), Color(0.54, 0.43, 0.40), Color(1.00, 0.55, 0.45)],
	[Color(0.34, 0.50, 0.33), Color(0.46, 0.52, 0.42), Color(0.66, 0.95, 0.55)],
	[Color(0.50, 0.42, 0.56), Color(0.49, 0.45, 0.52), Color(0.80, 0.68, 1.00)],
]
## Metres from which a seal can be heard.
const HUM_REACH := 34.0
## How high the tiles go.
const TILED := 1.45
## Physics layer of the furniture.
const PROP_LAYER := 1 << 3
## What stands in the corridors, and in the rooms of each use: along the walls and out on the floor.
const FURNITURE: Array[String] = ["old_bed_frame", "wheelchair_01", "medical_box", "industrial_storage_cart",
		"painted_wooden_chair_01", "cardboard_box_01", "barrel_03", "utility_box_01"]
const ALONG: Dictionary = {
	"ward": ["old_bed_frame", "old_bed_frame", "old_bed_frame", "medical_box", "painted_wooden_chair_01", "drawer_cabinet"],
	"surgery": ["vintage_cabinet_01", "industrial_storage_cart", "painted_wooden_cabinet", "medical_box", "bleach_bottle"],
	"storage": ["barrel_03", "cardboard_box_01", "old_military_crate", "plastic_crate_01", "wooden_bookshelf_worn"],
	"morgue": ["painted_wooden_cabinet", "vintage_cabinet_01", "old_bed_frame", "drawer_cabinet", "utility_box_01"],
	"office": ["wooden_bookshelf_worn", "metal_office_desk", "drawer_cabinet", "painted_wooden_chair_01"],
}
const AMID: Dictionary = {
	"ward": ["wheelchair_01", "metal_stool_01"],
	"surgery": ["wooden_table_02", "industrial_storage_cart", "metal_stool_01"],
	"storage": ["cardboard_box_01", "plastic_crate_01", "barrel_03"],
	"morgue": ["old_bed_frame", "old_bed_frame", "industrial_storage_cart"],
	"office": ["metal_office_desk", "painted_wooden_chair_01", "cardboard_box_01"],
}
const HUNT_PLAN: Array[String] = HorrorWardPlan.PLAN

## The test room: an open hall with pillars for the walls, and a few short corridors.
const TEST_PLAN: Array[String] = [
	"###############",
	"#S...........S#",
	"#.............#",
	"#..##.....##..#",
	"#..##..L..##..#",
	"#.............#",
	"#......W......#",
	"#.#.#.###.#.#.#",
	"#.#.#..L..#.#.#",
	"#.###.###.###.#",
	"#S.....P.....S#",
	"#######G#######",
	"#######E#######",
	"###############",
]

## The map in play.
static var plan: Array[String] = HUNT_PLAN

var seals: Array[Node3D] = []
## The plan that this map follows.
var drawn: Array[String] = plan

const PARTS := 6
var _in_parts := false
var _built := 0
var _rust: StandardMaterial3D
## One after the other the rooms and the decay draw from it.
var _dice := RandomNumberGenerator.new()

var _lamps: Array[OmniLight3D] = []
## How near something must pass a lamp to make it falter, and how many claw marks stay.
const DREAD_REACH := 6.5
const MOST_SCRATCHES := 40
## Stains are kept by areas of so many cells; areas farther away than this from the eye are put to sleep.
const AREA := 6
const STAINS_SEEN := 46.0
## Places of the wolves that do not lie in wait, set every frame by the game.
var dread := PackedVector3Array()
## Lamps that blew out: number -> when they are back.
var _burst: Dictionary = {}
var _scratches: Array[Decal] = []
var _areas: Dictionary[Vector2i, Node3D] = {}
var _look_wait := 0.0
static var _furrow: ImageTexture
var _gate: StaticBody3D
var _beacon: OmniLight3D
var _time := 0.0


## Middle of every cell with this letter, on the floor.
static func places(letter: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for row in plan.size():
		for column in plan[row].length():
			if plan[row][column] == letter:
				found.append(place(column, row))
	return found


static func place(column: int, row: int) -> Vector3:
	return Vector3((column - plan[0].length() / 2) * CELL, 0.0, (row - plan.size() / 2) * CELL)


## Far enough from the middle to hold the whole map, and a little more.
static func reach() -> float:
	return Vector2(plan[0].length(), plan.size()).length() * CELL / 2 + 10.0


## Seal places (numbers into the S cells) drawn anew for every hunt: far from each other and not next to the start.
static func draw_seals(count: int, random: RandomNumberGenerator) -> PackedInt32Array:
	var spots := places("S")
	var start: Vector3 = places("P")[0]
	var apart := APART
	while true:
		for attempt in 30:
			var chosen := PackedInt32Array()
			var order := range(spots.size())
			for i in range(order.size() - 1, 0, -1):
				var other := random.randi_range(0, i)
				var kept: int = order[i]
				order[i] = order[other]
				order[other] = kept
			for i: int in order:
				if spots[i].distance_to(start) < apart / 2:
					continue
				var clear := true
				for taken in chosen:
					clear = clear and spots[i].distance_to(spots[taken]) >= apart
				if clear:
					chosen.append(i)
					if chosen.size() == count:
						return chosen
		# A small map: they must stand closer.
		apart *= 0.85
	return PackedInt32Array()


static func past_gate(at: Vector3) -> bool:
	var exit := places("E")[0]
	return at.z > exit.z - CELL * 0.4 and absf(at.x - exit.x) < CELL


## With `in_parts` nothing is built until somebody calls build_part, PARTS times.
func _init(in_parts := false) -> void:
	_in_parts = in_parts


func _ready() -> void:
	set_process(false)
	if not _in_parts:
		finish()


func finish() -> void:
	while _built < PARTS:
		build_part()


func build_part() -> void:
	match _built:
		0: _raise_walls()
		1: _hang_lamps()
		2: _furnish(_rust)
		3: _fit_rooms(_rust)
		4: _decay(_dice)
		5:
			_sign_ways()
			_dress_gate(_rust)
	_built += 1
	set_process(_built >= PARTS)


func _raise_walls() -> void:
	var walls := StaticBody3D.new()
	add_child(walls)
	var spots: Array[Array] = []
	for block_ in BLOCKS:
		spots.append([] as Array[Transform3D])
	var block := BoxShape3D.new()
	block.size = Vector3(CELL, HEIGHT, CELL)
	for spot in places("#"):
		var shape := CollisionShape3D.new()
		shape.shape = block
		shape.position = spot + Vector3.UP * HEIGHT / 2
		walls.add_child(shape)
		(spots[block_of(spot)] as Array[Transform3D]).append(Transform3D(Basis.IDENTITY, shape.position))
	# Tiles up to the shoulder, peeling plaster above them, a rail where they meet.
	var rail := _surface("wood", Color(0.2, 0.16, 0.13), 0.6)
	for i in BLOCKS.size():
		if spots[i].is_empty():
			continue
		_courses(spots[i], TILED, TILED / 2, CELL, _surface("tile", BLOCKS[i][0], 0.55))
		_courses(spots[i], HEIGHT - TILED, TILED + (HEIGHT - TILED) / 2, CELL, _surface("wall", BLOCKS[i][1], 0.33))
		_courses(spots[i], 0.07, TILED, CELL + 0.05, rail)

	var size := Vector3(plan[0].length() * CELL, 1.0, plan.size() * CELL)
	var floor_look := _surface("floor", Color(0.34, 0.33, 0.31), 0.3)
	floor_look.roughness = 0.55
	_slab(Vector3(0, -0.5, 0), size, floor_look)
	_slab(Vector3(0, HEIGHT + 0.5, 0), size, _surface("ceiling", Color(0.3, 0.3, 0.3), 0.3))

	_rust = _surface("rust", Color(0.55, 0.45, 0.4), 0.5)
	_rust.metallic = 0.6
	_gate = _slab(places("G")[0] + Vector3.UP * HEIGHT / 2, Vector3(CELL, HEIGHT, 0.6), _rust)


func _hang_lamps() -> void:
	for cell in places("L"):
		var spot := cell + _to_middle(cell)
		var lamp := OmniLight3D.new()
		lamp.position = spot + Vector3.UP * (HEIGHT - 0.55)
		lamp.light_color = BLOCKS[block_of(cell)][2]
		lamp.omni_range = 6.0 if spot == cell else 8.5
		lamp.light_energy = 0.55
		lamp.shadow_enabled = true
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 28.0
		lamp.distance_fade_shadow = 20.0
		lamp.light_volumetric_fog_energy = 1.0
		add_child(lamp)
		_lamps.append(lamp)
		_prop("hanging_industrial_lamp", spot + Vector3.UP * HEIGHT, 0.0, false, 0.55)


## Hangs a stain of the ward into its area.
func _keep(stain: Decal) -> void:
	if not stain.distance_fade_enabled:
		stain.distance_fade_enabled = true
		stain.distance_fade_begin = STAINS_SEEN - 12.0
		stain.distance_fade_length = 10.0
	var key := Vector2i((Vector2(stain.position.x, stain.position.z) / (AREA * CELL)).floor())
	if not _areas.has(key):
		var area := Node3D.new()
		add_child(area)
		_areas[key] = area
	_areas[key].add_child(stain)


## Thousands of stains cost time even where nobody can see them.
func _rest_far_stains(eye: Vector3) -> void:
	var size := AREA * CELL
	for key: Vector2i in _areas:
		var from := Vector2(key) * size
		var here := Vector2(eye.x, eye.z)
		_areas[key].visible = here.distance_to(here.clamp(from, from + Vector2.ONE * size)) < STAINS_SEEN


## Which block a place lies in.
static func block_of(at: Vector3) -> int:
	if plan != HUNT_PLAN:
		return 0
	var column := roundi(at.x / CELL) + plan[0].length() / 2
	var row := roundi(at.z / CELL) + plan.size() / 2
	return clampi(column * 2 / plan[0].length(), 0, 1) + 2 * clampi(row * 3 / plan.size(), 0, 2)


## From a cell to the middle of a corridor two cells across; nothing for any other.
static func _to_middle(spot: Vector3) -> Vector3:
	var column := roundi(spot.x / CELL) + plan[0].length() / 2
	var row := roundi(spot.z / CELL) + plan.size() / 2
	if _room_at(column, row) >= 0:
		return Vector3.ZERO
	for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if plan[row - side.y][column - side.x] == "#" and plan[row + side.y][column + side.x] != "#" \
				and plan[clampi(row + side.y * 2, 0, plan.size() - 1)][clampi(column + side.x * 2, 0, plan[0].length() - 1)] == "#":
			return Vector3(side.x, 0, side.y) * CELL / 2
	return Vector3.ZERO


## Blocks of one height on every wall cell.
func _courses(spots: Array[Transform3D], tall: float, middle: float, wide: float, material: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(wide, tall, wide)
	box.material = material
	many.mesh = box
	many.instance_count = spots.size()
	for i in spots.size():
		var at := spots[i]
		at.origin.y = middle
		many.set_instance_transform(i, at)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	add_child(shown)


## What the ward was left with. The same map is furnished the same way on every computer.
func _furnish(rust: Material) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = plan.size() * 7919 + plan[0].length()
	var blot := _blot(random)
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.07
	pipe.bottom_radius = 0.07
	pipe.height = CELL
	pipe.material = rust
	var words: Array[String] = ["KAÇMA", "SENİ DUYUYOR", "ÇIKIŞ YOK", "SESSİZ OL", "YUKARI BAK"]
	var written := 0
	var free := places(".")
	for spot: Vector3 in free:
		var column := roundi(spot.x / CELL) + plan[0].length() / 2
		var row := roundi(spot.z / CELL) + plan.size() / 2
		var walls: Array[Vector3] = []
		for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if plan[row + side.y][column + side.x] == "#":
				walls.append(Vector3(side.x, 0, side.y))
		if random.randf() < 0.3:
			var stain := Decal.new()
			stain.texture_albedo = blot
			stain.size = Vector3.ONE * random.randf_range(0.8, 2.2)
			stain.position = spot + Vector3(random.randf_range(-0.8, 0.8), 0.05, random.randf_range(-0.8, 0.8))
			stain.rotation.y = random.randf() * TAU
			_keep(stain)
		if walls.is_empty() or _room_at(column, row) >= 0:
			continue
		var wall: Vector3 = walls[random.randi() % walls.size()]
		# The wall's own frame: x along it, z out into the corridor.
		var turn := atan2(-wall.x, -wall.z)
		var along := Vector3(-wall.z, 0, wall.x)
		var face := spot + wall * (CELL / 2)
		if random.randf() < 0.45:
			var run := MeshInstance3D.new()
			run.mesh = pipe
			run.position = face - wall * 0.14 + Vector3.UP * (HEIGHT - random.randf_range(0.12, 0.45))
			run.basis = Basis(Vector3.UP.cross(along).normalized(), PI / 2)
			add_child(run)
		if random.randf() < 0.14:
			var splash := Decal.new()
			splash.texture_albedo = blot
			splash.size = Vector3(1.3, 0.5, 1.6)
			splash.position = face + Vector3.UP * random.randf_range(0.8, 1.8)
			splash.basis = Basis(along, -wall.cross(along), -wall).orthonormalized()
			_keep(splash)
		elif random.randf() < 0.02:
			var scrawl := Label3D.new()
			scrawl.text = words[written % words.size()]
			scrawl.visibility_range_end = 30.0
			written += 1
			scrawl.font = UiStyle.HEAVY_FONT
			scrawl.font_size = 96
			scrawl.pixel_size = 0.0045
			scrawl.modulate = Color(0.28, 0.01, 0.01, 0.9)
			scrawl.outline_size = 0
			scrawl.shaded = true
			scrawl.position = face - wall * 0.03 + Vector3.UP * 1.75
			scrawl.rotation = Vector3(0, turn, random.randf_range(-0.12, 0.12))
			add_child(scrawl)
		if random.randf() < 0.28:
			var kind: String = FURNITURE[random.randi() % FURNITURE.size()]
			_prop(kind, face + along * random.randf_range(-0.7, 0.7), turn + random.randf_range(-0.2, 0.2), true)


static func rooms() -> Array[Array]:
	var none: Array[Array] = []
	return HorrorWardPlan.ROOMS if plan == HUNT_PLAN else none


static func _room_at(column: int, row: int) -> int:
	var all := rooms()
	for i in all.size():
		if Rect2i(all[i][0], all[i][1], all[i][2], all[i][3]).has_point(Vector2i(column, row)):
			return i
	return -1


## Floors, furniture and door frames of the rooms.
func _fit_rooms(rust: Material) -> void:
	var random := _dice
	random.seed = 4177
	var wood := _surface("wood", Color(0.3, 0.24, 0.2), 0.4)
	var white := _surface("tile", Color(0.34, 0.4, 0.38), 0.7)
	white.roughness = 0.35
	var floors := {"surgery": white, "morgue": white, "office": wood, "ward": wood}
	for room: Array in rooms():
		var use: String = room[4]
		var near := place(room[0], room[1]) - Vector3(CELL / 2, 0, CELL / 2)
		var size := Vector2(room[2], room[3]) * CELL
		if floors.has(use):
			var sheet := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = size
			plane.material = floors[use]
			sheet.mesh = plane
			sheet.position = near + Vector3(size.x / 2, 0.006, size.y / 2)
			add_child(sheet)
		for row in range(room[1], room[1] + room[3]):
			for column in range(room[0], room[0] + room[2]):
				if plan[row][column] != ".":
					continue
				var spot := place(column, row)
				var walls: Array[Vector3] = []
				var doorway := false
				for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var next := Vector2i(column, row) + side
					if plan[next.y][next.x] == "#":
						walls.append(Vector3(side.x, 0, side.y))
					elif _room_at(next.x, next.y) < 0:
						doorway = true
				# The way in stays free.
				if doorway:
					continue
				if walls.is_empty():
					if random.randf() < 0.28:
						var amid: Array = AMID[use]
						_prop(amid[random.randi() % amid.size()], spot, random.randf() * TAU, true)
				elif random.randf() < 0.75:
					var wall: Vector3 = walls[random.randi() % walls.size()]
					var along: Array = ALONG[use]
					_prop(along[random.randi() % along.size()], spot + wall * (CELL / 2), atan2(-wall.x, -wall.z), true)
		var lamp_at := near + Vector3(size.x / 2, HEIGHT, size.y / 2)
		if use in ["surgery", "morgue", "office"]:
			_prop("hanging_industrial_lamp", lamp_at, 0.0, false, 0.7)
	_frames(rust)


## A rusty frame in every doorway.
func _frames(rust: Material) -> void:
	for room: Array in rooms():
		var inside := Rect2i(room[0], room[1], room[2], room[3])
		var ring := inside.grow(1)
		for row in range(ring.position.y, ring.end.y):
			for column in range(ring.position.x, ring.end.x):
				if inside.has_point(Vector2i(column, row)) or plan[row][column] == "#":
					continue
				# The corridor runs past the door: the frame faces the room.
				var north_south := plan[row][column - 1] == "#" and plan[row][column + 1] == "#"
				var door := Node3D.new()
				door.position = place(column, row)
				door.rotation.y = 0.0 if north_south else PI / 2
				add_child(door)
				for part: Array in [[Vector3(-CELL / 2 + 0.09, 1.3, 0), Vector3(0.18, 2.6, 0.34)],
						[Vector3(CELL / 2 - 0.09, 1.3, 0), Vector3(0.18, 2.6, 0.34)],
						[Vector3(0, 2.7, 0), Vector3(CELL, 0.2, 0.34)]]:
					var beam := MeshInstance3D.new()
					var box := BoxMesh.new()
					box.size = part[1]
					box.material = rust
					beam.mesh = box
					beam.position = part[0]
					door.add_child(beam)


## Fallen plaster showing brick, damp running down, beams overhead.
func _decay(random: RandomNumberGenerator) -> void:
	var brick := _patch(random, "brick")
	var damp := _streaks(random)
	for spot in places("."):
		var column := roundi(spot.x / CELL) + plan[0].length() / 2
		var row := roundi(spot.z / CELL) + plan.size() / 2
		for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if plan[row + side.y][column + side.x] != "#" or random.randf() > 0.22:
				continue
			var wall := Vector3(side.x, 0, side.y)
			var along := Vector3(-wall.z, 0, wall.x)
			var mark := Decal.new()
			var fallen := random.randf() < 0.45
			mark.texture_albedo = brick if fallen else damp
			mark.size = Vector3(random.randf_range(1.0, 2.4), 0.3, random.randf_range(0.9, 1.6) if fallen else 2.4)
			mark.position = spot + wall * (CELL / 2) + along * random.randf_range(-0.6, 0.6) \
					+ Vector3.UP * (random.randf_range(1.9, 2.5) if fallen else HEIGHT - 1.2)
			mark.basis = Basis(along, -wall.cross(along), -wall).orthonormalized()
			mark.distance_fade_enabled = true
			mark.distance_fade_begin = 22.0
			_keep(mark)


## Painted on the walls: which block this is, and which way the gate lies.
func _sign_ways() -> void:
	if plan != HUNT_PLAN:
		return
	var width := plan[0].length()
	var gate := Vector2i.ZERO
	for row in plan.size():
		if plan[row].contains("P"):
			gate = Vector2i(plan[row].find("P"), row)
	# From the gate outwards: every cell learns which neighbour is nearer to it.
	var onward := {gate: Vector2i.ZERO}
	var queue: Array[Vector2i] = [gate]
	var next := 0
	while next < queue.size():
		var at := queue[next]
		next += 1
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to := at + step
			if plan[to.y][to.x] not in "#GE" and not onward.has(to):
				onward[to] = -step
				queue.append(to)
	var random := RandomNumberGenerator.new()
	random.seed = 611
	var signed: Array[Vector2i] = []
	for at in queue:
		var way: Vector2i = onward[at]
		if way == Vector2i.ZERO or _room_at(at.x, at.y) >= 0 \
				or signed.any(func(other: Vector2i) -> bool: return (other - at).length_squared() < 36):
			continue
		# On a wall beside the way, so that the arrow can point along it.
		var sides: Array[Vector2i] = [Vector2i(way.y, way.x), Vector2i(-way.y, -way.x)]
		var side := sides[random.randi() % 2]
		if plan[at.y + side.y][at.x + side.x] != "#":
			side = -side
			if plan[at.y + side.y][at.x + side.x] != "#":
				continue
		signed.append(at)
		var wall := Vector3(side.x, 0, side.y)
		var right := wall.cross(Vector3.UP)
		var to_right := right.dot(Vector3(way.x, 0, way.y)) > 0.0
		var spot := place(at.x, at.y)
		var block := block_of(spot)
		var words := Label3D.new()
		words.text = "%s BLOĞU\n%s" % ["ABCDEF"[block], "ÇIKIŞ  > > >" if to_right else "< < <  ÇIKIŞ"]
		words.font = UiStyle.HEAVY_FONT
		words.font_size = 80
		words.pixel_size = 0.0042
		words.outline_size = 0
		words.shaded = true
		words.modulate = Color(0.09, 0.085, 0.08, 0.82)
		words.position = spot + wall * (CELL / 2 - 0.02) + Vector3.UP * 2.15
		words.rotation.y = atan2(-wall.x, -wall.z)
		words.visibility_range_end = 26.0
		add_child(words)


## Ribs, a wheel, a frame and a red light: this is the way out, and it is shut.
func _dress_gate(rust: Material) -> void:
	var iron := _surface("rust", Color(0.26, 0.25, 0.25), 0.9)
	iron.metallic = 0.8
	var parts: Array[Array] = []
	for i in 5:
		parts.append([Vector3(0, -1.3 + i * 0.65, -0.34), Vector3(CELL - 0.1, 0.12, 0.1)])
	for side: float in [-1.0, 1.0]:
		parts.append([Vector3(side * 0.75, 0, -0.33), Vector3(0.14, HEIGHT - 0.1, 0.08)])
	for part in parts:
		_beam(_gate, part[0], part[1], iron)
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.24
	torus.outer_radius = 0.32
	torus.material = rust
	wheel.mesh = torus
	wheel.position = Vector3(0, -0.2, -0.46)
	wheel.rotation.x = PI / 2
	_gate.add_child(wheel)
	for i in 3:
		var spoke := _beam(_gate, wheel.position, Vector3(0.52, 0.05, 0.05), rust)
		spoke.rotation.z = i * PI / 3
	var frame := Node3D.new()
	frame.position = _gate.position
	add_child(frame)
	for side: float in [-1.0, 1.0]:
		_beam(frame, Vector3(side * (CELL / 2 - 0.12), 0, -CELL / 2 + 0.1), Vector3(0.24, HEIGHT, 0.4), iron)
	_beam(frame, Vector3(0, HEIGHT / 2 - 0.14, -CELL / 2 + 0.1), Vector3(CELL, 0.28, 0.42), iron)
	var name_ := Label3D.new()
	name_.text = "ÇIKIŞ"
	name_.font = UiStyle.HEAVY_FONT
	name_.font_size = 72
	name_.pixel_size = 0.003
	name_.modulate = Color(0.75, 0.16, 0.1)
	name_.outline_size = 0
	name_.position = Vector3(0, HEIGHT / 2 - 0.14, -CELL / 2 - 0.13)
	name_.rotation.y = PI
	frame.add_child(name_)
	_beacon = OmniLight3D.new()
	_beacon.light_color = Color(1.0, 0.12, 0.08)
	_beacon.omni_range = 5.5
	_beacon.light_energy = 0.7
	_beacon.position = Vector3(0, HEIGHT / 2 - 0.45, -CELL / 2 - 0.35)
	frame.add_child(_beacon)


func _beam(under: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var beam := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	beam.mesh = box
	beam.position = at
	under.add_child(beam)
	return beam


## A ragged patch cut from a photographed surface.
static func _patch(random: RandomNumberGenerator, surface: String) -> ImageTexture:
	var image := (load("res://horror/textures/%s_colour.jpg" % surface) as Texture2D).get_image()
	image.decompress()
	image.resize(256, 256)
	image.convert(Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 0.02
	for y in 256:
		for x in 256:
			var far := Vector2(x - 128, y - 128).length() / 128.0
			var colour := image.get_pixel(x, y) * 0.55
			colour.a = clampf((noise.get_noise_2d(x, y) * 1.2 + 0.7 - far * 1.3) * 9.0, 0.0, 1.0)
			image.set_pixel(x, y, colour)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Dark runs of damp from the ceiling.
static func _streaks(random: RandomNumberGenerator) -> ImageTexture:
	var image := Image.create(128, 256, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 0.07
	for y in 256:
		for x in 128:
			var run := noise.get_noise_2d(x, y * 0.12) * 1.6 + 0.35
			var fade := (1.0 - y / 256.0) * clampf(1.0 - absf(x - 64) / 64.0, 0.0, 1.0)
			image.set_pixel(x, y, Color(0.035, 0.03, 0.012, clampf(run * fade * 1.7, 0.0, 0.85)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Stands a model on the floor with its back to the wall at `at`, or just puts it there.
static var _scenes: Dictionary = {}


func _prop(kind: String, at: Vector3, turn: float, standing: bool, scaled := 1.0) -> void:
	# Kept: loading each of some hundreds of pieces anew froze the start of a hunt.
	if not _scenes.has(kind):
		_scenes[kind] = load("res://horror/props/%s/%s.gltf" % [kind, kind])
	var model := (_scenes[kind] as PackedScene).instantiate() as Node3D
	# This one is a set of two: keep the first.
	if kind == "old_military_crate":
		for spare: Node in model.find_children("*_b", "MeshInstance3D", true, false):
			spare.free()
	var holder := Node3D.new()
	holder.position = at
	holder.scale = Vector3.ONE * scaled
	holder.rotation.y = turn
	holder.add_child(model)
	add_child(holder)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 38.0
		# A lamp shade must not swallow its own light.
		if not standing:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not standing:
		return
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var place_in_model := Transform3D.IDENTITY
		var node: Node = mesh
		while node != model:
			place_in_model = (node as Node3D).transform * place_in_model
			node = node.get_parent()
		var box := place_in_model * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	# A long piece stands along the wall, not across the corridor.
	if bounds.size.z > bounds.size.x * 1.3:
		model.rotation.y = PI / 2
		bounds = Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO) * bounds
	var middle := bounds.get_center()
	model.position = Vector3(-middle.x, -bounds.position.y, -bounds.position.z + 0.04)
	var body := StaticBody3D.new()
	body.collision_layer = PROP_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = bounds.size.min(Vector3(1.8, 1.6, 0.9))
	shape.shape = block
	shape.position = Vector3(0, block.size.y / 2, block.size.z / 2 + 0.04)
	body.add_child(shape)
	holder.add_child(body)


## A dried, ragged stain.
static func _blot(random: RandomNumberGenerator) -> ImageTexture:
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 0.025
	noise.fractal_octaves = 4
	for y in 256:
		for x in 256:
			var far := Vector2(x - 128, y - 128).length() / 128.0
			var body := noise.get_noise_2d(x, y) * 1.1 + 0.55 - far * 1.25
			var alpha := clampf(body * 5.0, 0.0, 0.92)
			image.set_pixel(x, y, Color(0.11 + noise.get_noise_2d(y, x) * 0.05, 0.004, 0.004, alpha))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Splinters fly off a struck seal.
func burst(seal: int, big: bool) -> void:
	var shards := CPUParticles3D.new()
	var shard := PrismMesh.new()
	shard.size = Vector3(0.05, 0.11, 0.02)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.3, 0.02, 0.05)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.1, 0.15)
	red.emission_energy_multiplier = 2.0
	shard.material = red
	shards.mesh = shard
	shards.particle_flag_align_y = true
	shards.one_shot = true
	shards.explosiveness = 0.97
	shards.amount = 90 if big else 24
	shards.lifetime = 1.4 if big else 0.8
	shards.direction = Vector3.UP
	shards.spread = 100.0
	shards.initial_velocity_min = 1.5
	shards.initial_velocity_max = 5.5 if big else 3.5
	shards.angular_velocity_max = 720.0
	shards.scale_amount_min = 0.4
	shards.scale_amount_max = 1.6 if big else 1.0
	shards.position = seals[seal].position + Vector3.UP * 1.15
	add_child(shards)
	shards.emitting = true
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.2, 0.2)
	flash.omni_range = 9.0 if big else 5.0
	flash.light_energy = 5.0 if big else 2.5
	flash.position = shards.position
	add_child(flash)
	var fade := flash.create_tween()
	fade.tween_property(flash, "light_energy", 0.0, 0.7 if big else 0.25)
	fade.tween_callback(flash.queue_free)
	get_tree().create_timer(2.0).timeout.connect(shards.queue_free)


## Puts a seal on each of these places (numbers into the S cells).
func place_seals(chosen: PackedInt32Array) -> void:
	for seal in seals:
		seal.queue_free()
	seals.clear()
	var spots := places("S")
	for i in chosen:
		seals.append(_make_seal(spots[i]))


## Whoever looks for the seals hears them hum, the nearer the louder. The hunters do not.
func hum() -> void:
	for seal in seals:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = HorrorSounds.get_sound(&"hum")
		voice.max_distance = HUM_REACH
		voice.unit_size = 5.0
		voice.volume_db = 2.0
		voice.attenuation_filter_cutoff_hz = 2600.0
		voice.position.y = 1.2
		voice.autoplay = true
		seal.add_child(voice)
		seal.set_meta("hum", voice)


func show_chains(seal: int, left: int) -> void:
	var chains: Array = seals[seal].get_meta("chains")
	for i in chains.size():
		chains[i].visible = i < left
	var glow: OmniLight3D = seals[seal].get_meta("glow")
	# Only a seal that was touched shows itself.
	glow.visible = left < HorrorRules.CHAINS and left > 0
	if left == 0:
		(seals[seal].get_meta("core") as Node3D).hide()
		if seals[seal].has_meta("hum"):
			(seals[seal].get_meta("hum") as AudioStreamPlayer3D).stop()


func open_gate() -> void:
	var tween := create_tween()
	tween.tween_property(_gate, "position:y", HEIGHT * 1.5, 2.5)
	if _beacon != null:
		_beacon.light_color = Color(0.25, 1.0, 0.4)
		_beacon.light_energy = 3.0


func _process(delta: float) -> void:
	_time += delta
	_look_wait -= delta
	var camera := get_viewport().get_camera_3d()
	if _look_wait <= 0.0 and camera != null:
		_look_wait = 0.2
		_rest_far_stains(camera.global_position)
	for i in _lamps.size():
		var beat := sin(_time * (7.0 + i) + i * 4.0) * sin(_time * (2.3 + i * 0.4) + i)
		var light := 0.03 if beat > 0.5 else 0.45 + 0.15 * beat
		if _burst.has(i):
			# Dark, then it struggles back.
			var back: float = _burst[i] - _time
			if back <= 0.0:
				_burst.erase(i)
			light *= 0.0 if back > 1.6 else (1.0 if sin(_time * 47.0) * sin(_time * 19.0) > back - 0.7 else 0.0)
		# The light shies away from what goes by under it.
		for at in dread:
			var near := Vector2(at.x - _lamps[i].position.x, at.z - _lamps[i].position.z).length()
			if near < DREAD_REACH:
				var hold := 1.0 - smoothstep(DREAD_REACH * 0.35, DREAD_REACH, near)
				light = lerpf(light, 0.02 if sin(_time * 31.0 + i) * sin(_time * 13.0) < 0.35 else 0.3, hold)
		_lamps[i].light_energy = light


## The lamp nearest ahead of `from` blows out for a while. Returns its place, or INF when there is none in sight.
func burst_lamp(from: Vector3, ahead: Vector3) -> Vector3:
	var best := -1
	var near := 15.0
	for i in _lamps.size():
		var way := _lamps[i].position - from
		var flat := Vector3(way.x, 0.0, way.z)
		if _burst.has(i) or flat.length() < 2.5 or flat.length() > near or flat.normalized().dot(ahead) < 0.5:
			continue
		if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, _lamps[i].position + Vector3.DOWN * 0.3, 1)).is_empty():
			continue
		best = i
		near = flat.length()
	if best < 0:
		return Vector3.INF
	_burst[best] = _time + randf_range(5.0, 9.0)
	_spit(_lamps[best].position + Vector3.DOWN * 0.1, Vector3.DOWN, 26)
	return _lamps[best].position


## Four furrows where claws went over a wall, with sparks and dust. They stay for the hunt.
func scratch(at: Vector3, out: Vector3, slant: float) -> void:
	var mark := Decal.new()
	mark.texture_albedo = _furrows()
	mark.size = Vector3(0.85, 0.35, 0.95)
	var side := out.cross(Vector3.UP).normalized()
	var up := out.cross(side).normalized()
	mark.distance_fade_enabled = true
	mark.distance_fade_begin = 24.0
	add_child(mark)
	mark.global_basis = Basis(side, out, side.cross(out)).orthonormalized().rotated(out, slant)
	mark.global_position = at
	_scratches.append(mark)
	if _scratches.size() > MOST_SCRATCHES:
		(_scratches.pop_front() as Decal).queue_free()
	_spit(at + out * 0.05, (out + up * signf(up.y) * 0.3).normalized(), 18)


static func _furrows() -> ImageTexture:
	if _furrow != null:
		return _furrow
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	var image := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		var t := y / 127.0
		for x in 128:
			var alpha := 0.0
			var deep := 0.0
			for claw in 4:
				# Slightly bent, the middle ones longer.
				var length := 0.48 if claw in [1, 2] else 0.38
				var along := absf(t - 0.5) / length
				if along >= 1.0:
					continue
				var middle := 26.0 + claw * 25.0 + sin(t * 2.6 + claw) * 5.0 + noise.get_noise_2d(claw * 90.0, y * 0.35) * 5.0
				var wide := 4.6 * sqrt(1.0 - along) + noise.get_noise_2d(claw * 50.0 + x * 0.4, y * 1.6) * 1.6
				var off := absf(x - middle)
				alpha = maxf(alpha, 1.0 - smoothstep(wide - 1.0, wide + 1.2, off))
				deep = maxf(deep, 1.0 - smoothstep(0.0, wide * 0.7, off))
			var pale := Color(0.42, 0.39, 0.34)
			image.set_pixel(x, y, Color(pale.lerp(Color(0.025, 0.02, 0.018), deep), alpha))
	image.generate_mipmaps()
	_furrow = ImageTexture.create_from_image(image)
	return _furrow


## Sparks off iron and stone, with a blink of light.
func _spit(at: Vector3, way: Vector3, amount: int) -> void:
	var looks := StandardMaterial3D.new()
	looks.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	looks.albedo_color = Color(3.2, 1.9, 0.8)
	var streak := BoxMesh.new()
	streak.size = Vector3(0.006, 0.07, 0.006)
	streak.material = looks
	var sparks := CPUParticles3D.new()
	sparks.mesh = streak
	sparks.one_shot = true
	sparks.emitting = false
	sparks.explosiveness = 0.9
	sparks.amount = amount
	sparks.lifetime = 0.55
	sparks.direction = way
	sparks.spread = 48.0
	sparks.initial_velocity_min = 1.2
	sparks.initial_velocity_max = 5.0
	sparks.gravity = Vector3.DOWN * 9.0
	sparks.particle_flag_align_y = true
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	sparks.scale_amount_curve = shrink
	var blink := OmniLight3D.new()
	blink.light_color = Color(1.0, 0.72, 0.4)
	blink.light_energy = 1.6
	blink.omni_range = 4.0
	sparks.add_child(blink)
	add_child(sparks)
	sparks.global_position = at
	sparks.emitting = true
	sparks.create_tween().tween_property(blink, "light_energy", 0.0, 0.16)
	get_tree().create_timer(1.0).timeout.connect(sparks.queue_free)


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
	var iron := _surface("rust", Color(0.3, 0.28, 0.27), 1.5)
	iron.metallic = 0.85
	iron.roughness = 0.5
	# It stands in a stone foot, and the chains are bolted to the floor around it.
	var stone_look := _surface("floor", Color(0.24, 0.23, 0.22), 0.9)
	for step: Array in [[0.62, 0.7, 0.16, 0.08], [0.4, 0.5, 0.34, 0.33]]:
		var foot := MeshInstance3D.new()
		var drum := CylinderMesh.new()
		drum.top_radius = step[0]
		drum.bottom_radius = step[1]
		drum.height = step[2]
		drum.radial_segments = 8
		drum.material = stone_look
		foot.mesh = drum
		foot.position.y = step[3]
		seal.add_child(foot)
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
		var bolt := MeshInstance3D.new()
		var plate := BoxMesh.new()
		plate.size = Vector3(0.3, 0.12, 0.3)
		plate.material = iron
		bolt.mesh = plate
		bolt.position = Vector3(0.0, -1.09, 1.02)
		chain.add_child(bolt)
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


## A photographed surface (CC0, see textures/CREDITS.md), laid on in world space.
static func _surface(name: String, tint: Color, scale: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = load("res://horror/textures/%s_colour.jpg" % name)
	material.normal_enabled = true
	material.normal_texture = load("res://horror/textures/%s_normal.jpg" % name)
	material.roughness_texture = load("res://horror/textures/%s_rough.jpg" % name)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	return material
