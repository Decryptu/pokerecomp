class_name Gen5SummaryInfo
extends RefCounted

## The first page of Unova's summary (`p_sta_info.c`): on the touch screen who the Pokémon is, its first
## trainer and its experience, and on the upper one the notes about where it was met.

enum Entry { DEX = 8, NAME = 10, TYPE = 12, TRAINER, NUMBER = 15, EXP = 17, NEXT = 19, UNKNOWN = 22 }
const LABELS: Array[Array] = [ ## An entry and where it stands.
	[Entry.DEX, Vector2i(17, 9)], [Entry.NAME, Vector2i(17, 25)], [Entry.TYPE, Vector2i(17, 41)], [Entry.TRAINER, Vector2i(17, 57)],
	[Entry.NUMBER, Vector2i(17, 73)], [Entry.EXP, Vector2i(17, 89)], [Entry.NEXT, Vector2i(17, 121)],
]
const VALUE_X: int = 81
const DEX_Y: int = 9
const SPECIES_Y: int = 25
const TRAINER_Y: int = 57
const NUMBER_Y: int = 73
const SHINY_INKS := Vector2i(3, 4)
const EXP_AT := Vector2i(81, 105)
const NEXT_AT := Vector2i(81, 137)
const BAR := Rect2i(80, 155, 64, 3)
const BAR_COLOUR: int = 5
const MEMO_AT := Vector2i(33, 41)
const LINE: int = 16

var _view: Gen5SummaryView
var _state: Gen4State


func _init(view: Gen5SummaryView, state: Gen4State) -> void:
	_view = view
	_state = state


func open(mon: Dictionary) -> void:
	var egg: bool = bool(mon["egg"])
	_view.show_backgrounds(Gen5SummaryView.Member.PLAIN_LOWER if egg else Gen5SummaryView.Member.INFO_LOWER,
			Gen5SummaryView.Member.INFO_UPPER, Gen5SummaryView.Member.INFO_HEADER)
	_write_memo(mon)
	if egg:
		return
	for label: Array in LABELS:
		_view.write(_view.below, _view.texts[label[0]], label[1], Gen5SummaryView.LABEL)
	_view.show_types(mon, false)
	var number: int = dex_number(_view.data, _state, int(mon["species"]))
	_view.write(_view.below, _view.texts[Entry.UNKNOWN] if number < 0 else "%03d" % number, Vector2i(VALUE_X, DEX_Y),
			SHINY_INKS if Gen4Mon.is_shiny(mon) else Gen5SummaryView.INK)
	_view.write(_view.below, _view.data.species(int(mon["species"]))["name"], Vector2i(VALUE_X, SPECIES_Y))
	_view.write(_view.below, String(mon["ot_name"]), Vector2i(VALUE_X, TRAINER_Y), Gen5SummaryView.FEMALE if int(mon["ot_gender"]) == 1 else Gen5SummaryView.MALE)
	_view.write(_view.below, "%05d" % (int(mon["ot_id"]) & 0xFFFF), Vector2i(VALUE_X, NUMBER_Y))
	_write_experience(mon)


func close() -> void:
	_view.below.fill_rect(Rect2i(0, 0, Gen5SummaryView.NAME_AREA.position.x * Nds2d.TILE, 168), 0)
	_view.hide_types()


static func dex_number(data: GameData, state: Gen4State, species: int) -> int: ## As the player's Pokédex counts, -1 for none.
	return species if state.has_national_dex() else Gen5Dex.new(data.gen4_files(), state).place(species)


func _write_experience(mon: Dictionary) -> void:
	var level: int = int(mon["level"])
	var left: int = 0 if level >= Gen4Mon.MAX_LEVEL else Gen4Mon.exp_for_level(_view.data, int(mon["species"]), level + 1) - int(mon["exp"])
	_view.write(_view.below, str(int(mon["exp"])), EXP_AT)
	_view.write(_view.below, str(left), NEXT_AT)
	var wide: int = mini(Gen4SummaryRules.exp_filled(_view.data, mon, BAR.size.x), BAR.size.x - 1)
	if wide > 0:
		_view.below.fill_rect(Rect2i(BAR.position, Vector2i(wide, BAR.size.y)), BAR_COLOUR)


func _write_memo(mon: Dictionary) -> void:
	var y: int = MEMO_AT.y
	for text: String in Gen5SummaryMemo.lines(_view.data, _state, mon):
		_view.write(_view.above, text, Vector2i(MEMO_AT.x, y))
		y += LINE * (text.count("\n") + 1)
