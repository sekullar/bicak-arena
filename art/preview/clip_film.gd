extends Node3D
## Characters as they move in the game (left) beside recorded clips (right). After `--`: folder, folder of the
## clips, step between pictures (1 for a film), names of the characters.

const FRAME := 1.0 / 30.0
const ClipSource := preload("res://art/preview/clip_source.gd")
## Stance (perhaps a mixture: other clip and its share) and the blows: clip, speed, mirrored, heavy. `keep`: the weapon rests as in the game.
const CAST := {
	"windy": {"stance": "Crouch_Idle_Loop", "mix": ["Sword_Idle", 0.72], "blows": [["Sword_Regular_A", 1.5, false, false], ["Sword_Regular_A", 1.5, true, false], ["Sword_Attack", 1.4, false, true]]},
	"bulli": {"stance": "Idle_Loop", "keep": true, "both": true, "blows": [["Sword_Regular_A", 0.95, false, false], ["Sword_Regular_B", 0.95, false, false], ["Sword_Attack", 1.0, false, true]]},
	"foxi": {"stance": "Sword_Idle", "blows": [["Sword_Regular_B", 1.3, false, false], ["Sword_Regular_A", 1.3, false, false], ["OverhandThrow", 1.3, false, true]]},
	"fismo": {"stance": "Sword_Idle", "both": true, "blows": [["Sword_Regular_A", 1.1, false, false], ["Sword_Regular_B", 1.1, false, false], ["Sword_Regular_C", 1.1, false, true]]},
	"morvi": {"stance": "Crouch_Idle_Loop", "mix": ["Sword_Idle", 0.72], "blows": [["Sword_Regular_B", 1.4, false, false], ["Sword_Regular_B", 1.4, true, false], ["Sword_Attack", 1.3, true, true]]},
	"drak": {"stance": "Zombie_Idle_Loop", "mix": ["Idle_Loop", 0.7], "blows": [["Zombie_Scratch", 1.3, false, false], ["Melee_Hook", 1.0, true, false], ["Zombie_Scratch", 1.0, true, true]]},
	"zappi": {"stance": "Sword_Idle", "blows": [["Sword_Regular_B", 1.2, false, false], ["Sword_Regular_A", 1.2, false, false], ["Sword_Attack", 1.2, false, true]]},
	"hanz": {"stance": "Sword_Idle", "blows": [["Sword_Regular_A", 1.3, false, false], ["Sword_Regular_B", 1.3, false, false], ["Sword_Attack", 1.3, false, true]]},
	"shad": {"stance": "Crouch_Idle_Loop", "mix": ["Sword_Idle", 0.72], "blows": [["Melee_Hook", 1.1, false, false], ["Sword_Regular_B", 1.4, true, false], ["Sword_Dash_RM", 1.3, false, true]]},
}
const LENGTH := 7.6
const FADE := 0.14
const EYE := Vector3(2.0, 1.7, -5.8)

var _sources: Array[ClipSource] = []
var _camera: Camera3D


func _ready() -> void:
	Engine.max_fps = 14
	var arguments := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1200, 600)
	add_child(ArenaMap.new())
	for path: String in DirAccess.get_files_at(arguments[1]):
		if path.ends_with(".glb"):
			_sources.append(ClipSource.new(arguments[1] + "/" + path, self))
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(300, 300)
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = "shader_type spatial; varying vec3 p; void vertex(){p=VERTEX;} void fragment(){vec2 c=vec2(p.x+0.75,p.z)/1.5; vec2 f=fract(c); float line=step(0.97,max(f.x,f.y)); ALBEDO=mix(mix(vec3(0.30,0.32,0.34),vec3(0.36,0.38,0.40),mod(floor(c.x)+floor(c.y),2.0)),vec3(0.16),line); ROUGHNESS=0.95;}"
	ground.material_override = paint
	add_child(ground)
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.fov = 29
	_camera.position = EYE
	_camera.look_at(Vector3(0, 0.88, 0))
	_camera.make_current()
	for who: String in arguments.slice(3):
		await _film(who, arguments[0], int(arguments[2]))
	get_tree().quit()


