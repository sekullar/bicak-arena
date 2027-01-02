extends Node
## Autoload "Graphics": switches between the cartoon look (low) and the realistic one (high).
## Low is exactly the original game. High replaces the code of the shared shaders, so that all
## materials follow at once, and dresses the light and sky of the arenas. Medium is the realistic look without
## its most expensive parts.

signal changed

enum { LOW, MEDIUM, HIGH }

const SETTINGS_PATH := "user://grafik.cfg"
const LAYERS := "res://art/surfaces"
const ANCHOR := "global uniform sampler2DArray surface_details"

const TOON: Shader = preload("res://art/toon/toon.gdshader")
const FUR: Shader = preload("res://art/high/fur.gdshader")
## Layers of hair per quality.
const FUR_SHELLS: Array[int] = [0, 4, 10]
const SKY: Shader = preload("res://art/high/sky.gdshader")
## Own code for high quality.
const REPLACED := {
	"res://art/toon/toon.gdshader": "res://art/high/surface.gdshader",
	"res://art/toon/slash.gdshader": "res://art/high/slash.gdshader",
	"res://art/effects/fire_beam_core.gdshader": "res://art/high/beam.gdshader",
	"res://art/effects/toon_flame_plate.gdshader": "res://art/high/flame.gdshader",
	"res://art/effects/lava_pool.gdshader": "res://art/high/lava.gdshader",
	"res://art/effects/dust_puff.gdshader": "res://art/high/puff.gdshader",
}
## The same drawing, but shining and without dark borders: [glow, what is left of the dark parts, soft edge in metres].
const SHINING := {
	"res://art/effects/fox_sigil.gdshader": [2.2, 0.25, 0.0],
	"res://art/effects/ground_cracks.gdshader": [3.5, 1.0, 0.0],
	"res://art/effects/ground_warning.gdshader": [1.0, 0.8, 0.0],
	"res://art/effects/morvi_sigil.gdshader": [2.4, 0.5, 0.0],
	"res://art/effects/morvi_slash.gdshader": [2.6, 0.5, 0.0],
	"res://art/effects/morvi_stream.gdshader": [2.2, 0.6, 0.4],
	"res://art/effects/scythe_cracks.gdshader": [3.5, 1.0, 0.0],
	"res://art/effects/shadow_crescent.gdshader": [2.4, 0.4, 0.0],
	"res://art/effects/shockwave_ring.gdshader": [2.4, 0.0, 0.0],
	"res://art/effects/wind_swirl.gdshader": [0.7, 0.0, 0.5],
}

## Shared effect materials that become smoke (0) or fire (brightness).
const VAPOR: Shader = preload("res://art/high/vapor.gdshader")
const VAPORS := {
	"effect_puff_white_toon": 0.0, "effect_puff_dust_toon": 0.0, "foxi_violet_smoke_toon": 0.0,
	"foxi_violet_dark_smoke_toon": 0.0, "fismo_soot_toon": 0.0,
	"effect_fire_horn_toon": 3.5, "effect_fire_streak_toon": 4.5, "fismo_flame_yellow_toon": 4.5, "fismo_beam_ball_toon": 5.0,
}

## LOW, MEDIUM or HIGH; change it with set_level.
var level := LOW
## The realistic look, in medium and high quality.
var high := false
var display := DisplaySettings.new()
## Made when somebody first asks: it knows the whole game, and everything this script names loads before the first picture.
var performance: Node:
	get:
		if performance == null:
			performance = load("res://scripts/graphics/performance_log.gd").new()
			add_child(performance)
		return performance
## Strength of all camera shaking, 0 to 1.5.
var shake := 1.0
var _low_codes: Dictionary[String, String] = {}
var _high_codes: Dictionary[String, String] = {}
var _shaders: Dictionary[String, Shader] = {}
var _details: Texture2DArray
var _wanted := LOW
## The levels that were in use since the start of the game.
var _seen: Dictionary[int, bool] = {}
var _layer_files: Array = []
var _layers: Array[Image] = []
## The task that reads the layers, -1 for none.
var _reading := -1
## Every material with a drawn outline; high quality takes the outline off, which halves the drawing.
var _outlined: Array[WeakRef] = []
var _tidy_at := 512
var _leaving := false

