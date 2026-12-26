class_name Gen4HeartGoldPokegearSkins
extends Gen4HeartGoldPokegearCard

## The Pokégear's looks (`pokegear_configure.c`): six to choose from, all of them from the start.

const ARCHIVE: StringName = &"pgconf_gra"
enum Member { SPRITE_COLOURS, CHARACTERS, CELLS, ANIMATIONS, COLOURS, TILES = 10, MAP = 16, MARK = 22 }
const BANK: int = 270
const ACROSS: int = 3
const COUNT: int = 6
const MARK := Rect2i(0, 0, 9, 7) ## Around the one that is on.
const MARK_AT := Vector2i(2, 2)
const APART := Vector2i(10, 9)
const FIRST_MIDDLE := Vector2i(48, 44)
const FIRST_TOUCH := Rect2i(24, 24, 48, 40)
const DOTS_APART := Vector2i(80, 72)
const CORNERS: Array[Vector2i] = [Vector2i(-22, -18), Vector2i(-22, 18), Vector2i(22, -18), Vector2i(22, 18)]
const SPRITE_COLOUR_ROW: int = 6
const LIST_ROW: int = 10
const LIST_X: Array[int] = [10, 20, 22] ## Of the last column it is where the list ends.
const LIST_Y: Array[int] = [2, 11]
const LIST_TALL: int = 56
const SHADE := Gen4Surface.HALF_DARK ## Over all but the look asked about and the question.

var _texts: PackedStringArray
var _mark: PackedInt32Array
var _corners: Array[Gen4Sprite] = []
var _at: int = 0
var _list: Gen4HeartGoldTouchList


func _init(page: Gen4Page, game_state: Gen4State, with_skin: int) -> void:
	super(page, game_state, with_skin)
	_texts = data.gen4_text(BANK)
	colour(ARCHIVE, Member.COLOURS + skin, Member.COLOURS + skin)
	for number: int in [2, 3]:
		bottom.layer(number).load_tiles(files, ARCHIVE, Member.TILES + skin)
	bottom.layer(3).load_map(files, ARCHIVE, Member.MAP + skin)
	var source: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, Member.MARK + skin))
	bottom.layer(2).copy_map(source["entries"], source["width"], MARK, MARK_AT + _place(skin) * APART)
	bottom.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS, SPRITE_ROW, Gen4Palette.ROW - SPRITE_ROW)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.CHARACTERS, Member.CELLS, Member.ANIMATIONS).one_row()
	for corner: int in CORNERS.size():
		var out: Gen4Sprite = bottom.sprite(cells, corner, Vector2i.ZERO, 1, 1)
		out.speed = Gen4Sprite.SPEED
		out.row = SPRITE_COLOUR_ROW
		_corners.append(out)
	go_to(0)


static func _place(number: int) -> Vector2i:
	return Vector2i(number % ACROSS, number / ACROSS)


func go_to(number: int) -> void:
	_at = number
	for corner: int in _corners.size():
		_corners[corner].position = FIRST_MIDDLE + _place(number) * DOTS_APART + CORNERS[corner]


func busy() -> bool:
	return _list != null


func wake(awake: bool) -> void:
	for corner: Gen4Sprite in _corners:
		corner.visible = awake


func touch(pad: Gen4Pad) -> bool:
	if _list != null or not pad.touched:
		return false
	for number: int in COUNT:
		if Rect2i(FIRST_TOUCH.position + _place(number) * DOTS_APART, FIRST_TOUCH.size).has_point(pad.touch):
			go_to(number)
			_ask()
			return true
	return false


func press(pad: Gen4Pad) -> bool:
	if _list != null:
		return false
	if pad.hit(PokeButton.B):
		return true
	if pad.hit(PokeButton.A):
		_ask()
		return false
	var to: Vector2i = _place(_at)
	if pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
		to.x = posmod(to.x + (1 if pad.hit(PokeButton.RIGHT) else -1), ACROSS)
	elif pad.hit(PokeButton.UP) or pad.hit(PokeButton.DOWN):
		to.y = 1 - to.y
	else:
		return false
	go_to(to.y * ACROSS + to.x)
	heard.append(CURSOR)
	return false


func _ask() -> void: ## `PokegearConfigure_SpawnContextMenu`
	var place: Vector2i = _place(_at)
	var rows: PackedStringArray = _texts.slice(0, 2)
	var at := Vector2i(LIST_X[place.x], LIST_Y[place.y])
	var wide: int = Gen4HeartGoldTouchList.width_of(data, rows) + 2
	if place.x == ACROSS - 1:
		at.x -= wide
	_list = Gen4HeartGoldTouchList.new(bottom, data, 1, at, LIST_ROW, rows)
	heard.append_array([_list.heard, DECIDE])
	bottom.cover(around(Rect2i(at * Nds2d.TILE, Vector2i(wide * Nds2d.TILE, LIST_TALL)), Rect2i(FIRST_TOUCH.position + place * DOTS_APART, FIRST_TOUCH.size)), SHADE)
	for corner: Gen4Sprite in _corners:
		corner.speed = 0.0


static func around(one: Rect2i, other: Rect2i) -> Array[Rect2i]: ## All of the screen but the two, which stand side by side, [param other] within [param one]'s rows.
	var out: Array[Rect2i] = [Rect2i(0, 0, Gen4Surface.SIZE.x, one.position.y), Rect2i(0, one.end.y, Gen4Surface.SIZE.x, Gen4Surface.SIZE.y - one.end.y)]
	var first: Rect2i = one if one.position.x < other.position.x else other
	var second: Rect2i = other if first == one else one
	for gap: Array in [[0, first.position.x], [first.end.x, second.position.x], [second.end.x, Gen4Surface.SIZE.x]]:
		out.append(Rect2i(int(gap[0]), one.position.y, int(gap[1]) - int(gap[0]), one.size.y))
	out.append(Rect2i(other.position.x, one.position.y, other.size.x, other.position.y - one.position.y))
	out.append(Rect2i(other.position.x, other.end.y, other.size.x, one.end.y - other.end.y))
	return out


func step(pad: Gen4Pad) -> void:
	if _list == null:
		return
	var answer: int = _list.step(pad)
	if _list.heard != &"":
		heard.append(_list.heard)
	if answer == Gen4List.NOTHING:
		return
	_list.close()
	_list = null
	bottom.cover([] as Array[Rect2i])
	for corner: Gen4Sprite in _corners:
		corner.speed = Gen4Sprite.SPEED
	if answer == 0:
		new_skin = _at


func close() -> void:
	for corner: Gen4Sprite in _corners:
		corner.queue_free()
	super()
