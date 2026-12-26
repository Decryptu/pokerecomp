class_name Gen4FrontierRoom
extends RefCounted
## `frontier_graphics.c`: one of [constant COUNT] rooms of the Battle Frontier, painted backgrounds that people and
## a few objects stand on. Positions are pixels of the room; the person numbered [constant EYE] carries the screen along.

const COUNT: int = 17
const ROW_SIZE: int = 40
const NONE: int = 0xFFFF
enum Row { SCRIPT = 12, TEXTS = 14, MUSIC = 16, MAP = 22, TILES = 24, COLOURS = 26, FRONT_MAP = 28, FRONT_TILES = 30, FRONT_COLOURS = 32, FRONT_MOVES = 35 }
const PICTURES: StringName = &"frontier_bg"
const OBJECTS: StringName = &"frontier_obj"
const KINDS: Array[Vector4i] = [Vector4i(33, 35, 34, 44), Vector4i(33, 35, 34, 44), Vector4i(24, 26, 25, 42), Vector4i(27, 29, 28, 43)] ## Of objects, tiles, cells, animations and colours (`Unk_ov104_022417D8`): the lift's door, and what flanks the Battle Arcade's screen.
const LATER_COLOURS: Dictionary[StringName, int] = {&"platinum": 0, &"heartgold": 16} ## So many members further.
const LOWER: Dictionary[StringName, Vector3i] = {&"platinum": Vector3i(125, 126, 171), &"heartgold": Vector3i(129, 130, 190)} ## Tiles, map and colours.
const TEXT_LAYER: int = 1
const FRONT_LAYER: int = 2
const BACK_LAYER: int = 3
const PEOPLE: int = 2 ## The priority that puts them between the two pictures.
const FOOT := Vector2i(8, 16) ## From a place in a script to the middle of the person there.
const HALF := Vector2i(8, 0) ## And to that of its 32 pixel picture.
const SHADOWS: StringName = &"wifi2dchar"
const SHADOW_COLOURS: int = 13 ## A boy's, who lends them to everybody's shadow; a girl's are two further.
const EYE := Vector2i(112, 96) ## Where the screen keeps whoever carries it.
const LEADER: int = 0xEEEE ## The player's own looks.
const TABLE_END: int = 0xFD13
const OBJECT_ORDER: int = 50
const BELT_ROOM: int = 3 ## The Battle Factory's corridor, whose second picture is the floor under the first.

const CARD := Vector2i(133, 192) ## Its tiles and colours.
const DIM: int = 8 ## Of sixteen, a picture on a screen.
const HALL_ROOM: int = 10 ## The Battle Hall's stage, whose screen flickers and whose beams a script lights.
const ARCADE_ROOM: int = 16 ## Whose front picture is the event on the screen.
const BEAMS := Vector2i(8, 9) ## Sixteenths of them, and of what they fall on.
const FLICKER: int = 13 ## Steps between its two pictures, the second right behind the first in the cartridge.
const TURN: int = 9 ## Steps between three rows of colours that take turns in the middle one's place.
const TURNING: int = 5

var people: Dictionary[int, Gen4FrontierPerson] = {}
var objects: Dictionary[int, Gen4Sprite] = {}
var number: int
var scroll := Vector2i.ZERO
var shake := Vector2i.ZERO
var drifting: bool = false ## The front picture moves up by itself, as under a conveyor belt.
var lit: bool = true: ## The front picture is seen.
	set(value):
		lit = value
		_page.top.layer(FRONT_LAYER).visible = value
var _page: Gen4Page
var _row: PackedByteArray
var _eye: Gen4FrontierPerson
var _shadow: Gen4Cells
var _shadow_colours := Gen4Palette.new()
var _shadow_source: PackedByteArray
var _playing: Dictionary[int, bool] = {}
var _screens: Array = [] ## `[tiles, map]` of the stage's two pictures.
var _turning := PackedByteArray()
var _steps: int = 0


