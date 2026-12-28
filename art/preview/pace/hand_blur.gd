extends CompositorEffect
## Motion blur of whatever moves right in front of the eye: hands and weapon. The rest of the picture stays sharp,
## also while the player looks around, because the hands turn with the camera. For comparison only.

## Shutter time in seconds. The blur is as long at 60 pictures a second as at 240.
var shutter := 1.0 / 150.0

const TILE := 16
const HEAD := """#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(push_constant, std430) uniform Params { vec2 size; float scale; float near_depth; float longest; float seed; vec2 pad; } p;
"""
## Longest movement of near things in every tile.
const TILES := HEAD + """
layout(set = 0, binding = 0) uniform sampler2D velocity;
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(rgba16f, set = 0, binding = 2) uniform writeonly image2D tiles;
void main() {
	ivec2 tile = ivec2(gl_GlobalInvocationID.xy);
	vec2 best = vec2(0.0);
	for (int y = 0; y < 16; y += 2) for (int x = 0; x < 16; x += 2) {
		ivec2 at = min(tile * 16 + ivec2(x, y), ivec2(p.size) - 1);
		if (texelFetch(depth, at, 0).r < p.near_depth) continue;
		vec2 v = texelFetch(velocity, at, 0).xy * p.size * p.scale;
		if (dot(v, v) > dot(best, best)) best = v;
	}
	float l = length(best);
	if (l > p.longest) best *= p.longest / l;
	imageStore(tiles, tile, vec4(best, 0.0, 0.0));
}
"""
const GATHER := HEAD + """
layout(set = 0, binding = 0) uniform sampler2D velocity;
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(set = 0, binding = 2) uniform sampler2D tiles;
layout(set = 0, binding = 3) uniform sampler2D color;
layout(rgba16f, set = 0, binding = 4) uniform writeonly image2D result;
vec2 moved(ivec2 at) {
	if (texelFetch(depth, at, 0).r < p.near_depth) return vec2(0.0);
	vec2 v = texelFetch(velocity, at, 0).xy * p.size * p.scale;
	float l = length(v);
	return l > p.longest ? v * p.longest / l : v;
}
vec3 squeeze(vec3 c) { return c / (1.0 + max(c.r, max(c.g, c.b))); }
vec3 release(vec3 c) { return c / max(1.0 - max(c.r, max(c.g, c.b)), 0.02); }
void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(at, ivec2(p.size)))) return;
	vec4 here = texelFetch(color, at, 0);
	ivec2 tile = at / 16;
	ivec2 last = textureSize(tiles, 0) - 1;
	vec2 way = vec2(0.0);
	int reach = int(ceil(p.longest * 0.5 / 16.0));
	for (int y = -reach; y <= reach; y++) for (int x = -reach; x <= reach; x++) {
		vec2 v = texelFetch(tiles, clamp(tile + ivec2(x, y), ivec2(0), last), 0).xy;
		if (dot(v, v) <= dot(way, way)) continue;
		// Only a tile whose movement can come as far as here counts.
		vec2 off = abs(vec2(x, y)) * 16.0 - 16.0;
		if (all(lessThanEqual(max(off, vec2(0.0)), abs(v) * 0.5 + 16.0))) way = v;
	}
	if (dot(way, way) < 1.0) { imageStore(result, at, here); return; }
	bool own_near = texelFetch(depth, at, 0).r >= p.near_depth;
	float own = length(moved(at));
	float noise = fract(52.9829189 * fract(dot(vec2(at), vec2(0.06711056, 0.00583715)))) - 0.5;
	vec3 sum = vec3(0.0);
	float total = 0.0;
	// Bright edges must not outweigh the rest, so light is squeezed before it is mixed.
	int count = int(clamp(length(way) / 2.5, 8.0, 40.0));
	for (int i = 0; i < count; i++) {
		float t = (float(i) + 0.5 + noise) / float(count) - 0.5;
		ivec2 to = clamp(at + ivec2(round(way * t)), ivec2(0), ivec2(p.size) - 1);
		bool near = texelFetch(depth, to, 0).r >= p.near_depth;
		float away = length(way * t);
		float weight;
		// A near thing covers this place as long as its own movement reaches it.
		if (near) weight = smoothstep(-1.0, 1.0, length(moved(to)) * 0.5 - away + 0.5);
		// What lies behind shows wherever the hand was only part of the time.
		else weight = own_near ? smoothstep(0.0, 2.0, own * 0.5 - away + 1.0) : 1.0;
		sum += squeeze(near || own_near ? texelFetch(color, to, 0).rgb : here.rgb) * weight;
		total += weight;
		if (near && weight < 1.0 && !own_near) { sum += squeeze(here.rgb) * (1.0 - weight); total += 1.0 - weight; }
	}
	imageStore(result, at, total > 0.01 ? vec4(release(sum / total), here.a) : here);
}
"""
const BACK := HEAD + """
layout(set = 0, binding = 0) uniform sampler2D blurred;
layout(rgba16f, set = 0, binding = 1) uniform writeonly image2D color;
void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (all(lessThan(at, ivec2(p.size)))) imageStore(color, at, texelFetch(blurred, at, 0));
}
"""

