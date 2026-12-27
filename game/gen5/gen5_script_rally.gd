class_name Gen5ScriptRally
extends Gen5ScriptCommands
## The commands of the Pokémon Centers of Black 2 and White 2: Mr. Medal and his Medal Rally, see [Gen5MedalRally].

enum Do { CHECK = 1000, HAND_OVER, HINT_ALL, RAISE_RANK }

const MR_MEDAL: int = 10638 ## His script.
const MOST_RANK: int = 4


func do_rally_medal(values: PackedInt32Array) -> void:
	var rally := Gen5MedalRally.new(field)
	var date: Array = [today().year, today().month, today().day]
	match values[0]:
		Do.CHECK:
			rally.check()
		Do.HAND_OVER:
			Gen5Medals.set_status(state, rally.first_earned(), Gen5Medals.Status.OBTAINED, date)
		Do.HINT_ALL:
			rally.hint_all(date)
		Do.RAISE_RANK:
			state.extra["medal_rank"] = mini(Gen5Medals.rank(state) + 1, MOST_RANK)


func get_rally_find_earned_medal(_values: PackedInt32Array) -> Array:
	var medal: int = Gen5MedalRally.new(field).first_earned()
	return [int(medal >= 0), maxi(medal, 0)]


func get_medal_get_spin_trade_actor(_values: PackedInt32Array) -> Array: ## Whether Mr. Medal is there, and who he is if he is not.
	if field.crowd.list.any(func(who: Gen5Actor) -> bool: return who.script_id == MR_MEDAL):
		return [1, null]
	for row: Dictionary in field.events.people:
		if int(row.script) == MR_MEDAL:
			return [0, int(row.id)]
	return [0, 0xFFFF]
