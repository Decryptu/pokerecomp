class_name Gen5Studio
extends RefCounted
## What Pokéstar Studios keep in a save (`PokestarSave`) and what follows from it. The rules of a film itself are [Gen5Shoot]'s.

enum List { OPEN, SHOT, HIT, TOLD, STRANGE, SEEN, FLOP }
enum Opens { AT_ONCE, AFTER_HIT, CHAMPION, LEVEL, SCORE, ALL_HITS, FIRST_SEEN, HIT_AND_CHAMPION }

const RECORD: String = "studio"
const FILMS: int = 40
const SLOTS: int = 8
const POSTERS: int = 4
const CLEARED: int = 2400
const HIGH_SCORE: int = 5000
const LEVELS: Array[int] = [20, 40, 70, 95]
const MOST_POINTS: int = 99
const POINTS: Array[int] = [1, 3, 15] ## By how a film ended.
const FAME: Array[int] = [-50, 25, 255]
const MOST_FAME: int = 255
const FAMOUS: int = 150
const ENDINGS: Array[List] = [List.FLOP, List.HIT, List.STRANGE]
const BEST_SCORE: int = 0x33 ## Of [Gen5Counts].
const ALL_SCORES: int = 0x34
const RELEASED: int = 0x83
const SERIES: int = 13
const SERIES_AT: int = 44
const SERIES_ROW: int = 6
const FIRST_MEDAL: int = 0xCB
const ALL_SHOT_MEDAL: int = 0xD8
const ALL_HITS_MEDAL: int = 0xD9
const STRANGE_MEDAL: int = 0xDB
const ALL_STRANGE_MEDAL: int = 0xDC
const HINT_LEVEL: int = 2
const POSTERS_AT: int = 40
const OPENINGS_AT: int = 84
const GIFTS_AT: int = 5 ## In words, from here on.
const QUANTITIES_AT: int = 17
const ITEMS_AT: int = 37
const GROUPS_AT: int = 57
const LOOKS_AT: int = 79
const LOOKS: int = 15
const NO_GIFT: int = 0xFF
const DIRECTORS: int = 5
const YOUNGSTER: int = 11
const CAST_ROW: int = 48
const NAMES: int = 41
const FIRST_PROP: int = 652 ## Species that only films have.
const PROP_NAMES: int = 488

var record: Dictionary
var _files: Gen4Files
var _state: Gen4State


func _init(files: Gen4Files, state: Gen4State) -> void:
	_files = files
	_state = state
	var new: Dictionary = {"lists": [[0], [], [], [0], [], [], []], "points": 0, "greeted": [0], "best": {}, "shown": [], "posters": [0, 0, 0, 0]}
	record = state.extra.get_or_add(RECORD, new)
	record.merge(new)
	record["lists"] = record.lists.map(func(films: Array) -> Array: return films.map(func(film: Variant) -> int: return int(film)))
	record["greeted"] = record.greeted.map(func(grade: Variant) -> int: return int(grade))
	while record.shown.size() < SLOTS:
		record.shown.append(null)


func has(list: List, film: int) -> bool:
	return film in record.lists[list]


func put(list: List, film: int) -> void:
	if not has(list, film):
		record.lists[list].append(film)


func count(list: List) -> int:
	return record.lists[list].size()


func level() -> int: ## How popular the star is, from 0 to 4.
	return LEVELS.filter(func(least: int) -> bool: return int(record.points) >= least).size()


func greet() -> bool: ## Whether they were already told of this level.
	var before: bool = level() in record.greeted
	if not before:
		record.greeted.append(level())
	return before


func draw_audience() -> int:
	var sizes: PackedByteArray = Gen5Tables.of(_files, &"film_openings")
	return sizes.decode_u32(level() * 8) + _state.random.below(sizes.decode_u32(level() * 8 + 4))


func opening(film: int) -> Vector2i: ## One of [enum Opens], and the film or the level it asks for.
	var rows: PackedByteArray = Gen5Tables.of(_files, &"film_openings")
	return Vector2i(rows[OPENINGS_AT + film * 2], rows[OPENINGS_AT + film * 2 + 1])


