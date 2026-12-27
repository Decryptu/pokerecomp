class_name Gen5ScriptTrialHouse
extends Gen5ScriptHall
## The Battle Institute's commands (`scrcmd_trialhouse.c`). The tests that
## events let people download are not on a cartridge: [Gen5ScriptAlone] says that there is none.

var house: Gen5TrialHouse


func _init(on: Gen5ScriptHost) -> void:
	super(on)
	house = Gen5TrialHouse.new(on.field.data, on.field.state)


func do_trial_house_prepare_party(values: PackedInt32Array) -> void:
	house.begin(values[0] == 1)


func cmd_trial_house_call_team_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	pick(values[0], values[1] != 0)
	return hold(func() -> bool:
		if field.asking:
			return false
		house.own = team(values[1] != 0).slice(0, house.size())
		host.set_variable(values[2], int(not house.own.is_empty()))
		return true)


func get_trial_house_set_trainer(values: PackedInt32Array) -> int:
	return house.looks_of(int(house.call_in(values[0])["class"]))


func cmd_trial_house_message_display(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return says(house.line(int(house.trainer["number"]), values[0]), values[1], Gen5ScriptTalk.Place.AUTO)


func cmd_trial_house_start_battle(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	fight(house.setup())
	return hold(func() -> bool:
		if field.battles.busy():
			return false
		house.count(field.battles.results)
		return true)


func get_trial_house_compute_points_stars(_values: PackedInt32Array) -> Array:
	var judged: Dictionary = house.judge()
	return [judged["rank"], judged["points"]]


func get_trial_house_get_battle_test_rank(_values: PackedInt32Array) -> int:
	return house.best_rank()


func get_trial_house_get_record_mask(_values: PackedInt32Array) -> int: ## Bit 0: a test of the house's own was taken.
	return int(house.memory.has("last"))


func cmd_trial_house_call_results(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return (host.helper(Gen5ScriptScreens) as Gen5ScriptScreens).show("trial_house", {"jingle": values[1] != 0}.merged(house.memory.get("last", {})))