func _init(page: Gen4Page, room: int, gender: int) -> void:
	_page = page
	number = room
	_shadow = Gen4Cells.open(page.files, SHADOWS, 2, 0, 1)
	_shadow_source = Nds2d.palette(page.files.unpacked(SHADOWS, SHADOW_COLOURS + gender * 2))
	_shadow_colours.put(_shadow_source)
	_row = Gen4Tables.of(page.files, &"frontier_scenes").slice(room * ROW_SIZE, (room + 1) * ROW_SIZE)
	page.top.clear()
	page.bottom.clear()
	_paint(BACK_LAYER, value(Row.TILES), value(Row.MAP), value(Row.COLOURS))
	if value(Row.FRONT_MAP) != NONE:
		paint_front(value(Row.FRONT_TILES), value(Row.FRONT_MAP), value(Row.FRONT_COLOURS))
		page.top.set_priority(FRONT_LAYER, BACK_LAYER if room == BELT_ROOM else 1)
	if room == BELT_ROOM:
		page.top.set_priority(BACK_LAYER, PEOPLE)
	page.top.set_priority(TEXT_LAYER, 0)
	if room == HALL_ROOM:
		_set_stage()
	elif room == ARCADE_ROOM:
		page.top.set_priority(FRONT_LAYER, PEOPLE)
		lit = false
	var lower: Vector3i = LOWER[Gen4Layout.family(page.data.id)]
	var under: Gen4Layer = page.bottom.layer(0)
	page.bottom.colours.load(page.files, PICTURES, lower.z, 0, 1)
	under.load_tiles(page.files, PICTURES, lower.x)
	under.load_map(page.files, PICTURES, lower.y)


static func lay_card(surface: Gen4Surface, files: Gen4Files, number: int, area: Rect2i) -> void: ## HeartGold's, behind the text of a choosing screen: a corner or an edge for each of nine tiles.
	var layer: Gen4Layer = surface.layer(number)
	surface.colours.load(files, PICTURES, CARD.y, 1, 1)
	layer.load_tiles(files, PICTURES, CARD.x, 1)
	var around: Rect2i = area.grow(1)
	for y: int in around.size.y:
		for x: int in around.size.x:
			var part: int = (0 if y == 0 else 6 if y == around.size.y - 1 else 3) + (0 if x == 0 else 2 if x == around.size.x - 1 else 1)
			layer.put_entry(around.position.x + x, around.position.y + y, 1 << 12 | part + 1)


func value(at: Row) -> int:
	return _row[at] if at == Row.FRONT_MOVES else _row.decode_u16(at)


func paint_front(tiles: int, map: int, colours: int) -> void:
	_paint(FRONT_LAYER, tiles, map, colours)


func _paint(number_of: int, tiles: int, map: int, own_colours: int) -> void:
	var layer: Gen4Layer = _page.top.layer(number_of)
	var deep: bool = _row[0] != 0
	var source: Dictionary = Nds2d.screen(_page.files.unpacked(PICTURES, map))
	var area := Vector2i(int(source["width"]), int(source["height"]))
	layer.resize(area.x, area.y)
	layer.palette = _page.top.colours
	if deep:
		var colours: PackedByteArray = Nds2d.palette(_page.files.unpacked(PICTURES, own_colours))
		layer.palette = Gen4Palette.new(colours.size() / 4)
		layer.palette.put(colours)
		layer.palette.flush()
		layer.step = Gen4Palette.WIDTH
	else:
		layer.palette.load(_page.files, PICTURES, own_colours, 0, 11)
	layer.load_tiles(_page.files, PICTURES, tiles)
	layer.copy_map(source["entries"], area.x, Rect2i(Vector2i.ZERO, area), Vector2i.ZERO) # Row by row, however wide, as extended backgrounds are.


func dim(sixteenths: int, count: int) -> void: ## The first [param count] colours of the room itself.
	var colours: Gen4Palette = _page.top.layer(BACK_LAYER).palette
	colours.blend(0, count, Color.BLACK, sixteenths, Nds2d.palette(_page.files.unpacked(PICTURES, value(Row.COLOURS))))
	colours.flush()


func dim_person(id: int, sixteenths: int) -> void:
	people[id].dim(sixteenths)
	if _eye != null and people[id].looks == _eye.looks: # The player's, whose palette is everybody's shadow's too.
		_shadow_colours.blend(0, Gen4Palette.ROW, Color.BLACK, sixteenths, _shadow_source)


func _set_stage() -> void: ## `BattleHallBattleRoomSceneSetup`
	for picture: int in 2:
		_screens.append([Nds2d.characters(_page.files.unpacked(PICTURES, value(Row.TILES) + picture))["pixels"], Nds2d.screen(_page.files.unpacked(PICTURES, value(Row.MAP) + picture))])
	_turning = Nds2d.palette(_page.files.unpacked(PICTURES, value(Row.COLOURS))).slice(TURNING * Gen4Palette.ROW * 4, (TURNING + 3) * Gen4Palette.ROW * 4)
	_page.top.set_priority(FRONT_LAYER, PEOPLE)
	_page.top.layer(FRONT_LAYER).add_up(BEAMS.x, BEAMS.y)
	lit = false


