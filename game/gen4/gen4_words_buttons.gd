class_name Gen4WordsButtons
extends RefCounted
## CONFIRM and CANCEL, behind the kinds of words (`ov20_021D3864.c`).

const TEXTS: Dictionary[StringName, int] = {&"diamond": 387, &"platinum": 438, &"heartgold": 284}
const LAYER: int = 3 ## What the kinds of words cover.
const AREAS: Array[Rect2i] = [Rect2i(3, 6, 10, 2), Rect2i(19, 6, 10, 2)]
const ROW: int = 13
const PAPER: int = 14
const SPOTS: Array[Vector2i] = [Vector2i(64, 56), Vector2i(192, 56)]
const CURSOR: int = 2 ## A sequence, before the one it stands still with.
const ASIDE: int = 64 ## Pixels the background makes way for the kinds of words by.

var at: int = 0
var _data: GameData
var _surface: Gen4Surface
var _layer: Gen4Layer
var _names: Array[Gen4Window] = []
var _cursor: Gen4Sprite


func _init(data: GameData, surface: Gen4Surface, cells: Gen4Cells) -> void:
	_data = data
	_surface = surface
	_layer = surface.layer(LAYER)
	_layer.load_tiles(data.gen4_files(), _archive(), Gen4WordsPage.Member.BUTTONS_TILES)
	_layer.load_map(data.gen4_files(), _archive(), Gen4WordsPage.Member.BUTTONS)
	_open(cells)
	_cursor.visible = false


func _archive() -> StringName:
	return Gen4WordsPage.ARCHIVES[Gen4Layout.family(_data.id)]


func _open(cells: Gen4Cells) -> void:
	for index: int in AREAS.size():
		var name: Gen4Window = _surface.window(LAYER, AREAS[index], ROW)
		name.fill(PAPER)
		name.colours(1, 2, PAPER)
		name.write_centred(Gen4Font.of(_data), _data.gen4_text(TEXTS[Gen4Layout.family(_data.id)])[index])
		_names.append(name)
	_cursor = _surface.sprite(cells, CURSOR, SPOTS[0], 3, 5)


func point(to: int) -> void:
	at = to
	_cursor.visible = true
	_cursor.position = _spot()
	stir(true)


func _spot() -> Vector2i:
	return SPOTS[at]


func leave() -> void:
	_cursor.visible = false


func stir(moves: bool) -> void:
	_cursor.play(CURSOR + int(not moves), true)


func make_way(gone: bool) -> void:
	_layer.scroll.y = ASIDE if gone else 0
	for name: Gen4Window in _names:
		name.visible = not gone
