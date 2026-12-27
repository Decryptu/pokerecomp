class_name Gen5ScriptFunfest
extends Gen5ScriptCommands
## The commands of the sequels' Funfest Missions, whose rules are in [Gen5Funfest], and of the Entralink they start from.

const RUNS: int = 2
const CHOICES: int = 5
const DEAREST: int = 59800

var _asked: Array[int] = [] ## The species of a quiz,
var _choices: Array[int] = [] ## and those to choose from.


func _missions() -> Gen5Funfest:
	return field.funfest


func cmd_call_monolith(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	var missions: Gen5Funfest = _missions()
	var levels: Array = missions.record().levels
	field.ask({"kind": "screen", "screen": "monolith", "missions": missions.offered(), "levels": levels}, func(answer: Variant) -> void:
		if answer is Dictionary and missions.offers(int(answer.mission)):
			missions.prepare(int(answer.mission), clampi(int(answer.level), 0, Gen5Funfest.SECRET_LEVEL)))
	return hold(func() -> bool: return not field.asking)


func get_is_funfest_mission_available(_values: PackedInt32Array) -> int:
	return RUNS if _missions().running() else 0


func cmd_funfest_mission_start(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(_missions().start)
	return true


func cmd_call_entralink_warp_out(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(Gen5Entralink.leave.bind(field))
	return true


func do_funfest_bgm_return(_values: PackedInt32Array) -> void: ## Some places do not go together with a mission, which ends there.
	_missions().stop()


func do_word_funfest_mission(values: PackedInt32Array) -> void:
	host.names[values[0]] = _missions().title(_missions().mission(values[1], values[2]))


func do_funfest_mission_broadcast(values: PackedInt32Array) -> void:
	_missions().tell(values[0], values[1])


func do_funfest_actor_delete(_values: PackedInt32Array) -> void:
	_missions().places.send_away(host.target)


func cmd_funfest_display_salesman_message(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var message: int = values[0] + _missions().places.other_words() * values[1]
	return (host.helper(Gen5ScriptTalk) as Gen5ScriptTalk).balloon(context, context.bank, message, host.target.id, values[2], 0)


func get_funfest_get_generic_info(values: PackedInt32Array) -> int:
	return host.target.data[values[0]]


func get_funfest_get_item_exchange_info(values: PackedInt32Array) -> Variant:
	return _missions().places.exchange(host.target, values[0], values[1]) if _missions().places.is_about(Gen5FunfestPlaces.Task.EXCHANGE) else null


func get_funfest_get_item_sale_info(_values: PackedInt32Array) -> Array: ## The men in black make up a price each time.
	var price: int = host.target.data[2]
	if _missions().places.other_words() != 0:
		price = mini(price / 10 * (field.below(42) + 8), DEAREST)
	return [host.target.data[0], price]


func get_funfest_get_mon_quiz_info(_values: PackedInt32Array) -> Array: ## How many are named, which is asked for, and where it is on the list.
	var amount: int = clampi(_missions().on.get("score", 0), 3, 10)
	var known: PackedByteArray = _missions().places.species()
	var drawn: Array[int] = []
	while drawn.size() < maxi(amount, CHOICES):
		var which: int = field.below(known.size() / 2)
		if which not in drawn:
			drawn.append(which)
	_asked.assign(drawn.map(func(which: int) -> int: return known.decode_u16(which * 2)))
	var answer: int = field.below(amount)
	_choices = _asked.duplicate()
	for index: int in _choices.size():
		var other: int = field.below(_choices.size())
		var kept: int = _choices[index]
		_choices[index] = _choices[other]
		_choices[other] = kept
	_choices.resize(CHOICES)
	if _asked[answer] not in _choices:
		_choices[field.below(CHOICES)] = _asked[answer]
	return [amount, answer, _choices.find(_asked[answer])]


func get_funfest_get_mon_quiz_species(values: PackedInt32Array) -> int:
	return _asked[values[0]]


func get_funfest_get_mon_quiz_bogus_species(values: PackedInt32Array) -> int:
	return _choices[values[0]]
