extends Node3D
## The wolf with the older movements (left) and with Mixamo's (right), side by side.
## godot --path . --write-movie OUT.avi --fixed-fps 30 res://art/preview/mixamo_shot.tscn

## label, seconds, speed, what is set at its start
const SCENES := [
	["DURUS", 3.0, 0.0, {}], ["YURUME", 3.0, 2.0, {}], ["KOSMA", 3.0, 5.0, {}],
	["PENCE SAG", 1.6, 0.0, {"swipe": 0.0, "swipe_hand": 1.0}], ["PENCE SOL", 1.6, 0.0, {"swipe": 0.0, "swipe_hand": -1.0}],
	["PENCE SAG", 1.6, 0.0, {"swipe": 0.0, "swipe_hand": 1.0}], ["ATILMA", 2.2, 0.0, {"pounce": 0.0}],
	["ATILMA", 2.2, 0.0, {"pounce": 0.0}],
]


func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.22, 0.24, 0.27)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(30, 30)
	add_child(floor_)
	var camera := Camera3D.new()
	camera.fov = 40
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.7, -7.0), Vector3(0, 1.0, 0))
	var wolves: Array[HorrorCreature] = []
	# Seen from -z, +x is the left of the picture.
	for side: float in [1.0, -1.0]:
		var creature := HorrorCreature.new(true)
		add_child(creature)
		creature.position.x = side * 1.7
		creature.heading = Vector3(side * 0.55, 0, -0.83)
		creature.snap()
		wolves.append(creature)
		var label := Label3D.new()
		label.text = "ESKI" if side > 0.0 else "YENI (Mixamo)"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(side * 1.7, 2.7, 0)
		label.font_size = 64
		add_child(label)
	wolves[0]._clips = HorrorClips.new(wolves[0]._skeleton, ["res://horror/models/kurt_anim.glb"], 2.1)
	var title := Label3D.new()
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.position = Vector3(0, 0.3, -1.5)
	title.no_depth_test = true
	title.font_size = 72
	add_child(title)
	for scene: Array in SCENES:
		title.text = scene[0]
		for creature in wolves:
			for key: String in scene[3]:
				creature.set(key, scene[3][key])
		for i in int(scene[1] * 30.0):
			for creature in wolves:
				creature.speed = scene[2]
			await get_tree().process_frame
	get_tree().quit()
