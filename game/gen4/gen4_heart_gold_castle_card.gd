class_name Gen4HeartGoldCastleCard
extends RefCounted
## The upper screen of Johto's Battle Castle (`overlay_83.s`): the whole summary of the Pokémon pointed at, with
## question marks for what is not known of it.

enum Word { ITEM = 0, NATURE = 2, ABILITY = 4, STATS = 6, MALE = 16, FEMALE, LEVEL, HP, SLASH } ## Of either screen's texts, from the first of them.
enum Unknown { MOVES_LEFT = 73, STAT, NAME, MOVES, HP } ## Only the opponent's.

const PICTURES: StringName = &"frontier_bg"
const TILES: int = 40
const MAP: int = 147
const COLOURS: int = 190
const INK_ROW: int = 15
const TEXT_LAYER: int = 1
const BACK_LAYER: int = 3
const SCREEN := Rect2i(0, 0, 32, 24)
const PICTURE := Vector2i(48, 40)
const NOBODY := Vector2i(39, 61) ## The picture and the colours that stand for one not known.
const NOBODY_CELLS := Vector2i(77, 78)
const INKS: Array[Vector2i] = [Vector2i(5, 6), Vector2i(3, 4)] ## Of a male and a female.
const HEAD: Array[int] = [104, 168, 184, 208] ## Name, gender, "Lv." and level.
const HEAD_Y: int = 8
const LINES: Array[int] = [32, 56, 80] ## Ability, nature and item,
const VALUES: Array[int] = [160, 160, 152] ## and where what they are begins.
const HP_Y: int = 88
const LEFT: int = 8
const RIGHT: int = 88
const STATS: Array[int] = [1, 2, 4, 5, 3]
const STATS_Y: int = 104
const MOVES_Y: int = 112
const LINE: int = 16
const MOVES: int = 4
const ALL: Dictionary = {"seen": true, "stats": true, "moves": true, "ranked": true}

var data: GameData
var surface: Gen4Surface
var texts: PackedStringArray
var first: int
var mon: Dictionary = {}
var _none: int ## The text of a move that is not there.
var _left_x: int ## The middle of the moves' PP.
var _window: Gen4Window
var _picture: Gen4Sprite


func _init(game_data: GameData, screen: Gen4Surface, bank: PackedStringArray, first_text: int, none: int, left_x: int) -> void:
	data = game_data
	surface = screen
	texts = bank
	first = first_text
	_none = none
	_left_x = left_x
	var files: Gen4Files = data.gen4_files()
	surface.colours.load(files, PICTURES, COLOURS, 0, INK_ROW + 1)
	surface.layer(BACK_LAYER).load_tiles(files, PICTURES, TILES)
	surface.layer(BACK_LAYER).load_map(files, PICTURES, MAP)
	surface.set_priority(TEXT_LAYER, 2)
	_window = surface.window(TEXT_LAYER, SCREEN, INK_ROW)


func write(whose: Dictionary, known: Dictionary) -> void: ## Nobody's is empty.
	mon = whose
	_window.fill(0)
	_show_picture(bool(known.get("seen", false)))
	if mon.is_empty():
		return
	_window.colours(1, 2, 0)
	var font: Gen4Font = Gen4Font.of(data)
	head(_window, HEAD_Y, String(mon["nickname"]) if known["seen"] else texts[Unknown.NAME])
	_window.write(font, texts[first + Word.HP], LEFT, HP_Y)
	_window.write_right(font, health() if known["seen"] else texts[Unknown.HP], RIGHT, HP_Y)
	var told: Array[String] = [data.gen4_names(&"ability_names")[int(mon["ability"])], data.gen4_names(&"nature_names")[Gen4Mon.nature(mon)], Gen4Records.item_text(data, int(mon["item"]))]
	for line: int in LINES.size():
		_window.write(font, texts[first + [Word.ABILITY, Word.NATURE, Word.ITEM][line]], HEAD[0], LINES[line])
		_window.write(font, told[line] if known["stats"] else texts[Unknown.NAME], VALUES[line], LINES[line])
	for line: int in STATS.size():
		_window.write(font, texts[first + Word.STATS + 2 * line], LEFT, STATS_Y + LINE * line)
		_window.write_right(font, str(int(mon["stats"][STATS[line]])) if known["stats"] else texts[Unknown.STAT], RIGHT, STATS_Y + LINE * line)
	if known["ranked"]:
		_write_moves(font, bool(known["moves"]))
	else:
		_window.write(font, texts[Unknown.MOVES], HEAD[0], MOVES_Y)


func head(window: Gen4Window, y: int, name: String) -> void: ## Who it is.
	var font: Gen4Font = Gen4Font.of(data)
	window.write(font, name, HEAD[0], y)
	window.write(font, texts[first + Word.LEVEL], HEAD[2], y)
	window.write(font, str(int(mon["level"])), HEAD[3], y)
	var gender: int = Gen4Mon.gender(data, mon)
	if gender < INKS.size() and (int(mon["species"]) not in Gen4PartyPanels.NIDORAN or Gen4Mon.has_nickname(data, mon)):
		window.colours(INKS[gender].x, INKS[gender].y, 0)
		window.write(font, texts[first + Word.MALE + gender], HEAD[1], y)
		window.colours(1, 2, 0)


func health() -> String:
	return "%d/%d" % [int(mon["hp"]), Gen4Mon.max_hp(mon)]


func stand(at: Vector2i) -> void: ## Its picture's middle.
	_picture.position = Vector2(at)


func _show_picture(seen: bool) -> void:
	if _picture != null:
		_picture.get_parent().remove_child(_picture)
		_picture.free()
		_picture = null
	if mon.is_empty():
		return
	var files: Gen4Files = data.gen4_files()
	var shown: Array = Gen4Pics.picture(data, mon) if seen else [
		Gen4Cells.from_bytes(files.unpacked(&"frontier_obj", NOBODY.x), files.unpacked(&"batt_obj", NOBODY_CELLS.x), files.unpacked(&"batt_obj", NOBODY_CELLS.y)),
		Nds2d.palette(files.unpacked(&"frontier_obj", NOBODY.y))]
	_picture = surface.sprite(shown[0], 0, PICTURE)
	_picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	_picture.palette.put(shown[1])
	_picture.palette.flush()


func _write_moves(font: Gen4Font, known: bool) -> void:
	for slot: int in MOVES:
		var y: int = MOVES_Y + LINE * slot
		var has: bool = slot < mon["moves"].size() and int(mon["moves"][slot]) != 0
		_window.write(font, texts[Unknown.NAME] if not known else data.gen4_names(&"move_names")[int(mon["moves"][slot])] if has else "", HEAD[0], y)
		if known and not has:
			_window.write(font, texts[_none], _left_x - font.text_width(texts[_none]) / 2, y)
			continue
		var slash: String = texts[first + Word.SLASH]
		var half: int = font.text_width(slash) / 2
		_window.write(font, slash, _left_x - half, y)
		_window.write_right(font, str(int(mon["pp"][slot])) if known else texts[Unknown.MOVES_LEFT], _left_x - half, y)
		_window.write(font, str(Gen4Mon.slot_max_pp(data, mon, slot)) if known else texts[Unknown.MOVES_LEFT], _left_x + half, y)
