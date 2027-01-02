class_name Passage
extends CanvasLayer
## The way into a scene, at the start of the game and from one mode to the other, and into a match: a picture with a bar
## that keeps moving while everything is loaded. It leaves as soon as the scene stands and nothing in it holds up the
## picture any more.
##
## Scripts are loaded right here, a few between two pictures. They must never go through BackgroundLoads: while the
## engine compiles a script of this size beside the game it locks up for good, in every second to sixth try (4.8).
## Models, pictures and sounds hold no scripts, so they load in the background at the same time.

const ARENA := "res://scenes/main.tscn"
const HORROR := "res://horror/horror.tscn"
## Per scene: its title, the part of the bar that its scripts fill, and the folders it needs at once with the endings of
## the files in them. For the horror mode that is also everything a hunt is built from.
const WAYS := {
	ARENA: {"title": "BIÇAK\nARENA", "dark": false, "scripts": 0.72,
			"data": {"res://art/characters/skins": Stock.ENDINGS, "res://art/animations": Stock.ENDINGS, "res://audio/voice": Stock.ENDINGS}},
	HORROR: {"title": "KARANLIK\nMÜHÜR", "dark": true, "scripts": 0.35,
			"data": {"res://horror/audio": Stock.ENDINGS, "res://horror/blood": Stock.ENDINGS, "res://horror/models": ["glb"],
			"res://horror/props": ["gltf"], "res://horror/textures": ["jpg"]}},
}
## Nodes that still build something heavy after _ready are in this group; they do it in parts, one per picture.
const BUSY := &"unfinished"
## So long the work between two pictures may take before the bar moves again, in milliseconds.
const WORK := 24
## The scene is ready after so many quick pictures in a row, and in any case after so many pictures.
const CALM := 4
const CALM_MS := 45
const MOST_PICTURES := 90
const FADE := 0.25
## The part of the bar that the files of a match fill, and where it stands when the match is built.
const FILES_SHARE := 0.6
## Where the bar stands when the files of a scene are loaded.
const DATA_SHARE := 0.85
const BUILT_SHARE := 0.85

## Without a screen nobody sees a bar: then the scene is opened at once.
static var hurried := DisplayServer.get_name() == "headless"
static var _under_way: Passage

var _target := ARENA
var _page := LoadingPage.new()
## Holds what is loaded until the scene uses it.
var _stock := Stock.new()
## For a match in the scene that is open: what builds it, the files it needs, and when it is there.
var _stays := false
var _works: Array[Callable] = []
var _needed: Stock
var _is_there := Callable()


## Leaves the scene that is open now and goes to another one.
static func to(path: String) -> void:
	if is_instance_valid(_under_way):
		return
	var passage := Passage.new()
	passage._target = path
	passage._set_out()


## Covers the open scene while `works` build something heavy in it, one between two pictures. Before that `needed` has to
## be loaded, and the cover stays until `is_there` says so: for a match that comes over the network.
static func over(title: String, dark: bool, works: Array[Callable], needed: Stock = null, is_there := Callable()) -> void:
	if hurried or is_instance_valid(_under_way):
		for work in works:
			work.call()
		return
	var passage := Passage.new()
	passage._stays = true
	passage._works = works
	passage._needed = needed
	passage._is_there = is_there
	passage._page.title = title
	passage._page.dark = dark
	passage._set_out()


func _set_out() -> void:
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(self)
	_under_way = self


func _ready() -> void:
	name = "Passage"
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_under_way = self
	if _stays:
		add_child(_page)
		_build()
		return
	if hurried:
		_open.call_deferred(null)
		return
	_page.title = WAYS[_target].title
	_page.dark = WAYS[_target].dark
	add_child(_page)
	_travel()


func _exit_tree() -> void:
	if not _page.is_inside_tree():
		_page.free()


