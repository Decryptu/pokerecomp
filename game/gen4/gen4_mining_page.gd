class_name Gen4MiningPage
extends Gen4Page
## The wall of Sinnoh's Underground that is dug into (`mining.c`), on the lower screen: a pickaxe and a hammer, the dirt
## they loosen square by square, and the crack that runs along the top until the wall comes down. It answers `cleared`.

signal ticked

enum Layer { BOARD, THINGS, DIRT, WORDS }
const SHAKEN: Array[Layer] = [Layer.BOARD, Layer.THINGS, Layer.DIRT]
enum Act { PICKAXE, HAMMER, ON_ROCK, BY_PICKAXE, BY_HAMMER, HIT_THING, HAMMER_CHOSEN, PICKAXE_CHOSEN, DUG }
enum Line { OBTAINED = 17, PINGED = 62, COLLAPSED = 63, CLEARED = 64, FULL = 65, SPHERE = 69, LESSON = 85 }
enum Look { UP, MOVING, DOWN }

const BOARD_TILES: int = 432
const BOARD_ROWS: int = 3 ## Of colours.
const SQUARE: int = 16
const FIRST_LINE: int = 4 ## The tile the wall begins at, under the crack.
const RIGHT: int = 208 ## Where the wall ends and the tools begin.
const DIRT_ROW: int = 2
const DIRT_TILES: Array[int] = [14, 10, 8, 6, 4, 2, 0] ## Its top left tile by layers, in a sheet of 16 across that begins at tile 1.
const ROCK_ROW: int = 7

const HAMMER := Rect2i(26, 6, 6, 8) ## In tiles.
const PICKAXE := Rect2i(26, 15, 6, 8)
const HAMMER_ZONE := Rect2i(215, 44, 37, 66)
const PICKAXE_ZONE := Rect2i(215, 115, 37, 59)
const HAMMER_TILES: int = 18
const PICKAXE_TILES: int = 36
const LOOK_TILES: int = 6
const SHEET: int = 54

const CRACK_TILES: Array[int] = [11, 65, 119, 173]
const CRACK_RIGHT: int = 25
const CRACK_TURNS: int = 24 ## Of the wall's strength, over which the crack's end goes through its pictures.
const SHINE: Array[int] = [2, -1, 4, -1, 2, -1, 0, -1, 2, -1, 4, -1, 2, -1, 0] ## Rows of its own colours, every other step.

const PING_WAIT: int = 22
const COUNT_WAIT: int = 81
const READ_WAIT: int = 60
const CLEARED_WAIT: int = 25
const FALL_SHAKE: int = 44
const GLINT_WAIT: int = 15
const AWAY := Vector2i(0, 240)
const DOWNWARD: int = 2 ## `FADE_TYPE_DOWNWARD_OUT`

var mining: Gen4Mining
var _own: Gen4Underground
var _talk: Gen4Talk
var _pad: Gen4Pad
var _lesson: bool
var _hammer: bool = false
var _chosen: int = 0 ## Steps since a tool was touched.
var _shaking: int = 0
var _glint: int = 0
var _shines: Dictionary[int, int] = {} ## Steps, by thing.
var _shown: PackedStringArray = []
var _tool: Gen4Sprite
var _impact: Gen4Sprite
var _spark: Gen4Sprite
var _button: Gen4Sprite
var _crack: Gen4Sprite
var _glitter: Array[Gen4Sprite] = []


func _init(game_data: GameData, own: Gen4Underground, wall: Gen4Mining, options: Dictionary) -> void:
	super(game_data)
	swapped = true
	mining = wall
	_own = own
	_lesson = not bool(own.kept.get("mined", false))
	top.dress = Gen4Underground.dress(files)
	_talk = Gen4Talk.new(self, options)
	_talk.layer = Layer.WORDS
	_draw_board()
	_draw_things()
	_draw_dirt()
	_make_sprites()
	wipe(false, Gen4Underground.CIRCLE + 1, 6, 1, false, _run, [top] as Array[Gen4Surface])


