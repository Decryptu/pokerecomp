class_name Gen5TownMapPage
extends Gen4Page
## The Town Map (`townmap.c`), to look at or to choose where to fly. It answers `{"action": &"back" | &"closed" | &"fly", "zone": number}`.

enum { BAR, TEXT, ROADS, GROUND } ## The lower backgrounds,
enum { INFO, FRAME } ## and the upper ones.
enum Look { PLATE, CITY, CITY_CHOSEN, CHOSEN, CURSOR, RING, PLAYER, LARGER, SMALLER, LARGER_PUSHED, SMALLER_PUSHED, NONE = -1 }
const LOOKS: Dictionary[Gen5TownMap.Kind, Vector2i] = { ## As it is and with the cursor on it, once the player has been there.
	Gen5TownMap.Kind.CITY: Vector2i(1, 2), Gen5TownMap.Kind.ROUTE: Vector2i(-1, -1), Gen5TownMap.Kind.LANDMARK: Vector2i(-1, 3),
	Gen5TownMap.Kind.FACILITY: Vector2i(13, 3), Gen5TownMap.Kind.TOWN: Vector2i(14, 15), Gen5TownMap.Kind.TOWER: Vector2i(16, 18),
}
const TOWER_SEEN: int = 17
const FRAME_FILES := Vector3i(1, 6, 15) ## Colours, tiles and map of the upper screen.
const TEXTS: Array[int] = [185, 377]
const TEXT_ROW: int = 14
const BAR_ROW: int = 15
const TOUCH_ROW: int = 12
const INK := Vector2i(1, 2)
const LIGHT_INK := Vector2i(15, 1)
const RADIUS: int = 12 ## Of every place of the first pair.
const NAME_AREA := Rect2i(0, 0, 24, 3)
const QUESTION_AREA := Rect2i(0, 21, 24, 3)
const TEXT_DOWN: int = 4
const TITLE_Y: int = 48
const ABOUT_AT := Vector2i(28, 80)
const LANDMARK_AT: Array[Vector2i] = [
	Vector2i(16, 128), Vector2i(16, 144), Vector2i(16, 160), Vector2i(136, 128), Vector2i(136, 144), Vector2i(136, 160),
]
const AVENUE: int = 490 ## Its zone,
const AVENUE_FROM: int = 326 ## which one flies to from this one.
const AVENUE_RIGHT: int = 226
const SHOPPERS: Array[int] = [0x7F, 0x80] ## Counts.
const CENTRE := Vector2i(128, 96)
const NOWHERE_AT := Vector2i(118, 78)
const RETURN_AT := Vector2i(232, 168)
const CLOSE_AT := Vector2i(200, 168)
const ZOOM_AT := Vector2i(168, 168)
const ZOOM_AREA := Rect2i(168, 168, 25, 25)
const ZOOM_TIME: int = 10
const LARGE: float = 2.0
const LIMITS := Rect2i(-128, -96, 256, 168) ## How far the enlarged map goes.
const EDGES := Rect2i(16, 16, 225, 121) ## A cursor beyond them pushes the map,
const PUSH: int = 4
const FADE: int = 8
const WRITING: int = 3 ## Vertical blanks that the console is busy with a place's texts.

var state: Gen4State
var map: Gen5TownMap
var flies: bool
var _anywhere: bool
var _bar: Gen5TouchBar
var _font: Gen4Font
var _texts: PackedStringArray
var _places: Dictionary[int, Gen4Sprite] = {} ## Those with a mark; the zone tells them apart.
var _shown: Array[int] = [] ## All that there are.
var _chosen: int = Gen5TownMap.NOWHERE
var _cursor: Gen4Sprite
var _ring: Gen4Sprite
var _player: Gen4Sprite
var _plate: Gen4Sprite
var _name: Gen4Window
var _naming: bool = false
var _info: Gen4Window
var _by_pen: bool = false
var _decided: bool = false
var _still: bool = false ## The map has not moved, so that places draw the cursor.
var _button: Gen4Sprite
var _large: bool = false
var _zoom: int = -1 ## Vertical blanks since the map began to grow or shrink.
var _path := [Vector2i.ZERO, Vector2i.ZERO]
var _scale: float = 1.0
var _at := Vector2i.ZERO ## How far the enlarged map is moved.
var _pen := Gen4Pad.NO_TOUCH
var _busy: int = 0
var _later := Gen4Pad.new() ## What is still held in a step's second half.


