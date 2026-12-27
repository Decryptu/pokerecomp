class_name Gen4FieldFeatures
extends RefCounted
## What single maps have of their own (`persisted_map_features.c`, `dynamic_map_features.c`, `map_header.c`).

const NO_SCRIPT: int = 0xFFFF
const TRAM_THERE: int = 5 ## `GREAT_MARSH_TRAM_AT_LOCATION`
const TRAM_AWAY: int = 6
const DISTORTION: Array[int] = [573, 583] ## The Distortion World's maps.
const HONEY_TREE: int = 26 ## Its model.
## Where a Pokémon may evolve that does nowhere else, by map (`MapHeader_GetMapEvolutionMethod`).
const ICE_ROCK: Array[int] = [385]
const MOSS_ROCK: Array[int] = [203]
const MAGNETIC: Array[int] = [207, 208, 209, 210, 211, 212, 213, 214, 215, 216, 217, 218, 219, 220, 221, 510, 511, 584, 585]
const CHAMBERS: Dictionary[int, StringName] = {312: &"escape_rope", 314: &"flash", 316: &"water_stone"} ## What opens a wall of the Ruins of Alph.
const CHAMBER_WALL := Vector2i(6, 3) ## Where one stands to look at it.

var record: Dictionary: ## `PersistedMapFeatures`: `what` moves on this map, and what it `kept`.
	get:
		return _field.memory.get_or_add("features", {})
var puzzle: Gen4FieldPuzzle ## Null on most maps.
var entrance := Vector2i.ZERO ## The square the map is being entered on.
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
	return is_distorted(_field.family, _field.map)


static func is_distorted(family: StringName, map: int) -> bool:
	return family == &"platinum" and map >= DISTORTION[0] and map <= DISTORTION[1]


func waiting_chamber() -> StringName: ## `alph_checks.c`: which of [constant CHAMBERS] may be used here, or none.
	var body: Gen4Object = _field.player.body
	var there: bool = Vector2i(body.tile.x, body.tile.z) == CHAMBER_WALL and body.facing == Gen4Object.Way.NORTH
	return CHAMBERS.get(_field.map, &"") if _field.is_heartgold() and there else &""


func begin(what: StringName, how: int = 0) -> void: ## A map with moving parts is entered: they are where they begin.
	if what == &"tram" and puzzle != null and record.get("what", "") == "tram":
		return
	_forget()
	record["what"] = String(what)
	record["kept"] = {}
	_make()
	if puzzle != null:
		puzzle.begin(how)


func put_back(moved: Dictionary) -> void: ## What a cartridge's save had of the same mechanism, over the beginning that the map gave it.
	if moved.has("what") and moved["what"] == record.get("what", ""):
		(record["kept"] as Dictionary).merge(moved["kept"], true)


func is_in(what: StringName) -> bool: ## `PersistedMapFeatures_IsCurrentDynamicMap`
	return record.get("what", "") == what


func _make() -> void:
	if record.has("what"):
		puzzle = Gen4FieldPuzzle.make(StringName(record["what"]), _field, record["kept"])


func _forget() -> void:
	if puzzle != null:
		puzzle.leave()
	puzzle = null
	_field.ground.puzzle = null


func close() -> void:
	_forget()


func press(which: int = 0) -> void:
	if puzzle != null:
		await puzzle.work(which)


func tell(what: StringName, value: int = 0) -> void:
	if puzzle != null:
		puzzle.told(what, value)


func come_back() -> void:
	if puzzle != null:
		puzzle.come_back()


func unused() -> int: ## The lift was not ridden since the map was entered.
	return int(is_in(&"lift") and record["kept"].get("unused", false))


func ride_tram(to: int, way: int) -> void: ## `way`: whether it comes empty or with the player.
	if puzzle != null:
		await puzzle.call(&"ride", to, way)


func tram_is_at(stop: int) -> int:
	return TRAM_THERE if is_in(&"tram") and int(record["kept"].get("at", -1)) == stop else TRAM_AWAY


func enter() -> void: ## `PersistedMapFeatures_Init`: a warp leaves the last map's behind.
	_forget()
	record.clear()
	if _of_map() != &"":
		begin(_of_map())


func _of_map() -> StringName: ## What a map has without a word from its init script.
	if _field.map == Gen4FieldPuzzleUnion.MAPS[_field.family]:
		return &"union"
	if _field.club.get("map", -1) == _field.map:
		return &"club"
	if _field.is_heartgold():
		return &"safari" if _field.map == Gen4FieldSafari.MAP else &""
	return &"underground" if _field.map == Gen4Underground.MAP else &""


func wake() -> void: ## A game that was saved goes on.
	_forget()
	if record.is_empty() and _of_map() != &"":
		begin(_of_map())
	else:
		_make()


func populate() -> void: ## `DynamicMapFeatures_Init`: the land and the people are there.
	_field.ground.puzzle = puzzle
	if puzzle != null:
		puzzle.enter()
		_field.settle(_field.player.body)


func step() -> void:
	if puzzle != null:
		puzzle.step()


func on_idle() -> bool:
	return puzzle != null and puzzle.on_idle()


func talks(who: Gen4Object) -> bool:
	return puzzle != null and puzzle.talks(who)


func on_step() -> bool:
	return puzzle != null and puzzle.on_step()


func on_way(way: int) -> bool:
	return puzzle != null and puzzle.on_way(way)


func on_push(way: int) -> bool:
	return puzzle != null and puzzle.on_push(way)


func way_through(door: Vector2i, way: int) -> int: ## How the player stands behind it.
	return puzzle.way_through(door, way) if puzzle != null else way


func fought(trainer: Gen4Object) -> bool:
	return puzzle != null and puzzle.fought(trainer)


func look() -> int:
	if _field.honey.ahead():
		return Gen4FieldHoney.SCRIPT
	return puzzle.look() if puzzle != null else NO_SCRIPT


func tree_ahead() -> bool:
	var tile: Vector3i = _field.player.body.tile
	return not _field.ground.prop(PackedInt32Array([HONEY_TREE]), Rect2i(tile.x, tile.z - 1, 1, 1)).is_empty()