## Longest wait for files that still load when the player closes the game.
const LEAVE_SECONDS := 10.0


func _ready() -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)
	display.name = "Display"
	add_child(display)
	display.read(settings)
	shake = clampf(float(settings.get_value("grafik", "sarsinti", 1.0)), 0.0, 1.5)
	# Laptops without an own graphics card start with the light version.
	var strong := RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	# Up to 1.0.2 only high or not was stored.
	var wanted := clampi(int(settings.get_value("grafik", "seviye", HIGH if settings.get_value("grafik", "yuksek", strong) else LOW)), LOW, HIGH)
	if DisplayServer.get_name() == "headless":
		wanted = LOW
	if OS.has_environment("BICAK_GRAFIK"):
		wanted = maxi(["dusuk", "orta", "yuksek"].find(OS.get_environment("BICAK_GRAFIK")), LOW)
	_wanted = wanted
	get_tree().auto_accept_quit = false
	# At the start of the game the first picture comes before the work, see Passage.
	if get_tree().current_scene is Passage:
		display.apply()
	else:
		settle()


## Takes on the quality that the settings ask for.
func settle() -> void:
	set_level(_wanted)
	display.apply()


## Reads the surfaces of the realistic look beside the game, so that `settle` does not have to.
func prepare() -> void:
	if _wanted == LOW or _details != null or _reading >= 0:
		return
	_find_layers()
	_reading = WorkerThreadPool.add_group_task(_read_layer, _layer_files.size())


func is_prepared() -> bool:
	return _reading < 0 or WorkerThreadPool.is_group_task_completed(_reading)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		leave_game()


## Closes the game as soon as nothing loads any more, see BackgroundLoads.
func leave_game() -> void:
	if _leaving:
		return
	_leaving = true
	var until := Time.get_ticks_msec() + int(LEAVE_SECONDS * 1000.0)
	BackgroundLoads.closed = true
	# Nothing may start anything new.
	get_tree().paused = true
	while (BackgroundLoads.any_loading() or not is_prepared()) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	if not BackgroundLoads.any_loading():
		BackgroundLoads.collect()
	get_tree().quit()


func save() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var settings := ConfigFile.new()
	settings.set_value("grafik", "seviye", level)
	display.write(settings)
	settings.set_value("grafik", "sarsinti", shake)
	settings.save(SETTINGS_PATH)


func set_high(on: bool) -> void:
	set_level(HIGH if on else LOW)


## The graphics card prepares everything anew when a level is seen for the first time since the start, and on every way
## between the drawn look and the realistic one.
func is_slow(wanted: int) -> bool:
	return wanted != level and (not _seen.has(wanted) or (wanted == LOW) != (level == LOW))


func set_level(wanted: int) -> void:
	_seen[wanted] = true
	if wanted == level:
		return
	level = wanted
	var on := level != LOW
	high = on
	if on and _details == null:
		_load_details()
	if _shaders.is_empty():
		_read_shaders()
	for path in _shaders:
		var code := _high_codes[path] if on else _low_codes[path]
		if _shaders[path].code != code:
			_shaders[path].code = code
	if EffectCache._meshes.has("particle_puff_mesh"):
		(EffectCache._meshes["particle_puff_mesh"] as SphereMesh).material = EffectCache.get_particle_puff_mat()
	_tidy_outlines()
	for reference in _outlined:
		var material: ShaderMaterial = reference.get_ref()
		material.next_pass = null if on else outline_of(material)
		dress_fur(material)
	for key: String in EffectCache._materials:
		light_up(key, EffectCache._materials[key])
	RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_HIGH if level == HIGH else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	display.apply()
	changed.emit()


func register_outline(material: ShaderMaterial, outline: ShaderMaterial) -> void:
	material.set_meta("outline", outline)
	_outlined.append(weakref(material))
	if _outlined.size() > _tidy_at:
		_tidy_outlines()
	if high:
		material.next_pass = null


