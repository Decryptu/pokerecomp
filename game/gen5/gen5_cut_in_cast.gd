class_name Gen5CutInCast
extends RefCounted

## Who faces whom in the scene before a battle (`encounter_battle_cutin_database.c`): its number, and the pictures and names that go into the textures of
## its models.

const TABLE: StringName = &"cutin_battles"
const ROW: Dictionary[StringName, int] = {&"black": 20, &"black2": 12}
const NAMES: Dictionary[StringName, int] = {&"black": 176, &"black2": 368} ## Of `msg`.
const PICTURES: Dictionary[StringName, StringName] = {&"black": &"research_sheet", &"black2": &"fld3d_ci"}
const PUT: StringName = &"fld3d_ci_bitmap" ## What the sequels put into each scene's models.
const PUT_ROW: int = 0x30
const NAME: int = 0x14
const HEROES: Array = [[[0x2F, 0x48], [0x32, 0x4A]], [[0x30, 0x49], [0x33, 0x4B]], [[0x31, 0x49], [0x34, 0x4B]]] ## A picture and a palette, for a boy and a girl.
const FIRST_HEROES: Array = [[0, 0x16], [1, 0x17]]
const RIVALS_SCENE: int = 13 ## Of Black and White: its lower name keeps to the right.
const PLAYER: int = 0 ## Among the names.
const PALETTE: int = 0x28 ## Where a palette file has its colours.
const PALETTE_BYTES: int = 32
const INK: int = 0x7FFF
const RIGHT: int = 60
const FACE := Vector2i(16, 16) ## Tiles.
const PLATE := Vector2i(16, 2)

var number: int
var _data: GameData
var _files: Gen4Files
var _family: StringName
var _setup: Dictionary
var _row: PackedByteArray


func _init(data: GameData, which: int, setup: Dictionary) -> void: ## [param setup]: the battle's, for the player's name and look and the rival's name.
	_data = data
	_files = data.gen4_files()
	_family = Gen5Layout.family(data.id)
	_setup = setup
	var size: int = ROW[_family]
	_row = Gen5Tables.of(_files, TABLE).slice(which * size, (which + 1) * size)
	number = _row.decode_u32(0)


func dress(model: int, sheet: NdsTexture) -> void:
	if _family == Gen5Layout.FIRST:
		_dress_first(sheet)
	else:
		_dress_second(model, sheet)


func _dress_first(sheet: NdsTexture) -> void:
	_draw(sheet, "trwb_face001", _row.decode_u32(4), _row.decode_u32(8))
	_write(sheet, "name_up", _row.decode_u32(12))
	if _row.decode_u32(16) != 0:
		var hero: Array = FIRST_HEROES[_girl()]
		_draw(sheet, "trwb_hero_ine", hero[0], hero[1])
		_write(sheet, "name_down", PLAYER, number == RIVALS_SCENE)


func _dress_second(model: int, sheet: NdsTexture) -> void:
	var puts: PackedByteArray = _files.unpacked(PUT, number)
	for index: int in puts[0]:
		var at: int = 4 + index * PUT_ROW
		if puts[at + NAME * 2] == model:
			var from: PackedByteArray = puts.slice(at + NAME * 2 + 1, at + PUT_ROW)
			var size := Vector2i(from[3] if from[3] != 0 else FACE.x, from[4] if from[4] != 0 else FACE.y)
			_put(sheet, _name(puts, at), _name(puts, at + NAME), from[0], from[1], from[2], size, Vector2i(from[5], from[6]))
	if model != 0:
		return
	_write(sheet, "name_up", _row.decode_u32(4), false, _row.decode_u16(10))
	var kind: int = puts[1]
	if kind != 0:
		var hero: Array = HEROES[kind - 1][_girl()]
		_draw(sheet, "trsw_hero01", hero[0], hero[1])
		_write(sheet, "name_down", PLAYER, true, _row.decode_u16(10))
	if kind == HEROES.size() - 1:
		var hero: Array = HEROES[kind][_girl()]
		_draw(sheet, "trsw_hero02", hero[0], hero[1], 1)


static func _name(bytes: PackedByteArray, at: int) -> String:
	return bytes.slice(at, at + NAME).get_string_from_ascii()


func _girl() -> int:
	return int(_setup.get("player_gender", 0))


func _draw(sheet: NdsTexture, texture: String, picture: int, palette: int, row: int = 0) -> void:
	_put(sheet, texture, texture + "_pl", picture, palette, row, FACE, Vector2i(FACE.x, 0))


## [param size] in tiles; [param from]: how many a row of the picture has, and the first to take.
func _put(sheet: NdsTexture, texture: String, palette: String, picture: int, colours: int, row: int, size: Vector2i, from: Vector2i) -> void:
	var archive: StringName = PICTURES[_family]
	var whole: Image = Nds2d.tiles_to_image(Nds2d.characters(_files.unpacked(archive, picture))["pixels"], from.x)
	var part := Rect2i(Vector2i(from.y % from.x, from.y / from.x) * Nds2d.TILE, size * Nds2d.TILE)
	var words: PackedByteArray = _files.unpacked(archive, colours).slice(PALETTE + row * PALETTE_BYTES, PALETTE + (row + 1) * PALETTE_BYTES)
	sheet.paint(texture, palette, whole.get_region(part), words)


func _write(sheet: NdsTexture, texture: String, entry: int, to_right: bool = false, shade: int = 0) -> void:
	var text: String = Gen5Text.bank(_files.member(&"msg", NAMES[_family]))[entry]
	if text.contains("{"):
		text = String(_setup.get("player_name" if entry == PLAYER else "rival_name", ""))
	var font: Gen4Font = Gen5Font.of(_data)
	var plate := Gen4Window.new(PLATE)
	plate.colours(1, 2, 0)
	plate.write(font, text, maxi(RIGHT - font.text_width(text), 0) if to_right else 0)
	var words: PackedByteArray = _files.unpacked(&"font", Gen5Font.Colours.TALK).slice(PALETTE, PALETTE + PALETTE_BYTES)
	words.encode_u16(2, INK)
	words.encode_u16(4, shade)
	sheet.paint(texture, texture + "_pl", plate.pixels, words)
	plate.free()
