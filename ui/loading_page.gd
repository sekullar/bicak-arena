class_name LoadingPage
extends Control
## What Passage shows: the dark sheet of the menu with its cut, the title where the menu has it, and a leaning bar below.
## The engine shows the same picture with an empty bar before the game can draw (art/icon/start.png, made with
## art/preview/start_shot.tscn), so nothing may be changed here without making that one anew.

## Left edge and height of the title, as the first page of the menu lays it out.
const LEFT := 64.0
const TITLE_SIZE := 112
const BAR := Vector2(420.0, 16.0)
const KNIFE_SIZE := 680.0

## Between the two lines of the title, and where letters of the second one carry something on top.
const SPACING := -34
const WIDE_SPACING := -12
const TALL_LETTERS := "ĞÜÖİÂÎÛ"

var title := ""
## For the horror mode: the knife lies in the dark.
var dark := false
## How far the loading is, 0 to 1. The bar follows smoothly.
var share := 0.0:
	set(value):
		share = clampf(maxf(value, share), 0.0, 1.0)

var _shown := 0.0
var _title := Label.new()
## Not with preload: Graphics names this page, so a fresh copy of the project could not even import its pictures.
var _knife: Texture2D = load("res://art/icon/knife.png")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_title.text = title
	UiStyle.style_headline(_title, TITLE_SIZE)
	var tall := false
	for letter in title.get_slice("\n", 1):
		tall = tall or letter in TALL_LETTERS
	_title.add_theme_constant_override("line_spacing", WIDE_SPACING if tall else SPACING)
	_title.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_title.offset_left = LEFT
	_title.offset_top = -309.0
	add_child(_title)


func _process(delta: float) -> void:
	_shown = lerpf(_shown, share, 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _draw() -> void:
	var middle := Vector2(size.x * MenuSheet.HOME, size.y * 0.5)
	MenuSheet.draw(self, middle.x, UiStyle.DANGER.darkened(0.5) if dark else UiStyle.DANGER)
	draw_texture_rect(_knife, Rect2(middle - Vector2.ONE * KNIFE_SIZE * 0.5, Vector2.ONE * KNIFE_SIZE), false,
			Color(0.3, 0.28, 0.32) if dark else Color.WHITE)
	var at := Rect2(Vector2(LEFT, size.y * 0.5 - 20.0), BAR)
	UiStyle.draw_strip(self, at, Color(1.0, 1.0, 1.0, 0.12))
	UiStyle.draw_strip(self, at, UiStyle.DANGER, 0.0, _shown)
	if _shown > 0.005:
		draw_string(UiStyle.HEAVY_FONT, at.position + Vector2(BAR.x + 14.0, BAR.y + 3.0), "%%%d" % roundi(_shown * 100.0),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UiStyle.TEXT_MUTED)