func open(film: int = 0, ending: Gen5Shoot.Ending = Gen5Shoot.Ending.FLOP, score: int = 0) -> void: ## After one was shown, or none.
	for next: int in FILMS:
		var asks: Vector2i = opening(next)
		var cleared: bool = _state.flag(CLEARED)
		var opens: bool = false
		match asks.x:
			Opens.AFTER_HIT:
				opens = film == asks.y and ending == Gen5Shoot.Ending.HIT
			Opens.CHAMPION:
				opens = cleared
			Opens.LEVEL:
				opens = level() >= asks.y
			Opens.SCORE:
				opens = score >= HIGH_SCORE
			Opens.ALL_HITS:
				opens = range(FILMS - 1).all(func(one: int) -> bool: return has(List.HIT, one))
			Opens.FIRST_SEEN:
				opens = has(List.SEEN, 0)
			Opens.HIT_AND_CHAMPION:
				opens = cleared and has(List.HIT, asks.y)
		if opens:
			put(List.OPEN, next)


func announce(film: int) -> int: ## Why a film is new, the first time that is asked, or -1.
	if not has(List.OPEN, film) or has(List.TOLD, film):
		return -1
	put(List.TOLD, film)
	return maxi(opening(film).x - 1, 0)


func release(slot: int, made: Dictionary, team: Array) -> void: ## The theater keeps what [method shot] gave; [param team] played in it.
	var film: int = int(made.film)
	record.shown[slot] = made.merged({"seen": false}, true)
	put(List.SHOT, film)
	_hang(slot, film)
	check_medals()
	_keep_best(film, made)
	for mon: Dictionary in team:
		mon["fame"] = clampi(int(mon.get("fame", 0)) + FAME[int(made.ending)], 0, MOST_FAME)
	Gen5Counts.add(Gen5Layout.SECOND, _state, RELEASED)


func _hang(slot: int, film: int) -> void: ## The four last posters, as long as the theater shows such a film.
	var kinds: PackedByteArray = Gen5Tables.of(_files, &"film_openings").slice(POSTERS_AT)
	var others: Array = range(SLOTS).filter(func(at: int) -> bool: return at != slot and record.shown[at] != null)
	var kept: Array = others.map(func(at: int) -> int: return kinds[int(record.shown[at].film)] + 1)
	var before: Array = record.posters.slice(0, POSTERS - 1).map(func(kind: Variant) -> int: return int(kind) if int(kind) in kept else 0)
	record["posters"] = [kinds[film] + 1] + before


func _keep_best(film: int, made: Dictionary) -> void:
	var before: Dictionary = best(film)
	if int(made.score) >= int(before.score):
		record.best[str(film)] = {"score": int(made.score), "cast": made.cast, "known": before.known, "new": before.known}
	if int(made.score) > 0:
		Gen5Counts.raise(Gen5Layout.SECOND, _state, BEST_SCORE, int(made.score))
		Gen5Counts.add(Gen5Layout.SECOND, _state, ALL_SCORES, int(made.score))


func film_in(slot: int) -> Dictionary: ## An empty slot reads as zeros.
	return record.shown[slot] if record.shown[slot] != null else {"film": 0, "ending": 0, "score": 0, "own_cast": false, "seen": false}


func best(film: int) -> Dictionary: ## What the monitor of the records tells; [code]known[/code] once it was looked at there.
	return {"score": 0, "cast": [], "known": false, "new": false}.merged(record.best.get(str(film), {}), true)


func look_at(films: Array) -> void: ## At their records.
	for film: int in films:
		record.best[str(film)] = best(film).merged({"known": true, "new": false}, true)


func see(slot: int) -> void: ## The film of [param slot] was shown to its end.
	var made: Dictionary = film_in(slot)
	var film: int = int(made.film)
	if film >= FILMS:
		return
	put(ENDINGS[int(made.ending)], film)
	if not made.seen:
		record["points"] = mini(int(record.points) + POINTS[int(made.ending)], MOST_POINTS)
	put(List.SEEN, film)
	check_medals()
	open(film, int(made.ending) as Gen5Shoot.Ending, int(made.score))


func check_medals() -> void:
	var rows: PackedByteArray = Gen5Tables.of(_files, &"film_series")
	for series: int in SERIES:
		var films: Array = Array(rows.slice(SERIES_AT + series * SERIES_ROW, SERIES_AT + (series + 1) * SERIES_ROW - 1))
		if films.slice(0, films.find(NO_GIFT)).all(func(film: int) -> bool: return has(List.SHOT, film)):
			Gen5Medals.give(_state, FIRST_MEDAL + series)
	if count(List.SHOT) == FILMS:
		Gen5Medals.give(_state, ALL_SHOT_MEDAL)
		Gen5Medals.discover(_state, ALL_STRANGE_MEDAL)
	if count(List.HIT) == FILMS:
		Gen5Medals.give(_state, ALL_HITS_MEDAL)
	if level() >= HINT_LEVEL:
		Gen5Medals.discover(_state, ALL_HITS_MEDAL)
	if count(List.STRANGE) > 0:
		Gen5Medals.give(_state, STRANGE_MEDAL)
	if count(List.STRANGE) == FILMS:
		Gen5Medals.give(_state, ALL_STRANGE_MEDAL)


