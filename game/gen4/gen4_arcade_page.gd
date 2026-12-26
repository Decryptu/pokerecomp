class_name Gen4ArcadePage
extends Gen4Page
## `applications/frontier/battle_arcade/main.c` and HeartGold's `battle_arcade_game_board.c`: a cursor runs over the
## events of sixteen squares until the button on the touch screen, or half a minute, stops it.

signal stepped

enum Tile { THREE = 32, TWO, ONE, CURSOR }
enum Knob { READY, PRESSED, IDLE }
enum Row { TILES = 0, HELD = 8, ICONS = 11 } ## Of the sprites' palettes.

const PICTURES: StringName = &"frontier_bg"
const OBJECTS: StringName = &"frontier_obj"
const LATER: Dictionary[StringName, Vector3i] = {&"platinum": Vector3i.ZERO, &"heartgold": Vector3i(4, 19, 16)} ## Members further for the maps and tiles, for the backgrounds' colours and for the sprites'.
const MAP: int = 116 ## The roulette's own map follows.
const TILES: int = 120
const LOWER := Vector2i(121, 122) ## Map and tiles.
const COLOURS: int = 167 ## The lower screen's follow, and so do the button's.
const SQUARES := Vector3i(18, 20, 19) ## Tiles, cells and animations.
const BUTTON := Vector3i(21, 23, 22)
const SPRITE_COLOURS: int = 40
const LAYER: int = 3
const PRIORITY: int = 2
const WIDE: int = 4
const FIRST := Vector2i(68, 36)
const STEP: int = 40
const ICONS: Array[int] = [16, 238] ## Of the challenger's and of the trainer's, downwards from [constant ICON_Y].
const ICON_Y: int = 46
const HELD := Vector2i(8, 4)
const STOP := Vector2i(128, 96) ## The button's middle; it is felt [constant REACH] around.
const REACH: int = 32
const OPENING: int = 13 ## Steps before the countdown,
const COUNT: int = 24 ## between its numbers,
const SPIN: int = 900 ## until the cursor stops by itself
const RESULT: int = 30 ## and before the room is back.
const PACES: int = 19 ## In [code]arcade_board[/code]: steps from square to square at each of eight speeds, two bytes each.

var arcade: Gen4FrontierArcade
var at: int ## The cursor's square.
var _pad: Gen4Pad
var _leaps: bool
var _events: Array[int]
var _tiles: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite
var _button: Gen4Sprite


func _init(game_data: GameData, rules: Gen4FrontierArcade) -> void:
	super(game_data)
	arcade = rules
	_leaps = arcade.open_board()
	at = arcade.first_square()
	_events = arcade.board()
	_paint()
	_put_sprites()
	fade(DARK, 0, 6, 3, _run)


func _later() -> Vector3i:
	return LATER[Gen4Layout.family(data.id)]


func _paint() -> void:
	var later: Vector3i = _later()
	top.colours.load(files, PICTURES, COLOURS + later.y, 0, 7)
	top.layer(LAYER).load_tiles(files, PICTURES, TILES + later.x)
	top.layer(LAYER).load_map(files, PICTURES, MAP + later.x)
	bottom.colours.load(files, PICTURES, COLOURS + later.y + 1, 0, 2)
	bottom.layer(LAYER).load_tiles(files, PICTURES, LOWER.y + later.x)
	bottom.layer(LAYER).load_map(files, PICTURES, LOWER.x + later.x)


