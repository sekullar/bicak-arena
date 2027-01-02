class_name Stock
extends RefCounted
## Files that load beside the game and then stay in memory for as long as this is kept. Only files without scripts, see
## Passage.

const ENDINGS: PackedStringArray = ["glb", "gltf", "webp", "png", "jpg", "ogg", "wav", "res"]

var _waiting: PackedStringArray = []
var _whole := 0
var _kept: Array[Resource] = []


## A file, or all those in a folder and below it that end like this.
func request(path: String, endings := ENDINGS) -> void:
	if path.get_extension() in endings:
		BackgroundLoads.request(path)
		_waiting.append(path)
		_whole += 1
	elif path.get_extension() == "":
		for file in ResourceLoader.list_directory(path):
			request(path.path_join(file.trim_suffix("/")), endings)


## Folders, each with the endings of the files that are wanted.
func request_all(folders: Dictionary) -> void:
	for folder: String in folders:
		request(folder, folders[folder])


## Takes in what has arrived. True when nothing is missing any more.
func collect() -> bool:
	for i in range(_waiting.size() - 1, -1, -1):
		if not BackgroundLoads.is_loading(_waiting[i]):
			_kept.append(BackgroundLoads.take(_waiting[i]))
			_waiting.remove_at(i)
	return _waiting.is_empty()


func keep(file: Resource) -> void:
	_kept.append(file)


## How much has arrived, 0 to 1.
func share() -> float:
	return 1.0 if _whole == 0 else 1.0 - float(_waiting.size()) / _whole


func clear() -> void:
	BackgroundLoads.give_up(_waiting)
	_waiting.clear()
	_kept.clear()
	_whole = 0
