class_name BackgroundLoads
## Files that load beside the game, never ones with scripts: see Passage. All such requests go through here, because the
## engine can lock up for good when it shuts down while one is still running: the game then stays open in the background.
## See Graphics.leave_game.
##
## Only a few load at once, the others wait in line. A file that builds a shader waits for other worker threads while it
## keeps a lock that every loading file needs. Once all worker threads load files, nobody is left for the shader, and
## the game stands still for good. That happened at every start on a Mac with three cores.

## Set when the game closes: nothing new begins.
static var closed := false
static var _open: Dictionary[String, bool] = {}
## Files that have not begun yet, first come first served, and how often each was asked for.
static var _line: Dictionary[String, int] = {}
static var _running: PackedStringArray = []
## Nobody wants these any more, but the engine holds them until they are taken.
static var _unwanted: PackedStringArray = []


static func request(path: String) -> void:
	_throw_away()
	if not closed:
		_line[path] = _line.get(path, 0) + 1
	_move_up()


## A quarter of the worker threads stays free, and one in any case.
static func most_at_once() -> int:
	var threads := int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1))
	if threads <= 0:
		threads = OS.get_processor_count()
	return maxi(threads - maxi(threads / 4, 1), 1)


## Lets the next files begin for those that have finished.
static func _move_up() -> void:
	if closed:
		_line.clear()
	for i in range(_running.size() - 1, -1, -1):
		if not _is_in_progress(_running[i]):
			_running.remove_at(i)
	while not _line.is_empty() and _running.size() < most_at_once():
		var path: String = _line.keys()[0]
		for i in _line[path]:
			if ResourceLoader.load_threaded_request(path) == OK:
				_open[path] = true
		_line.erase(path)
		if _is_in_progress(path):
			_running.append(path)


static func _is_in_progress(path: String) -> bool:
	return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Also true while it waits in line.
static func is_loading(path: String) -> bool:
	_move_up()
	return _line.has(path) or _is_in_progress(path)


## The finished file; null when it could not be loaded.
static func take(path: String) -> Resource:
	_throw_away()
	return _hand_over(path)


static func give_up(paths: PackedStringArray) -> void:
	for path in paths:
		if not _line.has(path):
			_unwanted.append(path)
		elif _line[path] > 1:
			_line[path] -= 1
		else:
			_line.erase(path)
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
	_move_up()
	return not _running.is_empty()


## Hands every finished file back to the engine.
static func collect() -> void:
	for path: String in _open.keys():
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)
	_open.clear()
	_unwanted.clear()
