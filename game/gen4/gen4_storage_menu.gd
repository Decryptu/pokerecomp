class_name Gen4StorageMenu
extends RefCounted

## What Sinnoh's boxes say and ask, in a message box and a menu over it (`menu.c`, `menu_graphics.c`).

enum Item { ## Words from [constant FIRST_WORD] on, and the markings, which are drawn.
	JUMP, WALLPAPER, NAME, HEADER_CANCEL, SCENERY_1, SCENERY_2, SCENERY_3, ETCETERA, FRIENDS_1, FRIENDS_2, FIRST_PAPER, MOVE = 34, PLACE, SHIFT, SUMMARY, WITHDRAW, STORE, ITEM,
	MARK, RELEASE, CANCEL, CONFIRM, MARK_CANCEL, GIVE, TAKE, INFO, SWITCH, BAG, ITEMS_CANCEL, SET_ON_LEFT, SET_ON_RIGHT, YES, NO, FIRST_MARKING,
}
const NOTHING: int = -3
const MOVED: int = -2
const BACK: int = -1
const FIRST_WORD: int = 24
const YES_NO: Array[int] = [Item.YES, Item.NO]
const MARKINGS: int = 6
const MARKS: int = 25
const LAYER: int = 1
const TEXT_ROW: int = 4
const MESSAGE := Rect2i(2, 21, 27, 2)
const CORNER := Vector2i(19, 19) ## Of the menu's left and bottom.
const WIDE: int = 12
const LINE: int = 16
const TEXT_X: int = 10
const CURSOR_Y: int = -1
const MARK_AT := Vector2i(44, 4)
const LOOPS: int = 3 ## Fewer choices than that have two ends.

var surface: Gen4Surface
var data: GameData
var marks: int = 0 ## As they are being chosen.
var _items: Array[int] = []
var _at: int = 0
var _frame: int
var _message: Gen4Window
var _menu: Gen4Window
var _words: PackedStringArray
var _says: PackedStringArray


func _init(screen: Gen4Surface, game_data: GameData, state: Gen4State) -> void:
	surface = screen
	data = game_data
	_frame = int(state.options.get("frame", 0))
	_words = data.gen4_text(Gen4Storage.TEXTS[Gen4Layout.family(data.id)])
	_says = data.gen4_text(Gen4Storage.MESSAGES[Gen4Layout.family(data.id)])


func say(what: Gen4Storage.Says, name: String = "") -> void: ## [param name] is the Pokémon's or the item's it is about.
	if _message == null:
		_message = surface.window(LAYER, MESSAGE, TEXT_ROW)
		_message.frame(data, Gen4Window.Frame.MESSAGE, _frame)
	_message.fill(_message.paper)
	_message.write(Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(_says[what], {0: name}))


func ask(items: Array[int], at: int = 0) -> void:
	close_menu()
	_items = items
	_at = at
	_menu = surface.window(LAYER, Rect2i(CORNER - Vector2i(0, items.size() * 2), Vector2i(WIDE, items.size() * 2)), TEXT_ROW)
	_menu.frame(data, Gen4Window.Frame.SYSTEM)
	_menu.fill(_menu.paper)
	_menu.colours(11, 12, _menu.paper)
	for index: int in items.size():
		if items[index] < Item.FIRST_MARKING:
			_menu.write(Gen4Font.of(data), _words[FIRST_WORD + items[index]], TEXT_X, index * LINE)
	_menu.colours(Gen4Font.INK, Gen4Font.SHADOW, _menu.paper)
	if Item.FIRST_MARKING in items:
		_draw_marks()
	_draw_cursor()


func _draw_cursor() -> void:
	_menu.fill_rect(Rect2i(0, 0, TEXT_X, _items.size() * LINE), _menu.paper)
	_menu.write(Gen4Font.of(data), Gen4List.CURSOR, 0, _at * LINE + CURSOR_Y)


func _draw_marks() -> void:
	var pictures: Image = Nds2d.tiles_to_image(Nds2d.characters(data.gen4_files().unpacked(Gen4StorageView.ARCHIVE, MARKS))["pixels"], MARKINGS)
	for mark: int in MARKINGS:
		var spot := Vector2i(mark, 0 if marks >> mark & 1 != 0 else 1) * Nds2d.TILE
		_menu.pixels.blit_rect(pictures, Rect2i(spot, Vector2i(Nds2d.TILE, Nds2d.TILE)), MARK_AT + Vector2i(0, mark * LINE))
	_menu.touch()


func toggle(mark: int) -> void:
	marks ^= 1 << mark
	_draw_marks()


func step(pad: Gen4Pad) -> int: ## An [enum Item], or one of the three above.
	var last: int = _items.size() - 1
	for way: int in [-1, 1]:
		if pad.hit(PokeButton.UP if way < 0 else PokeButton.DOWN):
			var next: int = _at + way
			if next < 0 or next > last:
				if last + 1 < LOOPS:
					continue
				next = last if next < 0 else 0
			_at = next
			_draw_cursor()
			return MOVED
	if pad.hit(PokeButton.B):
		return BACK
	return _items[_at] if pad.hit(PokeButton.A) else NOTHING


func close_menu() -> void:
	if _menu != null:
		_menu.free()
	_menu = null


func close() -> void:
	close_menu()
	if _message != null:
		_message.free()
	_message = null
