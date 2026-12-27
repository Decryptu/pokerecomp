class_name Gen4SummaryMon
extends RefCounted

## The sprites that the summaries of both regions have, each in places of its own: a Pokémon's picture
## with its ball and signs, the plates of types and classes, its icon among its moves and the cursors there.

const ARCHIVE: StringName = &"pst_gra"
enum Sign { SPARK = 47, MARKING = 50, STAR = 58, STATUS = 62, STATUS_COLOURS = 65, POKERUS = 133 } ## Of most, the member of its animations; its cells and its tiles follow.
enum Spot { PICTURE, BALL, STATUS, POKERUS, SHINY, CURED, MARKINGS, TYPE, FIRST_TYPE, SECOND_TYPE, FIRST_DETAIL, SECOND_DETAIL, MOVE, CLASS, CURSOR, GAP }
const TYPES_ROW: int = 3 ## Of the sprites' palettes, on either screen.
const BALL_ROWS: Array[int] = [2, 0, 2, 2, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 2, 0, 4, 5, 6, 7, 8, 9, 10, 11]
const MARKING_TILES: Array[int] = [52, 56, 55, 57, 53, 54] ## Circle, triangle, square, heart, star and diamond, eight pixels apart.
const MOVE_STEP := Vector2i(0, 32)
const CONTEST_TYPES: int = 18 ## Of the plates, the first of a contest.

var data: GameData
var surface: Gen4Surface ## Where the Pokémon is.
var lower: Gen4Surface ## Where its moves are.
var motion: Gen4PicMotion
var _spots: Dictionary ## By [enum Spot]; `GAP` is what parts the fifth move from the four.
var _picture: Gen4Sprite
var _ball: Gen4Sprite
var _status: Gen4Sprite
var _pokerus: Gen4Sprite
var _shiny: Gen4Sprite
var _cured: Gen4Sprite
var _markings: Array[Gen4Sprite] = []
var _types: Array[Gen4Sprite] = [] ## The Pokémon's two.
var _moves: Array[Gen4Sprite] = [] ## The four moves' and the new one's.
var _class: Gen4Sprite
var _icon: Gen4Sprite
var _cursors: Array[Gen4Sprite] = [] ## On the move looked at, and on the one being moved.


func _init(game_data: GameData, upper: Gen4Surface, moves_screen: Gen4Surface, spots: Dictionary) -> void:
	data = game_data
	surface = upper
	lower = moves_screen
	_spots = spots


func cells(first: int, characters: int = -1) -> Gen4Cells:
	return Gen4Cells.open(data.gen4_files(), ARCHIVE, characters if characters >= 0 else first + 2, first + 1, first)


func add(resource: Gen4Cells, sequence: int, at: Vector2i, row: int, priority: int = 0, order: int = 0, screen: Gen4Surface = null) -> Gen4Sprite:
	var out: Gen4Sprite = (screen if screen != null else surface).sprite(resource, sequence, at, priority, order)
	paint(out, row)
	return out


static func paint(sprite: Gen4Sprite, row: int) -> void: ## `Sprite_SetExplicitPalette`: in place of the number in the cell its sequence starts with.
	if sprite.sequence < sprite.cells.sequences.size():
		var cell: int = int(sprite.cells.sequences[sprite.sequence]["frames"][0]["cell"])
		sprite.row = row - int(sprite.cells.cells[cell][0]["palette"])


func _open_mon(status_row: int, ball_row: int) -> void:
	_ball = add(_ball_cells(0), 0, _spots[Spot.BALL], ball_row)
	_status = add(cells(Sign.STATUS), 0, _spots[Spot.STATUS], status_row, 3)
	_pokerus = add(cells(Sign.POKERUS), 0, _spots[Spot.POKERUS], 1, 3)
	_shiny = add(cells(Sign.MARKING, Sign.STAR), 0, _spots[Spot.SHINY], 2, 3)
	_cured = add(cells(Sign.MARKING, Sign.STAR), 1, _spots[Spot.CURED], 2, 3)
	for index: int in MARKING_TILES.size():
		_markings.append(add(cells(Sign.MARKING, MARKING_TILES[index]), 0, _spots[Spot.MARKINGS] + Vector2i(index * Nds2d.TILE, 0), 0, 3))


func _open_moves(cursor: Gen4Cells, icon_row: int) -> void:
	for index: int in 2:
		_types.append(add(Gen4TypeIcons.type(data, 0), 0, _spots[Spot.FIRST_DETAIL + index], TYPES_ROW, 0, 0, lower))
	for index: int in Gen4SummaryRules.MOVES + 1:
		_moves.append(add(Gen4TypeIcons.type(data, 0), 0, _beside(Spot.MOVE, index), TYPES_ROW, 0, 0, lower))
	_class = add(Gen4TypeIcons.class_of_move(data, 0), 0, _spots[Spot.CLASS], TYPES_ROW, 0, 0, lower)
	_icon = add(Gen4Pics.icon(data, 0), 0, Vector2i.ZERO, icon_row, 0, 0, lower)
	for index: int in 2:
		_cursors.append(add(cursor, index, _spots[Spot.CURSOR], 2, 0, 1 - index, lower))
		_cursors[index].visible = false
	hide_moves()


