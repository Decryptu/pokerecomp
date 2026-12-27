class_name Gen5Hall
extends Gen4FrontierHall
## What Unova's battle facilities share (`fld_btl_inst_tool.c`): their trainers, the Pokémon they bring and the row of a
## battle against them. A foe is `{number, class, name, sets, trainer_id, personalities, spares, party}`: all but the
## party is enough for [method again] to make the same one.

const THINKS: int = 0x87 ## What such a trainer looks at before a move.
const STRANGER: int = 10 ## The look of a class that has none of its own.
const SPARES: Array[int] = [213, 157, 234, 217] ## Bright Powder, Lum Berry, Leftovers and Quick Claw.
const IV_STEPS: Array[int] = [50, 70, 90, 110, 160, 180, 200]

var trainers_from: StringName = &"subway_trainers"


func _init(data: GameData, state: Gen4State, record: String) -> void:
	super(data, state, record)
	family = Gen5Layout.family(data.id)
	sets_from = &"subway_mons"


static func ivs_of(number: int) -> int:
	var steps: int = IV_STEPS.bsearch(number, false)
	return 31 if steps == IV_STEPS.size() else 3 + steps * 3


func who(number: int) -> Dictionary:
	return {"number": number, "class": _sheet(number).decode_u16(0), "name": _texts(&"facility_trainers")[number]}


func line(number: int, which: int = 0) -> String:
	return _texts(&"facility_messages")[number * 3 + which]


func foe(number: int, size: int, beside: Array = [], level: int = LEVEL) -> Dictionary: ## One who shares no species, nor item if it can be, with [param beside].
	var out: Dictionary = who(number).merged(_draw_sets(_sheet(number), size, beside))
	out["trainer_id"] = _draw_trainer_id()
	return again(out, level)


func again(met: Dictionary, level: int = LEVEL) -> Dictionary: ## The same trainer with the same Pokémon.
	var party: Array = []
	var known: Array = met.get("personalities", [])
	var ivs: int = int(met.get("ivs", ivs_of(int(met["number"]))))
	for index: int in met["sets"].size():
		var row: PackedByteArray = _files.member(sets_from, int(met["sets"][index]))
		var item: int = SPARES[index % SPARES.size()] if met["spares"] else row.decode_u16(12)
		party.append(_mon(row, int(met["trainer_id"]), int(known[index]) if index < known.size() else 0, ivs, item, level))
	var personalities: Array = party.map(func(mon: Dictionary) -> int: return mon["personality"])
	return met.merged({"party": party, "personalities": personalities}, true)


## The request for [method Gen5FieldBattles.fight]: [param own] fights as it is, whatever happens to it there.
func battle(own: Array, against: Array, style: int, beside: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"kind": Gen5FieldBattles.Kind.TRAINER, "foes": [], "style": style, "player": own, "enemy": against[0]["party"], "trainer_a": _named(against[0], THINKS),
		"type": Gen5BattleIds.FACILITY, "no_experience": true, "no_bag": true, "no_money": true, "no_blackout": true}
	if against.size() > 1:
		out.merge({"enemy_b": against[1]["party"], "trainer_b": _named(against[1], THINKS)})
	if not beside.is_empty():
		out["partner"] = {"party": beside["party"], "trainer": _named(beside, THINKS)}
	return out


func ready(team: Array, rules: int) -> Array: ## Copies at the level a regulation makes them fight at.
	var sheet := Gen5Regulation.new(_files, rules)
	return team.map(func(mon: Dictionary) -> Dictionary: return sheet.levelled(_data, mon))


func looks_of(trainer_class: int, otherwise: int = STRANGER) -> int:
	return super(trainer_class, otherwise)


func pay(points: int) -> int:
	_state.extra["battle_points"] = clampi(int(_state.extra.get("battle_points", 0)) + points, 0, MOST_POINTS)
	return points


func _sheet(number: int) -> PackedByteArray:
	return _files.member(trainers_from, number + 1)


func _texts(name: StringName) -> PackedStringArray:
	return Gen5Records.texts(_data.id, _files, name)


func _class_name(number: int) -> String:
	return _texts(&"trainer_classes")[number]


func _created(row: PackedByteArray, level: int, options: Dictionary) -> Dictionary: ## Its personality's lowest bit chooses its ability.
	var species: int = row.decode_u16(0)
	if int(options["personality"]) == 0:
		options["personality"] = Gen5Mon.make_personality(_data, species, int(options["form"]), int(options["ot_id"]), _state.random, {"shiny": Gen5Mon.Shiny.NEVER})
	options["nature"] = row[11]
	var out: Dictionary = Gen5Mon.create(_data, species, level, _state.random, options)
	var both: Array = Gen5Mon.record(_data, species).get("abilities", [0, 0])
	out["ability_num"] = int(out["personality"]) & 1 if int(both[1]) != 0 else 0
	out["ability"] = int(both[out["ability_num"]])
	return out


func _seated(met: Dictionary, ai: int, won: String, lost: String) -> Dictionary: ## The battle's names of the same.
	var out: Dictionary = super(met, ai, won, lost)
	out.erase("won")
	out.erase("lost")
	return out.merged({"words_won": won, "words_lost": lost})
