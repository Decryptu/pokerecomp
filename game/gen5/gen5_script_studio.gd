class_name Gen5ScriptStudio
extends Gen5ScriptCommands
## The commands of Pokéstar Studios (`script_command_pokestar.c`): choosing a film and who plays in it, the shoot, which is a battle,
## and the theater. The save's part is [Gen5Studio].

const NO_FILM: int = 41
const DEMONSTRATION: int = 40 ## The film everyone sees on the first visit.
const REGULATION: int = 5
const BARRED: Array[int] = [118, 259, 144] ## Metronome, Torment and Transform.
const INDOORS: int = 9
const TERRAIN: int = 14
const SONG: StringName = &"SEQ_BGM_PW_FILMING"
const VICTORY: StringName = &"SEQ_BGM_WIN1"

var _studio: Gen5Studio
var _film: int = 0
var _slot: int = 0
var _own_cast: bool = false
var _picked: Array = [] ## Places in the party.
var _made: Dictionary = {} ## Shot, but not in the theater yet.


func studio() -> Gen5Studio:
	if _studio == null or _studio.record != state.extra.get(Gen5Studio.RECORD):
		_studio = Gen5Studio.new(field.files, state)
	return _studio


func do_studio_create(_values: PackedInt32Array) -> void:
	studio().open()


func do_studio_free(_values: PackedInt32Array) -> void:
	_made = {}
	_picked = []
	_own_cast = false


func _shoot(film: int) -> Gen5Shoot:
	return Gen5Shoot.new(field.files, film, 0)


