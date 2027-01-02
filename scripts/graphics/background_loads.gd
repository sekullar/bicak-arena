class_name BackgroundLoads
## Files that load beside the game, never ones with scripts: see Passage. All such requests go through here, because the
## engine can lock up for good when it shuts down while one is still running: the game then stays open in the background.
## See Graphics.leave_game.

## Set when the game closes: nothing new begins.
static var closed := false
static var _open: Dictionary[String, bool] = {}
## Nobody wants these any more, but the engine holds them until they are taken.
static var _unwanted: PackedStringArray = []


static func request(path: String) -> void:
	_throw_away()
	if not closed and ResourceLoader.load_threaded_request(path) == OK:
		_open[path] = true


static func is_loading(path: String) -> bool:
	return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


## The finished file; null when it could not be loaded.
static func take(path: String) -> Resource:
	_throw_away()
	return _hand_over(path)


static func give_up(paths: PackedStringArray) -> void:
	_unwanted.append_array(paths)
	_throw_away()


static func _throw_away() -> void:
	for i in range(_unwanted.size() - 1, -1, -1):
		if not is_loading(_unwanted[i]):
			_hand_over(_unwanted[i])
			_unwanted.remove_at(i)


static func _hand_over(path: String) -> Resource:
	_open.erase(path)
	return ResourceLoader.load_threaded_get(path)


static func any_loading() -> bool:
	return _open.keys().any(is_loading)


## Hands every finished file back to the engine.
static func collect() -> void:
	for path: String in _open.keys():
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)
	_open.clear()
	_unwanted.clear()
