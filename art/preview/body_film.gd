extends Node3D
## Characters side by side going through all their movements, as numbered pictures, 30 for every second.
## After `--`: folder, seconds, then model names (all without any).

const FRAME := 1.0 / 30.0
## Movements after two quick cuts and a heavy one: name, length, pause before the next.
const PLAYS := {
	"windy": [["crouch", 0.4], ["cast", 0.5], ["cast_big", 0.8]],
	"bulli": [["roar", 0.7], ["charge", 0.65], ["lift", 1.05]],
	"foxi": [["decoy", 0.5], ["vanish", 0.45], ["shadow", 0.8]],
	"fismo": [["erupt", 0.6], ["slam", 0.75], ["beam", 1.0]],
	"morvi": [["phase", 0.4], ["flurry", 0.6], ["soul_crow", 0.8]],
	"drak": [["claws", 0.45], ["pounce", 0.8], ["feast", 0.9]],
	"zappi": [["orb", 0.45], ["thunder", 0.5], ["bounce", 0.75]],
	"hanz": [["iai", 0.5], ["twin_cut", 0.75], ["dragon", 1.9]],
	"shad": [["claws", 0.45], ["sharpen", 0.55], ["umbra", 0.9]],
}


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var names := arguments.slice(2)
	if names.is_empty():
		names = PackedStringArray(PLAYS.keys())
	add_child(ArenaMap.new())
	var columns := ceili(sqrt(names.size()))
	var rows := ceili(names.size() / float(columns))
	var models: Array[CharacterModel] = []
	for i in names.size():
		var model: CharacterModel = load("res://art/characters/%s_model.tscn" % names[i]).instantiate()
		var place := Node3D.new()
		add_child(place)
		place.add_child(model)
		place.position = Vector3((i % columns) * 4.4, -(i / columns) * 2.9, 0.0)
		place.rotation.y = PI + 0.55
		model.set_process(false)
		models.append(model)
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows * 2.9
	camera.position = Vector3((columns - 1) * 2.2, 1.2 - (rows - 1) * 1.45, 14.0)
	get_window().size = Vector2i(1280, 720)
	for i in 8:
		await get_tree().process_frame
	for frame in roundi(float(arguments[1]) / FRAME):
		for i in models.size():
			_direct(models[i], PLAYS[names[i]], frame * FRAME)
			for step in 2:
				models[i]._process(FRAME * 0.5)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [arguments[0], frame], 0.92)
	get_tree().quit()


func _direct(model: CharacterModel, play: Array, time: float) -> void:
	var starts := [1.0, 1.4, 2.2]
	for i in starts.size():
		if absf(time - starts[i]) < FRAME * 0.5:
			model.play_attack(i == 2)
	var at := 3.9
	for move: Array in play:
		if absf(time - at) < FRAME * 0.5:
			model.play_gesture(StringName(move[0]), move[1])
		at += 1.7
	model.set_motion(11.0 if time > at + 0.4 else 0.0, true)