## In high quality fur takes the place of the drawn outline.
func dress_fur(material: ShaderMaterial) -> void:
	if not high or not material.has_meta("fur_length"):
		return
	var below: ShaderMaterial = material
	var shells := FUR_SHELLS[level]
	for i in shells:
		var hairs := ShaderMaterial.new()
		hairs.shader = FUR
		for name: String in ["albedo_color", "gradient_strength", "gradient_min_y", "gradient_max_y", "gradient_bottom_tint", "gradient_top_tint"]:
			var value: Variant = material.get_shader_parameter(name)
			if value != null:
				hairs.set_shader_parameter(name, value)
		hairs.set_shader_parameter("fur_length", material.get_meta("fur_length"))
		hairs.set_shader_parameter("shell", (i + 1.0) / shells)
		below.next_pass = hairs
		below = hairs


func outline_of(material: ShaderMaterial) -> ShaderMaterial:
	return material.get_meta("outline") if material.has_meta("outline") else null


func _tidy_outlines() -> void:
	_outlined = _outlined.filter(func(reference: WeakRef) -> bool: return reference.get_ref() != null)
	_tidy_at = maxi(512, _outlined.size() * 2)


func _read_shaders() -> void:
	for path: String in REPLACED.keys() + SHINING.keys():
		var shader: Shader = load(path)
		_shaders[path] = shader
		_low_codes[path] = shader.code
		_high_codes[path] = (load(REPLACED[path]) as Shader).code if REPLACED.has(path) else _shining(shader.code, SHINING[path])


static func _shining(code: String, look: Array) -> String:
	var head := code.find(";", code.find("render_mode")) + 1
	var end := code.rfind("}")
	var soft := "" if look[2] <= 0.0 \
			else "\n\tfx_out.a *= fx_soft(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z, %.2f);" % look[2]
	return code.substr(0, head) + "\n#include \"res://art/high/fx.gdshaderinc\"\n" + code.substr(head, end - head) \
			+ "\n\tvec4 fx_out = fx_shine(ALBEDO, ALPHA, %.2f, %.2f);%s\n\tALBEDO = fx_out.rgb;\n\tALPHA = fx_out.a;\n}\n" \
			% [look[0], look[1], soft]


## Plain glowing particles get more light than the screen can show, which makes them bloom.
func light_up(key: String, material: Material) -> void:
	if VAPORS.has(key):
		(material as ShaderMaterial).shader = VAPOR if high else TOON
		material.set_shader_parameter("fire", VAPORS[key])
		return
	if key.begins_with("effect_rock"):
		MapKit.with_surface(material as ShaderMaterial, MapKit.Surface.ROCK, 0.6, 0.0, 1.8)
		return
	var plain := material as StandardMaterial3D
	if plain != null and plain.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and plain.vertex_color_use_as_albedo:
		plain.albedo_color = Color(2.6, 2.6, 2.6) if high else Color.WHITE


func _find_layers() -> void:
	_layer_files = Array(DirAccess.get_files_at(LAYERS)).filter(func(file: String) -> bool: return file.ends_with(".layer"))
	_layer_files.sort()
	_layers.resize(_layer_files.size())


func _read_layer(index: int) -> void:
	var file: String = _layer_files[index]
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(LAYERS + "/" + file)) != OK:
		push_error("Kaplama okunamadı: " + file)
		image = Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.5, 0.7, 0.5, 0.5))
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	_layers[index] = image


func _load_details() -> void:
	if _reading >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_reading)
		_reading = -1
	else:
		_find_layers()
		for index in _layer_files.size():
			_read_layer(index)
	_details = Texture2DArray.new()
	_details.create_from_images(_layers)
	_layers.clear()
	RenderingServer.global_shader_parameter_set("surface_details", _details)


#region Light and sky

