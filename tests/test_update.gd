extends Node
## Rules of the updater that need no network.

var _failed := false


func _ready() -> void:
	_expect(Updater.is_newer("1.0.1", "1.0.0") and Updater.is_newer("1.10.0", "1.9.9") and Updater.is_newer("2.0", "1.9.9"), "later versions")
	_expect(Updater.was_installed("1.0.3\nC:/a/Oyun.exe", "1.0.3", "C:/a/Oyun.exe") and Updater.was_installed("1.0.3\n/u/1.0.3/Oyun.app", "1.0.3", "/u/1.0.3/Oyun.app/Contents/MacOS/Oyun"), "an update without effect is noticed")
	_expect(not Updater.was_installed("1.0.3\nC:/a/Oyun.exe", "1.0.3", "C:/b/Oyun.exe") and not Updater.was_installed("1.0.3", "1.0.3", "C:/a/Oyun.exe") and not Updater.was_installed("", "1.0.3", "C:/a/Oyun.exe"), "a second copy updates too")
	_expect(not Updater.is_newer("1.0.0", "1.0.0") and not Updater.is_newer("1.0", "1.0.0") and not Updater.is_newer("0.9.9", "1.0.0"), "same and earlier versions")
	_expect(RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$").search(Updater.current_version()) != null, "the project has a version")
	var pack := {"file": "a.pck", "sha256": "00", "size": 3}
	var good := {"version": "1.2.3", "engine": "4.8.0", "packs": {"windows": pack, "mac": pack}}
	_expect(Updater.check_manifest(good) == "", "a good manifest")
	for bad: Variant in [null, [], {}, "x", good.merged({"version": "../1"}, true), good.merged({"version": 2}, true), good.merged({"packs": {}}, true),
			good.merged({"packs": {"windows": pack.merged({"file": "../a.pck"}, true), "mac": pack.merged({"file": "../a.pck"}, true)}}, true)]:
		_expect(Updater.check_manifest(bad) != "", "refuses %s" % [bad])
	OS.set_environment("BICAK_GUNCELLEME", "http://example.org/")
	_expect(Updater.source() == Updater.SOURCE, "only this computer may stand in")
	var updater := Updater.new()
	add_child(updater)
	_expect(updater._request == null, "asks nobody during development")
	print("update tests %s" % ("FAILED" if _failed else "passed"))
	get_tree().quit(1 if _failed else 0)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		print("FAIL ", what)
