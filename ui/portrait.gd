class_name Portrait
extends SubViewport
## Head and shoulders of a character, painted once and again whenever the quality changes.

## Time for cloth and light to come to rest once the body is there.
const SETTLE := 0.3

## The picture in which the latest figure was built.
static var _last_built := -1

var character := 0
var _studio: Dictionary
var _left := SETTLE


func _init(index: int) -> void:
	character = index
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	size = Vector2i(256, 224)
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	add_to_group(Passage.BUSY)


## Nine figures at once would hold up the picture for a second, so every picture builds one.
func _build() -> void:
	if _last_built == Engine.get_process_frames():
		return
	_last_built = Engine.get_process_frames()
	remove_from_group(Passage.BUSY)
	var stats: CharacterStats = Match.CHARACTERS[character]
	_studio = MenuStage.build(load(stats.model_path), stats.color)
	add_child(_studio.root)
	Graphics.changed.connect(refresh)


func refresh() -> void:
	_left = SETTLE
	_studio.root.process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)


func _process(delta: float) -> void:
	if _studio.is_empty():
		_build()
		return
	if not _studio.model.is_dressed():
		return
	_left -= delta
	if _left > 0.0:
		return
	var head: Vector3 = _studio.model.head_position()
	var camera: Camera3D = _studio.camera
	camera.look_at_from_position(Vector3(head.x, head.y + 0.04, head.z + 1.75), head + Vector3.DOWN * 0.07)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_studio.root.process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
