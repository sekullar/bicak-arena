class_name Updater
extends CanvasLayer
## Keeps an exported game current: asks the latest release on GitHub at every start, loads the new game data,
## checks it and starts again with it. Without internet, or in the editor, nothing happens and the game goes on.
##
## The release templates refuse `--main-pack`, so the data has to lie where the engine looks for it. On Windows
## that is the .pck beside the program. A Mac application must not change itself, so there a complete copy with
## the new data is made in the user folder, and the old application only passes on to it.

const SOURCE := "https://github.com/sekullar/bicak-arena/releases/latest/download/"
const PAGE := "https://github.com/sekullar/bicak-arena/releases/latest"
const MANIFEST := "surum.json"
const CALM_FRAMES := 20
const MOST_TRIES := 3
const CHECK_SECONDS := 8.0
## Copies for the Mac, one folder per version.
const COPIES := "user://surumler"
## The version installed last, and in the next line the program it went into: several copies may share this folder.
const MEMORY := "user://guncelleme.txt"

## Tells whether a restart would disturb nobody.
var may_restart := func() -> bool: return true
var _manifest := {}
var _tries := 0
var _request: HTTPRequest
var _panel: PanelContainer
var _label: Label
var _bar: ProgressBar
var _button: Button
var _version_label: Label
var _loading := false
var _put_off := false


static func current_version() -> String:
	return ProjectSettings.get_setting("application/config/version", "0.0.0")


## True when `a` is a later version than `b`, both like 1.2.3.
static func is_newer(a: String, b: String) -> bool:
	var left := a.split(".")
	var right := b.split(".")
	for i in maxi(left.size(), right.size()):
		var x := int(left[i]) if i < left.size() else 0
		var y := int(right[i]) if i < right.size() else 0
		if x != y:
			return x > y
	return false


## True when `memory` says that `version` went into this very program. On the Mac the path is that of the bundle.
static func was_installed(memory: String, version: String, program: String) -> bool:
	var lines := memory.split("\n")
	return lines.size() == 2 and lines[0] == version and lines[1] != "" and program.begins_with(lines[1])


## Returns "" when the manifest can be used, else what is wrong with it.
static func check_manifest(manifest: Variant) -> String:
	if manifest is not Dictionary:
		return "no manifest"
	for key: String in ["version", "engine", "packs"]:
		if not manifest.has(key):
			return "%s is missing" % key
	if manifest.version is not String or RegEx.create_from_string("^\\d+(\\.\\d+){1,3}$").search(manifest.version) == null:
		return "strange version"
	if manifest.packs is not Dictionary:
		return "strange packs"
	var pack: Variant = manifest.packs.get(platform())
	if pack is not Dictionary or pack.get("file") is not String or pack.get("sha256") is not String or not pack.has("size"):
		return "no pack for this system"
	if not (pack.file as String).is_valid_filename():
		return "strange file name"
	return ""


static func platform() -> String:
	return "mac" if OS.get_name() == "macOS" else "windows"


static func engine_version() -> String:
	var info := Engine.get_version_info()
	return "%d.%d.%d" % [info.major, info.minor, info.patch]


## A test server on this computer may stand in for GitHub.
static func source() -> String:
	var own := OS.get_environment("BICAK_GUNCELLEME")
	return own if own.begins_with("http://127.0.0.1:") else SOURCE


func _ready() -> void:
	layer = 60
	_build()
	if not _is_used() or _pass_on():
		return
	_clean_up()
	_request = HTTPRequest.new()
	_request.timeout = CHECK_SECONDS
	add_child(_request)
	_ask()


## Only an exported game updates itself, and a test without a window only from its own server.
static func _is_used() -> bool:
	return OS.has_feature("template") and (DisplayServer.get_name() != "headless" or source() != SOURCE)


## True when this program has handed over to a newer copy of itself and is about to close.
static func passes_on() -> bool:
	return _is_used() and _pass_on()


## The time runs on while the start makes the picture stand still, so a slow computer would never get its answer:
## ask when the start is over, and more than once.
func _ask() -> void:
	for i in CALM_FRAMES:
		await get_tree().process_frame
	_tries += 1
	_request.request_completed.connect(_on_manifest, CONNECT_ONE_SHOT)
	if _request.request(source() + MANIFEST) != OK:
		_request.request_completed.disconnect(_on_manifest)


