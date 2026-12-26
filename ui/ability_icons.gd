class_name AbilityIcons
## The symbols of the abilities, one hand for all of them. Sources and makers are in icons/CREDITS.txt.

const OWNERS: PackedStringArray = ["windy", "bulli", "foxi", "fismo", "morvi", "drak", "zappi", "hanz", "shad"]
const KEYS := "cqex"

## A canvas does not hold on to what it draws, so the pictures are kept here.
static var _kept: Dictionary[String, Texture2D] = {}


## `again` asks for the symbol of the second press, for the few abilities that have one.
static func of(character: int, slot: int, again := false) -> Texture2D:
	var path := "res://ui/icons/%s_%s" % [OWNERS[character], KEYS[slot]]
	if again and _kept.has(path + "_again"):
		path += "_again"
	elif again and ResourceLoader.exists(path + "_again.svg"):
		path += "_again"
	if not _kept.has(path):
		_kept[path] = load(path + ".svg")
	return _kept[path]