func gift(slot: int, fan: int) -> Vector2i: ## An item and how many, or none.
	var rows: PackedByteArray = Gen5Tables.of(_files, &"film_people")
	var row: int = rows.decode_u16((GROUPS_AT + fan) * 2)
	var made: Dictionary = film_in(slot)
	if row == NO_GIFT:
		return Vector2i.ZERO
	var multiplier: int = Gen5Shoot.new(_files, int(made.film), 0).multiplier()
	var column: int = rows.decode_u16((GIFTS_AT + (multiplier / 2 - 1) * 3 + int(made.ending)) * 2)
	return Vector2i(rows.decode_u16((ITEMS_AT + row * 4 + column) * 2), rows.decode_u16((QUANTITIES_AT + row * 4 + column) * 2))


func director_look(director: int) -> int:
	return Gen5Tables.of(_files, &"film_people").decode_u16((director if director < DIRECTORS else 0) * 2)


func actor_look(trainer_class: int) -> int:
	var rows: PackedByteArray = Gen5Tables.of(_files, &"film_people").slice(LOOKS_AT * 2)
	for row: int in LOOKS:
		if rows.decode_u16(row * 4) == trainer_class:
			return rows.decode_u16(row * 4 + 2)
	return YOUNGSTER


func cast(data: GameData, film: int, against: bool) -> Array: ## A film's own Pokémon, for the star's side or against it.
	var sheet: PackedByteArray = _files.member(&"pokewood_cast", film)
	var first: int = sheet.decode_s16(0) if against else 0
	return range(sheet.decode_s16(int(against) * 2)).map(func(at: int) -> Dictionary: return _member(data, sheet.slice(4 + (first + at) * CAST_ROW)))


func _member(data: GameData, row: PackedByteArray) -> Dictionary:
	var moves: Array = range(8, 12).map(func(at: int) -> int: return row.decode_u16(at * 2)).filter(func(move: int) -> bool: return move != 0)
	var out: Dictionary = Gen5Mon.create(data, row.decode_u16(0), row.decode_u16(4), _state.random, {"ot_id": _state.trainer_id, "form": row.decode_u16(6),
		"gender": row.decode_u16(8), "nature": row.decode_u16(10), "ability_num": row.decode_u16(12), "item": row.decode_u16(14), "moves": moves,
		"shiny": Gen5Mon.Shiny.NEVER, "ivs": range(6).map(func(stat: int) -> int: return row.decode_u16(24 + stat * 4))})
	out["evs"] = range(6).map(func(stat: int) -> int: return row.decode_u16(26 + stat * 4))
	Gen4Mon.refresh_stats(data, out)
	Gen4Mon.heal(data, out)
	var shown: int = row.decode_u16(2)
	if shown != int(out["species"]):
		out["shown_species"] = shown
	if shown >= FIRST_PROP:
		out["shown_name"] = _texts(&"film_names")[shown - PROP_NAMES]
	return out


func _texts(bank: StringName) -> PackedStringArray:
	return Gen5Records.texts(&"black2", _files, bank)


func title(film: int) -> String:
	return _texts(&"film_titles")[NAMES + 1 + film]


func actor_name(film: int, shown: bool) -> String: ## Whoever plays against the star, or the part they play.
	return _texts(&"film_names")[film + (int(_state.gender) * 2 + int(shown)) * NAMES]


func shot(data: GameData, asked: Dictionary, own: Array, told: Dictionary, won: bool) -> Dictionary: ## The film to keep.
	var made: Dictionary = {"film": asked.film, "audience": asked.audience, "own_cast": asked.own_cast, "party": own, "ending": 0, "score": 0, "picks": {}}
	made["cast"] = own.map(func(mon: Dictionary) -> Dictionary: return {"species": mon.species, "form": mon.get("form", 0),
		"gender": Gen5Mon.gender_of(data, int(mon.species), int(mon.personality)), "famous": int(mon.get("fame", 0)) >= FAMOUS})
	if told.is_empty():
		var shoot := Gen5Shoot.new(_files, int(asked.film), int(asked.audience))
		shoot.enters(int(own[0].get("fame", 0)))
		shoot.turn = shoot.good_turns()
		shoot.finish(int(won) if won else Gen5Shoot.Lost.OWN)
		told = shoot.told()
	return made.merged(told, true)
