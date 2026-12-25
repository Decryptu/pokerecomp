class_name Gen4FieldBerries
extends RefCounted
## Sinnoh's berry patches (`berry_patches.c`, `berry_patch_manager.c`): 118 of them, each `{berry, stage, stage_left,
## dry_left, turns, yield, moisture, rating, mulch, grows}`, a berry being its number from 1. And Johto's apricorn trees.

enum Stage { NONE, PLANTED, SPROUTED, GROWING, BLOOMING, FRUIT }
enum Mulch { NONE, GROWTH, DAMP, STABLE, GOOEY }

const TREE: int = 0x106 ## `SPRITE_BONGURI`, bare; one with fruit looks like one of the seven next.
const PATCH: int = 100 ## `OBJ_EVENT_GFX_BERRY_PATCH`; the object's first number says which one.
const FIRST_BERRY: int = 149
const FIRST_MULCH: int = 95
const STAGES: int = 4 ## That a ripe berry stays.
const TURNS: int = 10
const MOIST: int = 100
const BEST: int = 5
const VIEW := Rect2i(-9, -9, 19, 16)
const POUR: int = 90 ## Frames without a button until the watering ends.

var _field: Gen4Field
var _patches: Array


func _init(field: Gen4Field) -> void:
	_field = field
	if field.is_heartgold():
		return
	if not field.memory.has("patches"):
		field.memory["patches"] = _first_patches()
	_patches = field.memory.patches
	field.clock.minutes_pass.append(_elapse)


func _first_patches() -> Array:
	var rows: PackedByteArray = _field.files.member(&"table/berry_patches")
	var out: Array = []
	for at: int in range(0, rows.size() - 3, 4):
		var patch: Dictionary = _bare()
		patch.berry = rows.decode_u16(at) - FIRST_BERRY + 1
		patch.merge({"stage": Stage.FRUIT, "yield": rows.decode_u16(at + 2), "moisture": MOIST, "rating": 3, "stage_left": _duration(patch) * STAGES}, true)
		out.append(patch)
	return out


static func _bare() -> Dictionary:
	return {"berry": 0, "stage": Stage.NONE, "stage_left": 0, "dry_left": 0, "turns": 0, "yield": 0, "moisture": 0, "rating": 0, "mulch": Mulch.NONE, "grows": false}


func apricorn(tree: Gen4Object) -> int: ## `sub_02055708`: the colour that still hangs on a tree of Johto's today, -1 for none.
	if tree == null or tree.gfx != TREE or picked().any(func(number: Variant) -> bool: return int(number) == tree.data[0]):
		return -1
	return _field.files.member(&"table/tree_apricorns")[tree.data[0]] - 1


func picked() -> Array: ## The numbers of today's bare trees.
	return _field.state.extra.get_or_add("picked_trees", [])


func patch(who: Gen4Object) -> Dictionary: ## The record of the patch somebody stands for.
	return _patches[who.data[0]] if who != null and who.gfx == PATCH and who.data[0] < _patches.size() else {}


func at(who: Gen4Object) -> Array: ## `BerryPatches_GetPatchFlags`, as [method Gen4ItemUse.refusal] wants them.
	var found: Dictionary = patch(who)
	if found.is_empty():
		return []
	if int(found.stage) != Stage.NONE:
		return [&"berry"]
	return [&"empty", &"mulch"] if int(found.mulch) == Mulch.NONE else [&"empty"]


static func item_of(found: Dictionary) -> int:
	return int(found.berry) + FIRST_BERRY - 1 if int(found.berry) != 0 else 0


static func mulch_of(found: Dictionary) -> int:
	return int(found.mulch) + FIRST_MULCH - 1 if int(found.mulch) != Mulch.NONE else 0


static func moisture(found: Dictionary) -> int: ## `SOIL_*`: very dry, dry, moist.
	return 0 if int(found.moisture) == 0 else (1 if int(found.moisture) <= 50 else 2)


func plant(found: Dictionary, item: int) -> void:
	found.berry = item - FIRST_BERRY + 1
	found.merge({"stage": Stage.PLANTED, "dry_left": 0, "turns": 0, "yield": 0, "moisture": MOIST, "rating": BEST, "grows": true, "stage_left": _duration(found)}, true)


func harvest(found: Dictionary) -> void:
	Gen4Bag.add(_field.data, _field.state, item_of(found), int(found.yield))
	found.merge(_bare(), true)


