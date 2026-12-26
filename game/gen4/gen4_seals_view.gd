class_name Gen4SealsView
extends RefCounted

## The two screens of the Ball Capsules: the twelve of them on one, the chosen one with its seals on the other.

const ARCHIVE: StringName = &"cb_data"
const SINNOH: Dictionary = { ## Members; of a sprite its characters, cells and animations.
	"colours": 288, "rows": 2, "grid": 268, "grid_map": 284, "sky": 269, "sky_map": 285, "low_colours": 287, "low": 267, "low_map": 283, "desk_map": 282, "count_colours": 294,
	"capsules": [266, 174, 82], "capsule_colours": 286, "cursors": [275, 179, 87], "cursor_colours": 291, "arrows": [265, 173, 81], "button_colours": 290, "seal_colours": 293,
	"listed": [180, 88], "worn": [93, 1], "buttons": [[273, 177, 85], [274, 178, 86], [272, 176, 84], [270, 175, 83], [270, 175, 83]],
}
const JOHTO: Dictionary = {
	"colours": 2, "rows": 3, "grid": 8, "grid_map": 12, "sky": 9, "sky_map": 13, "low_colours": 1, "low": 7, "low_map": 11, "desk_map": 10, "count_colours": 0,
	"capsules": [17, 19, 18], "capsule_colours": 3, "cursors": [32, 34, 33], "cursor_colours": 5, "arrows": [14, 16, 15], "button_colours": 4, "seal_colours": 6,
	"listed": [37, 35], "worn": [38, 36], "buttons": [[26, 28, 27], [29, 31, 30], [23, 25, 24], [20, 22, 21], [20, 22, 21]],
}
const COLUMNS: int = 4
const FIRST := Vector2i(40, 27)
const APART := Vector2i(56, 53)
const WEARER := Vector2i(-16, 12)
const PLANE: int = 2 ## Priority of the capsules.
const SKY: int = 3 ## Backgrounds.
const DESK: int = 3
const LOW: int = 1
const COUNTS: int = 2
enum Row { CAPSULE, CURSOR, ICONS } ## Of the upper sprites' colours.
const SEAL_ROW: int = 3 ## Of the lower ones', after three of the buttons.
const TEXT_ROW: int = 3
const COUNT_ROW: int = 11
const ORDERS := Vector2i(20, 25) ## Of the cursors, the nearer first.
const FURTHEST: int = 40
const ICON_ORDER: int = 10
const WALKS: int = 1
const PACE: float = 1.0 ## `Sprite_TickFrame`
const ASIDE := Vector2i(56, -16) ## From where the capsule is looked at to where it is decorated.
const SLIDE: int = 4
const DARK: int = 16
const DIM: int = 10

var members: Dictionary
var worn: Gen4SealsWorn
var cursors: Array[Gen4Sprite] = []
var _page: Gen4Page
var _capsules: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []
var _sources: Dictionary[Gen4Palette, PackedByteArray] = {} ## As they are in full light.
var _grid_shown: bool = true


func _init(page: Gen4Page, state: Gen4State, index: int) -> void:
	_page = page
	members = JOHTO if Gen4Layout.family(page.data.id) == &"heartgold" else SINNOH
	_open_grid(state, index)
	_open_low()
	for palette: Gen4Palette in [page.top.colours, page.bottom.colours, page.top.sprite_colours, page.bottom.sprite_colours]:
		_sources[palette] = palette.bytes.duplicate()
	worn = Gen4SealsWorn.new(self)
	show_grid(state)


func _open_grid(state: Gen4State, index: int) -> void:
	var on: Gen4Surface = _page.top
	on.colours.load(_page.files, ARCHIVE, members["colours"], 0, members["rows"])
	_paint(on.layer(PLANE), "grid", "grid_map")
	_paint(on.layer(SKY), "sky", "sky_map")
	on.sprite_colours.load(_page.files, ARCHIVE, members["capsule_colours"], Row.CAPSULE, 1)
	on.sprite_colours.load(_page.files, ARCHIVE, members["cursor_colours"], Row.CURSOR, 1)
	on.sprite_colours.put(Gen4Pics.icon_colours(_page.data), Row.ICONS * Gen4Palette.ROW, 3 * Gen4Palette.ROW)
	var cells: Gen4Cells = open_cells(members["capsules"])
	for number: int in Gen4Seals.CAPSULES:
		_capsules.append(_tick(on.sprite(cells, 0, spot(number), PLANE, FURTHEST - number)))
	cells = open_cells(members["cursors"])
	for order: int in [ORDERS.x, ORDERS.y]:
		cursors.append(_tick(on.sprite(cells, 0, spot(index), PLANE, order)))
		cursors[-1].row = Row.CURSOR
	for mon: Dictionary in state.party:
		var icon: Gen4Sprite = on.sprite(Gen4Pics.icon(_page.data, mon["species"], mon["form"], mon["egg"]).one_row(), WALKS, Vector2i.ZERO, PLANE, ICON_ORDER)
		icon.row = Row.ICONS + Gen4Pics.icon_row(_page.data, mon["species"], mon["form"], mon["egg"])
		_icons.append(_tick(icon))


