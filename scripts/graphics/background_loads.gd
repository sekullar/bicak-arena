class_name BackgroundLoads
## Files that load beside the game. All such requests go through here, because the engine can lock up for good when it
## shuts down while one is still running: the game then stays open in the background. See Graphics.leave_game.

## Set when the game closes: nothing new begins.
static var closed := false
static var _open: Dictionary[String, bool] = {}


static func request(path: String) -> void:
	if not closed and ResourceLoader.load_threaded_request(path) == OK:
		_open[path] = true


static func is_loading(path: String) -> bool:
	return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


static func any_loading() -> bool:
	return _open.keys().any(is_loading)


## Hands every finished file back to the engine.
static func collect() -> void:
	for path: String in _open.keys():
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)
	_open.clear()