func _process(_delta: float) -> void:
	var calm: bool = may_restart.call()
	_version_label.visible = calm
	if _loading:
		_bar.value = _request.get_downloaded_bytes()
	elif not _manifest.is_empty() and not _put_off and calm:
		_load()


func _on_manifest(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		print("UPDATE no answer (%d, %d)" % [result, code])
		if _tries < MOST_TRIES:
			await get_tree().create_timer(3.0).timeout
			_ask()
		return
	var found: Variant = JSON.parse_string(body.get_string_from_utf8())
	var wrong := check_manifest(found)
	if wrong != "":
		print("UPDATE ", wrong)
		return
	if not is_newer(found.version, current_version()):
		print("UPDATE %s is current" % current_version())
		return
	# Installed already and still not here: the release is faulty, and trying again would never end.
	if was_installed(FileAccess.get_file_as_string(MEMORY), found.version, _program()):
		print("UPDATE %s was installed without effect" % found.version)
		return
	if found.engine != engine_version():
		_say("Yeni sürüm %s çıktı ama bu sefer baştan indirmen lazım." % found.version, "İndirme sayfası",
				func() -> void: OS.shell_open(PAGE))
		return
	_manifest = found


#region Loading

func _load() -> void:
	_loading = true
	var pack: Dictionary = _manifest.packs[platform()]
	_say("Yeni sürüm geldi: %s\nİndiriliyor, oyun kendisi yeniden açılacak." % _manifest.version, "Sonra", _on_later)
	_bar.max_value = float(pack.size)
	_bar.show()
	_request.timeout = 0.0
	_request.use_threads = true
	_request.download_file = _download_path()
	_request.request_completed.connect(_on_pack, CONNECT_ONE_SHOT)
	if _request.request(source() + pack.file) != OK:
		_fail("bağlantı kurulamadı")


func _on_later() -> void:
	_put_off = true
	if _loading:
		_loading = false
		_request.cancel_request()
		_request.request_completed.disconnect(_on_pack)
		DirAccess.remove_absolute(_download_path())
	_panel.hide()


func _on_pack(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_loading = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("indirilemedi (%d, %d)" % [result, code])
		return
	if FileAccess.get_sha256(_download_path()) != (_manifest.packs[platform()].sha256 as String).to_lower():
		_fail("dosya bozuk indi")
		return
	# A game may have begun in the meantime.
	while not may_restart.call():
		_panel.hide()
		await get_tree().create_timer(0.5).timeout
	var program := _install_copy() if platform() == "mac" else _install_here()
	if program == "":
		_fail("oyunun klasörüne yazılamadı")
		return
	var memory := FileAccess.open(MEMORY, FileAccess.WRITE)
	if memory != null:
		memory.store_string("%s\n%s" % [_manifest.version, program])
		memory.close()
	print("UPDATE installed ", _manifest.version)
	_start(program)


func _fail(why: String) -> void:
	print("UPDATE failed: ", why)
	_put_off = true
	DirAccess.remove_absolute(_download_path())
	_bar.hide()
	_say("Güncelleme olmadı: %s.\nOynamaya devam edebilirsin, bir sonraki açılışta tekrar denenecek." % why, "Tamam", _panel.hide)

#endregion

#region Installing

static func _program() -> String:
	return OS.get_executable_path()


static func _pack_path() -> String:
	return _program().get_basename() + ".pck"


static func _download_path() -> String:
	if platform() == "mac":
		return ProjectSettings.globalize_path("user://yeni.pck")
	return _pack_path() + ".yeni"


## Puts the new data beside the program. The engine opens the file only while it reads, so it can be exchanged.
static func _install_here() -> String:
	var old := _pack_path() + ".eski"
	DirAccess.remove_absolute(old)
	if DirAccess.rename_absolute(_pack_path(), old) != OK:
		return ""
	if DirAccess.rename_absolute(_download_path(), _pack_path()) != OK:
		DirAccess.rename_absolute(old, _pack_path())
		return ""
	return _program()


## Copies this application with the new data. Returns its path.
func _install_copy() -> String:
	var own := _bundle()
	if own == "":
		return ""
	var folder := ProjectSettings.globalize_path(COPIES).path_join(_manifest.version)
	var copy := folder.path_join(own.get_file())
	OS.execute("/bin/rm", ["-rf", folder])
	DirAccess.make_dir_recursive_absolute(folder)
	# The mark of a downloaded file must not travel along, else the system asks again.
	if OS.execute("/bin/cp", ["-RX", own, copy]) != 0:
		return ""
	OS.execute("/usr/bin/xattr", ["-cr", copy])
	var packs := Array(DirAccess.get_files_at(copy.path_join("Contents/Resources"))).filter(func(file: String) -> bool: return file.ends_with(".pck"))
	if packs.size() != 1 or DirAccess.rename_absolute(_download_path(), copy.path_join("Contents/Resources").path_join(packs[0])) != OK:
		OS.execute("/bin/rm", ["-rf", folder])
		return ""
	# The seal of the bundle covers the data, so it is renewed.
	OS.execute("/usr/bin/codesign", ["--force", "--preserve-metadata=entitlements", "-s", "-", copy])
	# Only a complete copy carries this mark.
	FileAccess.open(folder.path_join("tamam"), FileAccess.WRITE).store_string(_manifest.version)
	return copy


## The .app folder of this program, "" outside of one.
static func _bundle() -> String:
	var at := _program().find(".app/Contents/")
	return _program().left(at + 4) if at > 0 else ""


static func _copies() -> PackedStringArray:
	return DirAccess.get_directories_at(COPIES) if DirAccess.dir_exists_absolute(COPIES) else PackedStringArray()


## On the Mac the application the player knows hands over to the newest copy.
static func _pass_on() -> bool:
	if platform() != "mac" or _program().begins_with(ProjectSettings.globalize_path(COPIES)):
		return false
	var best := ""
	for version in _copies():
		if FileAccess.file_exists(COPIES.path_join(version).path_join("tamam")) and is_newer(version, best if best != "" else current_version()):
			best = version
	if best == "":
		return false
	var folder := ProjectSettings.globalize_path(COPIES).path_join(best)
	for app in DirAccess.get_directories_at(folder):
		if app.ends_with(".app"):
			_start(folder.path_join(app))
			return true
	return false


## Throws away what earlier versions left.
func _clean_up() -> void:
	if platform() != "mac":
		DirAccess.remove_absolute(_pack_path() + ".eski")
		DirAccess.remove_absolute(_download_path())
		return
	for version in _copies():
		if is_newer(current_version(), version):
			OS.execute("/bin/rm", ["-rf", ProjectSettings.globalize_path(COPIES).path_join(version)])


static func _start(program: String) -> void:
	var arguments := OS.get_cmdline_args()
	# A test without a window must not open one now.
	if DisplayServer.get_name() == "headless" and "--headless" not in arguments:
		arguments.append_array(["--headless", "--quit-after", "600"])
	if program.ends_with(".app"):
		OS.execute("/usr/bin/open", PackedStringArray(["-n", program, "--args"]) + arguments)
	else:
		OS.create_process(program, arguments)
	Graphics.leave_game()

#endregion

#region Picture

func _build() -> void:
	_version_label = Label.new()
	_version_label.text = "sürüm " + current_version()
	_version_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	_version_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	UiStyle.style_label(_version_label, 12, UiStyle.TEXT_MUTED, 3)
	add_child(_version_label)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.make_panel(UiStyle.PANEL_SOLID, UiStyle.INK, 16, 4, 6, 20, 14))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 14)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.hide()
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_label = Label.new()
	_label.custom_minimum_size.x = 460.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_label, 18, UiStyle.TEXT_WHITE, 4)
	box.add_child(_label)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = 24.0
	_bar.hide()
	box.add_child(_bar)
	_button = Button.new()
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiStyle.apply_button_theme(_button, UiStyle.DANGER.darkened(0.12), 16)
	box.add_child(_button)


func _say(text: String, button: String, action: Callable) -> void:
	_label.text = text
	_button.text = button
	for link in _button.pressed.get_connections():
		_button.pressed.disconnect(link.callable)
	_button.pressed.connect(action)
	_panel.show()

#endregion