## [param how]: `fly` to choose a place that one has been to, `anywhere` for all of them, been to or not.
func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	_anywhere = how.get("anywhere", false)
	flies = _anywhere or how.get("fly", false)
	map = Gen5TownMap.new(data, state)
	_font = Gen5Font.of(data)
	_texts = data.gen4_text(TEXTS[int(Gen5Layout.family(data.id) == Gen5Layout.SECOND)])
	_open_top()
	_open_bottom()
	_open_marks()
	var here: int = map.here()
	_cursor.position = map.point(here, Gen5TownMap.CURSOR_X) if here != Gen5TownMap.NOWHERE else NOWHERE_AT
	_choose(_under())
	fade(DARK, 0, FADE)


func _open_top() -> void:
	top.colours.load(files, Gen5TownMap.PICTURES, FRAME_FILES.x)
	var frame: Gen4Layer = top.layer(FRAME)
	frame.load_tiles(files, Gen5TownMap.PICTURES, FRAME_FILES.y)
	frame.load_map(files, Gen5TownMap.PICTURES, FRAME_FILES.z)
	top.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	_info = top.window(INFO, Rect2i(0, 0, 32, 24), TEXT_ROW)
	_info.colours(INK.x, INK.y, 0)


func _open_bottom() -> void:
	bottom.set_priority(BAR, 1)
	bottom.set_priority(TEXT, 0)
	Gen5Common.load_bar(bottom, data, BAR, BAR_ROW)
	Gen5TownMap.draw(bottom, files, ROADS, GROUND)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	_name = bottom.window(TEXT, NAME_AREA, TEXT_ROW)
	_name.colours(INK.x, INK.y, 0)
	_name.position.y += TEXT_DOWN
	if flies:
		var question: Gen4Window = bottom.window(TEXT, QUESTION_AREA, TEXT_ROW)
		question.colours(LIGHT_INK.x, LIGHT_INK.y, 0)
		question.write(_font, _texts[0], 16, 0)
		question.position.y += TEXT_DOWN
	_bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, {Gen5TouchBar.Round.RETURN: RETURN_AT, Gen5TouchBar.Round.CLOSE: CLOSE_AT}, 0)


func _open_marks() -> void:
	bottom.sprite_colours.load(files, Gen5TownMap.PICTURES, Gen5TownMap.SPRITE_COLOURS, 0, TOUCH_ROW)
	var marks: Gen4Cells = Gen5TownMap.cells(files)
	_cursor = _mark(marks, Look.CURSOR, Vector2i.ZERO, 0, 0)
	_plate = _mark(marks, Look.PLATE, CENTRE, 1, 1)
	_ring = _mark(marks, Look.RING, Vector2i.ZERO, 2, 3)
	_ring.visible = false
	_button = _mark(marks, Look.LARGER, ZOOM_AT, 0, 0)
	var other: int = Gen5Keys.CITIES[1 - Gen5Keys.CITIES.find(map.city())]
	for place: int in map.count:
		if map.value(place, Gen5TownMap.ZONE) != other:
			_shown.append(place)
			if map.value(place, Gen5TownMap.KIND) != Gen5TownMap.Kind.ROUTE:
				_places[place] = _mark(marks, Look.CITY, map.point(place), 2, 4)
	var here: int = map.here()
	_player = _mark(marks, Look.PLAYER, map.point(here) if here != Gen5TownMap.NOWHERE else Vector2i.ZERO, 2, 2)
	_player.visible = here != Gen5TownMap.NOWHERE
	_show_marks()


