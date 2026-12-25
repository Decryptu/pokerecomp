class_name Gen4SummarySheets
extends RefCounted

## Every word on the upper screen of Sinnoh's summary (`window.c`), page by page.

const Page := Gen4SummaryRules.Page
const LAYER: int = 1
const ROW: int = 15
const TITLES: Dictionary = {Page.INFO: 7, Page.MEMO: 23, Page.SKILLS: 109, Page.CONDITION: 126, Page.BATTLE: 128, Page.CONTEST: 157, Page.RIBBONS: 179}
const TITLE := Rect2i(1, 0, 14, 2)
const TOP := Rect2i(0, 0, 32, 2)
const SHEET := Rect2i(14, 2, 18, 22)
const NAME := Rect2i(3, 3, 9, 2)
const LEVEL := Rect2i(1, 5, 6, 2)
const ITEM := Rect2i(1, 20, 6, 2)
const ITEM_NAME := Rect2i(1, 22, 12, 2)
const PROMPT := Rect2i(26, 0, 6, 2)
const INFO_LABELS: Array = [
	[8, Rect2i(14, 5, 9, 2)], [10, Rect2i(14, 7, 5, 2)], [12, Rect2i(14, 9, 5, 2)], [13, Rect2i(14, 11, 5, 2)], [15, Rect2i(14, 13, 5, 2)],
	[17, Rect2i(14, 15, 15, 2)], [19, Rect2i(14, 19, 12, 2)],
]
const INFO: Array[Rect2i] = [ ## The numbers and names of [method Gen4SummaryText.show_info].
	Rect2i(24, 5, 6, 2), Rect2i(23, 7, 8, 2), Rect2i(23, 11, 8, 2), Rect2i(25, 13, 4, 2), Rect2i(24, 17, 6, 2), Rect2i(24, 21, 6, 2),
]
const MEMO := Rect2i(14, 5, 17, 18)
const SKILL_LABELS: Array = [
	[110, Rect2i(18, 4, 2, 2)], [111, Rect2i(16, 7, 6, 2)], [112, Rect2i(16, 9, 6, 2)], [113, Rect2i(16, 11, 6, 2)], [114, Rect2i(16, 13, 6, 2)],
	[115, Rect2i(16, 15, 6, 2)], [116, Rect2i(14, 18, 6, 2)],
]
const HEALTH := Rect2i(23, 4, 7, 2)
const STAT := Rect2i(25, 7, 3, 2)
const ABILITY := Rect2i(21, 18, 11, 2)
const ABILITY_TEXT := Rect2i(14, 20, 18, 4)
const SHEEN := Rect2i(14, 20, 5, 2)
const CLOSE := Rect2i(18, 11, 9, 2)
const MOVE := Rect2i(21, 4, 11, 4)
const CANCEL := Rect2i(21, 20, 5, 2)
const BATTLE_LABELS: Array = [[149, Rect2i(1, 8, 6, 2)], [147, Rect2i(1, 10, 6, 2)], [148, Rect2i(1, 12, 8, 2)]]
const POWER := Rect2i(12, 10, 3, 2)
const ACCURACY := Rect2i(12, 12, 3, 2)
const BATTLE_TEXT := Rect2i(1, 14, 15, 10)
const APPEAL := Rect2i(2, 13, 12, 2)
const CONTEST_TEXT := Rect2i(1, 18, 15, 6)
const RIBBON_LABEL := Rect2i(14, 21, 12, 2)
const RIBBON_COUNT := Rect2i(26, 21, 5, 2)
const RIBBON_INDEX := Rect2i(24, 15, 7, 2)
const RIBBON_NAME := Rect2i(1, 18, 21, 2)
const RIBBON_TEXT := Rect2i(1, 20, 30, 4)
const FOOD := Rect2i(1, 20, 12, 4)
const MESSAGE := Rect2i(2, 21, 27, 2)
enum Entry {
	SHEEN = 127, CANCEL = 146, HIDDEN_MOVE = 156, APPEAL = 160, CLOSE = 162, FOOD = 165, FLAVOR = 166, RIBBONS = 182, RIBBON_SLASH = 185,
}

var data: GameData
var state: Gen4State
var text: Gen4SummaryText


func _init(game_data: GameData, game_state: Gen4State, surface: Gen4Surface) -> void:
	data = game_data
	state = game_state
	text = Gen4SummaryText.new(data, surface, LAYER, ROW)


# --- Round every page -----------------------------------------------------------------------------------------

func show_name(mon: Dictionary) -> void:
	text.show_name(NAME, mon)


func show_level(mon: Dictionary) -> void:
	text.show_level(LEVEL, mon)


func show_item(mon: Dictionary) -> void:
	text.show_item(ITEM, ITEM_NAME, mon)


func hide(areas: Array[Rect2i]) -> void:
	text.hide(areas)


func prompt(entry: int) -> void:
	text.label(PROMPT, entry)


# --- Pages ----------------------------------------------------------------------------------------------------

