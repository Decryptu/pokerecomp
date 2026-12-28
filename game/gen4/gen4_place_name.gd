class_name Gen4PlaceName
extends RefCounted

## The banner that drops from the top as the player walks into another place (`map_name_popup.c`,
## `draw_map_name.c`).

const LAYER: int = 3
const TILES := Vector2i(17, 5)
const HIDDEN: int = 38
const PACE: int = 4
const HELD: int = 60 ## Steps in full view.
const LOOKS: Dictionary = { ## The first tile of the picture, the text's row and its colours.
	&"platinum": [0, 16, Vector3i(3, 2, 0)], &"heartgold": [1, 8, Vector3i(1, 2, 0)],
}
const TEXT_ROOM: int = 132
const ICON: int = 32 ## Of a Pokémon beside a notice, in pixels.
const ICON_AT := Vector2i(24, 20)
const ICON_ROW: int = 8 ## Of the sprites' colours: the START menu has the first.
const NOTE: int = -1 ## The style of [method tell].
const FRAME: Array = [[0, 2, 3], [7, 9, 8], [4, 5, 6]] ## Diamond's banner is a frame as wide as the name, from these tiles.

var _page: Gen4Page
var _window: Gen4Window
var _next: Dictionary = {}
var _held: int = 0
var _pictured: Dictionary = {}
var _icon: Gen4Sprite
var _rest: int = 0 ## Pixels from the top once in full view.
var _leaving: bool = false


func _init(page: Gen4Page) -> void:
	_page = page


func tell(notice: Dictionary) -> void: ## [method Gen2ModHost.request_notice]'s two lines and picture, in the menus' own frame.
	_pictured = notice.get("icon", {})
	show("%s\n%s" % [notice["title"], notice["line"]], NOTE)


func show(text: String, style: int) -> void: ## [param style] is the map header's `label_window`, 0 for a place that is not announced.
	if style == 0 and Gen4Layout.family(_page.data.id) != &"diamond":
		return
	if _window != null:
		_leaving = true
		_next = {"text": text, "style": style}
		return
	_window = _page.top.window(LAYER, Rect2i(Vector2i.ZERO, Vector2i(Gen4Surface.SIZE.x / Nds2d.TILE, TILES.y)))
	_window.fill(0)
	_rest = 0
	_window.position.y = -HIDDEN
	_held = 0
	_leaving = false
	if style == NOTE:
		_draw_note(text)
	elif style == 0:
		_draw_frame(text)
	else:
		_draw_picture(text, style)


func _draw_picture(text: String, style: int) -> void:
	var look: Array = LOOKS[Gen4Layout.family(_page.data.id)]
	_window.palette.load(_page.files, &"area_win_gra", (style - 1) * 2 + 1)
	var picture: PackedByteArray = Nds2d.characters(_page.files.unpacked(&"area_win_gra", (style - 1) * 2))["pixels"]
	_window.put_image(Nds2d.tiles_to_image(picture.slice(int(look[0]) * Nds2d.TILE * Nds2d.TILE), TILES.x), Vector2i.ZERO)
	var colours: Vector3i = look[2]
	_window.colours(colours.x, colours.y, colours.z)
	var font: Gen4Font = Gen4Font.of(_page.data)
	var wide: int = font.text_width(text)
	_window.write(font, text, left_of(wide) if Gen4Layout.family(_page.data.id) == &"platinum" else (TEXT_ROOM - wide) / 2 + 4, int(look[1]))


func _draw_note(text: String) -> void:
	hide()
	var font: Gen4Font = _note_font()
	var lines: PackedStringArray = text.split("\n")
	var wide: int = 0
	for line: String in lines:
		wide = maxi(wide, font.text_width(line))
	var species: int = int(_pictured.get("species", 0))
	if _pictured.has("badge"):
		_icon = NdsBadgeIcon.put(_page.top, _page.data, int(_pictured["badge"]), ICON_AT, ICON_ROW)
	elif species > 0 and _page.data.has_species(species):
		_icon = _note_icon(species)
	var left: int = ICON if _icon != null else 0
	_window = _note_window(Rect2i(1, 1, ceili((left + wide) / float(Nds2d.TILE)), lines.size() * 2))
	_window.write(font, text, left)
	_rest = int(_window.position.y)
	_window.position.y = _rest - HIDDEN


func _note_font() -> Gen4Font:
	return Gen4Font.of(_page.data)


func _note_window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = _page.text_window(_page.top, LAYER, area)
	out.fill(Gen4Font.PAPER)
	out.frame(_page.data, Gen4Window.Frame.SYSTEM)
	return out


func _note_icon(species: int) -> Gen4Sprite:
	_page.top.sprite_colours.put(Gen4Pics.icon_colours(_page.data), ICON_ROW * Gen4Palette.ROW)
	var out: Gen4Sprite = _page.top.sprite(Gen4Pics.icon(_page.data, species), 0, ICON_AT, 0, 0)
	out.row = ICON_ROW + Gen4Pics.icon_row(_page.data, species)
	return out


func _draw_frame(text: String) -> void:
	_window.palette.load(_page.files, &"dp_areawindow.NCLR", 0)
	var tiles: Image = Nds2d.tiles_to_image(Nds2d.characters(_page.files.unpacked(&"dp_areawindow.NCGR", 0))["pixels"], 10)
	var font: Gen4Font = Gen4Font.of(_page.data)
	var wide: int = font.text_width(text)
	var across: int = tiles_across(wide)
	for row: int in FRAME.size():
		for column: int in across + 2:
			var tile: int = FRAME[row][0 if column == 0 else 2 if column == across + 1 else 1]
			_window.put_image(tiles.get_region(Rect2i(tile * 8, 0, 8, 8)), Vector2i(column, row) * 8)
	_window.colours(1, 2, 0)
	_window.write(font, text, left_of(wide), 3)


static func tiles_across(wide: int) -> int: ## `MapNamePopUp_DrawWindowFrame`: of a frame around [param wide] pixels.
	var across: int = (wide + 8) / 8
	var left: int = (across * 8 - wide) / 2 + 4
	return across + ((8 - left) * 2 + 7) / 8 if left < 8 else across


static func left_of(wide: int) -> int: ## Platinum's picture holds the name where Diamond's frame does.
	return (tiles_across(wide) * 8 + 8 - wide) / 2 + 4


func step() -> void:
	if _window == null:
		return
	if is_instance_valid(_icon):
		_icon.position.y = ICON_AT.y + _window.position.y - _rest
	if _leaving:
		_window.position.y = maxf(_window.position.y - PACE, _rest - HIDDEN)
		if int(_window.position.y) == _rest - HIDDEN:
			hide()
			if not _next.is_empty():
				var next: Dictionary = _next
				_next = {}
				show(next["text"], next["style"])
	elif _window.position.y < _rest:
		_window.position.y = minf(_window.position.y + PACE, _rest)
	else:
		_held += 1
		_leaving = _held >= HELD


func hide() -> void: ## At once, as when a script starts.
	for node: Variant in [_window, _icon]:
		if is_instance_valid(node):
			(node as Node).get_parent().remove_child(node)
			(node as Node).free()
	_window = null
	_icon = null
