class_name Gen4HeartGoldSummarySheets
extends RefCounted

## Every word of Johto's summary, on both screens (`unk_0208C3E4.s`).

enum Sheet { NOTES, MOVES, RIBBONS } ## What a turn of the pages changes: both screens at once.
const LAYER: int = 1 ## Of the upper screen, where the text is; the lower's is its first.
const ROW: int = 13
const TITLE := Rect2i(20, 1, 11, 2)
const TITLES: Array = [[23, 7], [109, 128], [157, 179]] ## By sheet, above and below.
const TOP := Rect2i(0, 0, 32, 2)
const UPPER := Rect2i(0, 2, 18, 22)
const LOWER := Rect2i(0, 1, 18, 23)
const NAME := Rect2i(22, 4, 9, 2)
const LEVEL := Rect2i(20, 6, 6, 2)
const ITEM := Rect2i(20, 20, 6, 2)
const ITEM_NAME := Rect2i(20, 22, 12, 2)
const CANCEL := Rect2i(25, 21, 5, 2)
const INFO_LABELS: Array = [
	[8, Rect2i(1, 1, 9, 2)], [10, Rect2i(1, 3, 5, 2)], [12, Rect2i(1, 5, 5, 2)], [13, Rect2i(1, 7, 5, 2)], [15, Rect2i(1, 9, 5, 2)],
	[17, Rect2i(1, 11, 15, 2)], [19, Rect2i(1, 15, 12, 2)],
]
const INFO: Array[Rect2i] = [ ## The numbers and names of [method Gen4SummaryText.show_info].
	Rect2i(12, 1, 3, 2), Rect2i(9, 3, 9, 2), Rect2i(9, 7, 9, 2), Rect2i(11, 9, 5, 2), Rect2i(10, 13, 7, 2), Rect2i(11, 17, 6, 2),
]
const MEMO := Rect2i(0, 3, 18, 18)
const MEMO_INDENT: int = 6
const MEMO_CUT := Rect2i(16, 5, 2, 18) ## What a long line loses.
const LEAVES := Rect2i(1, 22, 11, 2)
const HEALTH_LABEL := Rect2i(5, 3, 2, 2)
const STAT_LABEL := Rect2i(3, 6, 6, 2)
const ABILITY_LABEL := Rect2i(0, 17, 7, 2)
const ABILITY_INDENT: int = 3
const HEALTH := Rect2i(11, 3, 7, 2)
const STAT := Rect2i(13, 6, 3, 2)
const ABILITY := Rect2i(9, 17, 9, 2)
const ABILITY_TEXT := Rect2i(0, 19, 19, 4)
const MOVE := Rect2i(5, 1, 11, 4)
const NEW_MOVE := Rect2i(5, 19, 11, 4)
const DETAIL_LABELS: Array = [[149, Rect2i(18, 4, 6, 2)], [147, Rect2i(18, 6, 6, 2)], [148, Rect2i(18, 8, 8, 2)]]
const POWER := Rect2i(27, 6, 3, 2)
const ACCURACY := Rect2i(27, 8, 3, 2)
const MOVE_TEXT := Rect2i(17, 10, 15, 10)
const FORGET := Rect2i(1, 20, 15, 2)
const SWITCH := Rect2i(1, 17, 10, 2)
const RIBBON_LABEL := Rect2i(1, 17, 12, 2)
const RIBBON_COUNT := Rect2i(13, 17, 5, 2)
const RIBBON_NAME := Rect2i(1, 16, 21, 2)
const RIBBON_TEXT := Rect2i(1, 18, 30, 4)
const PERFORMANCE := Rect2i(1, 3, 10, 2)
const PERFORMANCE_STEP := Vector2i(0, 4)
const PERFORMANCE_INDENT: int = 4
const PERFORMANCES: int = 5
const BUTTON_FONT: int = 4
enum Entry { HEALTH = 110, STAT = 111, ABILITY = 116, CANCEL = 146, HIDDEN_MOVE = 156, RIBBONS = 182, PERFORMANCE = 187, LEAF = 192, FORGET = 193, SWITCH = 194 }

var data: GameData
var state: Gen4State
var upper: Gen4SummaryText
var lower: Gen4SummaryText


func _init(game_data: GameData, game_state: Gen4State, top: Gen4Surface, bottom: Gen4Surface) -> void:
	data = game_data
	state = game_state
	upper = Gen4SummaryText.new(data, top, LAYER, ROW)
	lower = Gen4SummaryText.new(data, bottom, 0, ROW)


# --- Round every page -----------------------------------------------------------------------------------------

func show_mon(mon: Dictionary) -> void:
	upper.show_name(NAME, mon)
	upper.show_level(LEVEL, mon)
	upper.show_item(ITEM, ITEM_NAME, mon)


func _show_button(area: Rect2i, entry: int) -> void:
	var window: Gen4Window = lower.box(area)
	lower.ink(window, &"white")
	window.write(Gen4Font.of(data, BUTTON_FONT), lower.entries[entry])
	lower.put(area, window)


func show_cancel(on: bool) -> void:
	if on:
		_show_button(CANCEL, Entry.CANCEL)
	else:
		lower.clear(CANCEL)


func show_title(sheet: Sheet, on: bool) -> void: ## The lower screen's, which a panel hides.
	if on:
		lower.label(TITLE, TITLES[sheet][1])
	else:
		lower.clear(TITLE)


# --- Pages ----------------------------------------------------------------------------------------------------

