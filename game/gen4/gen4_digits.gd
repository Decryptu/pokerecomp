class_name Gen4Digits
extends RefCounted

## The eight pixel high numbers and marks of party, summary and battle panels (`font_special_chars`).

enum Mark { SLASH = 10, LEVEL = 11, NUMBER = 13, ID = 15 } ## The tile each starts at; the last three are two tiles wide.
const MEMBERS: Dictionary = {&"heartgold": 5}
const MEMBER_ELSEWHERE: int = 4

static var _sheets: Dictionary = {}


static func _sheet(data: GameData, ink: int, shadow: int) -> Image:
	var key: String = "%s %d %d" % [data.directory, ink, shadow]
	if not _sheets.has(key):
		var member: int = MEMBERS.get(Gen4Layout.family(data.id), MEMBER_ELSEWHERE)
		var pixels: PackedByteArray = Nds2d.characters(data.gen4_files().unpacked(&"font", member))["pixels"]
		for index: int in pixels.size():
			pixels[index] = [0, ink, shadow][mini(pixels[index], 2)]
		_sheets[key] = Nds2d.tiles_to_image(pixels, pixels.size() / Nds2d.TILE_PIXELS)
	return _sheets[key]


static func _put(window: Gen4Window, data: GameData, tile: int, wide: int, at: Vector2i) -> void:
	window.put_image(_sheet(data, window.ink, window.shadow).get_region(Rect2i(tile * Nds2d.TILE, 0, wide * Nds2d.TILE, Nds2d.TILE)), at)


static func mark(window: Gen4Window, data: GameData, which: Mark, at: Vector2i) -> void:
	_put(window, data, which, 1 if which == Mark.SLASH else 2, at)


static func number(window: Gen4Window, data: GameData, value: int, at: Vector2i, places: int = 0) -> void: ## In the window's ink; [param places] right-aligns it in as many digits.
	var text: String = str(value)
	at.x += maxi(places - text.length(), 0) * Nds2d.TILE
	for digit: String in text:
		_put(window, data, int(digit), 1, at)
		at.x += Nds2d.TILE


static func level(window: Gen4Window, data: GameData, value: int, at: Vector2i) -> void: ## `FontSpecialChars_DrawPartyScreenText`.
	mark(window, data, Mark.LEVEL, at)
	number(window, data, value, at + Vector2i(2 * Nds2d.TILE, 0))