func _mark(marks: Gen4Cells, look: Look, at: Vector2i, priority: int, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(marks, look, at, priority, order)
	out.speed = Gen4Sprite.SPEED
	return out


# --- The places ---------------------------------------------------------------------------------------------

func _is_hidden(place: int) -> bool:
	return not _anywhere and map.hidden(place)


func _been_to(place: int) -> bool:
	var flag: int = map.value(place, Gen5TownMap.ARRIVED)
	return _anywhere or flag != Gen5TownMap.NONE and map.flag(flag)


func _can_fly_to(place: int) -> bool:
	return _anywhere or _been_to(place) and map.value(place, Gen5TownMap.FLY) != 0


func _show_marks() -> void:
	for place: int in _places:
		var kind: int = map.value(place, Gen5TownMap.KIND)
		var look: int = LOOKS[kind].y if place == _chosen else LOOKS[kind].x
		if kind == Gen5TownMap.Kind.TOWER and place != _chosen and _been_to(place):
			look = TOWER_SEEN
		var known: bool = kind in [Gen5TownMap.Kind.LANDMARK, Gen5TownMap.Kind.TOWN, Gen5TownMap.Kind.TOWER] or _been_to(place)
		_places[place].visible = known and look != Look.NONE and not _is_hidden(place)
		if _places[place].visible:
			_places[place].play(look)


func _under() -> int: ## What the cursor is on: the first of them.
	var spot: Vector2 = _on_map(_cursor.position)
	for place: int in _shown:
		if not _is_hidden(place) and map.touches(place, spot):
			return place
	return Gen5TownMap.NOWHERE


func _on_map(spot: Vector2) -> Vector2:
	return (spot - Vector2(CENTRE) + Vector2(_at)) / _scale + Vector2(CENTRE)


func _on_screen(spot: Vector2i) -> Vector2:
	return (Vector2(spot - CENTRE) * _scale).floor() + Vector2(CENTRE - _at)


func _choose(place: int) -> void:
	_chosen = place
	_info.fill(0)
	_ring.visible = place != Gen5TownMap.NOWHERE
	if place != Gen5TownMap.NOWHERE:
		_ring.position = _on_screen(map.point(place, Gen5TownMap.CURSOR_X))
		_ring.play(Look.RING, true)
		_tell(place)
	_show_marks()
	_name.fill(0)
	_naming = place != Gen5TownMap.NOWHERE and not _large
	_plate.visible = _naming
	if _naming:
		_plate.play(Look.PLATE, true)


func _name_of(place: int) -> String:
	return _avenue()["name"] if map.value(place, Gen5TownMap.ZONE) == AVENUE and not _avenue().is_empty() else map.name_of(place)


func _avenue() -> Dictionary:
	return state.extra.get(Gen5Avenue.RECORD, {})


func _tell(place: int) -> void: ## About it, above.
	_info.write_centred(_font, _name_of(place), TITLE_Y)
	_write(map.value(place, Gen5TownMap.TEXT), ABOUT_AT)
	var avenue: bool = map.value(place, Gen5TownMap.ZONE) == AVENUE
	var described: bool = map.value(place, Gen5TownMap.ARRIVED) == Gen5TownMap.NONE or _been_to(place) and not _is_hidden(place)
	if not described or avenue and not _avenue().get("open", false):
		return
	for number: int in LANDMARK_AT.size():
		var line: int = map.value(place, Gen5TownMap.LANDMARKS + number)
		if avenue and number >= LANDMARK_AT.size() / 2:
			var text: String = Gen4Text.filled(_texts[line], {0: str(_avenue_numbers()[number - LANDMARK_AT.size() / 2])})
			_info.write_right(_font, text, AVENUE_RIGHT, LANDMARK_AT[number].y)
		else:
			_write(line, LANDMARK_AT[number])


func _write(line: int, at: Vector2i) -> void:
	if line != Gen5TownMap.NONE:
		_info.write(_font, _texts[line], at.x, at.y)


func _avenue_numbers() -> Array[int]: ## Its rank, those who were served and those who are there.
	var served: int = 0
	for id: int in SHOPPERS:
		served += Gen5Counts.of(state, id)
	var there: int = 0
	for list: String in ["keepers", "customers"]:
		there += (_avenue()[list] as Array).filter(func(one: Variant) -> bool: return one != null).size()
	return [int(_avenue()["rank"]), served, there]


# --- Every step ---------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if _naming and _plate.finished():
		_naming = false
		_name.write(_font, _name_of(_chosen), 16, 2)
	if finished or fading():
		return
	var done: Gen5TouchBar.Round = _bar.step(pad)
	if _bar.heard != &"":
		sound(_bar.heard)
	_step_button(pad)
	_blank(pad)
	_later.held = pad.held
	_later.touch = pad.touch
	_blank(_later)
	if done != Gen5TouchBar.Round.NONE and not fading():
		leave({"action": &"back" if done == Gen5TouchBar.Round.RETURN else &"closed"}, DARK, FADE)


func _blank(pad: Gen4Pad) -> void: ## What happens sixty times a second.
	if fading():
		return
	if _busy > 0:
		_busy -= 1
		return
	if _zoom >= 0:
		_step_zoom()
		return
	_still = not (_large and not _bar.pushing() and _move_map(pad))
	if _still and not _bar.pushing() and _look():
		return
	_step_cursor(pad)


func _look() -> bool: ## At what the cursor is on; whether one flies there.
	var place: int = _under()
	if flies and _decided and place != Gen5TownMap.NOWHERE and place == _chosen and _can_fly_to(place):
		var zone: int = map.value(place, Gen5TownMap.ZONE)
		sound(&"SEQ_SE_DECIDE1")
		leave({"action": &"fly", "zone": AVENUE_FROM if zone == AVENUE else zone}, DARK, FADE)
		return true
	if (not _by_pen or _decided) and place != _chosen:
		if place != Gen5TownMap.NOWHERE:
			sound(&"SEQ_SE_SELECT1")
			_busy = WRITING
		_choose(place)
	return false


func _step_cursor(pad: Gen4Pad) -> void:
	var way: Vector2i = Gen5TownMap.held(pad)
	var from := Vector2i(_cursor.position)
	_decided = pad.hit(PokeButton.A)
	if way != Vector2i.ZERO or _decided:
		_by_pen = false
	var drawn := Vector2.ZERO
	if _still and not _by_pen:
		var near: int = _near(from)
		if near != Gen5TownMap.NOWHERE:
			drawn = _on_screen(map.point(near, Gen5TownMap.CURSOR_X)) - Vector2(from)
	_cursor.position = Gen5TownMap.walk(from, way, drawn)
	if not _decided and pad.touched_in(Rect2i(0, Gen5TownMap.TOP, Gen5TownMap.SIZE.x + 1, Gen5TownMap.SIZE.y - Gen5TownMap.TOP + 1)):
		_by_pen = true
		_decided = true
		_cursor.position = pad.touch
	_cursor.visible = not _by_pen


func _near(spot: Vector2i) -> int: ## The place that draws the cursor.
	var second: bool = Gen5Layout.family(data.id) == Gen5Layout.SECOND
	var found: int = Gen5TownMap.NOWHERE
	var least: float = INF
	for place: int in _shown:
		var radius: int = map.value(place, Gen5TownMap.RADIUS) if second else RADIUS
		var away: float = Vector2(spot).distance_squared_to(_on_screen(map.point(place, Gen5TownMap.CURSOR_X)))
		if away < radius * radius * _scale and away < least and not _is_hidden(place):
			found = place
			least = away
	return found


# --- The enlarged map ---------------------------------------------------------------------------------------

func _step_button(pad: Gen4Pad) -> void:
	if _button.sequence in [Look.LARGER_PUSHED, Look.SMALLER_PUSHED]:
		if _button.finished():
			_button.play(Look.SMALLER if _large else Look.LARGER)
		return
	var pen: bool = pad.touched_in(ZOOM_AREA)
	if _zoom >= 0 or not (pen or pad.hit(PokeButton.SELECT)):
		return
	_by_pen = pen
	_button.play(Look.SMALLER_PUSHED if _large else Look.LARGER_PUSHED, true)
	sound(&"SEQ_SE_SYS_10" if _large else &"SEQ_SE_SYS_09")
	_path = [_at, Vector2i.ZERO] if _large else [Vector2i.ZERO, Vector2i(_cursor.position) - CENTRE]
	_large = not _large
	_zoom = 0
	_choose(Gen5TownMap.NOWHERE)


func _step_zoom() -> void:
	var part: float = float(_zoom) / ZOOM_TIME
	var grown: float = part if _large else 1.0 - part
	_scale = lerpf(1.0, LARGE, grown)
	var from: Vector2i = _path[0]
	_place_map(from + (_path[1] - from) * _zoom / ZOOM_TIME, grown)
	_zoom = _zoom + 1 if _zoom < ZOOM_TIME else -1


func _place_map(to: Vector2i, grown: float = 1.0) -> void:
	_at = to.clamp(Vector2i(Vector2(LIMITS.position) * grown), Vector2i(Vector2(LIMITS.end) * grown))
	for number: int in [ROADS, GROUND]:
		bottom.layer(number).scale = Vector2.ONE * _scale
		bottom.layer(number).position = Vector2(CENTRE) * (1.0 - _scale) - Vector2(_at)
	for place: int in _places:
		_places[place].position = _on_screen(map.point(place))
		_places[place].scale = Vector2.ONE * _scale
	if _player.visible:
		_player.position = _on_screen(map.point(map.here()))
	if _chosen != Gen5TownMap.NOWHERE:
		_ring.position = _on_screen(map.point(_chosen, Gen5TownMap.CURSOR_X))


func _move_map(pad: Gen4Pad) -> bool: ## By a cursor at its edge, or by the pen.
	var by := Vector2i.ZERO
	var spot := Vector2i(_cursor.position)
	var way: Vector2i = Gen5TownMap.held(pad)
	if way.x < 0 and spot.x < EDGES.position.x or way.x > 0 and spot.x >= EDGES.end.x:
		by.x = way.x * PUSH
	if way.y < 0 and spot.y < EDGES.position.y or way.y > 0 and spot.y >= EDGES.end.y:
		by.y = way.y * PUSH
	var moved: bool = by != Vector2i.ZERO
	var on_map: bool = pad.touch != Gen4Pad.NO_TOUCH and pad.touch.y <= Gen5TownMap.SIZE.y
	if on_map and not pad.touched and _pen != Gen4Pad.NO_TOUCH and pad.touch != _pen:
		by = _pen - pad.touch
		moved = true
	_pen = pad.touch if on_map else Gen4Pad.NO_TOUCH
	if moved:
		_place_map(_at + by)
	return moved
