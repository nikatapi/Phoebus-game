class_name UiFont
extends RefCounted
## The game's pixel fonts (Jersey by Sarah Cadigan-Fried, OFL, assets/fonts):
## Jersey 10 for all text, Jersey 15 for big headings. Both render without
## smoothing, and font oversampling is off (project setting), so text sits
## on the same 640x360 pixel grid as the art. Draw Jersey 10 at 10 or 20 px
## and Jersey 15 at 15, 30 or 45: other sizes distort the letters (snap()
## rounds a size for code that scales text). Jersey 10 is the project's
## theme font, and install() makes it the fallback for draw_string too.

const BODY_PATH := "res://assets/fonts/Jersey10-Regular.ttf"
const HEAD_PATH := "res://assets/fonts/Jersey15-Regular.ttf"

static var _body: FontFile
static var _head: FontFile

static func body() -> FontFile:
	if _body == null:
		_body = _prep(BODY_PATH)
	return _body

static func head() -> FontFile:
	if _head == null:
		_head = _prep(HEAD_PATH)
	return _head

static func install() -> void:
	ThemeDB.fallback_font = body()

## Nearest whole multiple of Jersey 10's 10 px grid (at least 10).
static func snap(size: float) -> int:
	return maxi(10, int(roundf(size / 10.0)) * 10)

static func _prep(path: String) -> FontFile:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f
