extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_story.tscn
## Series, causes of death, awards, podium, music and own sounds. Exit code is the failure count.

var _failures := 0
var _told: Array = []
var _awards: Array = []
var _main: Node
var _match: Match


func _ready() -> void:
	_test_files()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	var music: Music = _main.get_node("Music")
	var story: MatchStory = _main.get_node("Story")
	var hud: CanvasLayer = _main.get_node("Hud")
	story.told.connect(func(kind: StringName, _title: String, note: String, mine: bool) -> void: _told.append([kind, note, mine]))
	story.awarded.connect(func(awards: Array) -> void: _awards = awards)
	await _wait(0.3)
	_check(music.mood == &"menu", "music starts in the menu", music.now_playing)
	_main._on_practice_requested("Ben", 0)
	await _wait(1.5)
	_check(music.mood == &"battle" and not music.now_playing.is_empty(), "another track for the match", music.now_playing)
	for fighter: Fighter in _match.fighters.values():
		fighter.brain = null
	var me := _match.fighters[1]
	var bots: Array[Fighter] = [_match.fighters[-1], _match.fighters[-2], _match.fighters[-3]]
	_match.kills_to_win = 50

	_hit(bots[0], me, 999, "Yıldırım")
	_check(_told == [[&"ilk_kan", "", true]], "first blood", _told)
	_check(bots[0].death_cause == "Yıldırım", "cause is known", bots[0].death_cause)
	_hit(bots[1], me, 999, "")
	_hit(bots[2], me, 999, "")
	_check(_told[1] == [&"kill2", "", true] and _told[2] == [&"kill3", "", true], "second and third kill", _told)
	_told.clear()
	await _wait(3.4)

	me.protected_until = 0.0
	_hit(me, bots[0], 999, "Kaya")
	_check(_told == [[&"seri_bitti", "Bot 1, Ben adlı oyuncunun 3'lik serisini bitirdi", false]], "end of a streak", _told)
	_check(hud._killer_label.text == "Bot 1 (Windy)" and hud._cause_label.text.begins_with("Kaya  •  100"), "death card", [hud._killer_label.text, hud._cause_label.text])
	var killer := bots[0]
	killer.teleport(me.global_position + Vector3(6, 0, 0))
	await _wait(1.0)
	_check(absf(angle_difference(_main.get_node("LocalPlayer")._yaw, -PI / 2.0)) < 0.1, "view turns to the killer", _main.get_node("LocalPlayer")._yaw)
	_told.clear()
	await _wait(2.4)
	_hit(bots[0], me, 999, "")
	_check(_told == [[&"intikam", "Bot 1", true]], "revenge", _told)
	_told.clear()

	me.protected_until = 0.0
	me.teleport(Vector3(0, _match.arena.map.kill_height - 5.0, 0))
	me.last_hurt_at = -100.0
	await _wait(0.1)
	_check(not me.alive and me.death_cause == Match.FELL and hud._cause_label.text == "Boşluğa düştün", "fell alone", hud._cause_label.text)

	_match.time_left = 59.0
	await _wait(0.2)
	_check(_told == [[&"son_dakika", "", true]] and music.mood == &"final", "last minute", [_told, music.mood])
	_told.clear()
	await _wait(3.2)

	_match._end_match()
	await _wait(0.5)
	var titles := _awards.map(func(award: Array) -> String: return award[0])
	_check(_awards.size() == 3 and titles.has("SERİ KATİL") and titles.has("YERÇEKİMİ KURBANI"), "awards", _awards)
	_check(hud.podium.visible and hud.podium._models.size() == 3 and hud.podium._awards.get_child_count() == 3, "podium stands")
	_check(hud.podium.size == get_viewport().get_visible_rect().size and hud.podium._viewport.size.x > 100, "podium fills the screen", hud.podium.size)
	_check(get_viewport().disable_3d, "arena is not drawn behind it")
	await _wait(Match.INTERMISSION_SECONDS + 0.3)
	_check(not hud.podium.visible and not get_viewport().disable_3d and me.damage_dealt == 0, "next match is clean")
	await _test_every_kill(me, bots[1])
	_match._end_match()
	await _wait(0.3)
	_main._leave("", false)
	await _wait(0.3)
	_check(not hud.podium.visible and not get_viewport().disable_3d and music.mood == &"menu", "leaving the podium for the menu")
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