func show_page(page: int, mon: Dictionary) -> void:
	hide([TOP, SHEET])
	if TITLES.has(page):
		text.label(TITLE, TITLES[page])
	match page:
		Page.INFO:
			_show_info(mon)
		Page.MEMO:
			_show_memo(mon)
		Page.SKILLS:
			_show_skills(mon)
		Page.CONDITION:
			text.label(SHEEN, Entry.SHEEN)
		Page.BATTLE, Page.CONTEST:
			for slot: int in Gen4SummaryRules.MOVES:
				show_move(slot, mon)
		Page.RIBBONS:
			show_ribbon_count(mon)
		Page.EXIT:
			text.label(CLOSE, Entry.CLOSE, &"white", Gen4SummaryText.Align.CENTRE)


func _show_info(mon: Dictionary) -> void:
	text.labels(INFO_LABELS)
	text.show_info(INFO, mon, Gen4SummaryRules.dex_number(data, state, int(mon["species"])), Gen4SummaryText.Align.CENTRE)


func _show_memo(mon: Dictionary) -> void:
	var kind: Gen4SummaryMemo.Kind = Gen4SummaryMemo.kind(mon, Gen4SummaryMemo.is_own(state, mon))
	text.show_memo(MEMO, 0, Gen4SummaryMemo.entries(mon, kind), Gen4SummaryMemo.words(data, mon, kind))


func _show_skills(mon: Dictionary) -> void:
	text.labels(SKILL_LABELS)
	text.show_stats(HEALTH, STAT, mon)
	text.show_ability(ABILITY, ABILITY_TEXT, 0, mon)


func show_move(slot: int, mon: Dictionary, wanted: int = 0) -> void:
	text.show_move(Rect2i(MOVE.position + Vector2i(0, slot * MOVE.size.y), MOVE.size), slot, mon, wanted, &"white")


# --- What a move does -----------------------------------------------------------------------------------------

func show_last(mon: Dictionary, wanted: int) -> void: ## Under the four moves.
	if wanted != 0:
		show_move(Gen4SummaryRules.LAST_MOVE, mon, wanted)
	else:
		text.label(CANCEL, Entry.CANCEL, &"white", Gen4SummaryText.Align.LEFT, Vector2i(0, 2))


func show_details(page: int, move: int) -> void:
	hide_details(page)
	if move == 0:
		return
	var row: Dictionary = data.move(move)
	if page == Page.CONTEST:
		var effects: PackedStringArray = data.gen4_names(&"contest_effects")
		text.label(APPEAL, Entry.APPEAL, &"black", Gen4SummaryText.Align.CENTRE)
		text.line(CONTEST_TEXT, effects[mini(Gen4SummaryRules.FIRST_EFFECT_TEXT + int(row["contest_effect"]), effects.size() - 1)])
		return
	text.labels(BATTLE_LABELS)
	text.number(POWER, int(row["power"]), 2, Gen4SummaryText.Align.CENTRE)
	text.number(ACCURACY, int(row["accuracy"]), 1, Gen4SummaryText.Align.CENTRE)
	text.line(BATTLE_TEXT, String(row["description"]))


func hide_details(page: int) -> void:
	if page == Page.CONTEST:
		hide([APPEAL, CONTEST_TEXT])
	else:
		hide([BATTLE_LABELS[0][1], BATTLE_LABELS[1][1], BATTLE_LABELS[2][1], POWER, ACCURACY, BATTLE_TEXT])


func refuse(page: int) -> void: ## `PokemonSummaryScreen_PrintHMMovesCantBeForgotten`
	if page == Page.BATTLE:
		hide([POWER, ACCURACY])
	text.line(CONTEST_TEXT if page == Page.CONTEST else BATTLE_TEXT, text.entries[Entry.HIDDEN_MOVE])


# --- Ribbons --------------------------------------------------------------------------------------------------

func show_ribbon_count(mon: Dictionary) -> void:
	text.label(RIBBON_LABEL, Entry.RIBBONS, &"black")
	text.line(RIBBON_COUNT, str(Gen4SummaryRules.ribbons(data.gen4_files(), mon).size()))


func show_ribbon(number: int, index: int, most: int) -> void: ## [param number] a row of the ribbon table, the one at [param index] of [param most].
	var names: PackedStringArray = data.gen4_names(&"ribbon_names")
	var row: Dictionary = Gen4SummaryRules.ribbon(data.gen4_files(), number)
	text.line(RIBBON_NAME, names[int(row["name"])], &"white")
	text.line(RIBBON_TEXT, names[Gen4SummaryRules.ribbon_text(state, int(row["description"]))])
	text.line(RIBBON_INDEX, "%d%s%d" % [index + 1, text.entries[Entry.RIBBON_SLASH], most], &"black", Gen4SummaryText.Align.RIGHT)


# --- Poffins --------------------------------------------------------------------------------------------------

func show_food(mon: Dictionary) -> void:
	var window: Gen4Window = text.box(FOOD)
	text.ink(window, &"white")
	text.write(window, text.entries[Entry.FOOD])
	text.ink(window, &"black")
	text.write(window, text.entries[Entry.FLAVOR + Gen4SummaryRules.liked_flavor(mon)], Gen4SummaryText.Align.LEFT, Vector2i(0, Nds2d.TILE * 2))
	text.put(FOOD, window)
