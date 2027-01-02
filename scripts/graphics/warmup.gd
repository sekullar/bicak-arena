class_name Warmup
extends Node3D
## Gets everything ready before the first match that would otherwise make its picture stand still: the hands and weapons
## of all characters are built once, one per picture, after that they come from the cache.

var _left: Array[String] = []
## Without them their scripts would be thrown away again, and compiled in the middle of a match.
var _scenes: Array[PackedScene] = []


func _ready() -> void:
	name = "Warmup"
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	if Passage.hurried:
		set_process(false)
		return
	add_to_group(Passage.BUSY)
	for stats: CharacterStats in Match.CHARACTERS:
		_left.append(stats.viewmodel_path)


func _process(_delta: float) -> void:
	for child in get_children():
		child.queue_free()
	if _left.is_empty() or BackgroundLoads.closed:
		remove_from_group(Passage.BUSY)
		set_process(false)
		return
	_scenes.append(load(_left.pop_front()))
	var hands: Node3D = _scenes.back().instantiate()
	hands.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(hands)