func step(pad: Gen4Pad) -> void:
	_pad = pad
	_talk.step(pad)
	ticked.emit()
	top.step_sprites()


func _wait(steps: int) -> void:
	for count: int in steps:
		await ticked


func _line(line: Line, slots: Dictionary = {}) -> String:
	return Gen4Underground.text(data, Gen4Underground.Text.COMMON, line, slots)


func _run() -> void:
	sound(&"SEQ_SE_PL_UG_006")
	await _wait(PING_WAIT)
	_talk.say(_line(Line.PINGED, {0: str(mining.treasures)}), {"instant": true})
	await _wait(COUNT_WAIT)
	_talk.close_box()
	if _lesson:
		await _teach()
	while mining.strength > 0 and not mining.cleared():
		await ticked
		_dig()
	_own.kept["mined"] = true
	var cleared: bool = mining.cleared()
	if cleared:
		Gen4FieldRecords.score(_own.state, Gen4Layout.family(data.id), Gen4Underground.Score.UNCOVERED)
		await _celebrate()
	else:
		await _come_down()
	await _hand_over()
	_talk.close_box()
	wipe(true, Gen4Underground.CIRCLE, 6, 1, false, finish.bind({"cleared": cleared}), [top] as Array[Gen4Surface])


func _teach() -> void:
	_talk.say(_line(Line.LESSON))
	await ticked
	while _talk.printing() or not _pressed():
		await ticked
	_talk.close_box()


func _pressed() -> bool:
	return _pad.touched or _pad.hit(PokeButton.A)


func _read() -> void: ## A line stands until it is passed, or a while.
	var left: int = READ_WAIT
	while left > 0:
		await ticked
		if not _talk.printing():
			left -= 1
			if _pressed():
				return


func _dig() -> void: ## `Mining_MainGameLoop`
	if _pad.touched and _pad.touch.x >= RIGHT:
		_choose(_pad.touch)
	elif _pad.touched and _pad.touch.y >= FIRST_LINE * Nds2d.TILE:
		_strike(_pad.touch / SQUARE - Vector2i(0, FIRST_LINE / 2))
	elif _chosen > 0:
		_chosen = 0
		_draw_tools(Look.DOWN)
	if _glint > 0:
		_glint -= 1
		if _glint == 0:
			sound(&"SEQ_SE_DP_KIRAKIRA3")
	for thing: int in mining.newly_dug():
		_shines[thing] = 0
	_shake()
	_shine()


func _choose(at: Vector2i) -> void:
	if not HAMMER_ZONE.has_point(at) and not PICKAXE_ZONE.has_point(at):
		return
	_hammer = HAMMER_ZONE.has_point(at)
	_chosen = 1
	_draw_tools(Look.MOVING)
	sound(&"SEQ_SE_DP_SELECT")
	_button.position = Vector2(232, 80 if _hammer else 152)
	_button.play(Act.HAMMER_CHOSEN if _hammer else Act.PICKAXE_CHOSEN, true)


func _strike(square: Vector2i) -> void:
	var struck: Gen4Mining.Struck = mining.strike(square, _hammer)
	var middle: Vector2i = square * SQUARE + Vector2i(8, FIRST_LINE * Nds2d.TILE + 8)
	var hit: Array = [Act.ON_ROCK, &"SEQ_SE_DP_UG_004"] if struck == Gen4Mining.Struck.ROCK \
			else [Act.BY_HAMMER, &"SEQ_SE_DP_UG_003"] if _hammer else [Act.BY_PICKAXE, &"SEQ_SE_DP_UG_002"]
	_play_at(_tool, Act.HAMMER if _hammer else Act.PICKAXE, middle)
	_play_at(_impact, hit[0], middle)
	sound(hit[1])
	if struck == Gen4Mining.Struck.FOUND:
		_play_at(_spark, Act.HIT_THING, middle)
		_glint = GLINT_WAIT
	_draw_dirt()
	_draw_crack()
	_shaking = 1


