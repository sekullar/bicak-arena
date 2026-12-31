class_name GroundBlow
extends Node3D
## A heavy blow meets the ground: it cracks, stones and dust fly, light flares up, and something of the character
## opens over the cracks like a flower. Purely visual.

const SECONDS := 2.6
const BLOOM_SECONDS := 0.95
## More of them at once would only cover the ground; the oldest one gives way.
const MOST := 10
## How far below the feet the ground may be.
const REACH := 0.7
const WORLD := 1

## Stones, dust and bits fly only this near to the eyes, and for so many blows within a second; the others show
## cracks, bloom and light. With twelve fighters around everything else would cost too much.
const NEAR := 12.0
const RICH := 3

static var _all: Array[GroundBlow] = []
## Moments of the latest rich blows.
static var _rich: Array[int] = []

var _crack := ShaderMaterial.new()
var _bloom := ShaderMaterial.new()
var _flower: MeshInstance3D
var _age := 0.0
var _life := SECONDS


## Looks for the ground `ahead` of `feet`. Returns null when the blow meets nothing, as in a jump or over an edge.
static func land(stage: Node3D, feet: Vector3, forward: Vector3, ahead: float, theme: Dictionary) -> GroundBlow:
	var space := stage.get_world_3d().direct_space_state
	var chest := feet + Vector3.UP * 0.9
	var way := Vector3(forward.x, 0.0, forward.z).normalized()
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + way * (ahead + 0.3), WORLD))
	if not wall.is_empty():
		ahead = maxf(chest.distance_to(wall.position) - 0.3, 0.2)
	var radius: float = 0.75 + 0.85 * (theme.force as float)
	var hit := _ground(space, chest + way * ahead)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.6:
		return null
	# Cracks must not hang in the air beside an edge.
	var turn := Basis(Quaternion(Vector3.UP, hit.normal))
	while not _is_even(space, hit, turn, radius * 0.8):
		radius *= 0.72
		if radius < 0.6:
			return null
	var blow := GroundBlow.new()
	stage.add_child(blow)
	blow.global_transform = Transform3D(turn, hit.position)
	blow._start(theme, radius)
	return blow


## Whether the ground goes on as a plane in all directions.
static func _is_even(space: PhysicsDirectSpaceState3D, hit: Dictionary, turn: Basis, reach: float) -> bool:
	for i in 6:
		var side := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0)
		var beside := _ground(space, (hit.position as Vector3) + side * reach + Vector3.UP * 0.9)
		if beside.is_empty() or absf(((beside.position as Vector3) - hit.position).dot(hit.normal)) > 0.12:
			return false
	return true


static func _ground(space: PhysicsDirectSpaceState3D, from: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (0.9 + REACH), WORLD))


func _start(theme: Dictionary, radius: float, shaking := true) -> void:
	_all = _all.filter(func(one: GroundBlow) -> bool: return is_instance_valid(one))
	_all.append(self)
	if _all.size() > MOST:
		(_all.pop_front() as GroundBlow).queue_free()
	var color: Color = theme.color
	_crack.shader = EffectCache.GROUND_CRACKS_SHADER
	_crack.set_shader_parameter("seed", randf() * TAU)
	_crack.set_shader_parameter("lava_color", color)
	_crack.set_shader_parameter("scorch_color", Color(0.20, 0.17, 0.17).lerp(color, 0.10))
	_crack.set_shader_parameter("spread", 0.0)
	_crack.set_shader_parameter("rings", 0.0)
	var cracks := MeshInstance3D.new()
	cracks.mesh = EffectCache.get_unit_floor_quad()
	cracks.material_override = _crack
	# Several of them on one spot must not flicker.
	cracks.position.y = 0.022 + randf() * 0.012
	cracks.rotation.y = randf() * TAU
	cracks.scale = Vector3(radius, 1.0, radius)
	cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cracks)
	_bloom.shader = preload("res://art/effects/ground_bloom.gdshader")
	_bloom.set_shader_parameter("shape", theme.shape)
	_bloom.set_shader_parameter("tint", color)
	_bloom.set_shader_parameter("broad", theme.width)
	_bloom.set_shader_parameter("twist", theme.twist)
	_bloom.set_shader_parameter("glow", 1.0 if Graphics.high else 0.45)
	_flower = MeshInstance3D.new()
	_flower.mesh = _flower_mesh(theme.leaves)
	_flower.material_override = _bloom
	_flower.scale = Vector3.ONE * radius * 0.82
	_flower.position.y = 0.03
	_flower.rotation.y = randf() * TAU
	_flower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flower.custom_aabb = AABB(Vector3(-1.6, -0.2, -1.6), Vector3(3.2, 1.8, 3.2))
	add_child(_flower)
	_show()
	if not Graphics.high:
		_life = 1.6
		return
	var force: float = theme.force
	var look := {"color": color, "light": 3.0 + 4.0 * force, "flare": 0.35, "shake": 0.45 * force if shaking else 0.0}
	var rich := _may_be_rich()
	if rich:
		look.merge({"smoke": int(2 + 4 * force), "tint": HighFx.DUST, "debris": int(6 + 20 * force), "sparks": int(10 + 16 * force)})
	HighFx.burst(get_parent(), global_position, look, radius * 0.7)
	if rich:
		Petals.burst(get_parent(), global_position + global_basis.y * 0.15, Vector3.UP * 0.8, theme, int(10 + 10 * force), 4.2, radius * 0.4)


func _may_be_rich() -> bool:
	var eye := get_viewport().get_camera_3d()
	if eye != null and eye.global_position.distance_to(global_position) > NEAR:
		return false
	var now := Time.get_ticks_msec()
	_rich = _rich.filter(func(moment: int) -> bool: return now - moment < 1000)
	if _rich.size() >= RICH:
		return false
	_rich.append(now)
	return true


## Two rings of narrow strips; the shader bends and opens them.
static func _flower_mesh(leaves: int) -> Mesh:
	return EffectCache.mesh("ground_bloom_%d" % leaves, func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const STEPS := 7
		for ring in 2:
			for leaf in leaves:
				st.set_color(Color((leaf + 0.5 * ring) / leaves, ring, 0.0))
				for i in STEPS:
					for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
						st.set_uv(Vector2(corner.x, float(i + corner.y) / STEPS))
						st.add_vertex(Vector3(corner.x - 0.5, float(i + corner.y) / STEPS, 0.0))
		return st.commit())


func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	_show()


func _show() -> void:
	_crack.set_shader_parameter("spread", 1.0 - pow(1.0 - clampf(_age / 0.16, 0.0, 1.0), 2.5))
	_crack.set_shader_parameter("glow_strength", lerpf(2.0 if Graphics.high else 1.3, 0.15, clampf(_age / 1.3, 0.0, 1.0)))
	_crack.set_shader_parameter("alpha_mul", clampf((_life - _age) / 0.7, 0.0, 1.0))
	var bloom := _age / BLOOM_SECONDS
	_flower.visible = bloom < 1.0
	if _flower.visible:
		# Bursts open, swings a little past and settles.
		var t := clampf(_age / 0.34, 0.0, 1.0)
		_bloom.set_shader_parameter("open", clampf(1.0 - pow(1.0 - t, 3.0) + 0.10 * sin(t * PI), 0.0, 1.0))
		_bloom.set_shader_parameter("left", 1.0 - smoothstep(0.34, 1.0, bloom))


func _exit_tree() -> void:
	_all.erase(self)
