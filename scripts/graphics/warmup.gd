class_name Warmup
extends Node3D
## Gets everything ready while the menu is open that would otherwise make the picture stand still in a match: the
## hands and weapons of all characters are built once, after that they come from the cache.

const PAUSE := 0.15

var _left: Array[String] = []
var _wait := 0.6


func _ready() -> void:
	name = "Warmup"
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for stats: CharacterStats in Match.CHARACTERS:
		_left.append(stats.viewmodel_path)
		ResourceLoader.load_threaded_request(stats.viewmodel_path)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = PAUSE
	for child in get_children():
		child.queue_free()
	if _left.is_empty():
		set_process(false)
		return
	if ResourceLoader.load_threaded_get_status(_left[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var hands: Node3D = (load(_left.pop_front()) as PackedScene).instantiate()
	hands.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(hands)