## Look for the high quality made from the original one of a map.
func high_environment(low: Environment, mood: Dictionary) -> Environment:
	var look: Environment = low.duplicate()
	var old := low.sky.sky_material as ProceduralSkyMaterial if low.sky != null else null
	if old != null:
		var material := ShaderMaterial.new()
		material.shader = SKY
		material.set_shader_parameter("top_color", old.sky_top_color)
		material.set_shader_parameter("horizon_color", old.sky_horizon_color)
		material.set_shader_parameter("ground_color", old.ground_bottom_color)
		material.set_shader_parameter("cloud_color", mood.get("clouds", Color.WHITE))
		material.set_shader_parameter("cloud_cover", mood.get("cover", 0.5))
		material.set_shader_parameter("stars", mood.get("stars", 0.0))
		material.set_shader_parameter("energy", mood.get("sky", 1.0))
		var sky := Sky.new()
		sky.sky_material = material
		sky.radiance_size = Sky.RADIANCE_SIZE_256
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		look.sky = sky
	look.ambient_light_energy = mood.get("ambient", 1.0)
	look.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if old != null else Environment.REFLECTION_SOURCE_BG
	look.tonemap_mode = Environment.TONE_MAPPER_AGX
	look.tonemap_exposure = mood.get("exposure", 1.15)
	look.ssao_enabled = true
	look.ssao_radius = 1.6
	look.ssao_intensity = 2.6
	look.ssao_light_affect = 0.15
	look.ssil_enabled = level == HIGH
	look.ssil_intensity = 1.3
	look.ssil_radius = 6.0
	look.glow_enabled = true
	look.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	look.glow_intensity = 0.75
	look.glow_strength = 1.0
	look.glow_bloom = 0.03
	look.glow_hdr_threshold = 1.05
	look.glow_hdr_scale = 2.0
	look.adjustment_enabled = true
	look.adjustment_contrast = mood.get("contrast", 1.12)
	look.adjustment_saturation = mood.get("saturation", 1.18)
	if mood.has("mist") and level == MEDIUM:
		# Plain haze costs nothing beside the lit one.
		look.fog_enabled = true
		look.fog_light_color = (mood.get("mist_color", Color.WHITE) as Color).darkened(0.35)
		look.fog_density = mood.mist * 0.6
		look.fog_sky_affect = 0.25
	elif mood.has("mist"):
		look.fog_enabled = false
		look.volumetric_fog_enabled = true
		look.volumetric_fog_density = mood.mist
		look.volumetric_fog_albedo = mood.get("mist_color", Color.WHITE)
		look.volumetric_fog_anisotropy = 0.65
		look.volumetric_fog_length = 90.0
		look.volumetric_fog_ambient_inject = 0.35
		look.volumetric_fog_sky_affect = 0.25
	look.ssr_enabled = mood.get("mirrors", false) and level == HIGH
	return look


## Small stages in the menu, which have their own light.
func follow(world: WorldEnvironment, low: Environment, ambient := 0.8) -> void:
	var apply := func() -> void:
		world.environment = low
		if high:
			var look := high_environment(low, {"cover": 0.0, "ambient": ambient, "exposure": 1.2})
			if low.sky != null:
				look.sky = low.sky
			look.ssil_enabled = false
			world.environment = look
	changed.connect(apply)
	# A lambda does not notice by itself that the stage is gone.
	world.tree_exiting.connect(func() -> void:
		if changed.is_connected(apply):
			changed.disconnect(apply))
	apply.call()


func dress_sun(sun: DirectionalLight3D, energy: float) -> void:
	if not sun.has_meta("low"):
		sun.set_meta("low", [sun.light_energy, sun.directional_shadow_mode, sun.light_angular_distance])
	var low: Array = sun.get_meta("low")
	sun.light_energy = low[0] * energy if high else low[0]
	sun.directional_shadow_mode = low[1]
	sun.light_angular_distance = 0.6 if high else low[2]
	sun.directional_shadow_max_distance = 70.0 if high else 90.0
	# Thin cloth would otherwise throw dotted shadows on itself.
	sun.shadow_normal_bias = 4.0 if high else 2.0
	sun.shadow_blur = 1.2 if high else 1.0
	sun.light_volumetric_fog_energy = 1.6

#endregion
