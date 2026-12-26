class_name Gen4FrontierRecordsPage
extends Gen4Page
## `frontier/records/main.c`: what a machine of the Battle Frontier tells of one kind of challenge, the latest streak of each over the best.

enum Hall { TOWER = 1, FACTORY, FACTORY_OPEN, CASTLE, BATTLE_HALL, ARCADE }
enum Entry {
	TOWER = 21, FACTORY, CASTLE, HALL, ARCADE, SINGLE, DOUBLE, MULTI, PREV, CURRENT, RECORD, WITH_TRAINER, WITH_FRIEND, LEVEL_50, OPEN, TRADES, POINTS,
	STREAK, SPECIES, NUMBER, CASTLE_POINTS, CASTLE_STREAK, GAMES,
}
enum Align { LEFT, MIDDLE, RIGHT }

const TEXTS: Dictionary[StringName, int] = {&"platinum": 16, &"heartgold": 19}
const LATER: int = 12 ## Entries that Johto's bank has between [constant Entry.CURRENT] and what follows it here.
const TITLES: Dictionary[Hall, Entry] = {Hall.TOWER: Entry.TOWER, Hall.FACTORY: Entry.FACTORY, Hall.FACTORY_OPEN: Entry.FACTORY, Hall.CASTLE: Entry.CASTLE,
	Hall.BATTLE_HALL: Entry.HALL, Hall.ARCADE: Entry.ARCADE}
const ARCHIVE: StringName = &"frontier_bg"
const BACKDROP := Vector3i(124, 123, 170) ## Tiles, map and colours.
const TITLE_AT := Rect2i(24, 16, 208, 16)
const LEFT_EDGE: int = 16
const MIDDLE: int = 128
const RIGHT_EDGE: int = 240
const ONE_MODE: Array[int] = [56, 80, 104] ## Where the rows of [method lines] stand,
const TWO_MODES: Array[int] = [56, 80, 96, 120, 144, 160] ## and where there are two kinds of streak.
const ARCADE_ROWS: Array[int] = [64, 88]
const ARCADE_STATS: int = 94 ## `STAT_ARCADE_RECORD_STREAK_SINGLE`; the latest follows each.
const TEXT_LAYER: int = 0
const BACK_LAYER: int = 1

var state: Gen4State
var mode: int
var hall: Hall
var species: int ## Whose streaks in the Battle Hall.
var sheet: Gen4Window
var _memory: Dictionary
var _halls: Gen4FrontierHall
var _texts: PackedStringArray
var _font: Gen4Font


static func open_for(game_data: GameData, game_state: Gen4State, of_mode: int, of_hall: Hall, of_species: int) -> Gen4FrontierRecordsPage:
	var kind: GDScript = Gen4HeartGoldRecordsPage if Gen4Layout.family(game_data.id) == &"heartgold" else Gen4FrontierRecordsPage
	return kind.new(game_data, game_state, of_mode, of_hall, of_species)


func _init(game_data: GameData, game_state: Gen4State, of_mode: int, of_hall: Hall, of_species: int = 0) -> void:
	super(game_data)
	state = game_state
	mode = of_mode
	hall = of_hall
	species = of_species
	_halls = Gen4FrontierHall.new(data, state)
	_memory = _halls.memory
	_font = Gen4Font.of(data)
	_furnish()
	_come_in()


func _furnish() -> void:
	_texts = data.gen4_text(TEXTS[&"platinum"])
	paint_backdrop(top, BACK_LAYER, ARCHIVE, BACKDROP)
	paint_unavailable()
	sheet = text_window(top, TEXT_LAYER, Rect2i(0, 0, 32, 24))
	write_sheet()


func paint_backdrop(screen: Gen4Surface, number: int, archive: StringName, members: Vector3i) -> void:
	screen.colours.load(files, archive, members.z)
	screen.layer(number).load_tiles(files, archive, members.x)
	screen.layer(number).load_map(files, archive, members.y)


func _come_in() -> void:
	fade(DARK, 0, 6, 3)


func step(pad: Gen4Pad) -> void:
	if not fading() and (pad.down(PokeButton.A) or pad.down(PokeButton.B)):
		leave()


# --- The sheet ---------------------------------------------------------------------------------------------------

func write_sheet() -> void:
	sheet.fill(0)
	sheet.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	_write_title(TITLE_AT)
	_write_lines({Hall.ARCADE: ARCADE_ROWS}.get(hall, TWO_MODES if _two_kinds() else ONE_MODE))


func _write_title(area: Rect2i) -> void:
	put(word(TITLES[hall]), area.position)
	put(word(Entry.SINGLE + mini(mode, Entry.MULTI - Entry.SINGLE)), Vector2i(area.end.x, area.position.y), Align.RIGHT)


func _write_lines(rows: Array[int]) -> void:
	sheet.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	var told: Array[PackedStringArray] = lines()
	for index: int in told.size():
		put(told[index][0], Vector2i(LEFT_EDGE, rows[index]))
		put(told[index][1], Vector2i(MIDDLE, rows[index]), Align.MIDDLE)
		put(told[index][2], Vector2i(RIGHT_EDGE, rows[index]), Align.RIGHT)


