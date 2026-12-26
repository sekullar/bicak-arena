class_name ArenaMap
extends Node3D
## Base of every map. A map fills `spawn_points` (12, feet position) and builds
## its geometry in `_build`. Solid parts are StaticBody3D on collision layer 1.

## Falling below this height is death.
@export var kill_height := -15.0
## Walls or, on open maps, the edge that flying and shadow walking cannot cross.
@export var half_size := 40.0
## Largest |x| + |z|, for maps with cut corners.
@export var corner_limit := INF
## Highest feet position of a flying fighter.
@export var flight_ceiling := 12.0

var spawn_points: Array[Vector3] = []
## Light of this map in high quality, see Graphics.high_environment. `sun` multiplies the sunlight.
## Without an own mood: late afternoon with haze, dark enough for effects to shine.
var mood := {"sun": 1.9, "ambient": 0.42, "mist": 0.006, "mist_color": Color(1.0, 0.86, 0.70), "cover": 0.62, "clouds": Color(1.0, 0.86, 0.74), "sky": 0.7, "exposure": 0.92, "contrast": 1.2, "saturation": 1.05}
var _world: WorldEnvironment
var _sun: DirectionalLight3D
var _low_look: Environment
var _plain: Array[MeshInstance3D] = []


## Nearest point a body may be at. The height is only limited upwards.
func keep_inside(at: Vector3, margin := 0.45) -> Vector3:
	at.x = clampf(at.x, margin - half_size, half_size - margin)
	at.z = clampf(at.z, margin - half_size, half_size - margin)
	var over := absf(at.x) + absf(at.z) - (corner_limit - margin * sqrt(2.0))
	if over > 0.0:
		at.x -= signf(at.x) * over * 0.5
		at.z -= signf(at.z) * over * 0.5
	at.y = minf(at.y, flight_ceiling)
	return at


func _ready() -> void:
	_build_lighting()
	_build()
	Graphics.changed.connect(_follow_quality)
	_follow_quality()


func _follow_quality() -> void:
	if _world == null:
		return
	_world.environment = Graphics.high_environment(_low_look, mood) if Graphics.high else _low_look
	Graphics.dress_sun(_sun, mood.get("sun", 1.6))
	for visual in _plain:
		var color: Color = (visual.mesh as BoxMesh).material.albedo_color
		visual.material_override = _slab_material(color) if Graphics.high else _drawn_material(color)


## Plain colour with the joints of its slabs.
static func _drawn_material(color: Color) -> ShaderMaterial:
	var material := ToonMaterial.create(color, 0.0, 0.0, 0.0)
	material.set_shader_parameter("gradient_strength", 0.0)
	material.set_shader_parameter("slab_size", 2.0)
	return material


static func _slab_material(color: Color) -> ShaderMaterial:
	# Stone with a last trace of the old paint.
	var paint := color.lerp(Color(0.44, 0.40, 0.35), 0.80).darkened(0.10)
	var material := ToonMaterial.create(paint, 0.0, 0.0, 0.0)
	material.set_shader_parameter("gradient_strength", 0.0)
	return MapKit.with_surface(material, MapKit.Surface.CONCRETE, 0.35, 2.0)


func _build() -> void:
	pass


## Sky, ambient light and sun. Override for a different mood.
func _build_lighting() -> void:
	_add_lighting(Color(0.25, 0.55, 0.95), Color(0.75, 0.9, 1.0), Color.WHITE, Vector3(-52, 35, 0))


func _add_lighting(sky_top: Color, horizon: Color, sun_color: Color, sun_degrees: Vector3,
		sun_energy := 1.0, ambient_energy := 0.8) -> Environment:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = sky_top
	sky_material.sky_horizon_color = horizon
	sky_material.ground_horizon_color = horizon
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = ambient_energy
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	_world = world
	_low_look = environment
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_degrees
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	# Every split draws all fighters again.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	_sun = sun
	return environment


## Ramp whose walkable surface runs from `low` to `high` (rising towards +z).
func _ramp(low: Vector3, high: Vector3, width: float, color: Color, turn: Basis) -> void:
	const THICKNESS := 0.5
	var slope := high - low
	var tilt := Basis(Vector3.RIGHT, -atan2(slope.y, slope.z))
	var center := (low + high) / 2 - tilt.y * THICKNESS / 2
	_box(center, Vector3(width, THICKNESS, slope.length()), color, turn, tilt)


func _box(center: Vector3, size: Vector3, color: Color,
		turn := Basis.IDENTITY, tilt := Basis.IDENTITY) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = Transform3D(turn * tilt, turn * center)

	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	_plain.append(visual)
	add_child(body)
	return body