func _put_sprites() -> void:
	var later: int = _later().z
	var held: int = Gen4PartyPanels.Member.HELD
	top.sprite_colours.load(files, OBJECTS, SPRITE_COLOURS + later, Row.TILES, 8)
	top.sprite_colours.load(files, Gen4PartyPanels.ARCHIVE, Gen4PartyPanels.Member.HELD_COLOURS, Row.HELD, 3)
	top.sprite_colours.put(Gen4Pics.icon_colours(data), Row.ICONS * Gen4Palette.ROW)
	bottom.sprite_colours.load(files, OBJECTS, SPRITE_COLOURS + later + 1, 0, 2)
	var squares: Gen4Cells = Gen4Cells.open(files, OBJECTS, SQUARES.x, SQUARES.y, SQUARES.z)
	_cursor = _sprite(top, squares, Tile.CURSOR, _spot(at), 0)
	for square: int in _events.size():
		_tiles.append(_sprite(top, squares, Tile.THREE, _spot(square), 1))
	for hidden: Gen4Sprite in _tiles + [_cursor]:
		hidden.visible = false
	var item: Gen4Cells = Gen4Cells.open(files, Gen4PartyPanels.ARCHIVE, held + 2, held + 1, held)
	for side: int in ICONS.size():
		var party: Array = arcade.run["party"] if side == 0 else arcade.foes[0]["party"]
		for slot: int in party.size():
			var species: int = int(party[slot]["species"])
			var form: int = int(party[slot].get("form", 0))
			var place := Vector2i(ICONS[side], ICON_Y + slot * STEP)
			var icon: Gen4Sprite = top.sprite(Gen4Pics.icon(data, species, form), Gen4PartyPanels.Icon.FULL, place, PRIORITY, 1)
			icon.row = Row.ICONS + Gen4Pics.icon_row(data, species, form)
			if int(party[slot]["item"]) != 0:
				top.sprite(item, Gen4PartyPanels.Held.ITEM, place + HELD, PRIORITY).row = Row.HELD
	_button = _sprite(bottom, Gen4Cells.open(files, OBJECTS, BUTTON.x, BUTTON.y, BUTTON.z), Knob.IDLE, STOP, 0)


func _sprite(screen: Gen4Surface, cells: Gen4Cells, sequence: int, place: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = screen.sprite(cells, sequence, place, PRIORITY, order)
	out.speed = 1.0
	return out


func _spot(square: int) -> Vector2i:
	return FIRST + Vector2i(square % WIDE, square / WIDE) * STEP


func step(pad: Gen4Pad) -> void:
	_pad = pad
	top.step_sprites()
	bottom.step_sprites()
	stepped.emit()


func _wait(steps: int) -> void:
	for _step: int in steps:
		await stepped


func _run() -> void:
	await _wait(OPENING)
	top.layer(LAYER).load_map(files, PICTURES, MAP + _later().x + 1)
	await stepped
	for count: Tile in [Tile.THREE, Tile.TWO, Tile.ONE]:
		for tile: Gen4Sprite in _tiles:
			tile.visible = true
			tile.play(count)
		sound(&"SEQ_SE_DP_WIN_OPEN2")
		await _wait(COUNT)
	for square: int in _tiles.size():
		_tiles[square].play(_events[square])
	_cursor.visible = true
	_button.play(Knob.READY)
	sound(&"SEQ_SE_DP_UG_020")
	await _spin()
	await stepped
	arcade.event = _events[at] as Gen4FrontierArcade.Event
	for tile: Gen4Sprite in _tiles:
		tile.play(arcade.event)
	sound(&"SEQ_SE_DP_PIRORIRO2")
	await _wait(RESULT)
	leave()


func _spin() -> void: ## `UpdateCursorPosition` and `CheckStopButtonPressed`
	var pace: int = Gen4Tables.of(files, &"arcade_board")[PACES + int(arcade.run["speed"]) * 2]
	var since: int = 0
	for _step: int in SPIN:
		await stepped
		since += 1
		if since >= pace:
			since = 0
			at = arcade.first_square() if _leaps else (at + 1) % _tiles.size()
			_cursor.position = Vector2(_spot(at))
			sound(&"SEQ_SE_DP_BUTTON3")
		if _pad.touched and Vector2(_pad.touch - STOP).length_squared() < REACH * REACH:
			_button.play(Knob.PRESSED)
			sound(&"SEQ_SE_DP_BUTTON9")
			return
