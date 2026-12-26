class_name Gen4SummaryMarks
extends Gen4SummaryMon

## The sprites of Sinnoh's summary that every page shares, and those of its two pages of moves.

enum Member { A_BUTTON = 20, BALL = 21, BALL_COLOURS = 37, DOT = 44, PAGE_ARROW = 59, COLOURS = 69, TAB = 127, CURSOR = 130 }
enum Row { STATUS = 6, SHARED = 7, BALL = 12 } ## Of the sprites' palettes: ribbons and icons take turns in one.
const SPOTS: Dictionary = {
	Spot.PICTURE: Vector2i(52, 104), Spot.BALL: Vector2i(16, 32), Spot.STATUS: Vector2i(80, 52), Spot.POKERUS: Vector2i(76, 48), Spot.SHINY: Vector2i(98, 72),
	Spot.CURED: Vector2i(98, 132), Spot.MARKINGS: Vector2i(48, 150), Spot.TYPE: Vector2i(216, 80), Spot.FIRST_TYPE: Vector2i(199, 80),
	Spot.SECOND_TYPE: Vector2i(233, 80), Spot.FIRST_DETAIL: Vector2i(63, 52), Spot.SECOND_DETAIL: Vector2i(97, 52), Spot.MOVE: Vector2i(151, 42),
	Spot.CLASS: Vector2i(108, 72), Spot.CURSOR: Vector2i(194, 48), Spot.GAP: Vector2i.ZERO,
}
const TAB_ROWS: Array[int] = [1, 1, 1, 2, 1, 2, 2, 2] ## By page.
const FOCUSED: int = 8 ## A tab's sequence when its page is shown.
const TAB_MIDDLE := Vector2i(188, 24)
const TAB_WIDE: int = 24
const TAB_THIN: int = 16
const PAGE_ARROWS := Vector2i(-12, -4) ## From either end of the tabs.
const ICONS: Dictionary = {Gen4SummaryRules.Page.BATTLE: Vector2i(24, 48), Gen4SummaryRules.Page.CONTEST: Vector2i(32, 68)}
const DOTS: Array = [ ## Where a condition of 0 and one of 255 would nearly be, then the sequence and the palette.
	[Vector2i(88, 73), Vector2i(88, 49), 0, 2], [Vector2i(88, 73), Vector2i(110, 65), 1, 1], [Vector2i(88, 73), Vector2i(103, 92), 3, 2],
	[Vector2i(87, 73), Vector2i(72, 92), 2, 1], [Vector2i(87, 73), Vector2i(65, 65), 4, 0],
]
const DOT_FROM: int = 44
const DOT_MOST: int = 300
const BUTTON_LIFT := Vector2i(-10, 8) ## The A button, from the window it stands before.

var _tabs: Array[Gen4Sprite] = []
var _arrows: Array[Gen4Sprite] = []
var _button: Gen4Sprite
var _dots: Array[Gen4Sprite] = []


func _init(game_data: GameData, screen: Gen4Surface) -> void:
	super(game_data, screen, screen, SPOTS)
	var colours: Gen4Palette = surface.sprite_colours
	colours.load(data.gen4_files(), ARCHIVE, Member.COLOURS, 0, 3)
	Gen4TypeIcons.load_colours(colours, data, TYPES_ROW)
	colours.load(data.gen4_files(), ARCHIVE, Sign.STATUS_COLOURS, Row.STATUS, 1)
	_open_mon(Row.STATUS, Row.BALL)
	_open_tabs()
	for row: Array in DOTS:
		_dots.append(add(cells(Member.DOT), row[2], row[0], row[3]))
	_open_moves(cells(Member.CURSOR), Row.SHARED)


func _open_tabs() -> void:
	var tab: Gen4Cells = cells(Member.TAB)
	for page: int in TAB_ROWS.size():
		_tabs.append(add(tab, page, TAB_MIDDLE, TAB_ROWS[page], 0, 1))
	for side: int in 2:
		_arrows.append(add(cells(Member.PAGE_ARROW), side, TAB_MIDDLE, 1, 3))
		_arrows[side].speed = 1.0
	_button = add(Gen4Cells.open(data.gen4_files(), ARCHIVE, Member.A_BUTTON, Gen4SummaryCondition.Member.ARROW + 1, Gen4SummaryCondition.Member.ARROW), 0, Vector2i.ZERO, 0)
	_button.visible = false


func _ball_cells(ball: int) -> Gen4Cells:
	return cells(Sign.SPARK, Member.BALL + maxi(ball - 1, 0))


func show_mon(mon: Dictionary) -> void:
	var ball: int = int(mon["ball"])
	_ball.show_cells(_ball_cells(ball))
	surface.sprite_colours.load(data.gen4_files(), ARCHIVE, Member.BALL_COLOURS + BALL_ROWS[ball if ball < BALL_ROWS.size() else 0], Row.BALL, 1)
	_show_signs(mon)
	_wear_icon(_icon, mon, Row.SHARED)
	_icon.flip_x = _faces_left(mon)
	_show_picture(mon, _faces_left(mon))


# --- Pages ----------------------------------------------------------------------------------------------------

func show_tabs(pages: Array[int], page: int, arrows: bool) -> void: ## [param pages] are those with a tab, in order.
	var left: int = TAB_MIDDLE.x - (TAB_WIDE + (pages.size() - 1) * TAB_THIN) / 2
	for index: int in _tabs.size():
		var place: int = pages.find(index)
		_tabs[index].visible = place >= 0
		_tabs[index].play(index + (FOCUSED if index == page else 0))
		_tabs[index].position.x = left + place * TAB_THIN + (TAB_WIDE - TAB_THIN if index > page else 0)
	_arrows[0].position.x = left + PAGE_ARROWS.x
	_arrows[1].position.x = TAB_MIDDLE.x * 2 - left + PAGE_ARROWS.y
	show_arrows(arrows)


func show_arrows(on: bool) -> void:
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = on


func show_button(area: Rect2i) -> void: ## Before the words of what A does, in [param area].
	_button.visible = true
	_button.position = Vector2i(area.position.x * Nds2d.TILE, 0) + BUTTON_LIFT


func hide_button() -> void:
	_button.visible = false


# --- Moves ----------------------------------------------------------------------------------------------------

func hide_moves() -> void:
	super()
	for dot: Gen4Sprite in _dots:
		dot.visible = false


func show_icon(page: int) -> void:
	surface.sprite_colours.put(Gen4Pics.icon_colours(data), Row.SHARED * Gen4Palette.ROW, (Row.BALL - Row.SHARED) * Gen4Palette.ROW)
	_icon.position = ICONS[page]
	_icon.visible = true


func show_dots(contest: Array) -> void:
	for index: int in _dots.size():
		var from: Vector2i = DOTS[index][0]
		_dots[index].position = from + (DOTS[index][1] - from) * (int(contest[index]) + DOT_FROM) / DOT_MOST
		_dots[index].visible = true
