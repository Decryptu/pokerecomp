class_name Gen3CableCarScreen
extends Gen3Scene # `cable_car.c`: the ride between Route 112 and Mt. Chimney, through the ash that falls halfway up. Option `down`: from the mountain.

const MUSIC: int = 425
const RIDE: int = 570
const ALL: int = 32
const PLAYERS: Array[int] = [100, 105] # OBJ_EVENT_GFX_RIVAL_BRENDAN_NORMAL and _MAY_NORMAL.
const HIKERS: Array[int] = [55, 31, 32]
const HIKER_ODDS: int = 64
const GO_WEST: int = 6
const GO_EAST: int = 7
const CABLES: int = 9
const SEGMENT := Vector2i(12, 3) # The ground's pieces, five in a column.
const SEGMENT_BYTES: int = 72
const STRIP: int = 9 # The rows of ground one column shows.
const GROUND: Array = [[2, Vector2i(0, 14)], [3, Vector2i(12, 17)], [4, Vector2i(24, 20)], [0, Vector2i(0, 17)], [1, Vector2i(0, 20)], [0, Vector2i(12, 20)], [1, Vector2i(12, 23)], [0, Vector2i(24, 23)]]
const UP: Dictionary = {"way": -1, "car": Vector2i(176, 43), "pylon": Vector2i(176, 16), "trees": Vector2i(0, 80), "from": Vector2i(0, 20), "column": 12,
	"weather": Gen3FieldWeather.Weather.SUNNY, "next": Gen3FieldWeather.Weather.VOLCANIC_ASH, "change": 350}
const DOWN: Dictionary = {"way": 1, "car": Vector2i(104, 9), "pylon": Vector2i(96, 232), "trees": Vector2i(0, 4), "from": Vector2i(28, 20), "column": 4,
	"weather": Gen3FieldWeather.Weather.VOLCANIC_ASH, "next": Gen3FieldWeather.Weather.SUNNY, "change": 265}

enum State { BEFORE, CHANGING, AFTER, LEAVING, END }

var down: bool
var state: State = State.BEFORE
var weather: Gen3FieldWeather
var hiker: Dictionary = {} # Whoever walks below: `who`, their `anim`, `at` and `clock`.
var _assets: Gen3Assets
var _trip: Dictionary
var _way: int
var _timer: int = 0
var _drift: int = 0
var _ground: Image
var _pylon: Image
var _trees: Image
var _pylon_scroll: Vector2i
var _trees_scroll: Vector2i
var _ground_scroll := Vector2i.ZERO
var _base := Vector2i.ZERO
var _moved := Vector2i.ZERO
var _from: Vector2i
var _column: int
var _piece: int = 2
var _strip := PackedByteArray()
var _player: int
var _rider: Gen3SpriteAnim


