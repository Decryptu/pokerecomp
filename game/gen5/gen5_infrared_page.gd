class_name Gen5InfraredPage
extends Gen5GearPage
## Waits for another console in front of this one (`ircbattlematch.c`), which never comes, until the player quits. [member how] `looks_for`
## is one of [constant MESSAGES]. It answers `{"action": &"back"}`.

const PICTURE: StringName = &"wifi_battle"
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 46, Gen5Layout.SECOND: 62}
const MESSAGES: Dictionary[StringName, int] = {&"battle": 8, &"four": 11, &"trade": 16, &"friend": 32, &"feeling": 9}
const QUIT: int = 2
const REALLY: int = 15
const YES: int = 26
const NO: int = 27
const FRIENDS: int = 34
const FRIENDS_BOX := Rect2i(1, 8, 18, 4)
const INSET := Vector2i(4, 4)
const ASK_BOX := Rect2i(1, 1, 30, 5)
const TILES: int = 6
const COLOURS: int = 1
const GLOW_COLOURS: int = 2
const GLOW: int = 9 ## Rows of colours, there and back,
const GLOW_BLANKS: int = 8
const SPRITES: Array[int] = [7, 9, 15]
const SPRITE_COLOURS: int = 3
const BEHIND: int = 3 ## The upper backgrounds.
const RINGS: int = 1
const RINGS_MAP: int = 13
const FOUR_MAP: int = 14
const TWO: Array[Vector3i] = [Vector3i(57, 154, 10), Vector3i(128, 113, 2), Vector3i(200, 38, 11), Vector3i(128, 77, 3)] ## Where, and which motion.
const FOUR: Array[Vector3i] = [
	Vector3i(57, 154, 4), Vector3i(198, 154, 5), Vector3i(200, 38, 6), Vector3i(55, 38, 7), Vector3i(152, 146, 0), Vector3i(103, 146, 1), Vector3i(152, 46, 0),
	Vector3i(103, 46, 1),
]
const THROUGH := Vector2i(9, 14)
const FADES: int = 16

var _texts: PackedStringArray
var _glow: PackedByteArray
var _blanks: int = 0


func _live() -> void:
	var looks_for: StringName = how.looks_for
	_texts = data.gen4_text(TEXTS[Gen5Layout.family(data.id)])
	_lay_plate(COLOURS, PLATE_MAP)
	bottom.layer(FRAME).clear()
	_draw_consoles(looks_for == &"four")
	if looks_for == &"friend":
		_count_friends()
	fade(DARK, 0, FADES)
	while true:
		_show(_texts[MESSAGES[looks_for]], ASK_BOX, INSET)
		await _choose([[_texts[QUIT], 0, 14, true]], Vector2i(32, 24))
		_dim(true)
		_show(_texts[REALLY], ASK_BOX, INSET)
		var stays: int = await _choose([[_texts[YES], 0], [_texts[NO], 1]], ANSWERS - Vector2i(0, 1))
		_dim(false)
		if stays == 0:
			break
	_leave({"action": &"back"})


func _draw_consoles(four: bool) -> void:
	top.colours.load(files, PICTURE, COLOURS)
	top.sprite_colours.load(files, PICTURE, SPRITE_COLOURS)
	_glow = Nds2d.palette(files.unpacked(PICTURE, GLOW_COLOURS))
	top.set_priority(RINGS, 2)
	for map: Vector2i in [Vector2i(BEHIND, RINGS_MAP), Vector2i(RINGS, FOUR_MAP)] if four else [Vector2i(RINGS, RINGS_MAP)]:
		top.layer(map.x).load_tiles(files, PICTURE, TILES)
		top.layer(map.x).load_map(files, PICTURE, map.y)
	var cells: Gen4Cells = Gen4Cells.open(files, PICTURE, SPRITES[0], SPRITES[1], SPRITES[2])
	for place: Vector3i in FOUR if four else TWO:
		_moving(top, cells, place.z, Vector2i(place.x, place.y), 2, THROUGH)


func _count_friends() -> void:
	var box: Gen5Window = Gen5Window.open(bottom, data, MESSAGE, FRIENDS_BOX, Gen5Font.Colours.SYSTEM)
	box.dress_up(data, Gen5Window.Edge.SYSTEM)
	box.fill(Gen4Font.PAPER)
	Gen5Printer.new(box, Gen5Font.of(data), Gen4Text.filled(_texts[FRIENDS], {0: "0"}), INSET).finish()


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	_blanks += 2
	var row: int = _blanks / GLOW_BLANKS % (GLOW * 2)
	if not _glow.is_empty():
		top.colours.put(_glow, 0, Gen4Palette.ROW, mini(row, GLOW * 2 - 1 - row) * Gen4Palette.ROW)
