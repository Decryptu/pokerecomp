class_name Gen4HeartGoldPokedexArea
extends Gen4HeartGoldPokedexView

## Where a species lives (`PokedexApp_MainSeq_68`): the map of Johto or Kanto above, with the places lighting
## up, and below the list of them, the three times and, once it can be reached, the other region.

enum Member { BOTH = 81, ONE = 80, SUB_MAP = 82, SUB_TILES = 83, MAIN_MAP = 84, MAIN_TILES = 85, REGIONS = 86, REGION_TILES = 87, UNKNOWN = 88 }
enum Line { JOHTO = 65, UNKNOWN = 128, MORNING = 129, SWITCH = 132, SHOW_ALL = 134, AREA = 142 }
enum Colours { HEAD = 118, MARKS = 122 }
const HEADS: Array[int] = [115, 116, 117]
const MARKS: Array[int] = [119, 120, 121]
const TITLE: Array[int] = [1, 2, 0, 9, 2, 2]
const TIME: Array[int] = [1, 1, 3, 7, 2, 1]
const NAME: Array[int] = [1, 0, 16, 9, 2, 1]
const UNKNOWN: Array[int] = [1, 13, 12, 14, 2, 1]
const UNKNOWN_AT := Vector2i(10, 11)
const SWITCH: Array[int] = [1, 1, 5, 6, 2, 1]
const ONE_REGION: Array[int] = [1, 18, 1, 7, 2, 1]
const TWO_REGIONS: Array[Array] = [[1, 9, 1, 7, 2, 1], [1, 24, 1, 7, 2, 1]]
const REGION_AREAS: Array[Rect2i] = [Rect2i(70, 6, 60, 20), Rect2i(190, 6, 58, 20)]
const REGION_ROWS := Vector2i(12, 10) ## Of the one shown, and of the other.
const ROW: Array[int] = [2, 10, 11, 18, 2, 1]
const ROW_PICKS := Vector2i(82, 221)
const ICON := Vector2i(36, 112)
const HEAD_AT := Vector2i(68, 44)
const HEAD_OVER: int = 2 ## Its look over a place that is marked.
const TIMES := Vector2i(32, 76) ## The first of them, 32 lines apart.
const TIME_STEP: int = 32
const TIME_TOUCH := Vector2i(33, 77)
const TIME_RADIUS: int = 13
const SCROLLS := Vector2i(-72, 104) ## Of the map, for each region.
const GLIDE: int = 8
const HALF_BEAT: int = 15
const SIXTEENTHS: float = 16.0
const PLAIN: String = "render_mode unshaded"
const ADDED: String = "render_mode unshaded, blend_add" ## The map under the marks keeps all of its light.
const PALE := Vector2i(5, 9)
const LIGHT := Vector2i(15, 12)

var time: int = 0
var kanto: bool = false
var places: Gen4HeartGoldPokedexPlaces
var _rows: Gen4HeartGoldPokedexRows
var _marks: Array = [] ## `[sprite, row, kinds]`
var _on_rows: Array = [] ## What goes with the list.
var _ring: Gen4Sprite
var _head: Gen4Sprite
var _unknown: Gen4Window
var _block: Vector2i ## Where the player is.
var _time: Gen4Window
var _beat: int = 0
var _added := Shader.new()
var _lights: Array[ShaderMaterial] = [] ## Of the marks, by [member _kind] less one.
var _kind: int = Gen4HeartGoldPokedexPlaces.Kind.TIMED


func _init(page: Gen4HeartGoldPokedexPage) -> void:
	super(page)
	_block = page.block
	_added.code = Gen4Palette.INDEXED.replace(PLAIN, ADDED)
	for row: int in 2:
		_lights.append(top.colours(Colours.MARKS).material(row).duplicate())
		_lights[row].shader = _added


func open() -> void:
	top.surface.layer(0).resize(64, 32)
	top.background(0, Member.REGION_TILES, Member.REGIONS, 3).scroll = Vector2i(SCROLLS.y if kanto else SCROLLS.x, 0)
	top.surface.set_priority(1, 0)
	top.surface.set_priority(2, 1)
	top.background(3, Member.MAIN_TILES, Member.MAIN_MAP, 2)
	top.window(TITLE).write(top.font(), top.say(Line.AREA))
	top.print_in(NAME, Gen4PokedexText.name(data, species), 36)
	_time = top.window(TIME)
	_unknown = top.print_in(UNKNOWN, top.say(Line.UNKNOWN), 56)
	var look: Dictionary = Gen4PokedexArt.shown_as(data, state, species)
	top.icon(species, look["form"], ICON).playing = false
	_head = top.sprite(HEADS, Colours.HEAD, 0, Vector2i.ZERO, 0, 3)
	bottom.background(3, Member.SUB_TILES, Member.SUB_MAP, 3)
	bottom.background(0, Member.SUB_TILES, Member.BOTH if _both() else Member.ONE, 1)
	bottom.print_in(SWITCH, bottom.say(Line.SWITCH), 24, PALE)
	if _both():
		for index: int in 2:
			bottom.print_in(TWO_REGIONS[index], bottom.say(Line.JOHTO + index), 28, LIGHT, true)
	else:
		bottom.print_in(ONE_REGION, bottom.say(Line.JOHTO), 28, PALE)
	bottom.button(26, TIMES + Vector2i(0, TIME_STEP), 10, 0, 3)
	_ring = bottom.button(27, TIMES, 9, 0, 0)
	_look_up()