var _rd: RenderingDevice
var _shaders: Array[RID] = []
var _pipelines: Array[RID] = []
var _sampler: RID
var _before := 0
## Fixed time between pictures for films; 0 uses the clock.
var fixed_delta := 0.0
## Near plane of the camera; the projection given to effects is already turned around, so it cannot tell.
var near_plane := 0.015
var _broken := false


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	needs_motion_vectors = true
	access_resolved_color = true
	access_resolved_depth = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd != null:
		for rid in _shaders:
			_rd.free_rid(rid)
		if _sampler.is_valid():
			_rd.free_rid(_sampler)


func _build() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		_broken = true
		return
	for code: String in [TILES, GATHER, BACK]:
		var source := RDShaderSource.new()
		source.source_compute = code
		var spirv := _rd.shader_compile_spirv_from_source(source)
		if spirv.compile_error_compute != "":
			push_error(spirv.compile_error_compute)
			_broken = true
			return
		_shaders.append(_rd.shader_create_from_spirv(spirv))
		_pipelines.append(_rd.compute_pipeline_create(_shaders[-1]))
	_sampler = _rd.sampler_create(RDSamplerState.new())


func _render_callback(_type: int, data: RenderData) -> void:
	if _rd == null and not _broken:
		_build()
	if _broken:
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var size := buffers.get_internal_size()
	if size.x == 0:
		return
	var now := Time.get_ticks_usec()
	var delta := fixed_delta if fixed_delta > 0.0 else clampf((now - _before) / 1e6, 0.001, 0.05)
	_before = now
	var tiles := Vector2i(ceili(size.x / float(TILE)), ceili(size.y / float(TILE)))
	var usage := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	var kind := RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	var tile_map := buffers.create_texture(&"hand_blur", &"tiles", kind, usage, RenderingDevice.TEXTURE_SAMPLES_1, tiles, 1, 1, true, false)
	var blurred := buffers.create_texture(&"hand_blur", &"blurred", kind, usage, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var color := buffers.get_color_layer(0)
	var depth := buffers.get_depth_layer(0)
	var velocity := buffers.get_velocity_layer(0)
	# Depth runs from 1 at the near plane to 0; things closer than 0.8 m are hands.
	var push := PackedFloat32Array([size.x, size.y, minf(shutter / delta, 3.0), near_plane / 0.8, size.y * 0.075, 0.0, 0.0, 0.0]).to_byte_array()
	_run(0, push, tiles, [_read(0, velocity), _read(1, depth), _write(2, tile_map)])
	_run(1, push, size, [_read(0, velocity), _read(1, depth), _read(2, tile_map), _read(3, color), _write(4, blurred)])
	_run(2, push, size, [_read(0, blurred), _write(1, color)])


func _run(index: int, push: PackedByteArray, size: Vector2i, uniforms: Array[RDUniform]) -> void:
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipelines[index])
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_shaders[index], 0, uniforms), 0)
	_rd.compute_list_set_push_constant(list, push, push.size())
	_rd.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	_rd.compute_list_end()


func _read(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	uniform.binding = binding
	uniform.add_id(_sampler)
	uniform.add_id(texture)
	return uniform


func _write(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = binding
	uniform.add_id(texture)
	return uniform
