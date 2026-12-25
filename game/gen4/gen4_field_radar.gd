class_name Gen4FieldRadar
extends RefCounted
## The Poké Radar (`pokeradar.c`): four patches that shake around the player, and the chain of the same species.

enum Result { DONE, EMPTY, NOTHING } ## Why no patch shakes: the battery, or no grass near.
enum Shake { SOFT, HARD, SHINY }

const RINGS: Array[int] = [32, 24, 16, 8] ## Squares of each ring, from the outside.
const SPAN: int = 9
const AFTER_WIN: Array[int] = [88, 68, 48, 28]
const AFTER_CATCH: Array[int] = [98, 78, 58, 38]
const FULL: int = 50
const BEST: int = 3
const VIEW := Rect2i(-8, -7, 17, 14)

var species: int = 0 ## Of the chain.
var level: int = 0
var count: int = 0
var patches: Array[Dictionary] = [] ## `{x, z, shake, goes_on}`
var entered: Dictionary = {} ## The patch stepped into last.
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func active() -> bool:
	return not patches.is_empty()


func missing() -> int: ## Steps until it can be used again.
	return FULL - int(_field.memory.get("radar_charge", 0))


func use() -> int: ## `RadarSpawnPatchesTask`
	await _field.ticked
	if missing() > 0:
		return Result.EMPTY
	_field.memory["radar_charge"] = 0
	if not _spread(AFTER_WIN):
		clear()
		return Result.NOTHING
	_field.music.radar = true
	_field.turn_music(1)
	await _shake()
	return Result.DONE


func _spread(odds: Array[int]) -> bool: ## `SetupGrassPatches`
	var body: Gen4Object = _field.player.body
	patches.clear()
	for ring: int in RINGS.size():
		var offset: Vector2i = _place(ring)
		var x: int = body.tile.x - 4 + offset.x
		var z: int = body.tile.z - 4 + offset.y
		if _field.ground.behaviour(x, z) != Gen4FieldTiles.TALL_GRASS or _field.ground.matrix.header(x >> 5, z >> 5, _field.map) != _field.map:
			continue
		var there: int = _field.ground.height(body.position.y, Gen4FieldGround.centre(x), Gen4FieldGround.centre(z))
		if there != body.position.y:
			continue
		patches.append(_patch(x, z, odds[ring]))
	return not patches.is_empty()


func _place(ring: int) -> Vector2i:
	var draw: int = _field.below(RINGS[ring])
	var side: int = SPAN - ring * 2
	if draw < side:
		return Vector2i(ring + draw, ring)
	if draw < side * 2:
		return Vector2i(ring + draw - side, ring + side - 1)
	var left: int = draw - side * 2
	return Vector2i(ring if left % 2 == 0 else ring + side - 1, ring + left / 2 + 1)


func _patch(x: int, z: int, odds: int) -> Dictionary:
	var goes_on: bool = _field.below(100) < odds
	var shake: int = _field.below(2)
	if goes_on and count > 0:
		shake = int(_field.memory.get("radar_shake", 0))
		if _field.below(maxi(8200 - count * 200, 200)) == 0:
			shake = Shake.SHINY
	return {"x": x, "z": z, "shake": shake, "goes_on": goes_on}


func _shake() -> void:
	for patch: Dictionary in patches:
		_field.put({"kind": "field_effect", "effect": "radar_patch", "object": null, "x": patch.x, "z": patch.z, "shake": patch.shake})
	await _field.wait(FULL)


func enter(x: int, z: int) -> bool: ## Whether that square shook; out of sight of them all the chain is lost.
	entered = {}
	if patches.is_empty():
		return false
	for patch: Dictionary in patches:
		if patch.x == x and patch.z == z:
			entered = patch
			return true
	if not patches.any(func(patch: Dictionary) -> bool: return VIEW.has_point(Vector2i(patch.x - x, patch.z - z))):
		clear()
		_field.turn_music(1)
	return false


func meet(wild: Gen4FieldWild) -> Dictionary: ## `CreateWildMon_FromRadar...`: who jumps out of [member entered].
	if entered.goes_on and count > 0:
		count += 1
		var options: Dictionary = {}
		if entered.shake == Shake.SHINY:
			options["personality"] = Gen4Mon.shiny_personality(_field.state.trainer_id, _field.state.random)
		return wild.create(species, level, options)
	var rows: Array[Vector2i] = wild.land_rows()
	if entered.shake == Shake.HARD:
		rows = wild.radar_rows(rows)
	var row: Vector2i = rows[wild.slot_of(Gen4FieldWild.GRASS_ODDS)]
	if count > 0 and row.x != species:
		clear()
		return wild.create(row.x, row.y)
	species = row.x
	level = row.y
	count += 1
	_field.memory["radar_shake"] = entered.shake
	return wild.create(species, level)


func after(caught: bool, won: bool) -> void: ## New patches around the player, unless the chain broke.
	if entered.is_empty() or not (caught or won) or not _spread(AFTER_CATCH if caught else AFTER_WIN):
		clear()
		_field.turn_music(1)
		return
	_field.music.radar = true
	await _shake()


func clear() -> void: ## `RadarChain_Clear`, keeping the three longest.
	if count > 0:
		var best: Array = _field.memory.get_or_add("chains", [])
		best.append([species, count])
		best.sort_custom(func(one: Array, other: Array) -> bool: return int(one[1]) > int(other[1]))
		best.resize(mini(best.size(), BEST))
	patches.clear()
	entered = {}
	count = 0
	species = 0
	_field.music.radar = false
