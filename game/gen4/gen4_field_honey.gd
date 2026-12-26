class_name Gen4FieldHoney
extends RefCounted
## The honey trees (`honey_tree.c`): each of the 21 a record `{minutes, group, slot, shakes}`, the minutes running
## down from a day since the honey was spread. Somebody comes in the first six hours after the sixth.

enum State { BARE, SPREAD, VISITED } ## `TREE_STATUS_*`

const SCRIPT: int = 2008
const DAY: int = 1440
const VISIT: int = 1080 ## What is left of the day when somebody has come.
const NOBODY: int = 0
const COMMON: int = 1
const UNCOMMON: int = 2
const RARE: int = 3
const SLOTS: Array[int] = [5, 10, 20, 40, 60, 100] ## What a draw stays below, for each species of a list from the last.
const SHAKES: Dictionary[int, Array] = { ## What a draw stays below for two, one and no shakes; three beyond.
	NOBODY: [1, 19, 99], COMMON: [19, 79, 99], UNCOMMON: [75, 95, 96], RARE: [5, 6, 7],
}
const LISTS: Dictionary[int, int] = {COMMON: 2, UNCOMMON: 3, RARE: 4} ## Members of the archive.
const PEARL_LISTS: int = 3 ## So many behind Diamond's.
const HABIT: int = 90

var _field: Gen4Field
var _maps: PackedInt32Array


func _init(field: Gen4Field) -> void:
	_field = field
	if field.is_heartgold():
		return
	_maps = field.files.member(&"table/honey_trees").to_int32_array()
	if not field.memory.has("honey"):
		var trees: Array = []
		for tree: int in _maps.size():
			trees.append({"minutes": 0, "group": NOBODY, "slot": 0, "shakes": 0})
		field.memory["honey"] = {"trees": trees, "last": -1}
	field.clock.minutes_pass.append(_elapse)


func _elapse(minutes: int, _hour: int) -> void:
	for tree: Dictionary in _field.memory.honey.trees:
		tree.minutes = maxi(int(tree.minutes) - minutes, 0)


func tree(map: int = _field.map) -> Dictionary: ## The one of a map.
	var index: int = _maps.find(map)
	return _field.memory.honey.trees[index] if index >= 0 else {}


func state(map: int = _field.map) -> int: ## `HoneyTree_GetTreeSlatherStatus`
	var here: Dictionary = tree(map)
	if here.is_empty() or int(here.minutes) == 0:
		return State.BARE
	return State.VISITED if int(here.minutes) <= VISIT else State.SPREAD


func shakes(map: int = _field.map) -> int:
	return int(tree(map).get("shakes", 0)) if state(map) == State.VISITED else 0


func munchlax_trees() -> Array[int]: ## `HoneyTree_GetMunchlaxTrees`: four by the Trainer ID, no two the same.
	var out: Array[int] = []
	for index: int in 4:
		var one: int = (_field.state.trainer_id >> 24 - index * 8 & 0xFF) % _maps.size()
		while one in out:
			one = (one + 1) % _maps.size()
		out.append(one)
	return out


func spread() -> void: ## `HoneyTree_SlatherTree`
	var index: int = _maps.find(_field.map)
	if index < 0:
		return
	var here: Dictionary = tree()
	var trees: Dictionary = _field.memory.honey
	here.minutes = DAY
	var same: bool = int(trees.last) == index and _field.below(100) < HABIT
	if not same:
		here.group = _group(index in munchlax_trees())
		trees.last = index
	if not same and int(here.group) == NOBODY:
		here.minutes = 0
		here.slot = 0
	else:
		var draw: int = _field.below(100)
		here.slot = SLOTS.size() - 1 - SLOTS.find_custom(func(limit: int) -> bool: return draw < limit)
	here.shakes = _shakes(int(here.group))


func _group(munchlax: bool) -> int:
	var draw: int = _field.below(100)
	if munchlax and draw < 1:
		return RARE
	if draw < 10:
		return NOBODY
	return (COMMON if draw < 30 else UNCOMMON) if munchlax else (UNCOMMON if draw < 30 else COMMON)


func _shakes(group: int) -> int:
	var draw: int = _field.below(100)
	var out: int = SHAKES[group].find_custom(func(limit: int) -> bool: return draw < limit)
	return 3 if out < 0 else 2 - out


func empty() -> void: ## Somebody was met there.
	tree().merge({"minutes": 0, "group": NOBODY}, true)


func species() -> int:
	var here: Dictionary = tree()
	var member: int = LISTS.get(int(here.group), LISTS[COMMON]) + (PEARL_LISTS if _field.data.id == RomRegistry.PEARL else 0)
	var list: PackedByteArray = _field.files.member(&"encdata_ex", member)
	return list.decode_u32(int(here.slot) * 4)


func ahead() -> bool: ## Whether the player looks up at a tree.
	if _maps.is_empty() or _field.player.body.facing != Gen4Object.Way.NORTH or _maps.find(_field.map) < 0:
		return false
	return _field.features.tree_ahead()