func _beside(spot: Spot, place: int) -> Vector2i:
	return _spots[spot] + MOVE_STEP * place + (_spots[Spot.GAP] if place == Gen4SummaryRules.LAST_MOVE else Vector2i.ZERO)


# --- The Pokémon ----------------------------------------------------------------------------------------------

func _ball_cells(_ball_number: int) -> Gen4Cells: ## Each region has its own members.
	return null


func _show_signs(mon: Dictionary) -> void:
	var status: int = Gen4SummaryRules.status(mon)
	_status.visible = status not in [Gen4PartyPanels.Status.NONE, Gen4PartyPanels.Status.POKERUS]
	_status.play(status)
	_pokerus.visible = status == Gen4PartyPanels.Status.POKERUS
	for index: int in _markings.size():
		_markings[index].play(int(mon["markings"]) >> index & 1)
		paint(_markings[index], 0)
	_shiny.visible = Gen4Mon.is_shiny(mon) and not bool(mon["egg"])
	_cured.visible = Gen4SummaryRules.is_cured(mon)


func _wear_icon(sprite: Gen4Sprite, mon: Dictionary, row: int) -> void:
	var species: int = int(mon["species"])
	var form: int = int(mon["form"])
	var egg: bool = bool(mon["egg"])
	sprite.show_cells(Gen4Pics.icon(data, species, form, egg))
	paint(sprite, row + Gen4Pics.icon_row(data, species, form, egg))


func _faces_left(mon: Dictionary) -> bool: ## A picture is turned round, but for those that would look wrong.
	return not bool(Gen4Mon.record(data, int(mon["species"]), int(mon["form"])).get("no_flip", false))


func _show_picture(mon: Dictionary, turned: bool) -> void:
	if _picture != null:
		surface.remove_child(_picture)
		_picture.free()
	var shown: Array = Gen4SummaryRules.picture(data, mon)
	_picture = surface.sprite(shown[0], 0, _spots[Spot.PICTURE], 2)
	_picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	_picture.palette.put(shown[1])
	_picture.flip_x = turned
	motion = null


func move_picture(mon: Dictionary) -> int: ## Sets it going; answers how long its cry waits.
	motion = Gen4PicMotion.new(data, 0 if bool(mon["egg"]) else int(mon["species"]), _picture)
	return motion.cry_delay


func step() -> void:
	if motion != null and _picture.visible:
		motion.step()


# --- Moves ----------------------------------------------------------------------------------------------------

func hide_moves() -> void:
	for sprite: Gen4Sprite in _types + _moves + ([_class, _icon] as Array[Gen4Sprite]):
		sprite.visible = false


func show_types(types: Array, details: bool) -> void: ## A Pokémon's own, on the first page or among its moves' details.
	var count: int = 1 if int(types[0]) == int(types[1]) else 2
	for index: int in count:
		_plate(_types[index], int(types[index]))
		_types[index].position = _spots[Spot.FIRST_DETAIL + index] if details else _spots[Spot.FIRST_TYPE + index] if count == 2 else _spots[Spot.TYPE]
		_types[index].visible = true


func show_moves(moves: Array, contest: bool = false) -> void: ## [param moves] by place, 0 where there is none.
	for index: int in _moves.size():
		var move: int = int(moves[index]) if index < moves.size() else 0
		_moves[index].visible = move != 0
		if move != 0:
			var row: Dictionary = data.move(move)
			_plate(_moves[index], int(row["contest_type"]) + CONTEST_TYPES if contest else int(row["type"]))


func _plate(sprite: Gen4Sprite, number: int) -> void:
	sprite.show_cells(Gen4TypeIcons.type(data, number))
	paint(sprite, TYPES_ROW + Gen4TypeIcons.row_of(data, number))


func show_class(move: int) -> void: ## Physical, special or neither; none for no move.
	_class.visible = move != 0
	if move != 0:
		var number: int = int(data.move(move)["class"])
		_class.show_cells(Gen4TypeIcons.class_of_move(data, number))
		paint(_class, TYPES_ROW + Gen4TypeIcons.CLASS_ROWS[number])


func show_cursor(place: int) -> void:
	_cursors[0].position = _beside(Spot.CURSOR, place)
	_cursors[0].visible = true


func hide_cursor() -> void:
	_cursors[0].visible = false


func mark_moved(on: bool) -> void: ## The second cursor stays on the move that is changing places.
	_cursors[1].position = _cursors[0].position
	_cursors[1].visible = on