func put(text: String, at: Vector2i, side: Align = Align.LEFT, font: Gen4Font = _font) -> void:
	var wide: int = font.text_width(text)
	sheet.write(font, text, at.x - [0, _half(wide), wide][side], at.y)


func _half(wide: int) -> int:
	return (wide + 1) / 2


func word(entry: Entry) -> String:
	return _texts[entry]


func _two_kinds() -> bool: ## The Factory's two levels, or the Tower with a trainer and with a friend.
	return hall in [Hall.FACTORY, Hall.FACTORY_OPEN] or (hall == Hall.TOWER and mode >= Gen4FrontierTower.Mode.MULTI)


func lines() -> Array[PackedStringArray]: ## What stands left, in the middle and right on each row.
	match hall:
		Hall.TOWER:
			if _two_kinds():
				return _streaks(Gen4FrontierTower.Mode.MULTI, word(Entry.WITH_TRAINER)) + _streaks(Gen4FrontierTower.Mode.LINK_MULTI, word(Entry.WITH_FRIEND))
			return _streaks(mode)
		Hall.CASTLE:
			return _castle()
		Hall.BATTLE_HALL:
			return _species_streaks()
		Hall.ARCADE:
			return [_row(_when("arcade_flags", mode), _told(Entry.GAMES, ARCADE_STATS + mode * 2 + 1)),
				_row(word(Entry.RECORD), _told(Entry.GAMES, ARCADE_STATS + mode * 2))]
	return _factory(0) + _factory(1)


func _streaks(of: int, title: String = "") -> Array[PackedStringArray]: ## The Tower's.
	var out: Array[PackedStringArray] = [_row(_when("flags", Gen4FrontierTower.STREAK_FLAG + of), _told(Entry.STREAK, of * 2 + 1)),
		_row(word(Entry.RECORD), _told(Entry.STREAK, of * 2))]
	if not title.is_empty():
		out.push_front(_row(title))
	return out


func _factory(open: int) -> Array[PackedStringArray]:
	var first: int = Gen4FrontierFactory.place(mode, open)
	return [_row(word(Entry.LEVEL_50 + open), "", _trades(open)),
		_row(_when("factory_flags", open * 4 + mode), _told(Entry.STREAK, first + Gen4FrontierFactory.Stat.LATEST), _told(Entry.NUMBER, first + Gen4FrontierFactory.Stat.TRADES)),
		_row(word(Entry.RECORD), _told(Entry.STREAK, first + Gen4FrontierFactory.Stat.BEST), _told(Entry.NUMBER, first + Gen4FrontierFactory.Stat.BEST_TRADES))]


func _trades(open: int) -> String: ## Only the first of the two titles says what the numbers on the right are.
	return word(Entry.TRADES) if open == 0 else ""


func _castle() -> Array[PackedStringArray]:
	var first: int = Gen4FrontierCastle.FIRST_STAT + mode * Gen4FrontierCastle.STATS
	return [_row("", "", word(Entry.POINTS)),
		_row(_when("castle_flags", mode), _told(Entry.CASTLE_STREAK, first + Gen4FrontierCastle.Stat.LATEST), _told(Entry.CASTLE_POINTS, first + Gen4FrontierCastle.Stat.POINTS)),
		_row(word(Entry.RECORD), _told(Entry.CASTLE_STREAK, first + Gen4FrontierCastle.Stat.BEST), _told(Entry.CASTLE_POINTS, first + Gen4FrontierCastle.Stat.BEST_POINTS))]


func _species_streaks() -> Array[PackedStringArray]:
	var rules := Gen4FrontierBattleHall.new(data, state)
	var latest: bool = _halls.stat(Gen4FrontierBattleHall.place(mode, Gen4FrontierBattleHall.Stat.SPECIES)) == species
	return [_row(Gen4Text.filled(word(Entry.SPECIES), {0: data.gen4_names(&"species_names")[species]})),
		_row(word(Entry.PREV), _filled(Entry.STREAK, _halls.stat(Gen4FrontierBattleHall.place(mode, Gen4FrontierBattleHall.Stat.LATEST)) if latest else 0)),
		_row(word(Entry.RECORD), _filled(Entry.STREAK, rules.record(mode, species)))]


func _row(left: String, middle: String = "", right: String = "") -> PackedStringArray:
	return [left, middle, right]


func _when(flags: String, bit: int) -> String: ## The latest streak goes on, or has ended.
	return word(Entry.CURRENT if int(_memory.get(flags, 0)) >> bit & 1 == 1 else Entry.PREV)


func _told(entry: Entry, stat: int) -> String:
	return _filled(entry, _halls.stat(stat))


func _filled(entry: Entry, number: int) -> String:
	return Gen4Text.filled(word(entry), {0: Gen4SummaryText.padded(number, 4)})
