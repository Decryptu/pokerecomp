class_name Gen4FlowerShop
extends Gen4FieldFlow
## Floaroma's Flower Shop, where Berries buy accessories for the Fashion Case (`accessory_shop.c`).

enum Text { BERRY, NEEDED, IN_BAG, EXIT, HELLO, THANKS, WHICH, CONFIRM, DONE, NOT_ENOUGH, NO_ROOM, COME_AGAIN, TRADED, ALL_TRADED }

const BANKS: Dictionary[StringName, int] = {&"diamond": 516, &"platinum": 572}
const ENTRIES: Array[int] = [16, 17, 18, 19, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13] ## By [enum Text].
const WARES: StringName = &"table/flower_shop" ## `[accessory, berry, how many]`, a word each.
const WARE: int = 12
const FIRST_BERRY: int = 149
const LIST := Rect2i(17, 1, 14, 16)
const BERRIES := Rect2i(1, 11, 14, 6)
const QUESTION := Vector2i(24, 13)
const QUESTION_WIDE: int = 7
const SHOWN: int = 7
const TEXT_X: int = 16
const FIRST_Y: int = 8
const ARCHIVE: StringName = Gen4MartBoard.ARCHIVE
const ARROWS_AT: Array[Vector2i] = [Vector2i(192, 8), Vector2i(192, 136)]

var _list: Gen4List
var _berries: Gen4Window
var _arrows: Array[Gen4Sprite] = []


func _init(over: Gen4Page, game_state: Gen4State) -> void:
	super(over, game_state, over.data.gen4_text(BANKS[Gen4Layout.family(over.data.id)]))
	_tell(_text(Text.HELLO), func() -> void:
		if _has_all():
			_leave(Text.THANKS)
		else:
			_open())


func _text(which: Text, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(_texts[ENTRIES[which]], slots)


func _ware(place: int) -> Vector3i: ## Accessory, item and how many of it.
	var wares: PackedByteArray = page.files.member(WARES)
	return Vector3i(wares.decode_u32(place * WARE), FIRST_BERRY + wares.decode_u32(place * WARE + 4), wares.decode_u32(place * WARE + 8))


func _wares() -> int:
	return page.files.member(WARES).size() / WARE


func _has_all() -> bool:
	return range(_wares()).all(func(place: int) -> bool: return not Gen4ScriptGoods.has_room(state, _ware(place).x, 1))


func _open() -> void:
	var names: PackedStringArray = page.data.gen4_text(Gen4ScriptNames.BANKS[&"accessories"][Gen4Layout.family(page.data.id)])
	var rows: Array = range(_wares()).map(func(place: int) -> Array: return [names[_ware(place).x], place])
	_berries = _box(BERRIES)
	_list = Gen4List.new(_box(LIST), _font, rows + [[_text(Text.EXIT), Gen4List.CANCEL]], SHOWN)
	_list.text_x = TEXT_X
	_list.first_y = FIRST_Y
	_list.draw()
	var colours := Gen4Palette.new()
	colours.load(page.files, ARCHIVE, Gen4MartView.SPRITE_COLOURS)
	for way: int in ARROWS_AT.size():
		_arrows.append(page.top.sprite(Gen4Cells.open(page.files, ARCHIVE, Gen4MartView.ARROWS[0], Gen4MartView.ARROWS[1], Gen4MartView.ARROWS[2]), way, ARROWS_AT[way], 0))
		_arrows[way].palette = colours
		_arrows[way].speed = 1.0
	_choose()


func _choose() -> void:
	_show(true)
	_say(_text(Text.WHICH), func() -> void: _doing = _browse)


func _show(on: bool) -> void:
	_list.window.visible = on
	_berries.visible = on and _list.value() != Gen4List.CANCEL
	_arrows[0].visible = on and _list.top > 0
	_arrows[1].visible = on and _list.top + _list.shown < _list.rows.size()
	if _berries.visible:
		var ware: Vector3i = _ware(_list.value())
		var slots: Dictionary = {0: _berry(ware.y, 1), 1: Gen4SummaryText.padded(ware.z, 3), 2: Gen4SummaryText.padded(Gen4Bag.count(page.data, state, ware.y), 3)}
		_berries.fill(Gen4Font.PAPER)
		for line: int in 3:
			_berries.write(_font, _text(line as Text, slots), 0, line * Gen4Font.HEIGHT)


func _berry(item: int, count: int) -> String:
	return Gen4BagRules.name_of(page.data, item, count)


func _browse(pad: Gen4Pad) -> void:
	var chosen: int = _list.step(pad)
	if _list.moved:
		page.sound(HEARD)
		_show(true)
	if chosen == Gen4List.NOTHING:
		return
	page.sound(HEARD)
	if chosen == Gen4List.CANCEL:
		_leave(Text.COME_AGAIN)
		return
	_show(false)
	_say(_text(Text.CONFIRM, _slots(_ware(chosen))), func() -> void: _ask(QUESTION, QUESTION_WIDE, _decide))


func _slots(ware: Vector3i) -> Dictionary:
	return {0: _berry(ware.y, ware.z), 1: str(ware.z), 2: _list.rows[_list.index()][0]}


func _decide(yes: bool) -> void:
	var ware: Vector3i = _ware(_list.value())
	if not yes:
		_choose()
	elif Gen4Bag.count(page.data, state, ware.y) < ware.z:
		_tell(_text(Text.NOT_ENOUGH), _choose)
	elif not Gen4ScriptGoods.has_room(state, ware.x, 1):
		_tell(_text(Text.NO_ROOM), _choose)
	else:
		_tell(_text(Text.DONE), _trade.bind(ware))


func _trade(ware: Vector3i) -> void:
	var owned: Dictionary = state.extra.get_or_add("accessories", {})
	owned[ware.x] = int(owned.get(ware.x, 0)) + 1
	Gen4Bag.remove(page.data, state, ware.y, ware.z)
	_tell(_text(Text.TRADED, _slots(ware)), func() -> void:
		if _has_all():
			_tell(_text(Text.ALL_TRADED), _leave.bind(Text.THANKS))
		else:
			_choose())


func _leave(word: Text) -> void:
	_tell(_text(word), func() -> void: done = true)


func close() -> void:
	super()
	if _list != null:
		Gen4MartFlow.drop(_list.window)
		Gen4MartFlow.drop(_berries)
		_arrows.map(Gen4MartFlow.drop)
