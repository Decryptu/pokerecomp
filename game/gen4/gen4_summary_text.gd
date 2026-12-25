class_name Gen4SummaryText
extends RefCounted

## The text of one screen of a summary: one window as large as the screen, which boxes of text are
## copied to and cleared from as the games do with windows of their own. What both regions say the
## same way is written here, each giving the area it has for it.

const INKS: Dictionary = {&"black": Vector2i(1, 2), &"white": Vector2i(15, 14), &"blue": Vector2i(3, 4), &"red": Vector2i(5, 6)} ## Letter and shadow.
const FAMILY_INKS: Dictionary = {&"heartgold": {&"white": Vector2i(14, 15), &"raised": Vector2i(14, 7), &"lowered": Vector2i(14, 8)}}
const DIGIT_SPACE: String = "\u2009" ## `CHAR_NUM_SPACE`, as wide as a digit.
const LEVEL_MARK := Vector2i(0, 5) ## In the box of the level, as the places below are in the box of a move.
const LEVEL_NUMBER := Vector2i(16, 0)
const MOVE_NAME := Vector2i(1, 2)
const PP := Vector2i(16, 16)
const PP_SLASH := Vector2i(60, 16)
const STATS: Array[int] = [1, 2, 4, 5, 3] ## In the order they are shown, of a record's six.
enum Align { LEFT, RIGHT, CENTRE }
enum Entry { MALE = 1, FEMALE = 2, ITEM = 4, NO_ITEM = 6, UNKNOWN = 22, SLASH = 117, PP = 135, NO_PP = 153, NO_NUMBER = 154 }

var data: GameData
var entries: PackedStringArray
var font: Gen4Font
var screen: Gen4Window
var _inks: Dictionary


func _init(game_data: GameData, surface: Gen4Surface, layer: int, row: int) -> void:
	data = game_data
	entries = data.gen4_names(&"summary")
	font = Gen4Font.of(data)
	screen = surface.window(layer, Rect2i(Vector2i.ZERO, Gen4Surface.SIZE / Nds2d.TILE), row)
	screen.fill(0)
	_inks = INKS.merged(FAMILY_INKS.get(Gen4Layout.family(data.id), {}), true)


static func padded(number: int, places: int) -> String: ## `PADDING_MODE_SPACES`
	return str(number).lpad(places, DIGIT_SPACE)


func box(area: Rect2i) -> Gen4Window: ## Somewhere to write what [method put] shows at once, [param area] in tiles.
	return Gen4Window.new(area.size)


func put(area: Rect2i, written: Gen4Window) -> void: ## `Window_CopyToVRAM`; the box is done with.
	screen.pixels.blit_rect(written.pixels, Rect2i(Vector2i.ZERO, area.size * Nds2d.TILE), area.position * Nds2d.TILE)
	screen.touch()
	written.free()


func clear(area: Rect2i) -> void:
	screen.fill_rect(Rect2i(area.position * Nds2d.TILE, area.size * Nds2d.TILE), 0)


func hide(areas: Array[Rect2i]) -> void:
	for area: Rect2i in areas:
		clear(area)


func ink(window: Gen4Window, name: StringName) -> void:
	window.colours(_inks[name].x, _inks[name].y, 0)


func line(area: Rect2i, text: String, colour: StringName = &"black", side: Align = Align.LEFT, at := Vector2i.ZERO) -> void: ## A box with one text in it.
	var window: Gen4Window = box(area)
	ink(window, colour)
	write(window, text, side, at)
	put(area, window)


func write(window: Gen4Window, text: String, side: Align = Align.LEFT, at := Vector2i.ZERO) -> void:
	match side:
		Align.LEFT:
			window.write(font, text, at.x, at.y)
		Align.RIGHT:
			window.write_right(font, text, window.tiles.x * Nds2d.TILE, at.y)
		Align.CENTRE:
			window.write_centred(font, text, at.y)


func label(area: Rect2i, entry: int, colour: StringName = &"white", side: Align = Align.LEFT, at := Vector2i.ZERO) -> void:
	line(area, entries[entry], colour, side, at)


func labels(rows: Array) -> void: ## Of `[entry, area]`.
	for row: Array in rows:
		label(row[1], row[0])


func number(area: Rect2i, value: int, least: int, side: Align) -> void: ## Of three digits; dashes for less than [param least].
	line(area, padded(value, 3) if value >= least else entries[Entry.NO_NUMBER], &"black", side)


func fraction(window: Gen4Window, now: int, most: int, at: Vector2i) -> void: ## `PrintCurrentAndMaxInfo`: two numbers about a slash whose middle is [param at].
	var slash: String = entries[Entry.SLASH]
	var wide: int = font.text_width(slash)
	var left: int = at.x - wide / 2
	window.write(font, slash, left, at.y)
	window.write_right(font, str(now), left, at.y)
	window.write(font, str(most), left + wide, at.y)


# --- The Pokémon ----------------------------------------------------------------------------------------------