func _open_low() -> void:
	var on: Gen4Surface = _page.bottom
	on.colours.load(_page.files, ARCHIVE, members["low_colours"], 0, 2)
	on.colours.put(Gen4Font.battle_colours(_page.data), TEXT_ROW * Gen4Palette.ROW)
	on.colours.load(_page.files, ARCHIVE, members["count_colours"], COUNT_ROW, 1)
	_paint(on.layer(LOW), "low", "low_map")
	_paint(on.layer(DESK), "low", "desk_map")
	on.set_priority(LOW, 2)
	on.set_priority(COUNTS, 1)
	on.sprite_colours.load(_page.files, ARCHIVE, members["button_colours"], 0, 3)
	on.sprite_colours.load(_page.files, ARCHIVE, members["seal_colours"], SEAL_ROW, 1)


func _paint(layer: Gen4Layer, tiles: String, map: String) -> void:
	layer.load_tiles(_page.files, ARCHIVE, members[tiles])
	layer.load_map(_page.files, ARCHIVE, members[map])


static func _tick(sprite: Gen4Sprite) -> Gen4Sprite:
	sprite.speed = PACE
	return sprite


func open_cells(of: Array) -> Gen4Cells:
	return Gen4Cells.open(_page.files, ARCHIVE, of[0], of[1], of[2]).one_row()


func seal(kind: int, how: String, at: Vector2i, order: int) -> Gen4Sprite: ## [param how] is `listed` or `worn`; kind 0 is an empty place.
	var out: Gen4Sprite = _page.bottom.sprite(open_cells([Gen4Seals.picture(_page.files, kind)] + members[how]), 0, at, 1, order)
	out.row = SEAL_ROW
	return out


static func spot(index: int) -> Vector2i:
	return FIRST + APART * Vector2i(index % COLUMNS, index / COLUMNS)


func show_grid(state: Gen4State) -> void: ## `CapsuleGraphics_SetCapsuleSpriteAnim`
	for icon: Gen4Sprite in _icons:
		icon.visible = false
	for index: int in _capsules.size():
		_capsules[index].play(int(not Gen4Seals.is_bare(Gen4Seals.capsules(state)[index])))
		var slot: int = Gen4Seals.wearer(state, index)
		if slot >= 0:
			_icons[slot].position = spot(index) + WEARER
			_icons[slot].visible = _grid_shown


func point(index: int, second: int = -1) -> void: ## [param second] is where a second cursor is, if there is one.
	var both: bool = second >= 0
	cursors[0].position = spot(index)
	cursors[0].play(int(both))
	cursors[1].position = spot(second if both else index)
	cursors[1].visible = both and _grid_shown
	for number: int in 2:
		cursors[number].z_index = Gen4Surface.depth(PLANE, ORDERS[number ^ int(both)])


func let_see(state: Gen4State, grid: bool) -> void: ## The capsules, or not while one of them is decorated.
	_grid_shown = grid
	for sprite: Gen4Sprite in _capsules + _icons + cursors:
		sprite.visible = grid
	cursors[1].visible = false
	show_grid(state)


func slide(tick: int, way: int) -> void: ## `CapsuleGraphics_TaskTick`: the seals are two steps ahead of their capsule.
	var from: Vector2i = Vector2i.ZERO if way > 0 else ASIDE
	_page.bottom.layer(LOW).scroll = -(from + ASIDE * way * tick / SLIDE)
	worn.stand(from + ASIDE * way * mini(tick + 2, SLIDE) / SLIDE - ASIDE)


func darken(sixteenths: int, palette: Gen4Palette, rows: Array) -> void:
	for row: int in rows:
		palette.blend(row * Gen4Palette.ROW, Gen4Palette.ROW, Color.BLACK, sixteenths, _sources[palette])


func dim_low(sixteenths: int) -> void: ## `0x80B` and all the sprites.
	darken(sixteenths, _page.bottom.colours, [0, 1, TEXT_ROW, COUNT_ROW])
	darken(sixteenths, _page.bottom.sprite_colours, range(16))
