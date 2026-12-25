class_name Gen4ModsPage
extends Gen4Page

## What the START menu's mod rows open, over [PokeModMenu]: the mods' settings, or a mod's own page.

const AREA := Rect2i(1, 3, 30, 20)
const TITLE := Rect2i(1, 0, 30, 2)
const BACKDROP := Color8(82, 132, 173)
const LINE: int = 16
const TALL: int = 32 ## A page's row: an icon, a label and its detail.
const BLUE := Vector2i(5, 6)
const TEXT_X: int = 12
const LOCKED: String = "?"
const ICON_AT := Vector2i(36, 40)

var menu: PokeModMenu
var _list: Gen4List
var _window: Gen4Window
var _title: Gen4Window
var _icons: Array[Gen4Sprite] = []


func _init(game_data: GameData, page: StringName = &"") -> void:
	super(game_data)
	menu = PokeModMenu.new(page)
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.set_colour(0, BACKDROP)
	top.sprite_colours.put(Gen4Pics.icon_colours(data))
	_title = text_window(top, 1, TITLE)
	_window = text_window(top, 1, AREA)
	_window.frame(data, Gen4Window.Frame.SYSTEM)
	_show_level(Vector2i.ZERO)
	fade(DARK, 0)


func _tall() -> bool:
	return menu.page != &""


func _show_level(place: Vector2i) -> void:
	_title.fill(0)
	_title.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)
	_title.write(Gen4Font.of(data), menu.title, 0, 0)
	var rows: Array = []
	for index: int in menu.rows.size():
		var row: Dictionary = menu.rows[index]
		rows.append([LOCKED if row.get("locked", false) else String(row["label"]), index] + ([] if _tall() else [String(row.get("value", ""))]))
	_list = Gen4List.new(_window, Gen4Font.of(data), rows, AREA.size.y * Nds2d.TILE / (TALL if _tall() else LINE), place)
	_list.line = TALL if _tall() else LINE
	_list.text_x = TEXT_X + (TALL if _tall() else 0)
	_list.drawn = _draw_detail
	_draw()


func _draw() -> void:
	for icon: Gen4Sprite in _icons:
		icon.queue_free()
	_icons.clear()
	_list.draw()


func _draw_detail(index: int, y: int) -> void: ## What a page's row has besides its label.
	var row: Dictionary = menu.rows[index]
	if not _tall() or row.get("locked", false):
		return
	_window.colours(BLUE.x, BLUE.y, Gen4Font.PAPER)
	_window.write(Gen4Font.of(data), String(row.get("detail", "")), _list.text_x, y + LINE)
	_window.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	var species: int = int((row.get("icon", {}) as Dictionary).get("species", 0))
	if species > 0 and not data.species(species).is_empty():
		var icon: Gen4Sprite = top.sprite(Gen4Pics.icon(data, species), 0, ICON_AT + Vector2i(0, y))
		icon.row = Gen4Pics.icon_row(data, species)
		_icons.append(icon)


func step(pad: Gen4Pad) -> void:
	if fading():
		return
	if pad.hit(PokeButton.B) or menu.rows.is_empty() and pad.hit(PokeButton.A):
		sound(&"SEQ_SE_DP_SELECT")
		_go_back()
		return
	if menu.rows.is_empty():
		return
	var turn: int = int(pad.again(PokeButton.RIGHT)) - int(pad.again(PokeButton.LEFT))
	var chosen: int = _list.step(pad)
	if turn != 0 and menu.turn(menu.rows[_list.index()], turn):
		_show_level(Vector2i(_list.top, _list.at))
		sound(&"SEQ_SE_DP_SELECT")
	elif _list.moved:
		_draw()
		sound(&"SEQ_SE_DP_SELECT")
	elif chosen >= 0:
		sound(&"SEQ_SE_DP_SELECT")
		var place := Vector2i(_list.top, _list.at)
		_show_level(Vector2i.ZERO if menu.pick(menu.rows[chosen], place) else place)


func _go_back() -> void:
	var place: Variant = menu.back()
	if place == null:
		leave()
	else:
		_show_level(place)