static func _play_at(sprite: Gen4Sprite, act: int, at: Vector2i) -> void:
	sprite.position = at
	sprite.play(act, true)


func _move(by: Vector2i) -> void: ## `Mining_ShakeScreen`
	_crack.position = _crack_end() - by
	for layer: Layer in SHAKEN:
		top.layer(layer).scroll = by


func _shake() -> void: ## `Mining_QueueScreenShake`: the weaker the wall, the longer and the wider.
	if _shaking == 0:
		return
	var worn: int = Gen4Mining.FIRM - mining.strength
	var wide: int = 3 + worn / 50
	var by := Vector2i.ZERO
	_shaking += 1
	if _shaking <= worn / 15:
		by.x = mining.random.below(wide) - wide / 2
		by.y = mining.random.below(wide) - wide / 2
	_move(by)
	if _shaking > worn / 10:
		_shaking = 0


func _shine() -> void: ## `Mining_DrawUncoveredItemShines`: over a thing that lies bare.
	for index: int in _shines.keys():
		var at: int = _shines[index]
		var thing: Dictionary = mining.things[index]
		if at == 0:
			sound(&"SEQ_SE_DP_KIRAKIRA4")
			for number: int in _glitter.size():
				var x: int = mining.random.below(thing.row.size.x * SQUARE)
				var y: int = mining.random.below(thing.row.size.y * SQUARE)
				_play_at(_glitter[number], Act.DUG + number, thing.at * SQUARE + Vector2i(x, y + FIRST_LINE * Nds2d.TILE))
		if at < SHINE.size() and SHINE[at] >= 0:
			top.colours.load(files, &"ug_parts", thing.row.colours, BOARD_ROWS + index, 1, SHINE[at])
		_shines[index] = at + 1
		if at == SHINE.size():
			_shines.erase(index)


func _celebrate() -> void:
	for count: int in CLEARED_WAIT:
		await ticked
		_shine()
	sound(&"SEQ_SE_DP_PIRORIRO2")
	_talk.say(_line(Line.CLEARED))
	await _read()
	_talk.close_box()


func _come_down() -> void:
	for count: int in FALL_SHAKE:
		await ticked
		_shaking = 1
		_shake()
	await ticked
	_move(Vector2i.ZERO)
	await ticked
	sound(&"SEQ_SE_DP_UG_001")
	wipe(true, DOWNWARD, 15, 1, false, Callable(), [top] as Array[Gen4Surface])
	while fading():
		await ticked
	for sprite: Gen4Sprite in [_tool, _impact, _spark, _button, _crack] + _glitter:
		sprite.hide()
	for layer: Layer in SHAKEN:
		top.layer(layer).hide()
	await ticked
	top.brightness = 0
	_talk.say(_line(Line.COLLAPSED))
	await _read()
	_talk.close_box()


func _hand_over() -> void: ## What was dug up in time goes into the bag, as long as that has room.
	for index: int in mining.treasures:
		if not mining.things[index].dug:
			continue
		var thing: int = mining.things[index].row.thing
		var size: int = mining.size_of(thing)
		var named: String = Gen4Underground.text(data, Gen4Underground.Text.THINGS_COUNTED, thing)
		await ticked
		if Gen4Underground.is_sphere(thing):
			_talk.say(_line(Line.SPHERE, {1: str(size), 2: named}))
		else:
			_talk.say(_line(Line.OBTAINED, {2: Gen4Underground.capital(named)}))
			Gen4TelevisionNews.dug(_own.state, thing)
		await _read()
		_own.count_dug(thing)
		if not _own.take_dug(thing, size):
			_talk.say(_line(Line.FULL))
			await _read()
			_talk.close_box()


