class_name Gen4BattleLevelUp
extends RefCounted

## The window with a Pokémon's better numbers: how much each rose, then what it is now. One that does
## not fight is named on a banner over it (`BattleScript_LoadPartyLevelUpIcon`).

const LAYER: int = Gen4BattleView.EFFECTS
const AREA := Rect2i(17, 7, 14, 12)
const NAMED: Array[int] = [944, 945, 946] ## `battle_strings`: male, female and neither, with a level.
const NAMES: Array[int] = [8, 1, 2, 4, 5, 3] ## `stat_names`, in the order of the window.
const RISE_RIGHT: int = 108
const FIGURES := Rect2i(72, 0, 36, 96)
const BANNER: Dictionary = {&"diamond": [192, 46], &"platinum": [256, 82], &"heartgold": [256, 82]} ## Characters, cells and animation following; colours.
const BANNER_AT := Vector2i(128, 0)
const ICON_AT := Vector2i(152, 24)
const NAME_AT := Vector2i(22, 1) ## In tiles.
const NAME_SIZE := Vector2i(12, 4)
const BANNER_ORDER: int = 60 ## Behind what the window covers.

var done: bool = false
var _page: Gen4Page
var _window: Gen4Window
var _new: Array
var _second: bool = false
var _extra: Array[Node] = []


## [param who] is the record of a Pokémon that is not fighting, or {}.
func _init(page: Gen4Page, old: Array, new: Array, who: Dictionary = {}) -> void:
	_page = page
	_new = new
	_window = page.text_window(page.top, LAYER, AREA)
	_window.fill(Gen4Font.PAPER)
	_window.frame(page.data, Gen4Window.Frame.SYSTEM)
	var font: Gen4Font = Gen4Font.of(page.data)
	var names: PackedStringArray = page.data.gen4_text(Gen4Records.bank_number(page.data.id, &"stat_names"))
	for row: int in new.size():
		_window.write(font, names[NAMES[row]], 0, row * Gen4Font.HEIGHT)
		_window.write_right(font, "+%d" % (int(new[row]) - int(old[row])), RISE_RIGHT, row * Gen4Font.HEIGHT)
	if not who.is_empty():
		_show_banner(who)


func _show_banner(who: Dictionary) -> void:
	var data: GameData = _page.data
	var from: Array = BANNER[Gen4Layout.family(data.id)]
	var banner: Gen4Sprite = _page.top.sprite(Gen4Cells.open(_page.files, &"batt_obj", from[0], int(from[0]) + 1, int(from[0]) + 2), 0, BANNER_AT, 0, BANNER_ORDER)
	banner.palette = Gen4Palette.new()
	banner.palette.load(_page.files, &"batt_obj", from[1])
	var species: int = int(who["species"])
	var icon: Gen4Sprite = _page.top.sprite(Gen4Pics.icon(data, species, int(who.get("form", 0))), 0, ICON_AT, 0, BANNER_ORDER - 1)
	icon.palette = Gen4Palette.new()
	icon.palette.put(Gen4Pics.icon_colours(data))
	icon.row = Gen4Pics.icon_row(data, species, int(who.get("form", 0)))
	var text: Gen4Window = _page.text_window(_page.top, LAYER, Rect2i(NAME_AT, NAME_SIZE))
	text.z_index = BANNER_ORDER
	text.fill(0)
	text.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	var line: String = data.gen4_text(Gen4Records.bank_number(data.id, &"battle_strings"))[NAMED[clampi(int(who.get("gender", 2)), 0, 2)]]
	Gen4Printer.new(text, Gen4Font.of(data), Gen4Text.filled(line, {0: who["nickname"], 1: str(who["level"])})).finish()
	_extra = [banner, icon, text]


func step(pad: Gen4Pad) -> void:
	if not pad.confirmed():
		return
	_page.sound(&"SEQ_SE_DP_SELECT")
	if _second:
		done = true
		close()
		return
	_second = true
	_window.fill_rect(FIGURES, Gen4Font.PAPER)
	for row: int in _new.size():
		_window.write_right(Gen4Font.of(_page.data), str(_new[row]), RISE_RIGHT, row * Gen4Font.HEIGHT)


func close() -> void:
	for node: Node in _extra + [_window]:
		node.queue_free()
	_extra.clear()
