class_name Gen4ModsPage
extends Gen4Page

## What the START menu's mod rows open: the mods' settings or a mod's own page, over [PokeModMenu], or the field moves
## that an item stands for.

const AREA := Rect2i(1, 3, 30, 20)
const TITLE := Rect2i(1, 0, 30, 2)
const BACKDROP := Color8(82, 132, 173)
const LINE: int = 16
const TALL: int = 32 ## A page's row: an icon, a label and its detail.
const BLUE := Vector2i(5, 6)
const TEXT_X: int = 12
const LOCKED: String = "?"
const ICON_AT := Vector2i(36, 40)
const BADGE_ROW: int = 8 ## Of the sprites' colours, one for each badge in view.
const BADGE_ROWS: int = 8

var menu: PokeModMenu ## Null for the moves.
var heading: String
var rows: Array = []
var _list: Gen4List
var _window: Gen4Window
var _title: Gen4Window
var _icons: Array[Gen4Sprite] = []


func _init(game_data: GameData, page: StringName = &"", moves: Array = [], over: String = "MOVES") -> void: ## [param moves] as [method NdsFieldMoves.offers] has them, or other rows, each of them an answer.
	super(game_data)
	heading = over
	menu = PokeModMenu.new(page) if moves.is_empty() else null
	rows = moves
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.set_colour(0, BACKDROP)
	_dress()
	_show_level(Vector2i.ZERO)
	fade(DARK, 0)


func _dress() -> void:
	top.sprite_colours.put(Gen4Pics.icon_colours(data))
	_title = text_window(top, 1, TITLE)
	_window = text_window(top, 1, AREA)
	_window.frame(data, Gen4Window.Frame.SYSTEM)


func _font() -> Gen4Font:
	return Gen4Font.of(data)


func _made_list(shown: Array, count: int, place: Vector2i) -> Gen4List:
	return Gen4List.new(_window, _font(), shown, count, place)


func _put_icon(species: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = top.sprite(Gen4Pics.icon(data, species), 0, at)
	out.row = Gen4Pics.icon_row(data, species)
	return out


func _click() -> void:
	sound(&"SEQ_SE_DP_SELECT")


func _tall() -> bool:
	return menu != null and menu.page != &""


func _show_level(place: Vector2i) -> void:
	if menu != null:
		rows = menu.rows
	_title.fill(0)
	_title.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)
	_title.write(_font(), menu.title if menu != null else heading, 0, 0)
	var shown: Array = []
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		shown.append([LOCKED if row.get("locked", false) else String(row["label"]), index] + ([] if _tall() else [String(row.get("value", ""))]))
	_list = _made_list(shown, AREA.size.y * Nds2d.TILE / (TALL if _tall() else LINE), place)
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
	var row: Dictionary = rows[index]
	if not _tall() or row.get("locked", false):
		return
	_window.colours(BLUE.x, BLUE.y, Gen4Font.PAPER)
	_window.write(_font(), String(row.get("detail", "")), _list.text_x, y + LINE)
	_window.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	var icon: Dictionary = row.get("icon", {})
	var species: int = int(icon.get("species", 0))
	var drawn: Gen4Sprite = null
	if icon.has("badge"):
		drawn = NdsBadgeIcon.put(top, data, int(icon["badge"]), ICON_AT + Vector2i(0, y), BADGE_ROW + index % BADGE_ROWS)
	elif species > 0 and data.has_species(species):
		drawn = _put_icon(species, ICON_AT + Vector2i(0, y))
	if drawn != null:
		_icons.append(drawn)


func step(pad: Gen4Pad) -> void:
	if fading():
		return
	if pad.hit(PokeButton.B) or rows.is_empty() and pad.hit(PokeButton.A):
		_click()
		_go_back()
		return
	if rows.is_empty():
		return
	var turn: int = int(pad.again(PokeButton.RIGHT)) - int(pad.again(PokeButton.LEFT))
	var chosen: int = _list.step(pad)
	if turn != 0 and menu != null and menu.turn(rows[_list.index()], turn):
		_show_level(Vector2i(_list.top, _list.at))
		_click()
	elif _list.moved:
		_draw()
		_click()
	elif chosen >= 0:
		_click()
		if menu == null:
			leave((rows[chosen] as Dictionary).merged({"action": &"move"}))
			return
		var place := Vector2i(_list.top, _list.at)
		_show_level(Vector2i.ZERO if menu.pick(rows[chosen], place) else place)


func _go_back() -> void:
	var place: Variant = menu.back() if menu != null else null
	if place == null:
		leave()
	else:
		_show_level(place)