func _film(who: String, folder: String, step: int) -> void:
	var cast: Dictionary = CAST[who]
	# Start, clip, speed, ground speed, loops, clip time at the start, mirrored.
	var plan: Array = [[0.0, cast.stance, 1.0, 0.0, true, 0.0, false]]
	var cuts: Array = []
	var starts := [0.7, 1.55, 2.5]
	for i in 3:
		var blow: Array = cast.blows[i]
		var clip: String = blow[0]
		var peak: float = _source(clip).peak(clip)
		var lead := minf(peak / blow[1], 0.38 if blow[3] else 0.26)
		plan.append([starts[i], clip, blow[1], 0.0, clip.ends_with("Loop"), peak - lead * blow[1], blow[2]])
		cuts.append([starts[i] + lead - (0.30 if blow[3] else 0.11), blow[3]])
	plan.append_array([[3.6, cast.stance, 1.0, 0.0, true, 0.0, false], [4.0, "Jog_Fwd_Loop", 0.0, 9.7, true, 0.0, false],
		[4.9, "Sprint_Loop", 0.0, 13.0, true, 0.0, false], [6.0, "Slide_Start", 1.6, 13.0, false, 0.0, false],
		[6.5, "Slide_Loop", 1.0, 9.0, true, 0.0, false], [6.85, "Slide_Exit", 1.2, 5.0, false, 0.0, false], [7.2, cast.stance, 1.0, 0.0, true, 0.0, false]])
	var old: CharacterModel = load("res://art/characters/%s_model.tscn" % who).instantiate()
	var script := GDScript.new()
	script.source_code = "extends \"res://art/characters/%s_model.gd\"\n" % who + FileAccess.get_file_as_string("res://art/preview/clip_wearer.txt")
	if script.reload() != OK:
		get_tree().quit()
		return
	var fresh: Node3D = script.new()
	for model: Node3D in [old, fresh]:
		var place := Node3D.new()
		add_child(place)
		place.add_child(model)
		place.position.x = 1.2 if model == old else -1.2
		model.set_process(false)
	_camera.position = EYE
	for i in 6:
		await get_tree().process_frame
	var way := 0.0
	var speed := 0.0
	# A moment to let the cloth fall.
	for frame in range(-20, roundi(LENGTH / FRAME)):
		var time := maxf(frame * FRAME, 0.0)
		var now := 0
		for i in plan.size():
			if plan[i][0] <= time + 0.001:
				now = i
		speed = move_toward(speed, plan[now][3], 32.0 * FRAME)
		way += speed * FRAME
		_camera.position = EYE + Vector3.FORWARD * way
		var pose := _pose(plan[now], time, cast)
		var fade := smoothstep(0.0, FADE, time - plan[now][0]) if now > 0 else 1.0
		if fade < 1.0:
			pose = ClipSource.mix(_pose(plan[now - 1], time, cast), pose, fade)
		var striking := now in [1, 2, 3]
		var rests: bool = cast.get("keep", false)
		var pace := FRAME / FADE
		fresh.shown = pose
		fresh.keep = move_toward(fresh.keep, 1.0 if rests and not striking else 0.0, pace)
		fresh.carry = move_toward(fresh.carry, 1.0 if plan[now][3] > 0.0 and not rests else 0.0, pace)
		fresh.both = move_toward(fresh.both, 1.0 if cast.get("both", false) and plan[now][3] == 0.0 and (striking or not rests) else 0.0, pace)
		for model: CharacterModel in [old, fresh]:
			for cut: Array in cuts:
				if frame > 0 and absf(time - cut[0]) <= FRAME * 0.5:
					model.play_attack(cut[1])
			model.get_parent().position.z = -way
			model.set_motion(speed, true)
			model._process(FRAME)
		if frame >= 0 and frame % step == 0:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [folder, who, frame], 0.92)
	for model: Node3D in [old, fresh]:
		model.get_parent().queue_free()


func _source(clip: String) -> ClipSource:
	for source in _sources:
		if source.player.has_animation(clip):
			return source
	return null


func _pose(plan: Array, time: float, cast: Dictionary) -> Dictionary:
	var source := _source(plan[1])
	# Longer steps instead of trampling: never more than 1.7 times as fast as recorded.
	var speed: float = plan[2] if plan[2] > 0.0 else clampf(plan[3] / source.pace(plan[1]), 0.8, 1.7)
	var at: float = plan[5] + (time - plan[0]) * speed
	if plan[4]:
		at = fposmod(at, source.player.get_animation(plan[1]).length)
	var pose := source.pose(plan[1], at, plan[6])
	if plan[1] == cast.stance and cast.has("mix"):
		var clip: String = cast.mix[0]
		var other := _source(clip)
		pose = ClipSource.mix(pose, other.pose(clip, fposmod(time, other.player.get_animation(clip).length)), cast.mix[1])
	return pose
