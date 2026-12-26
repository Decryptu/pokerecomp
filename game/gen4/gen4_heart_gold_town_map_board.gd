class_name Gen4HeartGoldTownMapBoard
extends RefCounted

## The map of Johto and Kanto as the touch screen shows it: its ground, the player on it, the cursor,
## and the towns to fly to. It scrolls under the cursor or the pen, and the Pokégear shows it larger, with
## marks where something was noted down and where the Pokémon that roam are.

const ARCHIVE: StringName = &"pgmap_gra"
enum Member { SPRITE_COLOURS, CHARACTERS, CELLS, ANIMATIONS, TILES = 10, MAP }
enum Layer { LIGHTS = 2, GROUND }
enum Look { CURSOR, PLAYER, ROAMER, NOTED = 4, FAR = 9, OPEN, AIMED } ## Sequences; the last three are a town's to fly to.
const WHOLE := Rect2i(0, 0, 47, 20)
const SEA: Array = [[Rect2i(48, 0, 6, 20), Vector2i(22, 0)], [Rect2i(54, 0, 3, 20), Vector2i(29, 0)]] ## Over what is not unlocked, from the first and from the second on.
const SAFARI: Array[Rect2i] = [Rect2i(48, 27, 5, 6), Rect2i(41, 20, 5, 6)] ## Before and after Cianwood City was seen.
const SAFARI_AT := Vector2i(1, 9)
const RUINS: Rect2i = Rect2i(55, 20, 3, 4) ## And the ferry's, for somebody who is there.
const RUINS_AT := Vector2i(19, 1)
const FERRY: Rect2i = Rect2i(55, 24, 3, 3)
const FERRY_AT := Vector2i(24, 15)
const PRIORITY: int = 2
const SQUARE: int = Nds2d.TILE
const TOP: int = 8
const GLIDE: int = 2 ## Steps any move takes.
const GROW: int = 4 ## And the change from one size to the other.
const WAYS: Dictionary = {PokeButton.UP: Vector2i.UP, PokeButton.DOWN: Vector2i.DOWN, PokeButton.LEFT: Vector2i.LEFT, PokeButton.RIGHT: Vector2i.RIGHT}
const PULLS := Vector2i(5, 9) ## Dots the pen goes for each square, on either size.

var rules: Gen4HeartGoldTownMapRules
var square: Vector2i ## The cursor's.
var corner: Vector2i ## The first square seen.
var near: bool = false ## The larger map is shown.
var cursor: Gen4Sprite
var aimed: int = -1 ## Which of [member Gen4HeartGoldTownMapRules.flights] the cursor is on.
var _surface: Gen4Surface
var _state: Gen4State
var _map: PackedInt32Array
var _wide: int
var _origin: int
var _row: int
var _cells: Gen4Cells
var _player: Gen4Sprite
var _player_at: Vector2i
var _towns: Array[Gen4Sprite] = []
var _marks: Array[Gen4Sprite] = []
var _spots: Array[Vector2] = [] ## Of each mark, in dots of the whole map.
var _at: Vector2 ## The cursor on the whole map, in its own dots, on its way to [member square].
var _shift: Vector2 ## Where the map lies on the screen, on its way there from [member corner].
var _scale: float = 1.0
var _left: int = 0 ## Steps to the end of a move.
var _held: Vector2i ## Where the pen last pulled from.
var _lit: int = -1


