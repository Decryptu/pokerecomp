class_name Gen5FieldBattles
extends RefCounted
## What the field does around a battle (`event_battle.c`). The page gets a row `battle` with a `setup` and answers what came of it:
## `{result, money, seen, caught}`; the party's own records are changed by then.

enum Result { DEFEAT, VICTORY, DRAW, FLED, FOE_FLED, CAUGHT, STOPPED, NONE }
enum Kind { WILD, TRAINER, DEMO }
enum Told { CAUGHT, NOT_BEATEN, BEATEN } ## What a script hears of a battle in the wild.

const ALWAYS_BACK: int = 1 ## Of a trainer's battle: the story goes on after a defeat.
const STRONGER: int = 4
const DISGUISED: int = 0x400 ## Of a battle in the wild: they lay about like an item.
const SHOWN: Array[Array] = [[506, 5, [33, 43, 316]], [509, 2, [10, 45]]] ## The two of the capture demonstration, their levels and moves.
const SHOWN_PLACE: int = 5
const STADIUMS: Array[int] = [82, 83, 84, 87, 88] ## In Nimbasa City.
const TALES: Array[Told] = [Told.NOT_BEATEN, Told.BEATEN, Told.NOT_BEATEN, Told.NOT_BEATEN, Told.NOT_BEATEN, Told.CAUGHT, Told.CAUGHT, Told.NOT_BEATEN]

var results: Dictionary = {} ## Of the last battle.
var _field: Gen5Field
var _busy: bool = false


func _init(field: Gen5Field) -> void:
	_field = field


func busy() -> bool:
	return _busy


func won() -> bool: ## Anything but having to be carried away.
	return _result() not in [Result.DEFEAT, Result.DRAW]


func wild_result() -> Told:
	return TALES[_result()]


func _result() -> Result:
	return int(results.get("result", Result.VICTORY)) as Result


## [param how] is `{one, two, flags}` and `ally` or `traded`: trainers' numbers, 0 for none, and the place of the Pokémon one of them was given.
func trainers(how: Dictionary) -> void:
	var foes: Array = [how.one]
	if how.two != 0:
		foes.append(how.two)
	fight({
		"kind": Kind.TRAINER, "foes": foes, "ally": how.get("ally", 0),
		"stronger": _field.funfest.stronger() if how.flags & STRONGER != 0 else 0, "keeps_on": how.flags & ALWAYS_BACK != 0,
		"traded": (_field.state.extra.get("given_away", {}) as Dictionary).get(str(how.traded), {}) if how.has("traded") else {},
		"level_difference": Gen5Keys.level_difference(_field.state, _field.header), "mod_tag": how.get("mod_tag", &""),
	})


func wild(how: Dictionary) -> void: ## `{species, level, form, flags}`: the one a script brings.
	var maker := Gen5Wild.new(_field, PackedByteArray(), Gen5Wild.Kind.GRASS, true)
	var mon: Dictionary = maker.create(how.species, how.level, how.form, _wanted(how.flags, _field.family == Gen5Layout.SECOND))
	fight({"kind": Kind.WILD, "wild": [mon], "flags": how.flags, "scripted": true})


static func _wanted(flags: int, can_shine: bool) -> Dictionary: ## `EventWildBattleCall_CreateStatic`; in Black and White no flag makes one shiny.
	var out: Dictionary = {"no_item": flags & 4 != 0, "hidden_ability": flags & 8 != 0}
	if flags & 2 != 0 and can_shine:
		out["shiny"] = Gen5Mon.Shiny.ALWAYS
	elif flags & 0x12 == 0x10:
		out["shiny"] = Gen5Mon.Shiny.NEVER
	if flags & 0x60 != 0:
		out["gender"] = Gen4Mon.GENDER_MALE if flags & 0x20 != 0 else Gen4Mon.GENDER_FEMALE
	return out


func show_catching(foe: Vector2i = Vector2i.ZERO) -> void: ## [param foe] is another species and its level.
	var both: Array = []
	for row: Array in [SHOWN[0], SHOWN[1] if foe.x == 0 else [foe.x, foe.y, []]]:
		var mon: Dictionary = Gen5Mon.create(_field.data, row[0], row[1], _field.state.random)
		if not (row[2] as Array).is_empty():
			mon.merge({"moves": [], "pp": [], "pp_ups": []}, true)
		for move: int in row[2]:
			Gen5Mon.add_move(_field.data, mon, move)
		both.append(mon)
	fight({"kind": Kind.DEMO, "party": [both[0]], "wild": [both[1]], "terrain": SHOWN_PLACE})


func fight(setup: Dictionary) -> void:
	_busy = true
	_field.crowd.set_paused(true)
	setup.merge({"party": _field.state.party, "zone": _field.zone, "season": _field.season(), "day_part": _field.day_part(), "weather": _field.weather})
	_field.ask({"kind": "battle", "setup": setup, "leaves": true}, func(answer: Variant) -> void:
		take_in(answer if answer is Dictionary else {})
		_count(setup)
		if setup.kind == Kind.WILD:
			_field.roamers.after_battle(setup, _result())
		_field.funfest.after_battle(setup, results)
		_busy = false)


func take_in(answer: Dictionary) -> void: ## What the battle changed besides the party itself, once: before anyone evolves, where a page shows that.
	if is_same(answer, results):
		return
	results = answer
	var state: Gen4State = _field.state
	state.money = clampi(state.money + int(results.get("money", 0)), 0, Gen5State.MOST_MONEY)
	for mon: Dictionary in results.get("met", []):
		_field.dex.meet(mon)
	var caught: Dictionary = results.get("caught", {})
	if not caught.is_empty():
		_field.dex.take(caught)
		state.keep(caught)
	if _field.pair.together() and won():
		_field.heal_party()


func _count(setup: Dictionary) -> void: ## `records` has what the battle itself counted: how often, by the record.
	var kind: Kind = setup.kind
	if kind == Kind.DEMO:
		return
	var ids: Array[Gen5Counts.Id] = [Gen5Counts.Id.BATTLES]
	if setup.has("dream_ball"):
		ids.clear()
	elif kind == Kind.WILD:
		ids.append(Gen5Counts.Id.WILD)
		if setup.get("phenomenon", false) and not setup.get("fishing", false):
			ids.append(Gen5Counts.Id.PHENOMENA)
		if _result() == Result.FOE_FLED:
			ids.append(Gen5Counts.Id.FLED_FROM)
	elif not setup.has("style"):
		ids.append_array([Gen5Counts.Id.TRAINERS, Gen5Counts.Id.TRAINERS_TODAY])
		if _field.zone in STADIUMS:
			ids.append(Gen5Counts.Id.STADIUMS)
	if not (results.get("caught", {}) as Dictionary).is_empty():
		ids.append_array([Gen5Counts.Id.CAUGHT, Gen5Counts.Id.CAUGHT_TODAY])
	for id: Gen5Counts.Id in ids:
		Gen5Counts.tally(_field, id)
	for id: Variant in results.get("records", {}):
		Gen5Counts.add(_field.family, _field.state, int(id), int(results.records[id]))


func come_back() -> void:
	_field.crowd.set_paused(false)
	_field.fade(false)
