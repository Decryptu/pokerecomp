class_name Gen4FieldBerries
extends Gen4BerryGrowth
## Sinnoh's berry patches (`berry_patches.c`, `berry_patch_manager.c`): 118 of them, each a record of
## [Gen4BerryGrowth] with `grows`, whether it was seen. And Johto's apricorn trees.

const TREE: int = 0x106 ## `SPRITE_BONGURI`, bare; one with fruit looks like one of the seven next.
const PATCH: int = 100 ## `OBJ_EVENT_GFX_BERRY_PATCH`; the object's first number says which one.
const VIEW := Rect2i(-9, -9, 19, 16)
const POUR: int = 90 ## Frames without a button until the watering ends.

var _field: Gen4Field
var _patches: Array


func _init(field: Gen4Field) -> void:
	super(field.files)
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
		patch.merge({"stage": Stage.FRUIT, "yield": rows.decode_u16(at + 2), "moisture": MOIST, "rating": 3, "stage_left": duration(patch) * STAGES}, true)
		out.append(patch)
	return out


static func _bare() -> Dictionary:
	return bare().merged({"grows": false})


func clear(found: Dictionary) -> void:
	found.merge(_bare(), true)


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


func plant(found: Dictionary, item: int) -> void:
	super(found, item)
	found.grows = true


func harvest(found: Dictionary) -> void:
	Gen4TelevisionNews.harvested(_field.state, item_of(found), int(found.rating), int(found.yield))
	Gen4Bag.add(_field.data, _field.state, item_of(found), int(found.yield))
	clear(found)


func look_around() -> void: ## `BerryPatches_UpdateGrowthStates`: a patch grows once it was seen.
	var here: Vector3i = _field.player.body.tile
	for who: Gen4Object in _field.crowd.list:
		if who.gfx == PATCH and VIEW.has_point(Vector2i(who.tile.x - here.x, who.tile.z - here.z)):
			var found: Dictionary = patch(who)
			if not found.is_empty():
				found.grows = true


func _elapse(minutes: int, _hour: int) -> void: ## `BerryPatches_ElapseMinutes`
	for found: Dictionary in _patches:
		if found.grows:
			elapse(found, minutes)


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
