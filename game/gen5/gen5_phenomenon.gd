class_name Gen5Phenomenon
extends RefCounted
## Rustling grass, dust, ripples and shadows on a bridge (`effect_phenomenon.c`): one spot at a time.

enum Kind { GRASS, GRASS_B, GRASS_C, VERY_TALL, DUST, WATER, OPEN_WATER, SHADOW, NONE }

const KINDS: Dictionary[int, Kind] = {
	0x04: Kind.GRASS, 0x05: Kind.GRASS_B, 0x21: Kind.GRASS_C, 0x08: Kind.VERY_TALL, 0x0A: Kind.DUST, 0x3D: Kind.WATER, 0x3F: Kind.OPEN_WATER, 0x43: Kind.OPEN_WATER,
}
const PACES: Array[Vector2i] = [Vector2i(20, 10), Vector2i(20, 10), Vector2i(5, 15)] ## Steps, then a chance in a hundred for each.
const AROUND: int = 2 ## The pace that looks on all sides.
const REACH: int = 5
const BLOCK: int = 32
const ITEM_SCRIPT: int = 0x2795
const WING_CHANCE: int = 800
const FIND_CHANCE: int = 600
const HEALTH_WING: int = 565
const PRETTY_WING: int = 571
const FIRE_GEM: int = 548
const EVERSTONE: int = 229
const STONES: Array[int] = [80, 81, 82, 83, 84, 85, 107, 108, 109, 110]
const RED_SHARD: int = 72
const SHARD_ZONES: Array[Vector2i] = [Vector2i(503, 505), Vector2i(531, 542)] ## Of the sequels: the Relic Passage and Reversal Mountain.

var item: int = 0
var spot: Dictionary = {} ## `{kind, zone, at, height}`, saved with the field.
var _field: Gen5Field
var _steps: int = 0


func _init(field: Gen5Field) -> void:
	_field = field


func restore(saved: Dictionary) -> void: ## A spot lasts through a save made in its zone.
	spot = {}
	if int(saved.get("zone", -1)) == _field.zone:
		spot = {"kind": int(saved.kind), "zone": _field.zone, "at": Gen5FieldChanges.spot(saved.at), "height": int(saved.height)}
		_show(true)


func to_dict() -> Dictionary:
	return {} if spot.is_empty() else {"kind": spot.kind, "zone": spot.zone, "at": [spot.at.x, spot.at.y, spot.at.z], "height": spot.height}


func is_at(square: Vector3i) -> bool:
	return not spot.is_empty() and spot.at == square


func _show(on: bool) -> void:
	_field.put({"kind": "phenomenon", "on": on, "of": spot.get("kind", Kind.NONE), "at": spot.get("at", Vector3i.ZERO), "height": spot.get("height", 0)})


func cancel() -> void:
	if not spot.is_empty():
		spot = {}
		_show(false)


func leave() -> void: ## The zone.
	cancel()
	_steps = 0


func step() -> bool: ## The player came to another square: whether a battle or a script begins.
	if is_at(_field.player.body.grid()):
		return _taken()
	if not spot.is_empty() and _occupied(spot.at, _field.player.body):
		cancel()
	_look_for_one()
	return false


func _taken() -> bool: ## `CreateRandomPhenomenonEvent`
	var roll: int = _field.below(1000)
	if spot.kind == Kind.SHADOW and roll >= 1000 - WING_CHANCE:
		item = HEALTH_WING + _field.below(6) if _field.below(1000) < 900 else PRETTY_WING
		_field.funfest.tell(Gen5Funfest.Event.WING, item)
	elif spot.kind == Kind.DUST and roll >= 1000 - FIND_CHANCE:
		item = _from_dust()
		_field.funfest.tell(Gen5Funfest.Event.DUST, item)
	else:
		var begins: bool = _field.encounters.meet(Gen5FieldEncounters.How.PHENOMENON)
		cancel()
		return begins
	cancel()
	_field.run_script(ITEM_SCRIPT)
	return true


func _from_dust() -> int:
	var roll: int = _field.below(1000)
	for zones: Vector2i in SHARD_ZONES if _field.family == Gen5Layout.SECOND else []:
		if _field.zone >= zones.x and _field.zone <= zones.y:
			return RED_SHARD + roll / 250
	if roll < 100:
		return STONES[_field.below(STONES.size())]
	return FIRE_GEM + _field.below(17) if roll < 950 else EVERSTONE


func _look_for_one() -> void: ## `UpdatePhenomenon`
	var anywhere: bool = _field.family == Gen5Layout.FIRST and not _field.encounters.table.is_empty()
	var land: bool = anywhere or _field.encounters.rate_of(Gen5Wild.Kind.SHAKING) > 0
	var water: bool = anywhere or _field.encounters.rate_of(Gen5Wild.Kind.SURF_RARE) > 0 or _field.encounters.rate_of(Gen5Wild.Kind.FISHING_RARE) > 0
	if not spot.is_empty() or not (land or water) or _field.player.body.rail or _field.state.badge_count() == 0:
		return
	var pace: int = _field.encounters.pace()
	_steps += 1
	if _steps < _field.powers.phenomenon_steps(PACES[pace].x):
		return
	if _field.below(100) >= _field.powers.phenomenon_chance(PACES[pace].y):
		_steps = 0
		return
	var found: Array[Dictionary] = _places(_area(pace), land, water)
	if found.is_empty():
		return
	var chosen: Dictionary = found[_field.below(found.size())]
	var on := Vector3i(Gen4FieldGround.centre(chosen.at.x), chosen.height, Gen4FieldGround.centre(chosen.at.z))
	if _field.funfest.places.lies_at(on) or _occupied(chosen.at, null):
		return
	_steps = 0
	spot = chosen
	_show(true)


func _area(pace: int) -> Rect2i:
	var here := Vector2i(_field.player.body.tile.x, _field.player.body.tile.z)
	var from := here - Vector2i(REACH, REACH)
	var to := here + Vector2i(REACH, REACH)
	if pace != AROUND:
		match _field.below(4):
			0:
				from.x = here.x
			1:
				to.x = here.x
			2:
				to.y = here.y
			3:
				from.y = here.y
	return Rect2i(from, to - from + Vector2i.ONE).intersection(Rect2i(here / BLOCK * BLOCK, Vector2i(BLOCK, BLOCK)))


func _places(area: Rect2i, land: bool, water: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var y: int = _field.player.body.position.y
	for z: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var felt: Vector2i = _field.ground.feel(Vector3i(Gen4FieldGround.centre(x), y, Gen4FieldGround.centre(z)))
			var kind: Kind = kind_of(felt.y)
			if kind != Kind.NONE and (water if kind in [Kind.WATER, Kind.OPEN_WATER] else land):
				out.append({"kind": kind, "zone": _field.zone, "at": Vector3i(x, felt.x / Gen4FieldGround.TILE, z), "height": felt.x})
	return out


static func kind_of(square: int) -> Kind: ## `MapTile_GetEncounterEffectKind`
	if Gen5FieldTiles.kind(square) == Gen5FieldTiles.BRIDGE:
		return Kind.SHADOW
	return KINDS.get(Gen5FieldTiles.kind(square), Kind.NONE) if Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WILD) else Kind.NONE


func _occupied(at: Vector3i, but: Gen5Actor) -> bool:
	for who: Gen5Actor in _field.crowd.list:
		if who != but and who.grid().y == at.y and who.covers(Vector3i(who.tile.x, 0, who.tile.z), Vector3i(at.x, 0, at.z)):
			return true
	return false