## Keys and clicks must not reach the scene behind the picture.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _travel() -> void:
	# The first picture has to be on the screen before the work begins.
	for i in 2:
		await get_tree().process_frame
	# On the Mac a newer copy may take over, and that one loads for itself.
	if get_tree().current_scene == self and Updater.passes_on():
		return
	_close_old()
	# Waiting for the screen after every step would take longer than the steps.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Graphics.prepare()
	_stock.request_all(WAYS[_target].data)
	if not await _load_scripts():
		return
	while not _stock.collect() or not Graphics.is_prepared():
		_page.share = lerpf(WAYS[_target].scripts, DATA_SHARE, _stock.share())
		OS.delay_msec(4)
		if not await _picture():
			return
	Graphics.settle()
	_page.share = lerpf(_page.share, 1.0, 0.2)
	if not await _picture():
		return
	var scene := (load(_target) as PackedScene).instantiate()
	if scene.has_method("preparations"):
		var parts: Array[Callable] = scene.preparations()
		var from := _page.share
		for i in parts.size():
			parts[i].call()
			_page.share = lerpf(from, 0.95, (i + 1.0) / parts.size())
			if not await _picture():
				scene.free()
				return
	_open(scene)
	_leave()


func _build() -> void:
	for i in 2:
		if not await _picture():
			return
	while _needed != null and not _needed.collect():
		_page.share = FILES_SHARE * _needed.share()
		if not await _picture():
			return
	for i in _works.size():
		_page.share = lerpf(FILES_SHARE, BUILT_SHARE, float(i) / _works.size())
		if not await _picture():
			return
		if _works[i].is_valid():
			_works[i].call()
	while _is_there.is_valid() and not _is_there.call():
		if not await _picture():
			return
	_page.share = BUILT_SHARE
	_leave()


## Fades away as soon as the picture behind it runs smoothly.
func _leave() -> void:
	if not await _wait_until_calm():
		return
	_page.share = 1.0
	_under_way = null
	_stock.clear()
	set_process_input(false)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := create_tween()
	fade.tween_property(_page, "modulate:a", 0.0, FADE)
	fade.tween_callback(queue_free)


## Draws the next picture. False when the game is being closed: then nothing new may begin.
func _picture() -> bool:
	await get_tree().process_frame
	return not BackgroundLoads.closed


func _close_old() -> void:
	var old := get_tree().current_scene
	get_tree().current_scene = null
	if old != null and old != self:
		old.queue_free()


func _open(scene: Node) -> void:
	if scene == null:
		_close_old()
		Graphics.settle()
		scene = (load(_target) as PackedScene).instantiate()
	var tree := get_tree()
	tree.root.add_child(scene)
	tree.current_scene = scene
	# Before the scene in the line for keys and clicks.
	tree.root.move_child(self, -1)
	if hurried:
		_under_way = null
		queue_free()


func _load_scripts() -> bool:
	var scripts: Dictionary[String, int] = LoadOrder.ARENA if _target == ARENA else LoadOrder.HORROR
	var whole := 0
	for path in scripts:
		whole += scripts[path]
	var done := 0
	var began := Time.get_ticks_msec()
	for path in scripts:
		if Time.get_ticks_msec() - began >= WORK:
			_stock.collect()
			if not await _picture():
				return false
			began = Time.get_ticks_msec()
		if ResourceLoader.exists(path):
			_stock.keep(load(path))
		done += scripts[path]
		_page.share = WAYS[_target].scripts * done / whole
	return true


func _wait_until_calm() -> bool:
	var calm := 0
	var most := 0
	var from := _page.share
	var before := Time.get_ticks_msec()
	for i in MOST_PICTURES:
		if not await _picture():
			return false
		var now := Time.get_ticks_msec()
		var busy := get_tree().get_nodes_in_group(BUSY).filter(func(node: Node) -> bool: return node.can_process()).size()
		most = maxi(most, busy)
		if most > 0:
			_page.share = lerpf(from, 0.99, 1.0 - float(busy) / most)
		calm = calm + 1 if busy == 0 and now - before < CALM_MS else 0
		before = now
		if calm >= CALM:
			break
	return true