func _step_stage() -> void:
	_steps += 1
	if _steps % FLICKER == 0:
		var picture: Array = _screens[(_steps / FLICKER + 1) % 2]
		var across: int = int(picture[1]["width"])
		var back: Gen4Layer = _page.top.layer(BACK_LAYER)
		back.put_tiles(picture[0])
		back.copy_map(picture[1]["entries"], across, Rect2i(0, 0, across, int(picture[1]["height"])), Vector2i.ZERO)
	if _steps % TURN == 0:
		_page.top.colours.put(_turning, (TURNING + 1) * Gen4Palette.ROW, Gen4Palette.ROW, (_steps / TURN + 1) % 3 * Gen4Palette.ROW)


func add_person(id: int, looks: int, facing: int, at: Vector2i, shown: bool, leads: bool) -> void:
	remove_person(id)
	var person := Gen4FrontierPerson.new(_page, looks, facing, at - FOOT)
	person.shown = shown
	person.shadow = _page.top.sprite(_shadow, 0, at, PEOPLE, Gen4FrontierPerson.UNDER)
	person.shadow.palette = _shadow_colours
	people[id] = person
	if leads:
		_eye = person


func remove_person(id: int) -> void:
	if not people.has(id):
		return
	if _eye == people[id]:
		_eye = null
	people[id].drop()
	people.erase(id)


func add_object(kind: int, id: int, at: Vector2i, shown: bool, playing: bool) -> void:
	var from: Vector4i = KINDS[kind]
	var sprite: Gen4Sprite = _page.top.sprite(Gen4Cells.open(_page.files, OBJECTS, from.x, from.y, from.z), 0, at, 1, OBJECT_ORDER)
	sprite.palette = Gen4Palette.new()
	sprite.palette.load(_page.files, OBJECTS, from.w + LATER_COLOURS[Gen4Layout.family(_page.data.id)], 0, 1)
	sprite.palette.flush()
	sprite.visible = shown
	sprite.speed = 1.0
	place(id, sprite, at, playing)


func add_picture(id: int, drawn: Array, at: Vector2i) -> void: ## `ov104_02232CE0`, halfway to black.
	var sprite: Gen4Sprite = _page.top.sprite(drawn[0], 0, at, 0, OBJECT_ORDER)
	sprite.palette = Gen4Palette.new()
	sprite.palette.blend(0, Gen4Palette.ROW, Color.BLACK, DIM, drawn[1])
	sprite.palette.flush()
	place(id, sprite, at)


func place(id: int, sprite: Gen4Sprite, at: Vector2i, playing: bool = false) -> void: ## From now on the room carries it along.
	remove_object(id)
	sprite.set_meta(&"at", at)
	objects[id] = sprite
	_playing[id] = playing


func remove_object(id: int) -> void:
	if objects.has(id):
		objects[id].queue_free()
		objects.erase(id)
		_playing.erase(id)


func play_object(id: int, sequence: int) -> void:
	if objects.has(id):
		objects[id].play(sequence, true)
		_playing[id] = true


func hold_object(id: int) -> void:
	_playing[id] = false


func object_done(id: int) -> bool:
	return not objects.has(id) or objects[id].finished()


func moving() -> bool:
	return people.values().any(func(person: Gen4FrontierPerson) -> bool: return person.moving())


func step() -> void:
	if not _screens.is_empty():
		_step_stage()
	for person: Gen4FrontierPerson in people.values():
		person.step()
	scroll = shake if _eye == null else _eye.at - EYE + shake
	_show(_page.top.layer(BACK_LAYER))
	if value(Row.FRONT_MAP) != NONE and value(Row.FRONT_MOVES) == 1:
		_show(_page.top.layer(FRONT_LAYER))
	if drifting:
		_page.top.layer(FRONT_LAYER).scroll.y = (_page.top.layer(FRONT_LAYER).scroll.y + 1) % Gen4Palette.WIDTH
	for person: Gen4FrontierPerson in people.values():
		person.stand(scroll)
	for id: int in objects:
		objects[id].position = Vector2(objects[id].get_meta(&"at") - scroll)
		if _playing[id]:
			objects[id].step()


func close() -> void:
	for id: int in people.keys():
		remove_person(id)
	for id: int in objects.keys():
		remove_object(id)


func _show(layer: Gen4Layer) -> void: ## Nothing is repeated beyond the edges of a room.
	if layer.scroll != scroll or layer.shown.size == Gen4Surface.SIZE:
		layer.scroll = scroll
		layer.shown = Rect2i(-scroll, layer.size * Nds2d.TILE).intersection(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE))
