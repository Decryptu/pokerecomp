class_name Gen4StartMenu
extends RefCounted

## The Sinnoh games' START menu (`start_menu.c`): a window and its icons over the field's top
## screen. [method step] answers the chosen action, [constant CLOSE], or nothing.

const CLOSE: StringName = &"close"
const LAUNCHER: StringName = &"launcher" ## Not the cartridge's: the HOME row every generation's menu has.
const LAUNCHER_LABEL: String = "HOME"
const BANKS: Dictionary = {&"diamond": 323, &"platinum": 367}
const ACTIONS: Array[StringName] = [&"pokedex", &"pokemon", &"bag", &"trainer", &"save", &"options", &"exit", &"chat", &"retire"] ## By text entry and icon.
const FEMALE_BAG_ICON: int = 9
const SAFARI_BALLS: int = 9
const PARK_BALLS: int = 10
const BALL_STOCK: int = 11
const LAYER: int = 3
const AREA := Rect2i(20, 1, 11, 0)
const NOTE_AREA := Rect2i(1, 1, 12, 4)
const ROW: int = 24 ## Pixels, less where more rows than the cartridge ever shows have to fit.
const MOST_ROWS: int = 7
const TEXT_AT := Vector2i(28, 4)
const CURSOR_AT := Vector2i(204, 20)
const ICON_X: int = 174
const LOOP_FROM: int = 4

enum Look { STILL, SWELL, WIGGLE, COUNT }

var at: int = 0
var heard: Variant = null ## The effect the last [method step] is heard by.
var _actions: Array[StringName] = []
var _surface: Gen4Surface
var _window: Gen4Window
var _note: Gen4Window
var _cursor: Gen4Sprite
var _icons: Array[Gen4Sprite] = []
var _pitch: int = ROW


## [param more] rows go above EXIT, as `{action, label, icon}`.
func _init(page: Gen4Page, state: Gen4State, actions: Array[StringName], from: StringName = &"", more: Array = []) -> void:
	_surface = page.top
	_actions = actions.duplicate()
	var texts: PackedStringArray = page.data.gen4_text(BANKS[Gen4Layout.family(page.data.id)])
	var labels: Dictionary = {}
	var icons: Dictionary = {}
	for index: int in ACTIONS.size():
		labels[ACTIONS[index]] = Gen4Text.filled(texts[index], {0: state.player_name})
		icons[ACTIONS[index]] = index
	if state.gender == 1:
		icons[&"bag"] = FEMALE_BAG_ICON
	for row: Dictionary in more:
		labels[row["action"]] = row["label"]
		icons[row["action"]] = icons.get(row.get("icon", &"exit"), 0)
		_actions.insert(maxi(_actions.find(&"exit"), 0), row["action"])
	at = maxi(_actions.find(from), 0)
	_pitch = mini(ROW, MOST_ROWS * ROW / _actions.size())
	_window = page.text_window(_surface, LAYER, Rect2i(AREA.position, Vector2i(AREA.size.x, mini(_actions.size(), MOST_ROWS) * ROW / Nds2d.TILE)))
	_window.fill(Gen4Font.PAPER)
	_window.frame(page.data, Gen4Window.Frame.FIELD)
	for index: int in _actions.size():
		_window.write(Gen4Font.of(page.data, Gen4Font.MESSAGE), labels[_actions[index]], TEXT_AT.x, TEXT_AT.y - (ROW - _pitch) / 2 + index * _pitch)
	_add_sprites(page.files, icons)


func _add_sprites(files: Gen4Files, icons: Dictionary) -> void:
	_surface.sprite_colours.load(files, &"menu_gra", 5, 0, 2)
	_cursor = _surface.sprite(Gen4Cells.open(files, &"menu_gra", 2, 1, 0), 0, Vector2i(CURSOR_AT.x, _y(at)), 0, 1)
	_cursor.row = 1
	var cells: Gen4Cells = Gen4Cells.open(files, &"menu_gra", 6, 4, 3)
	for index: int in _actions.size():
		var icon: Gen4Sprite = _surface.sprite(cells, int(icons[_actions[index]]) * Look.COUNT, Vector2i(ICON_X, _y(index)))
		icon.speed = 1.0
		_icons.append(icon)
		_show(index, Look.WIGGLE if index == at else Look.STILL)


func _y(index: int) -> int:
	return CURSOR_AT.y - (ROW - _pitch) / 2 + index * _pitch


func _show(index: int, look: Look) -> void:
	_icons[index].play(_icons[index].sequence / Look.COUNT * Look.COUNT + look)
	_icons[index].row = int(look != Look.STILL) ## The first row is the greys.


func note(page: Gen4Page, park: bool, count: int) -> void: ## `StartMenu_PrintBallCount`.
	var texts: PackedStringArray = page.data.gen4_text(BANKS[Gen4Layout.family(page.data.id)])
	_note = page.text_window(_surface, LAYER, NOTE_AREA)
	_note.fill(Gen4Font.PAPER)
	_note.frame(page.data, Gen4Window.Frame.FIELD)
	_note.write(Gen4Font.of(page.data), texts[PARK_BALLS if park else SAFARI_BALLS])
	_note.write(Gen4Font.of(page.data), Gen4Text.filled(texts[BALL_STOCK], {0: str(count)}), 0, Gen4Font.HEIGHT)


func action() -> StringName: ## Under the cursor, for the next opening.
	return _actions[at]


func step(pad: Gen4Pad) -> StringName:
	heard = null
	if pad.hit(PokeButton.A):
		heard = &"SEQ_SE_DP_SELECT"
		return CLOSE if action() == &"exit" else action()
	if pad.hit(PokeButton.B) or pad.hit(PokeButton.X) or pad.hit(PokeButton.START):
		heard = &"SEQ_SE_DP_SELECT"
		return CLOSE
	_move(int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP)))
	if _icons[at].sequence % Look.COUNT == Look.SWELL and _icons[at].finished():
		_show(at, Look.WIGGLE)
	return &""


func _move(way: int) -> void:
	var to: int = posmod(at + way, _actions.size()) if _actions.size() >= LOOP_FROM else clampi(at + way, 0, _actions.size() - 1)
	if way == 0 or to == at:
		return
	_show(at, Look.STILL)
	at = to
	_show(at, Look.SWELL)
	_cursor.position.y = _y(at)
	heard = &"SEQ_SE_DP_SELECT78"


func close() -> void:
	for node: Variant in [_window, _note, _cursor] + _icons:
		if is_instance_valid(node):
			(node as Node).get_parent().remove_child(node)
			(node as Node).free()