func cmd_studio_pick_movie(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var open: Array = range(Gen5Studio.FILMS).filter(func(film: int) -> bool: return studio().has(Gen5Studio.List.OPEN, film))
	field.ask({"kind": "screen", "screen": "studio_films", "films": open, "shot": studio().record.lists[Gen5Studio.List.SHOT]}, func(answer: Variant) -> void:
		_film = int(answer) if answer != null else _film
		host.set_variable(values[0], int(answer) if answer != null else NO_FILM))
	return hold(func() -> bool: return not field.asking)


func do_studio_set_use_player_cast(values: PackedInt32Array) -> void:
	_own_cast = values[0] != 0


func cmd_studio_select_cast(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.ask({"kind": "screen", "screen": "party", "mode": "enter", "rules": REGULATION, "box": false, "count": _shoot(_film).cast_size(),
			"barred_moves": BARRED}, func(answer: Variant) -> void:
		_picked = answer if answer is Array else []
		host.set_variable(values[0], int(not _picked.is_empty())))
	return hold(func() -> bool: return not field.asking)


func _own() -> Array:
	return _picked.map(func(at: Variant) -> Dictionary: return state.party[int(at)])


func cmd_studio_film(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	_slot = values[0]
	_film = values[1]
	var asked: Dictionary = {"film": _film, "audience": studio().draw_audience(), "level": studio().level(), "own_cast": _own_cast, "shown": false}
	var own: Array = _own().map(_rested) if _own_cast else studio().cast(field.data, _film, false)
	field.battles.fight(_battle(asked, own))
	return hold(func() -> bool:
		if not field.battles.busy():
			_cut(values[2], asked, own)
		return not field.battles.busy())


func _cut(into: int, asked: Dictionary, own: Array) -> void: ## The shoot is over, or was left.
	var results: Dictionary = field.battles.results
	var how: int = int(results.get("result", Gen5FieldBattles.Result.VICTORY))
	host.set_variable(into, int(how != Gen5FieldBattles.Result.FLED))
	if how != Gen5FieldBattles.Result.FLED:
		_made = studio().shot(field.data, asked, own, results.get("film", {}), how == Gen5FieldBattles.Result.VICTORY)


func _rested(mon: Dictionary) -> Dictionary:
	var out: Dictionary = mon.duplicate(true)
	Gen4Mon.heal(field.data, out)
	return out


func _battle(asked: Dictionary, own: Array) -> Dictionary:
	var shoot: Gen5Shoot = _shoot(_film)
	var actor: int = shoot.trainer_class(state.gender == 1, false)
	return {"kind": Gen5FieldBattles.Kind.TRAINER, "type": Gen5BattleIds.FACILITY, "foes": [], "style": 0, "player": own,
		"enemy": studio().cast(field.data, _film, true), "trainer_a": {"class": actor, "class_name": host.word(&"trainer_classes", actor),
		"name": studio().actor_name(_film, false), "ai_flags": 0, "items": [], "words_won": "", "words_lost": ""},
		"background": INDOORS, "terrain": TERRAIN, "music": SONG, "win_music": VICTORY, "no_experience": true, "no_bag": true, "no_money": true,
		"no_blackout": true, "film": asked}


func do_studio_set_save_slot(values: PackedInt32Array) -> void:
	_slot = values[0]


func keep() -> void: ## A save made with a film in hand puts it in the theater.
	if not _made.is_empty():
		studio().release(_slot, _made.merged({"date": today()}), _own() if _own_cast else [])
		_made = {}


func cmd_studio_open_menu(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.ask({"kind": "screen", "screen": "studio_theater", "replace": values[0] != 0, "shown": studio().record.shown}, func(answer: Variant) -> void:
		host.set_variable(values[1], int(answer) if answer != null else Gen5Studio.SLOTS))
	return hold(func() -> bool: return not field.asking)


func cmd_studio_watch_slot(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.ask(_showing(studio().record.shown[values[0]]), func(answer: Variant) -> void:
		var seen: bool = not (answer is bool and not answer)
		host.set_variable(values[1], int(seen))
		if seen:
			studio().see(values[0]))
	return hold(func() -> bool: return not field.asking)


func cmd_studio_watch_block(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return ask(_showing({"film": DEMONSTRATION, "seen": false}))


func _showing(made: Dictionary) -> Dictionary: ## Its actors play their parts; [code]made[/code] has what the star did.
	var film: int = int(made.film)
	var actor: int = _shoot(film).trainer_class(state.gender == 1, true)
	return {"kind": "screen", "screen": "film", "made": made, "may_skip": film >= Gen5Studio.FILMS or bool(made.seen),
		"enemy": studio().cast(field.data, film, true),
		"trainer_a": {"class": actor, "class_name": host.word(&"trainer_classes", actor), "name": studio().actor_name(film, true)}}


func cmd_studio_open_record_monitor(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	field.ask({"kind": "screen", "screen": "studio_records", "best": studio().record.best}, func(_answer: Variant) -> void:
		for best: Dictionary in studio().record.best.values():
			best["new"] = false)
	return hold(func() -> bool: return not field.asking)


func do_studio_set_message_word(values: PackedInt32Array) -> void:
	host.names[values[0]] = studio().title(values[1])


func get_studio_get_movie_flag(values: PackedInt32Array) -> bool:
	return studio().has(values[0] as Gen5Studio.List, values[1])


func do_studio_set_movie_flag(values: PackedInt32Array) -> void:
	studio().put(values[0] as Gen5Studio.List, values[1])


func get_studio_count_movie_flags(values: PackedInt32Array) -> int:
	return studio().count(values[0] as Gen5Studio.List)


func _shown() -> Array:
	return studio().record.shown


func get_studio_count_downloaded_movies(_values: PackedInt32Array) -> int:
	return _shown().size() - _shown().count(null)


func get_studio_check_downloaded_movie(values: PackedInt32Array) -> bool:
	return _shown()[values[0]] != null


func get_studio_get_downloaded_movie_result(values: PackedInt32Array) -> int:
	return int(_shown()[values[0]].ending)


func get_studio_get_downloaded_movie_studio_cast(values: PackedInt32Array) -> int:
	return int(_shown()[values[0]].own_cast)


func get_studio_get_new_unlock_kind(values: PackedInt32Array) -> Array: ## The second tells whether there is news at all.
	var kind: int = studio().announce(values[0])
	return [maxi(kind, 0), int(kind >= 0)]


func get_studio_test_and_set_level_bit(_values: PackedInt32Array) -> bool:
	return studio().greet()


func get_pokestar_get_level(_values: PackedInt32Array) -> int:
	return studio().level()


func get_studio_get_slot_flag(values: PackedInt32Array) -> bool:
	return bool(_shown()[values[0]].seen)


func do_studio_set_slot_flag(values: PackedInt32Array) -> void:
	_shown()[values[0]]["seen"] = true


func get_studio_get_movie_actor_obj_codes(values: PackedInt32Array) -> Array: ## How the actor and the director look on the set.
	var shoot: Gen5Shoot = _shoot(values[0])
	return [studio().actor_look(shoot.trainer_class(state.gender == 1, false)), studio().director_look(shoot.director())]


func get_studio_get_movie_director(values: PackedInt32Array) -> int:
	return _shoot(values[0]).director()


func get_studio_has_all_hit_endings(_values: PackedInt32Array) -> bool:
	return studio().count(Gen5Studio.List.HIT) == Gen5Studio.FILMS


func get_studio_get_fan_gift(values: PackedInt32Array) -> Array:
	var gift: Vector2i = studio().gift(values[0], values[1])
	return [gift.x, gift.y]
