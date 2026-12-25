class_name Arena
extends Node3D
## Holds the map being played.

const HALF_SIZE := TrainingMap.HALF_SIZE
const UPPER_FLOOR := TrainingMap.UPPER_FLOOR

var map_index := -1
var map: ArenaMap
var spawn_points: Array[Vector3]:
	get:
		return map.spawn_points


func _ready() -> void:
	load_map(0)


func load_map(index: int) -> void:
	index = clampi(index, 0, MapList.MAPS.size() - 1)
	if index == map_index:
		return
	if map != null:
		remove_child(map)
		map.queue_free()
	map_index = index
	map = (load(MapList.MAPS[index].scene) as PackedScene).instantiate()
	add_child(map)