## [param place] is where the first column is on the screen, and the row the sprites' colours go to.
func _init(surface: Gen4Surface, data: GameData, state: Gen4State, map_rules: Gen4HeartGoldTownMapRules, player: Vector2i, place: Vector2i, large: bool = false) -> void:
	_surface = surface
	_state = state
	rules = map_rules
	_origin = place.x
	_row = place.y
	_player_at = player
	square = player
	near = large
	corner = rules.corner_about(player, view())
	var files: Gen4Files = data.gen4_files()
	var source: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, Member.MAP))
	_map = source["entries"]
	_wide = source["width"]
	for number: int in [Layer.LIGHTS, Layer.GROUND]:
		surface.layer(number).resize(_wide, int(source["height"]))
		surface.layer(number).load_tiles(files, ARCHIVE, Member.TILES)
	surface.layer(Layer.LIGHTS).add_up(10, 6)
	_draw_ground()
	surface.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS, _row, Gen4Palette.WIDTH / Gen4Palette.ROW - _row)
	_cells = Gen4Cells.open(files, ARCHIVE, Member.CHARACTERS, Member.CELLS, Member.ANIMATIONS).one_row()
	cursor = _sprite(Look.CURSOR, 1)
	_player = _sprite(Look.PLAYER, 2)
	_player.speed = 0.0
	_player.set_frame(state.gender)
	_arrive()


func view() -> Vector2i:
	return Gen4HeartGoldTownMapRules.NEAR_VIEW if near else Gen4HeartGoldTownMapRules.VIEW


func seen(flag: int) -> bool:
	return _state.flag(Gen4FieldFlags.FLY_POINTS + flag)


func _copy(from: Rect2i, to: Vector2i, layer: Layer = Layer.GROUND) -> void:
	_surface.layer(layer).copy_map(_map, _wide, from, to)


func _draw_ground() -> void: ## `ov101_021EAF40`
	_copy(WHOLE, Vector2i.ZERO)
	for index: int in range(rules.level, SEA.size()):
		_copy(SEA[index][0], SEA[index][1])
	for flight: Dictionary in rules.unseen(seen):
		_copy(flight["unseen"], flight["corner"])
	_copy(SAFARI[int(seen(rules.cianwood_flag()))], SAFARI_AT)
	if rules.is_on(Gen4HeartGoldTownMapRules.SINJOH_RUINS):
		_copy(RUINS, RUINS_AT)
	if rules.is_on(Gen4HeartGoldTownMapRules.SS_AQUA):
		_copy(FERRY, FERRY_AT)