## Each kill plays its own sound, the thirteenth again and again, and a death starts over.
func _test_every_kill(me: Fighter, victim: Fighter) -> void:
	var announcer: Announcer = _main.get_node("Announcer")
	var kept := announcer._sounds
	announcer._sounds = {}
	for step in range(1, 14):
		var sound := AudioStreamWAV.new()
		var silence := PackedByteArray()
		silence.resize(44100)
		sound.data = silence
		announcer._sounds[Announcer.kind_of("x/%02d_name.wav" % step)] = sound
	_check(announcer._sounds.size() == 13 and Announcer.kind_of("a/Uclu.MP3") == &"kill3" and Announcer.kind_of("a/intikam.ogg") == &"intikam", "file names", announcer._sounds.keys())
	var story: MatchStory = _main.get_node("Story")
	var wrong := []
	story.record_of(me.id).streak = 0
	# Not the first blood of the new match.
	story._first_blood = true
	for kill in range(1, 16):
		_told.clear()
		victim.alive = true
		victim.health = 100
		_hit(victim, me, 999, "")
		var kind := StringName("kill%d" % mini(kill, 13))
		if _told != [[kind, "", true]] or announcer._player.stream != announcer._sounds[kind] or not announcer._player.playing:
			wrong.append([kill, _told.duplicate()])
	_check(wrong.is_empty(), "every kill has its sound", wrong)
	_check(announcer.remaining() > 0.1, "remarks wait for the announcer", announcer.remaining())
	await _wait(0.3)
	var music_bus := AudioServer.get_bus_index(Music.BUS)
	var music: Music = _main.get_node("Music")
	_check(absf(AudioServer.get_bus_volume_db(music_bus) - linear_to_db(maxf(music.volume, 0.01)) - Music.DUCK_DB) < 0.1, "music steps back", AudioServer.get_bus_volume_db(music_bus))
	var before := announcer.volume
	var slider: HSlider = _main.get_node("Menus/Pause/Box/Announcer")
	var bus := AudioServer.get_bus_index(Announcer.BUS)
	slider.value = 0.5
	_check(absf(AudioServer.get_bus_volume_db(bus) + 6.0) < 0.1 and _main.get_node("Menus/Pause/Box/AnnouncerLabel").text == "Anons: %50", "announcer has its own volume", AudioServer.get_bus_volume_db(bus))
	var settings := ConfigFile.new()
	settings.load(VoiceLines.SETTINGS_PATH)
	_check(settings.get_value("ses", "anons") == 0.5 and settings.has_section_key("ses", "anons"), "which is remembered")
	slider.value = 0.0
	_check(AudioServer.is_bus_mute(bus) and announcer.remaining() == 0.0, "and can be switched off")
	slider.value = before
	# Sound runs in real time, the test does not.
	var patience := Time.get_ticks_msec() + 6000
	while announcer.remaining() > 0.0 and Time.get_ticks_msec() < patience:
		await get_tree().process_frame
	await _wait(1.0)
	_check(absf(AudioServer.get_bus_volume_db(music_bus) - linear_to_db(maxf(music.volume, 0.01))) < 0.1, "music comes back", AudioServer.get_bus_volume_db(music_bus))
	story._on_died(me, victim)
	_told.clear()
	victim.alive = true
	victim.health = 100
	_hit(victim, me, 999, "")
	_check(announcer._player.stream == announcer._sounds[&"kill1"], "a death starts over", _told)
	announcer._sounds = kept
	await _wait(3.2)


## Own files are read from the disk; a broken one gives null instead of an error.
func _test_files() -> void:
	var folder := "user://test_sesler"
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.copy_absolute("res://audio/music/menu.ogg", folder + "/a.ogg")
	DirAccess.copy_absolute("res://audio/kill_1.wav", folder + "/UCLU.WAV")
	FileAccess.open(folder + "/not.txt", FileAccess.WRITE).store_string("x")
	var files := OwnAudio.files(folder)
	_check(files.size() == 2, "only sounds are listed", files)
	for file in files:
		var stream := OwnAudio.read(file)
		_check(stream != null and stream.get_length() > 0.1, "plays " + file.get_file())
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


func _hit(victim: Fighter, attacker: Fighter, amount: int, cause: String) -> void:
	victim.protected_until = 0.0
	victim.last_hurt_at = -100.0
	_match.hurt(victim, attacker, amount, Vector3.ZERO, true, cause)


func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await get_tree().physics_frame


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1
