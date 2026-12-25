class_name OwnAudio
## Folders in the user's data where players put their own music and announcer sounds.
## Nothing in them is ever sent to others or packed with the game.

const MUSIC := "user://muzik"
const SOUNDS := "user://sesler"
const TYPES: PackedStringArray = ["mp3", "ogg", "wav"]
const README := """BIÇAK ARENA - KENDİ SESLERİN

muzik klasörü: attığın mp3, ogg ya da wav şarkılar oyunda karışık çalar.
Adı "menu" ile başlayanlar yalnızca menüde çalar.

sesler klasörü: her öldürmenin sesi (mp3, ogg ya da wav). Ölmeden kaçıncı
öldürme olduğunu adın başındaki sayı söyler, 01'den 13'e kadar:
  01_first_blood.wav, 02_double_kill.wav, ... 13_ludicrous_kill.wav
Ölünce baştan başlar, 13'ten sonra 13 çalmaya devam eder.
İstersen ayrıca: ilk_kan, intikam, seri_bitti, son_dakika

Değişiklikler oyun yeniden açılınca görünür. Dosyalar yalnızca bu bilgisayarda kalır.
"""


static func prepare() -> void:
	for folder in [MUSIC, SOUNDS]:
		DirAccess.make_dir_recursive_absolute(folder)
	if FileAccess.get_file_as_string("user://SESLER-OKU.txt") != README:
		var file := FileAccess.open("user://SESLER-OKU.txt", FileAccess.WRITE)
		if file != null:
			file.store_string(README)


static func open_folder() -> void:
	OS.shell_open(ProjectSettings.globalize_path("user://"))


static func files(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.get_extension().to_lower() in TYPES:
			found.append(folder.path_join(file))
	return found


## Null when the file cannot be played.
static func read(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null


static func make_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		# Loud files and a high volume must not crackle.
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectHardLimiter.new())
