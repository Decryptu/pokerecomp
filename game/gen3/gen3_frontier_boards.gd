class_name Gen3FrontierBoards
extends RefCounted # `ShowFacilityResultsWindow` and `ShowRankingHallRecordsWindow`, as the lines of a text window of [Gen3FieldWindows].

enum Text { SINGLES, DOUBLES, MULTIS, LINK_MULTIS, TOURNEY, HALL = 6, CHOICE = 8, SET_KO, SWAP, QUEST = 12, LEVEL_50, OPEN_LEVEL, WIN_STREAK, CURRENT, RECORD, PREVIOUS, RENTAL_SWAP, TOTAL,
	CLEAR_STREAK, CHAMPIONSHIPS, ROOMS_CLEARED, TIMES_CLEARED, KOS_IN_A_ROW, TIMES, FLOORS_CLEARED } # Rows of `frontier_results`.

const RESULTS := Rect2i(1, 1, 28, 18)
const HALL := Rect2i(2, 1, 26, 17)
const SITES: Array[int] = [Text.SINGLES, Text.TOURNEY, Text.HALL, Text.SET_KO, Text.SWAP, Text.CHOICE, Text.QUEST] # The first title by facility.
const LEVEL_TOPS: Array[int] = [49, 97]
const TALL_TOPS: Array[int] = [33, 97] # The facilities with a third number begin higher.
const SHAPES: Array = [ # The levels' x, the labels' and the numbers', then what the streaks count and what a third line does.
	[16, 72, 132, Text.WIN_STREAK, -1], [8, 64, 121, Text.CLEAR_STREAK, Text.CHAMPIONSHIPS], [16, 72, 131, Text.WIN_STREAK, -1], [16, 72, 126, Text.KOS_IN_A_ROW, -1],
	[8, 8, 64, Text.WIN_STREAK, -1], [8, 64, 114, Text.ROOMS_CLEARED, Text.TIMES_CLEARED], [8, 64, 111, Text.FLOORS_CLEARED, -1]]
const CHAMPIONSHIPS_X: int = 112
const SWAPS_X: int = 158
const HYPHENS: int = 36
const BOARDS: Array = [[0, 0], [0, 1], [0, 2], [1, 0], [2, 0], [3, 0], [4, 0], [5, 0], [6, 0], [0, 3]] # `RANKING_HALL_*`: a facility and a mode.
const RANKS: int = 3


static func results(data: GameData, events: Gen3EventData, site: int, mode: int) -> Dictionary:
	var texts: Array[String] = Gen3FieldAssets.texts(data, "frontier_results")
	var shape: Array = SHAPES[mini(site, SHAPES.size() - 1)]
	var swaps: bool = site == Gen3Frontier.Site.FACTORY
	var tall: bool = int(shape[4]) >= 0 or swaps
	var state: Dictionary = Gen3Frontier.of(events)
	var lines: Array = [_line(Gen3Text.expand_placeholders(texts[SITES[mini(site, SITES.size() - 1)] + mode], {"PLAYER": events.player_name}), RESULTS.size.x * 4, 1 if tall else 17, HORIZONTAL_ALIGNMENT_CENTER), _line("-".repeat(HYPHENS), 4, 81)]
	if swaps:
		lines.append(_line(texts[Text.RENTAL_SWAP], 152, TALL_TOPS[0]))
	for level: int in 2:
		var key: String = Gen3Frontier.key(site, mode, level)
		var top: int = (TALL_TOPS if tall else LEVEL_TOPS)[level]
		lines.append(_line(texts[Text.LEVEL_50 + level], shape[0], top))
		top += 16 if swaps else 0
		_count(lines, texts, [Text.CURRENT if state["streaks_live"].has(key) else Text.PREVIOUS, shape[3]], state["streaks_won"].get(key, 0), [shape[1], shape[2], top])
		_count(lines, texts, [Text.RECORD, shape[3]], state["streaks_best"].get(key, 0), [shape[1], shape[2], top + 16])
		if int(shape[4]) >= 0:
			_count(lines, texts, [Text.TOTAL, shape[4]], state["cleared"].get(key, 0), [shape[1], CHAMPIONSHIPS_X if site == Gen3Frontier.Site.DOME else shape[2], top + 32])
		for row: int in 2 if swaps else 0:
			lines.append(_line(_filled(texts[Text.TIMES], int(state["rents_best" if row == 1 else "rents"].get(key, 0))), SWAPS_X, top + row * 16))
	return _window(RESULTS, lines)


static func hall(data: GameData, events: Gen3EventData, board: int, level: int) -> Dictionary: # The player's own record alone: the others come from mixed records.
	var texts: Array[String] = Gen3FieldAssets.texts(data, "ranking_hall")
	var place: Array = BOARDS[mini(board, BOARDS.size() - 1)]
	var streak: int = int(Gen3Frontier.of(events)["streaks_best"].get(Gen3Frontier.key(place[0], place[1], level), 0))
	var right: int = HALL.size.x * 8
	var lines: Array = [_line(Gen3Text.expand_placeholders(texts[board * 2 + 1], {"STR_VAR_1": texts[board * 2]}), 0, 1), _line(texts[BOARDS.size() * 2 + level], right, 1, HORIZONTAL_ALIGNMENT_RIGHT)]
	for rank: int in RANKS:
		lines.append(_line("%d." % (rank + 1), 8, 33 + rank * 40))
	if streak > 0:
		lines.append(_line(events.player_name, 24, 33))
		lines.append(_line(Gen3Text.expand_placeholders(texts[BOARDS.size() * 2 + 2 + board], {"STR_VAR_2": str(streak).lpad(4)}), right - 8, 33, HORIZONTAL_ALIGNMENT_RIGHT))
	return _window(HALL, lines)


static func _line(text: String, x: int, y: int, side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Array:
	return [text, Vector2i(x, y), side]


static func _filled(text: String, number: int) -> String:
	return Gen3Text.expand_placeholders(text, {"STR_VAR_1": str(mini(number, Gen3Facility.MOST_WINS)).lpad(4)})


static func _count(lines: Array, texts: Array[String], words: Array, number: int, at: Array) -> void: # A label, then its number at the second column.
	lines.append(_line(texts[words[0]], at[0], at[2]))
	lines.append(_line(_filled(texts[words[1]], number), at[1], at[2]))


static func _window(area: Rect2i, lines: Array) -> Dictionary:
	return {"window": area, "lines": lines.map(func(line: Array) -> Array: return [line[0], area.position * 8 + line[1], line[2]])}