func show_page(sheet: Sheet, mon: Dictionary, athletic: bool, choosing: bool) -> void: ## [param athletic] when performance is known of, [param choosing] a move.
	upper.hide([TOP, UPPER])
	lower.clear(LOWER)
	show_cancel(true)
	upper.clear(TITLE)
	if sheet != Sheet.RIBBONS or athletic:
		upper.label(TITLE, TITLES[sheet][0])
	show_title(sheet, not choosing and not bool(mon["egg"]))
	match sheet:
		Sheet.NOTES:
			_show_notes(mon)
		Sheet.MOVES:
			_show_skills(mon)
			for slot: int in Gen4SummaryRules.MOVES:
				show_move(slot, mon)
		Sheet.RIBBONS:
			_show_performance(athletic)
			show_ribbon_count(mon, true)


func _show_notes(mon: Dictionary) -> void:
	var kind: Gen4SummaryMemo.Kind = Gen4SummaryMemo.kind(mon, Gen4SummaryMemo.is_own(state, mon), true)
	upper.show_memo(MEMO, MEMO_INDENT, Gen4SummaryMemo.entries(mon, kind, false), Gen4SummaryMemo.words(data, mon, kind))
	upper.clear(MEMO_CUT)
	if int(mon.get("leaves", 0)) != 0:
		upper.label(LEAVES, Entry.LEAF, &"black")
	if not bool(mon["egg"]):
		lower.labels(INFO_LABELS)
		lower.show_info(INFO, mon, Gen4SummaryRules.dex_number(data, state, int(mon["species"])), Gen4SummaryText.Align.RIGHT)


func _show_skills(mon: Dictionary) -> void:
	upper.label(HEALTH_LABEL, Entry.HEALTH)
	for row: int in Gen4SummaryText.STATS.size():
		var effect: int = Gen4Mon.nature_effect(Gen4Mon.nature(mon), Gen4SummaryText.STATS[row])
		var colour: StringName = &"raised" if effect > 0 else &"lowered" if effect < 0 else &"white"
		upper.label(Rect2i(STAT_LABEL.position + Vector2i(0, row * 2), STAT_LABEL.size), Entry.STAT + row, colour)
	upper.label(ABILITY_LABEL, Entry.ABILITY, &"white", Gen4SummaryText.Align.LEFT, Vector2i(ABILITY_INDENT, 0))
	upper.show_stats(HEALTH, STAT, mon)
	upper.show_ability(ABILITY, ABILITY_TEXT, ABILITY_INDENT, mon)


func _show_performance(athletic: bool) -> void:
	for line: int in PERFORMANCES if athletic else 0:
		var area := Rect2i(PERFORMANCE.position + PERFORMANCE_STEP * line, PERFORMANCE.size)
		upper.label(area, Entry.PERFORMANCE + line, &"black", Gen4SummaryText.Align.LEFT, Vector2i(PERFORMANCE_INDENT, 0))


# --- Moves ----------------------------------------------------------------------------------------------------

func show_move(slot: int, mon: Dictionary, wanted: int = 0) -> void:
	var area: Rect2i = NEW_MOVE if slot == Gen4SummaryRules.LAST_MOVE else Rect2i(MOVE.position + Vector2i(0, slot * MOVE.size.y), MOVE.size)
	lower.show_move(area, slot, mon, wanted, &"black")


func show_details(move: int) -> void:
	hide_details()
	if move == 0:
		return
	var row: Dictionary = data.move(move)
	lower.labels(DETAIL_LABELS)
	lower.number(POWER, int(row["power"]), 2, Gen4SummaryText.Align.RIGHT)
	lower.number(ACCURACY, int(row["accuracy"]), 1, Gen4SummaryText.Align.RIGHT)
	lower.line(MOVE_TEXT, String(row["description"]))


func hide_details() -> void:
	lower.hide([DETAIL_LABELS[0][1], DETAIL_LABELS[1][1], DETAIL_LABELS[2][1], POWER, ACCURACY, MOVE_TEXT])


func refuse() -> void: ## `sub_0208DBF0`
	lower.hide([POWER, ACCURACY])
	lower.line(MOVE_TEXT, lower.entries[Entry.HIDDEN_MOVE])


func show_switch(on: bool) -> void:
	if on:
		_show_button(SWITCH, Entry.SWITCH)
	else:
		lower.clear(SWITCH)


func show_forget(on: bool, mon: Dictionary, wanted: int) -> void: ## In the new move's place, or that move again.
	lower.hide([NEW_MOVE, FORGET])
	if on:
		_show_button(FORGET, Entry.FORGET)
	elif wanted != 0:
		show_move(Gen4SummaryRules.LAST_MOVE, mon, wanted)


# --- Ribbons --------------------------------------------------------------------------------------------------

func show_ribbon_count(mon: Dictionary, on: bool) -> void:
	lower.hide([RIBBON_LABEL, RIBBON_COUNT])
	if on:
		lower.label(RIBBON_LABEL, Entry.RIBBONS, &"black")
		lower.line(RIBBON_COUNT, str(Gen4SummaryRules.ribbons(data.gen4_files(), mon).size()))


func show_ribbon(number: int) -> void: ## [param number] a row of the ribbon table, -1 for none.
	lower.hide([RIBBON_NAME, RIBBON_TEXT])
	if number >= 0:
		var names: PackedStringArray = data.gen4_names(&"ribbon_names")
		var row: Dictionary = Gen4SummaryRules.ribbon(data.gen4_files(), number)
		lower.line(RIBBON_NAME, names[int(row["name"])], &"white")
		lower.line(RIBBON_TEXT, names[Gen4SummaryRules.ribbon_text(state, int(row["description"]))])