func _sprite(look: Look, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = _surface.sprite(_cells, look, Vector2i.ZERO, PRIORITY, order)
	out.speed = Gen4Sprite.SPEED
	out.row = _row
	return out


func close() -> void:
	for sprite: Gen4Sprite in _towns + _marks + ([cursor, _player] as Array[Gen4Sprite]):
		sprite.queue_free()
	for number: int in [Layer.LIGHTS, Layer.GROUND]:
		_surface.drop(number)


func go_back(to: Vector2i, first: Vector2i) -> void: ## As the map was left.
	square = to
	corner = first
	_arrive()


## `ov101_021EA238`. [param roamers] are the maps where the four that roam are, -1 for one that does not.
func show_marks(memos: Gen4HeartGoldMemos, roamers: Array[int]) -> void:
	for slot: int in roamers.size():
		var place: Dictionary = rules.place_of(roamers[slot])
		if not place.is_empty():
			_mark(Look.ROAMER, 3, place["spot"]).set_frame(slot)
	for place: Dictionary in rules.places:
		if memos.has(int(place["map"])):
			_mark(Look.NOTED, 4, place["spot"])
	_place()


func _mark(look: Look, order: int, spot: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = _sprite(look, order)
	out.speed = 0.0
	_marks.append(out)
	_spots.append(Vector2(spot))
	return out


func show_towns(from: Gen4HeartGoldTownMapRules.Region) -> void: ## `ov101_021EA4D0`: those that were seen, and whether one flies there [param from] here.
	for index: int in rules.flights.size():
		var town: Gen4Sprite = _sprite(Look.OPEN if rules.reachable(index, from) else Look.FAR, 3)
		town.visible = seen(int(rules.flights[index]["flag"]))
		_towns.append(town)
	_place()


func aim(from: Gen4HeartGoldTownMapRules.Region) -> int: ## `ov101_021EA8A8`: the town under the cursor lights up if one flies there; answers the one that is there at all.
	var here: int = rules.flight_at(square, seen)
	var now: int = here if here >= 0 and rules.reachable(here, from) else -1
	if now != aimed:
		if aimed >= 0:
			_towns[aimed].play(Look.OPEN)
		if now >= 0:
			_towns[now].play(Look.AIMED)
		aimed = now
	return here


func light(map: int) -> void: ## `ov101_021EB1E0`: every part of a place; -1 for none.
	if map == _lit:
		return
	_lit = map
	_surface.layer(Layer.LIGHTS).clear()
	var blocks: Array[Rect2i] = rules.blocks_of(map)
	for index: int in range(0, blocks.size(), 2):
		_copy(blocks[index], blocks[index + 1].position, Layer.LIGHTS)


func moving() -> bool:
	return _left > 0


static func way_of(pad: Gen4Pad) -> Vector2i:
	var out := Vector2i.ZERO
	for button: int in WAYS:
		out += WAYS[button] if pad.down(button) else Vector2i.ZERO
	return out


func go(way: Vector2i) -> bool: ## The cursor by one square, unless the map ends there.
	var to: Vector2i = rules.moved(square, way)
	if to == square:
		return false
	square = to
	corner = rules.followed(corner, square, view())
	_left = GLIDE
	return true


func touch(pen: Vector2i) -> void: ## The cursor jumps under the pen, which may then pull the map.
	square = rules.under(corner, (pen - Vector2i(_origin, TOP)) / (SQUARE * _size()), view())
	_held = pen
	_arrive()


func pull(pen: Vector2i) -> void: ## `FlyMap_HandleTouchInput_DraggingMap`
	var by: int = PULLS[int(near)]
	var to: Vector2i = rules.dragged(corner, (pen - _held) / by, square, view())
	if to.x != corner.x:
		_held.x = pen.x - (pen.x - _held.x) % by
	if to.y != corner.y:
		_held.y = pen.y - (pen.y - _held.y) % by
	if to != corner:
		corner = to
		_left = GLIDE


func resize() -> void: ## `ov101_021EC49C`: to the other size, about the cursor.
	near = not near
	corner = rules.corner_about(square, view())
	_left = GROW


func _size() -> int:
	return 2 if near else 1


func _resting() -> Vector2: ## Of the map on the screen, once it stands still.
	return Vector2(Vector2i(_origin, TOP) - corner * SQUARE * _size())


func _arrive() -> void:
	_left = 0
	_at = square * SQUARE
	_shift = _resting()
	_scale = _size()
	_place()


func step() -> void:
	if _left == 0:
		return
	_at += (Vector2(square * SQUARE) - _at) / _left
	_shift += (_resting() - _shift) / _left
	_scale += (_size() - _scale) / _left
	_left -= 1
	_place()


func _on_screen(dots: Vector2) -> Vector2:
	return (dots * _scale + _shift).floor()


func _place() -> void: ## `PokegearMap_OnVBlank_UpdateCursorAffine`, and the sprites with it.
	for number: int in [Layer.LIGHTS, Layer.GROUND]:
		var layer: Gen4Layer = _surface.layer(number)
		layer.scroll = Vector2i((-_shift / _scale).floor())
		layer.transform = Transform2D(0.0, Vector2.ONE * _scale, 0.0, _shift + Vector2(layer.scroll) * _scale)
	var middle: Vector2 = Vector2.ONE * SQUARE / 2.0
	cursor.position = _on_screen(_at + middle)
	cursor.scale = Vector2.ONE * _scale
	_player.position = _on_screen(Vector2(_player_at * SQUARE) + middle)
	for index: int in _marks.size():
		_marks[index].position = _on_screen(_spots[index])
	for index: int in _towns.size():
		var area: Rect2i = rules.flights[index]["area"]
		_towns[index].position = _on_screen(Vector2(area.position * SQUARE) + Vector2(area.size * SQUARE) / 2.0)
