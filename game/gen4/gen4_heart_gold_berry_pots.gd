class_name Gen4HeartGoldBerryPots
extends Gen4BerryGrowth

## The four Berry Pots (`overlay_16_022014A0.c`): `state.extra.pots` is `{pots, since}`, the records of
## [Gen4BerryGrowth] and the second they last grew at. They only do while somebody looks at them.

const POTS: int = 4
const BERRIES: int = 64
const PLANTED: int = 5 ## `GAME_STAT_BERRIES_PLANTED`
const PICKED: int = 0 ## `SCORE_EVENT_BERRY_PICKED`

var list: Array
var _data: GameData
var _state: Gen4State
var _kept: Dictionary


func _init(data: GameData, state: Gen4State, now: int) -> void: ## [param now]: seconds since 1970.
	super(data.gen4_files())
	_data = data
	_state = state
	_kept = state.extra.get_or_add("pots", {"pots": [], "since": now})
	list = _kept["pots"]
	while list.size() < POTS:
		list.append(bare())


func catch_up(now: int) -> bool: ## `ov17_022037C8`: whether a minute has passed.
	var minutes: int = (now - int(_kept["since"])) / 60
	if now >= int(_kept["since"]) and minutes == 0:
		return false
	_kept["since"] = now
	for pot: Dictionary in list:
		elapse(pot, maxi(minutes, 0))
	return minutes > 0


func has_any(pocket: Gen4Bag.Pocket) -> bool: ## Of the mulches, or of the berries (`GetTotalMulchQuantity`).
	var first: int = FIRST_MULCH if pocket == Gen4Bag.Pocket.ITEMS else FIRST_BERRY
	var last: int = first + (Mulch.GOOEY if pocket == Gen4Bag.Pocket.ITEMS else BERRIES) - 1
	return Gen4Bag.contents(_state, pocket).any(func(row: Array) -> bool: return int(row[0]) >= first and int(row[0]) <= last)


func fertilize(pot: int, item: int) -> void:
	list[pot]["mulch"] = item - FIRST_MULCH + 1
	Gen4Bag.remove(_data, _state, item, 1)


func plant_in(pot: int, item: int) -> void:
	plant(list[pot], item)
	Gen4FieldRecords.add(_state, PLANTED)
	Gen4Bag.remove(_data, _state, item, 1)


func water(pot: int) -> void:
	list[pot]["moisture"] = MOIST


func fits(pot: int) -> bool: ## Whether the bag has room for what hangs there.
	return Gen4Bag.can_add(_data, _state, item_of(list[pot]), int(list[pot]["yield"]))


func pick(pot: int) -> void: ## `ov17_02202B98`
	Gen4Bag.add(_data, _state, item_of(list[pot]), int(list[pot]["yield"]))
	clear(list[pot])
	Gen4FieldRecords.score(_state, &"heartgold", PICKED)
