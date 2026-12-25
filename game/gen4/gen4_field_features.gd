class_name Gen4FieldFeatures
extends RefCounted
## What single maps have of their own (`persisted_map_features.c`, `dynamic_map_features.c`, `map_header.c`).

const NO_SCRIPT: int = 0xFFFF
const DISTORTION: Array[int] = [573, 583] ## The Distortion World's maps.
const HONEY_TREE: int = 26 ## Its model.
## Where a Pokémon may evolve that does nowhere else, by map (`MapHeader_GetMapEvolutionMethod`).
const ICE_ROCK: Array[int] = [385]
const MOSS_ROCK: Array[int] = [203]
const MAGNETIC: Array[int] = [207, 208, 209, 210, 211, 212, 213, 214, 215, 216, 217, 218, 219, 220, 221, 510, 511, 584, 585]
const CHAMBERS: Dictionary[int, StringName] = {312: &"escape_rope", 314: &"flash", 316: &"water_stone"} ## What opens a wall of the Ruins of Alph.
const CHAMBER_WALL := Vector2i(6, 3) ## Where one stands to look at it.

var record: Dictionary:
	get:
		return _field.memory.get_or_add("features", {})
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func evolution_place() -> int: ## One of [enum Gen4Mon.Evolve], or 0.
	if _field.is_heartgold():
		return Gen4Mon.Evolve.NONE
	if _field.map in ICE_ROCK:
		return Gen4Mon.Evolve.ICE_ROCK
	if _field.map in MOSS_ROCK:
		return Gen4Mon.Evolve.MOSS_ROCK
	return Gen4Mon.Evolve.MAGNETIC_FIELD if _field.map in MAGNETIC else Gen4Mon.Evolve.NONE


func distorted() -> bool:
	return _field.family == &"platinum" and _field.map >= DISTORTION[0] and _field.map <= DISTORTION[1]


func waiting_chamber() -> StringName: ## `alph_checks.c`: which of [constant CHAMBERS] may be used here, or none.
	var body: Gen4Object = _field.player.body
	var there: bool = Vector2i(body.tile.x, body.tile.z) == CHAMBER_WALL and body.facing == Gen4Object.Way.NORTH
	return CHAMBERS.get(_field.map, &"") if _field.is_heartgold() and there else &""


func begin(what: StringName, how: int = 0) -> void: ## A map with moving parts is entered: they are where they begin.
	record["what"] = String(what)
	record["how"] = how


func press(_which: int = 0) -> void:
	await _field.ticked


func ride_tram(_to: int, _way: int) -> void:
	await _field.ticked


func tram_is_at(_stop: int) -> bool:
	return true


func unused() -> bool: ## The lift was not ridden since the map was entered.
	return true


func catching_show(_begins: bool) -> void:
	pass


func show_points(_kind: int) -> int:
	return 0


func enter() -> void:
	pass


func lay() -> void:
	pass


func populate() -> void:
	pass


func step() -> void:
	pass


func on_step() -> bool:
	return false


func on_push(_way: int) -> bool:
	return false


func look() -> int:
	return Gen4FieldHoney.SCRIPT if _field.honey.ahead() else NO_SCRIPT


func tree_ahead() -> bool:
	var tile: Vector3i = _field.player.body.tile
	return not _field.ground.prop(PackedInt32Array([HONEY_TREE]), Rect2i(tile.x, tile.z - 1, 1, 1)).is_empty()
