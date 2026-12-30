class_name UiFont
extends RefCounted
## The game's pixel fonts (Jersey by Sarah Cadigan-Fried, OFL, assets/fonts):
## Jersey 10 for all text, Jersey 15 for big headings. Both render without
## smoothing and only at whole multiples of their pixel grid (a size of 5
## to 14 draws at 10 px, 15 to 24 at 20 px, and so on), so letters stay as
## crisp as the art. install() makes Jersey 10 the default for every
## draw_string and Control in the game.

const BODY_PATH := "res://assets/fonts/Jersey10-Regular.ttf"
const HEAD_PATH := "res://assets/fonts/Jersey15-Regular.ttf"

static var _body: FontFile
static var _head: FontFile

static func body() -> FontFile:
	if _body == null:
		_body = _prep(BODY_PATH, 10)
	return _body

static func head() -> FontFile:
	if _head == null:
		_head = _prep(HEAD_PATH, 15)
	return _head

static func install() -> void:
	ThemeDB.fallback_font = body()

static func _prep(path: String, grid: int) -> FontFile:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.fixed_size = grid
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	return f