func _both() -> bool:
	return Gen4PokedexRecords.is_national(state)


func _look_up() -> void: ## Everything the time and the region decide.
	places = Gen4HeartGoldPokedexPlaces.new(data, species, time, kanto)
	_ring.position = TIMES + Vector2i(0, TIME_STEP * time)
	_time.fill(0)
	var said: String = top.say(Line.MORNING + time)
	var font: Gen4Font = Gen4Font.of(data)
	_time.write(font, said, 28 - font.text_width(said) / 2)
	if _both():
		for index: int in 2:
			bottom.surface.layer(0).repaint(Rect2i([9, 24][index], 1, 7, 2), REGION_ROWS.x if index == int(kanto) else REGION_ROWS.y)
	_show_unknown(places.rows.is_empty())
	_list()
	_mark()


func _show_unknown(on: bool) -> void:
	_unknown.visible = on
	if on:
		top.put_map(3, Member.UNKNOWN, UNKNOWN_AT)
	else:
		top.surface.layer(3).load_map(top.files, top.archive, Member.MAIN_MAP)


func _list() -> void:
	bottom.remove(_on_rows)
	var parts: Array = [[bottom.print_in(ROW, bottom.say(Line.SHOW_ALL + int(kanto)), 72, LIGHT, true)]]
	for row: Dictionary in places.rows:
		parts.append([bottom.print_in(ROW, row["name"], 72, LIGHT, true)])
	_rows = Gen4HeartGoldPokedexRows.new(bottom, parts, ROW_PICKS)
	_on_rows = _rows.nodes()


func _mark() -> void: ## `ov18_021F4384`: all places, or the one in the middle of the list.
	top.remove(_marks.map(func(row: Array) -> Gen4Sprite: return row[0]))
	_marks.clear()
	var here: Vector2i = _here()
	var over: bool = false
	for index: int in places.rows.size():
		if _rows.at != 0 and _rows.at != index + 1:
			continue
		for mark: Vector3i in places.rows[index]["marks"]:
			var spot := Vector2i(mark.y, mark.z)
			_marks.append([top.sprite(MARKS, Colours.MARKS, mark.x, spot, 20, 3), int(places.rows[index]["kinds"])])
			var size: Vector2i = Gen4HeartGoldPokedexPlaces.SHAPES.find_key(mark.x) * Gen4HeartGoldPokedexPlaces.TILE
			over = over or Rect2i(spot - size / 2, size).has_point(here)
	_head.position = here
	_head.visible = (_block.x >= Gen4HeartGoldPokedexPlaces.KANTO + 1) == kanto
	_head.play(int(state.gender != 0) + (HEAD_OVER if over else 0))
	_kind = Gen4HeartGoldPokedexPlaces.Kind.TIMED
	_beat = 0
	_glow()


func _here() -> Vector2i: ## `ov18_021F40E4`
	var block: Vector2i = _block
	if block.x >= Gen4HeartGoldPokedexPlaces.KANTO + 1:
		block.x -= Gen4HeartGoldPokedexPlaces.KANTO
	return block * Gen4HeartGoldPokedexPlaces.TILE + HEAD_AT


func _glow() -> void: ## `ov18_021EE26C`: the places of the time and those of any time in turn.
	var level: int = _beat if _beat <= HALF_BEAT else HALF_BEAT * 2 - _beat
	for row: Array in _marks:
		var sprite: Gen4Sprite = row[0]
		sprite.visible = int(row[1]) & _kind != 0
		sprite.row = _kind - 1
		sprite.material = _lights[_kind - 1]
		sprite.modulate.a = level / SIXTEENTHS


func step(pad: Gen4Pad) -> void:
	_beat += 1
	if _beat == HALF_BEAT * 2:
		_beat = 0
		_kind = Gen4HeartGoldPokedexPlaces.Kind.TIMED + Gen4HeartGoldPokedexPlaces.Kind.SPECIAL - _kind
	_glow()
	var layer: Gen4Layer = top.surface.layer(0)
	layer.scroll.x = int(move_toward(layer.scroll.x, SCROLLS.y if kanto else SCROLLS.x, GLIDE))
	_rows.step(pad)
	if _rows.began:
		chosen(_rows.by_pen)
	if _rows.moved:
		_mark()
	if not _rows.turning():
		_ask(pad)


func _ask(pad: Gen4Pad) -> void:
	var to: int = time
	var other: bool = kanto
	for index: int in 3:
		if pad.touched and (pad.touch - TIME_TOUCH - Vector2i(0, TIME_STEP * index)).length_squared() <= TIME_RADIUS * TIME_RADIUS:
			to = index
	if pad.hit(PokeButton.A):
		to = (time + 1) % 3
	if _both():
		for index: int in 2:
			if pad.touched_in(REGION_AREAS[index]) or pad.hit([PokeButton.L, PokeButton.R][index]):
				other = index == 1
		if pad.hit(PokeButton.SELECT):
			other = not kanto
	if to == time and other == kanto:
		return
	chosen(pad.touched)
	time = to
	kanto = other
	_look_up()