func _init(game_data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void:
	super(game_data)
	_assets = data.gen3_assets(&"voyage")
	down = bool(options.get("down", false))
	_trip = DOWN if down else UP
	_way = _trip["way"]
	_player = PLAYERS[events.gender & 1]
	_rider = person(_player, 0)
	weather = Gen3FieldWeather.new(data, Gen3Palette.new(), events)
	weather.start()
	weather.set_current_and_next_no_delay(_trip["weather"])
	weather.run_tasks()
	_send_hiker(events.random.next())
	_lay_scenery()
	fade(3, 16, 0)
	sounds.append({"kind": "music_in", "id": MUSIC, "speed": 1})


func _lay_scenery() -> void:
	_ground = _layer()
	_pylon = _layer()
	_trees = _layer()
	_pylon_scroll = _trip["pylon"]
	_trees_scroll = _trip["trees"]
	_from = _trip["from"]
	_column = _trip["column"]
	_copy(_trees, _assets.bytes("trees_map"), 0, Rect2i(0, 17, 32, 15))
	_copy(_pylon, _assets.bytes("pylon_top"), 0, Rect2i(0, 0, 5, 2))
	_copy(_pylon, _assets.bytes("pylon_pole"), 0, Rect2i(0, 2, 2, 20))
	if down:
		_lay_ground(1, Vector2i(24, 26))
	_cut_strip()
	_draw_column()
	for row: Array in GROUND:
		_lay_ground(row[0], row[1])


func _lay_ground(piece: int, at: Vector2i) -> void:
	_copy(_ground, _assets.bytes("ground_map"), piece * SEGMENT_BYTES, Rect2i(at, SEGMENT))


func _layer() -> Image: # One BG's screen block, wrapping past its 32 rows and columns.
	return Gen3Canvas.solid(Vector2i.ONE * ALL * 8, Gen3Canvas.CLEAR).duplicate()


func _copy(layer: Image, map: PackedByteArray, from: int, area: Rect2i) -> void: # `CopyToBgTilemapBufferRect_ChangePalette`, from byte [param from].
	for cell: int in area.size.x * area.size.y:
		_cell(layer, map.decode_u16(from + cell * 2), area.position + Vector2i(cell % area.size.x, cell / area.size.x))


func _clear(layer: Image, area: Rect2i) -> void:
	for cell: int in area.size.x * area.size.y:
		_cell(layer, 0, area.position + Vector2i(cell % area.size.x, cell / area.size.x))


func _cell(layer: Image, word: int, at: Vector2i) -> void:
	var tile: Image = cached(["tile", word], func() -> Image:
		var map := PackedByteArray([word & 0xFF, word >> 8])
		return Gen3Canvas.tilemap(_assets.bytes("hill_tiles"), map, colors_of("hill_palette", _assets), Vector2i.ONE))
	layer.blit_rect(tile, Rect2i(0, 0, 8, 8), Vector2i(at.x & 31, at.y & 31) * 8)


func _step() -> void:
	_timer += 1
	_step_ride()
	if finished:
		return
	if state != State.END:
		_step_pylon()
	_step_ground()
	_step_weather()
	_step_hiker()
	_rider.animate()


func _step_ride() -> void: # `Task_CableCar`.
	match state:
		State.BEFORE:
			if _timer == _trip["change"]:
				weather.set_next(_trip["next"])
				state = State.CHANGING
		State.CHANGING:
			if weather.sprites.ash_created if not down else weather.current == Gen3FieldWeather.Weather.SUNNY:
				state = State.AFTER
			elif down and _timer >= _trip["change"] + 8:
				for sprite: Gen3WeatherSprites.WeatherSprite in weather.sprites.all_sprites():
					sprite.invisible = not sprite.invisible
		State.AFTER:
			if _timer == RIDE:
				state = State.LEAVING
				fade(3, 0, 16)
				fade_music(4)
		State.LEAVING:
			if not fading():
				state = State.END
		State.END:
			finish()


func _step_pylon() -> void: # The pylon that passes in front, put up and taken down out of sight, and the trees behind.
	_pylon_scroll.x = (_pylon_scroll.x + _way) & 255
	if _timer % 2 == 0:
		_pylon_scroll.y += _way
	if _timer % 8 == 0:
		_trees_scroll += Vector2i.ONE * _way
	var top: PackedByteArray = _assets.bytes("pylon_top")
	match [_pylon_scroll.x, down]:
		[175, false]: _clear(_pylon, Rect2i(0, 22, 2, 10))
		[40, false]: _clear(_pylon, Rect2i(3, 0, 2, 2))
		[32, false]: _clear(_pylon, Rect2i(2, 0, 1, 2))
		[16, false]:
			_copy(_pylon, top, 0, Rect2i(0, 0, 5, 2))
			_copy(_pylon, _assets.bytes("pylon_pole"), 0, Rect2i(0, 2, 2, 30))
			_pylon_scroll.y = 64
		[176, true]: _copy(_pylon, _assets.bytes("pylon_pole"), 0, Rect2i(0, 2, 2, 30))
		[16, true]:
			_clear(_pylon, Rect2i(2, 0, 3, 2))
			_clear(_pylon, Rect2i(0, 22, 2, 10))
			_pylon_scroll.y = 192
		[32, true]:
			_copy(_pylon, top, 4, Rect2i(2, 0, 2, 1))
			_copy(_pylon, top, 14, Rect2i(2, 1, 2, 1))
		[40, true]:
			_copy(_pylon, top, 8, Rect2i(4, 0, 1, 1))
			_copy(_pylon, top, 18, Rect2i(4, 1, 1, 1))


func _step_ground() -> void:
	_ground_scroll = _base + _moved * _way
	_moved.x += 1
	if _moved.x % 4 == 0:
		_moved.y += 1
	if _moved.x > 16:
		_draw_column()


func _draw_column() -> void: # `DrawNextGroundSegmentGoingUp` and `GoingDown`: two cells of ground ahead of the car, and nothing left behind it.
	_moved = Vector2i.ZERO
	_base = _ground_scroll
	_from.x = (_from.x + 2 * _way) & 31
	_column += 2 * _way
	var top: int = _from.y + (0 if down else 23)
	for row: int in STRIP:
		_copy(_ground, _strip, (row * SEGMENT.x + _column) * 2, Rect2i(_from.x, top + row, 1, 1))
		_copy(_ground, _strip, (row * SEGMENT.x + _column + 1) * 2, Rect2i(_from.x + 1, top + row, 1, 1))
	if down:
		_clear(_ground, Rect2i(_from.x, _from.y + 23, 2, STRIP))
		if _column == SEGMENT.x - 2:
			_from.y = (_from.y + 3) & 31
			_column = -2
			_cut_strip()
		return
	_clear(_ground, Rect2i(_from.x + 30, 0, 2, ALL))
	if _column == 0:
		_from.y = (_from.y + 29) & 31
		_column = SEGMENT.x
		_cut_strip()
		_clear(_ground, Rect2i(0, _from.y + 1, ALL, STRIP))


func _cut_strip() -> void: # `BufferNextGroundSegment`: the slope's next edge over two pieces that never change.
	var map: PackedByteArray = _assets.bytes("ground_map")
	var edge: int = (_piece + 2) * SEGMENT_BYTES
	_strip = map.slice(edge, edge + SEGMENT_BYTES) + map.slice(0, 2 * SEGMENT_BYTES)
	_piece = (_piece + 1) % 3


func _step_weather() -> void:
	var sprites: Gen3WeatherSprites = weather.sprites
	if not down:
		_drift = (_drift + 1) % 128
	elif _timer < _trip["change"]:
		_drift = (_drift + 247) % 248
	else:
		sprites.ash_base_x = (sprites.ash_base_x + 247) % 248
	sprites.coord_offset = Vector2i(_drift, 0)
	weather.run_tasks()
	sprites.animate(sprites.coord_offset)


func _send_hiker(roll: int) -> void: # Such a roll is even, so nobody ever goes the car's own way or sets out late.
	if roll % HIKER_ODDS == 0:
		var who: int = HIKERS[roll % HIKERS.size()]
		hiker = {"who": who, "at": Vector2i(240, 146) if down else Vector2i(-16, 80), "clock": 0, "anim": person(who, GO_WEST if down else GO_EAST)}


func _step_hiker() -> void: # `SpriteCB_HikerGoingUp` and `GoingDown`.
	if hiker.is_empty():
		return
	hiker["clock"] += 1
	hiker["at"].x -= _way
	if hiker["clock"] % 4 == 0:
		hiker["at"].y -= _way
	hiker["anim"].animate()
	if hiker["at"].y > Gen3Canvas.SIZE.y or down and hiker["at"].y < 80:
		hiker = {}


func picture() -> Image:
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_assets.bytes("hill_palette").decode_u16(0)))
	canvas.draw(map_image("mountains_map", "hill_tiles", colors_of("hill_palette", _assets), Vector2i(30, 20), {"assets": _assets}), Vector2i.ZERO)
	canvas.draw_wrapped(_trees, _trees_scroll)
	_draw_car(canvas)
	canvas.draw_wrapped(_ground, _ground_scroll)
	canvas.draw_wrapped(_pylon, _pylon_scroll)
	_draw_ash(canvas)
	return shaded(canvas)