func _draw_board() -> void:
	top.colours.load(files, &"ug_fossil", 1, 0, BOARD_ROWS)
	top.colours.set_colour(0, Color.BLACK)
	for number: Layer in SHAKEN:
		top.layer(number).resize(64, 32)
	for number: Layer in [Layer.BOARD, Layer.THINGS]:
		top.layer(number).load_tiles(files, &"ug_fossil", 0)
	top.layer(Layer.BOARD).load_map(files, &"ug_fossil", 2)
	top.layer(Layer.DIRT).load_tiles(files, &"ug_parts", 9, 1)
	for number: Layer in [Layer.BOARD, Layer.THINGS, Layer.DIRT, Layer.WORDS]:
		top.set_priority(number, Layer.WORDS - number)
	_draw_tools(Look.DOWN)


func _draw_tools(look: Look) -> void:
	for hammer: bool in [true, false]:
		var area: Rect2i = HAMMER if hammer else PICKAXE
		var first: int = (HAMMER_TILES if hammer else PICKAXE_TILES) + LOOK_TILES * (look if hammer == _hammer else Look.UP)
		top.layer(Layer.THINGS).fill(area, first, SHEET)


func _draw_things() -> void:
	var layer: Gen4Layer = top.layer(Layer.THINGS)
	var first: int = BOARD_TILES
	for index: int in mining.things.size():
		var thing: Dictionary = mining.things[index]
		var size: Vector2i = thing.row.size * 2
		var row: int = BOARD_ROWS + index if index < mining.treasures else ROCK_ROW
		layer.load_tiles(files, &"ug_parts", thing.row.tiles, first)
		top.colours.load(files, &"ug_parts", thing.row.colours, row, 1)
		for tile: int in size.x * size.y:
			var at := Vector2i(tile % size.x, tile / size.x)
			if Gen4Mining.fills(thing.row, at.y / 2 * (size.x / 2) + at.x / 2):
				layer.put_entry(thing.at.x * 2 + at.x, thing.at.y * 2 + FIRST_LINE + at.y, row << 12 | first + tile)
		first += size.x * size.y


func _draw_dirt() -> void:
	var layer: Gen4Layer = top.layer(Layer.DIRT)
	for square: int in mining.dirt.size():
		var at := Vector2i(square % Gen4Mining.SIZE.x, square / Gen4Mining.SIZE.x) * 2 + Vector2i(0, FIRST_LINE)
		layer.fill(Rect2i(at, Vector2i(2, 2)), DIRT_ROW << 12 | DIRT_TILES[mining.dirt[square]] + 1, 16)


func _crack_end() -> Vector2i: ## `Mining_CalcWallCrackEndPos`
	return Vector2i(mining.strength / 4 * 4 + 16, 16)


func _draw_crack() -> void:
	var layer: Gen4Layer = top.layer(Layer.BOARD)
	var length: int = (RIGHT - (mining.strength / 4 * 4 + 8)) / Nds2d.TILE
	for column: int in length:
		for line: int in CRACK_TILES.size():
			var x: int = CRACK_RIGHT - column
			layer.put_entry(x, line, layer.entries[line * layer.size.x + x] & 0xFC00 | CRACK_TILES[line] - column % 3)
	_crack.play(6 - mining.strength / 4 * 4 % CRACK_TURNS / 4)


func _make_sprites() -> void: ## Those the original made first are the nearest.
	top.sprite_colours.load(files, &"ug_anim", 7, 0, 1)
	top.sprite_colours.load(files, &"ug_fossil", 1, 1, BOARD_ROWS)
	var cells: Gen4Cells = Gen4Cells.open(files, &"ug_anim", 6, 5, 4)
	var made: Array[Gen4Sprite] = []
	for number: int in 7:
		made.append(top.sprite(cells, 0, AWAY, 0, number))
	_button = made[0]
	_impact = made[1]
	_spark = made[2]
	_glitter = made.slice(3, 6)
	_tool = made[6]
	_crack = top.sprite(Gen4Cells.open(files, &"ug_anim", 3, 2, 1), 0, AWAY, 0, made.size())
	_crack.row = 1
	for sprite: Gen4Sprite in made:
		sprite.speed = Gen4Sprite.SPEED
