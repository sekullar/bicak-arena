class_name BlowTheme
extends RefCounted
## What the blows of a character are made of: the colour of the light, how the trail of the blade tears,
## what flies off it, and what opens on the ground after a heavy blow. Purely visual.

## Shapes of blow_shapes.gdshaderinc.
enum { PETAL, LEAF, CHIP, ASH, FEATHER, THORN, BOLT, WISP }

## color: light and bloom; bit/bit_end: what flies off, young and old; glow: how much those bits shine;
## strands: into how many shreds the trail tears; petals: number per metre of the blade's way; size: of one in metres;
## fall: weight of the bits (negative ones rise); force: strength of the blow against the ground;
## leaves/width/twist: number, width and turn of what opens on the ground.
const THEMES := {
	"windy": {"color": Color(0.45, 1.0, 0.92), "bit": Color(0.72, 1.0, 0.86), "bit_end": Color(0.20, 0.70, 0.62), "glow": 1.3,
			"shape": LEAF, "strands": 26.0, "petals": 6.0, "size": 0.075, "fall": 0.8, "force": 0.62, "leaves": 13, "width": 0.13, "twist": 1.1},
	"bulli": {"color": Color(1.0, 0.70, 0.34), "bit": Color(0.86, 0.74, 0.58), "bit_end": Color(0.36, 0.28, 0.22), "glow": 0.9,
			"shape": CHIP, "strands": 9.0, "petals": 5.0, "size": 0.085, "fall": 9.0, "force": 1.0, "leaves": 8, "width": 0.30, "twist": 0.0},
	"foxi": {"color": Color(0.80, 0.50, 1.0), "bit": Color(1.0, 0.66, 0.95), "bit_end": Color(0.52, 0.22, 0.85), "glow": 1.4,
			"shape": PETAL, "strands": 17.0, "petals": 6.0, "size": 0.085, "fall": 1.2, "force": 0.72, "leaves": 9, "width": 0.26, "twist": 0.35},
	"fismo": {"color": Color(1.0, 0.45, 0.10), "bit": Color(1.0, 0.62, 0.20), "bit_end": Color(0.20, 0.06, 0.04), "glow": 2.2,
			"shape": ASH, "strands": 13.0, "petals": 7.0, "size": 0.060, "fall": -1.4, "force": 0.95, "leaves": 11, "width": 0.20, "twist": 0.5},
	"morvi": {"color": Color(0.82, 0.36, 1.0), "bit": Color(0.46, 0.20, 0.66), "bit_end": Color(0.10, 0.04, 0.16), "glow": 1.0,
			"shape": FEATHER, "strands": 22.0, "petals": 5.0, "size": 0.110, "fall": 0.9, "force": 0.62, "leaves": 12, "width": 0.17, "twist": 0.25},
	"drak": {"color": Color(1.0, 0.22, 0.22), "bit": Color(1.0, 0.20, 0.20), "bit_end": Color(0.34, 0.01, 0.05), "glow": 1.3,
			"shape": THORN, "strands": 15.0, "petals": 5.0, "size": 0.080, "fall": 4.5, "force": 0.78, "leaves": 7, "width": 0.17, "twist": -0.7},
	"zappi": {"color": Color(1.0, 0.85, 0.25), "bit": Color(1.0, 0.95, 0.55), "bit_end": Color(0.90, 0.50, 0.08), "glow": 2.6,
			"shape": BOLT, "strands": 20.0, "petals": 5.0, "size": 0.090, "fall": 2.0, "force": 0.78, "leaves": 10, "width": 0.18, "twist": 0.0},
	"hanz": {"color": Color(0.45, 0.80, 1.0), "bit": Color(0.86, 0.95, 1.0), "bit_end": Color(0.25, 0.52, 0.95), "glow": 1.5,
			"shape": PETAL, "strands": 28.0, "petals": 6.0, "size": 0.070, "fall": 1.0, "force": 0.74, "leaves": 8, "width": 0.25, "twist": 0.6},
	"shad": {"color": Color(0.35, 1.0, 0.55), "bit": Color(0.42, 1.0, 0.62), "bit_end": Color(0.02, 0.16, 0.10), "glow": 1.5,
			"shape": WISP, "strands": 18.0, "petals": 5.0, "size": 0.100, "fall": -0.9, "force": 0.70, "leaves": 10, "width": 0.18, "twist": 0.9},
}


## Theme by the name of a character in any spelling; the one of Windy for a stranger.
static func of(name: String) -> Dictionary:
	return THEMES.get(name.to_lower(), THEMES["windy"])


## Theme of a model or weapon by its script, such as "bulli_viewmodel.gd".
static func of_script(node: Object) -> Dictionary:
	var script: Script = node.get_script()
	while script != null:
		var key := script.resource_path.get_file().get_slice("_", 0)
		if THEMES.has(key):
			return THEMES[key]
		script = script.get_base_script()
	return THEMES["windy"]