func look_around() -> void: ## `BerryPatches_UpdateGrowthStates`: a patch grows once it was seen.
	var here: Vector3i = _field.player.body.tile
	for who: Gen4Object in _field.crowd.list:
		if who.gfx == PATCH and VIEW.has_point(Vector2i(who.tile.x - here.x, who.tile.z - here.z)):
			var found: Dictionary = patch(who)
			if not found.is_empty():
				found.grows = true


func _record(found: Dictionary) -> PackedByteArray: ## Of the archive: yield, hours a stage and thirst at 3 to 5.
	return _field.files.member(&"nuts_data", int(found.berry) - 1)


func _duration(found: Dictionary) -> int: ## Minutes in a stage.
	var out: int = _record(found)[4] * 60
	if int(found.mulch) == Mulch.GROWTH:
		return out * 3 / 4
	return out + out / 2 if int(found.mulch) == Mulch.DAMP else out


func _thirst(found: Dictionary) -> int:
	var out: int = _record(found)[5]
	if int(found.mulch) == Mulch.DAMP:
		return out / 2
	return out + out / 2 if int(found.mulch) == Mulch.GROWTH else out


static func _ripe_stages(found: Dictionary) -> int:
	return STAGES + STAGES / 2 if int(found.mulch) == Mulch.STABLE else STAGES


static func _most_turns(found: Dictionary) -> int:
	return TURNS + TURNS / 2 if int(found.mulch) == Mulch.GOOEY else TURNS


func _elapse(minutes: int, _hour: int) -> void: ## `BerryPatches_ElapseMinutes`
	for found: Dictionary in _patches:
		if int(found.berry) == 0 or int(found.stage) == Stage.NONE or not found.grows:
			continue
		if minutes >= _duration(found) * (1 + (3 + _ripe_stages(found)) * _most_turns(found)):
			found.merge(_bare(), true)
			continue
		var left: int = minutes
		while int(found.stage) != Stage.NONE and left != 0:
			var part: int = int(found.stage_left)
			if part > left:
				_dry(found, left)
				found.stage_left = part - left
				break
			_dry(found, part)
			left -= part
			_advance(found)


func _advance(found: Dictionary) -> void:
	match int(found.stage):
		Stage.BLOOMING:
			found.yield = maxi(_record(found)[3] * int(found.rating), 2)
			found.stage = Stage.FRUIT
		Stage.FRUIT:
			found.merge({"yield": 0, "stage": Stage.SPROUTED, "rating": BEST, "turns": int(found.turns) + 1}, true)
			if int(found.turns) == _most_turns(found):
				found.merge(_bare(), true)
				return
		_:
			found.stage = int(found.stage) + 1
	found.stage_left = _duration(found) * (_ripe_stages(found) if int(found.stage) == Stage.FRUIT else 1)


func _dry(found: Dictionary, minutes: int) -> void: ## `DrainPatchMoisture`
	if int(found.stage) == Stage.FRUIT:
		return
	var past: int = minutes + int(found.dry_left)
	var hours: int = past / 60
	var rate: int = _thirst(found)
	found.dry_left = past % 60
	if hours == 0:
		return
	if int(found.moisture) >= rate * hours:
		found.moisture = int(found.moisture) - rate * hours
		return
	if int(found.moisture) > 0:
		hours -= (int(found.moisture) + rate - 1) / rate
		found.moisture = 0
	found.rating = maxi(int(found.rating) - hours, 0)


func water() -> void: ## `BerryPatches_StartWatering`: along a row of patches, while left or right is held.
	var player: Gen4FieldPlayer = _field.player
	var body: Gen4Object = player.body
	var way: int = body.facing
	player.put_on(Gen4FieldPlayer.Dress.WATER)
	var idle: int = 0
	while idle <= POUR:
		var wet: Gen4Object = _field.crowd.at(body.ahead(way), body)
		var found: Dictionary = patch(wet)
		if found.is_empty():
			break
		found.moisture = MOIST
		var aside: int = _aside()
		if aside == Gen4Object.NO_WAY:
			idle += 1
			await _field.ticked
			continue
		if aside < Gen4Object.Way.WEST or patch(_field.crowd.at(body.ahead(aside) + body.ahead(way) - body.tile, body)).is_empty() or player.collision(aside) != 0:
			break
		idle = 0
		body.way_locked = true
		body.order(Gen4ObjectAction.WALK_SLOW + aside)
		await _field.ticked
		while not body.finished():
			await _field.ticked
		body.release()
		body.way_locked = false
	body.face(way)


func _aside() -> int: ## The way held, unless it is the one faced.
	var way: int = _field.player.way_from(_field.pad)
	return Gen4Object.NO_WAY if way == _field.player.body.facing else way


func stop_watering() -> void:
	_field.player.dress()