func show_name(area: Rect2i, mon: Dictionary) -> void:
	var egg: bool = bool(mon["egg"])
	var gender: int = Gen4Mon.gender(data, mon)
	var window: Gen4Window = box(area)
	ink(window, &"white")
	write(window, data.gen4_names(&"species_names")[Gen4PartyPanels.EGG_NAME] if egg else String(mon["nickname"]))
	var told: bool = int(mon["species"]) not in Gen4PartyPanels.NIDORAN or Gen4Mon.has_nickname(data, mon)
	if not egg and told and gender != Gen4Mon.GENDERLESS:
		var male: bool = gender == Gen4Mon.GENDER_MALE
		ink(window, &"blue" if male else &"red")
		write(window, entries[Entry.MALE if male else Entry.FEMALE], Align.RIGHT)
	put(area, window)


func show_level(area: Rect2i, mon: Dictionary) -> void:
	var window: Gen4Window = box(area)
	if not bool(mon["egg"]):
		Gen4Digits.mark(window, data, Gen4Digits.Mark.LEVEL, LEVEL_MARK)
		ink(window, &"black")
		write(window, str(int(mon["level"])), Align.LEFT, LEVEL_NUMBER)
	put(area, window)


func show_item(above: Rect2i, area: Rect2i, mon: Dictionary) -> void:
	var item: int = int(mon["item"])
	label(above, Entry.ITEM)
	line(area, String(data.item(item)["name"]) if item != 0 else entries[Entry.NO_ITEM])


func show_info(areas: Array[Rect2i], mon: Dictionary, dex: int, side: Align) -> void: ## The Pokédex number, the species, the trainer and their number, then, against [param side], the experience and what is left to the next level.
	var species: int = int(mon["species"])
	var level: int = int(mon["level"])
	var left: int = Gen4Mon.exp_for_level(data, species, level + 1) - int(mon["exp"]) if level < Gen4Mon.MAX_LEVEL else 0
	line(areas[0], str(dex).pad_zeros(3) if dex != 0 else entries[Entry.UNKNOWN], &"red" if Gen4Mon.is_shiny(mon) else &"black", Align.CENTRE)
	line(areas[1], data.gen4_names(&"species_names")[species], &"black", Align.CENTRE)
	line(areas[2], String(mon["ot_name"]), &"red" if int(mon["ot_gender"]) != 0 else &"blue", Align.CENTRE)
	line(areas[3], str(int(mon["ot_id"]) & 0xFFFF).pad_zeros(5), &"black", Align.CENTRE)
	line(areas[4], padded(int(mon["exp"]), 7), &"black", side)
	line(areas[5], padded(left, 7), &"black", side)


func show_stats(health: Rect2i, stat: Rect2i, mon: Dictionary) -> void: ## [param stat] is the first of five, one under another.
	var window: Gen4Window = box(health)
	ink(window, &"black")
	fraction(window, int(mon["hp"]), Gen4Mon.max_hp(mon), Vector2i(health.size.x * Nds2d.TILE / 2, 0))
	put(health, window)
	for row: int in STATS.size():
		line(Rect2i(stat.position + Vector2i(0, row * 2), stat.size), str(int(mon["stats"][STATS[row]])), &"black", Align.RIGHT)


func show_ability(name: Rect2i, about: Rect2i, x: int, mon: Dictionary) -> void:
	var ability: Dictionary = data.ability(Gen4Mon.ability(data, mon))
	line(name, String(ability.get("name", "")))
	line(about, String(ability.get("description", "")), &"black", Align.LEFT, Vector2i(x, 0))


func show_memo(area: Rect2i, x: int, notes: Array[Vector2i], words: Dictionary) -> void: ## [param notes] are [method Gen4SummaryMemo.entries].
	var window: Gen4Window = box(area)
	ink(window, &"black")
	for row: Vector2i in notes:
		window.write(font, Gen4Text.filled(entries[row.y], words), x, (row.x - 1) * Nds2d.TILE * 2)
	put(area, window)


func show_move(area: Rect2i, slot: int, mon: Dictionary, wanted: int, colour: StringName) -> void: ## [param wanted] is the new move in the last place.
	var known: bool = slot < (mon["moves"] as Array).size()
	var move: int = wanted if slot == Gen4SummaryRules.LAST_MOVE else int(mon["moves"][slot]) if known else 0
	var window: Gen4Window = box(area)
	ink(window, colour)
	write(window, data.gen4_names(&"move_names")[move], Align.LEFT, MOVE_NAME)
	ink(window, &"black")
	if move != 0:
		var most: int = Gen4Mon.slot_max_pp(data, mon, slot) if known else Gen4Mon.max_pp(data, move, 0)
		write(window, entries[Entry.PP], Align.LEFT, PP)
		fraction(window, int(mon["pp"][slot]) if known else most, most, PP_SLASH)
	else:
		write(window, entries[Entry.NO_PP], Align.LEFT, PP_SLASH - Vector2i(font.text_width(entries[Entry.NO_PP]) / 2, 0))
	put(area, window)