func _draw_car(canvas: Gen3Canvas) -> void: # The car hangs from nine lengths of cable that stay where they are.
	if not hiker.is_empty():
		canvas.draw(person_image(hiker["who"], hiker["anim"]), hiker["at"])
	for index: int in CABLES:
		canvas.draw(_part("cable", 2), Vector2i(16 * index + 96, 8 * index - 8))
	var car: Vector2i = _trip["car"] + Vector2i(_timer * 14 / 100, _timer * 67 / 1000) * _way
	canvas.draw(_part("car", 8), car)
	canvas.draw(person_image(_player, _rider), car + Vector2i(24, 31 - maxi(_timer - 1, 0) / 11 % 2))
	canvas.draw(_part("door", 2), car + Vector2i(24, 56))


func _part(name: String, columns: int) -> Image:
	return cached(name, func() -> Image: return Gen3Canvas.tiles(_assets.bytes(name), colors_of("car_palette", _assets), columns))


func _draw_ash(canvas: Gen3Canvas) -> void:
	var share: int = mini(weather.bldalpha & 31, 16)
	if share == 0:
		return
	for sprite: Gen3WeatherSprites.WeatherSprite in weather.sprites.all_sprites():
		if sprite.invisible:
			continue
		var from: int = sprite.anim.image
		var tile: Image = cached(["ash", from], func() -> Image: return Gen3Canvas.tiles(weather.sprites.sheets["ash"], Gen3Canvas.colors(data.world_weather()["palette"]), 8, from, 64))
		canvas.draw(thinned(["ash", from], tile, share), Vector2i(wrapi(sprite.x - 32, -272, 240), wrapi(sprite.y - 32, -96, 160)))
