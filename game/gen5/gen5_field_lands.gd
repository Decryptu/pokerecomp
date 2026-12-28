class_name Gen5FieldLands
extends RefCounted
## Which zone, which matrix and which chunks of it the version, the season and the story make of a zone's header.

const SWAPS: int = 4
const FROZEN: int = 0 ## The event that covers Opelucid City with ice.
const FROZEN_AREAS: Dictionary[int, Vector2i] = {50: Vector2i(266, 270), 54: Vector2i(266, 266)} ## In Black 2 and White 2.
const SHADOWLESS: Dictionary[StringName, Array] = {&"black": [63, 150, 151], &"black2": [585, 150, 151, 241, 242, 243, 244]}
const DESERT_RESORT := Vector2i(157, 250) ## White 2 gives it another area.

var _files: Gen4Files
var _state: Gen4State
var _white: bool
var _second: bool
var _zones: Dictionary[int, int] = {}
var _shown := Vector2i(-1, -1)
var _matrix: Gen5Matrix


func _init(files: Gen4Files, state: Gen4State, game: StringName) -> void:
	_files = files
	_state = state
	_white = game in [RomRegistry.WHITE, RomRegistry.WHITE2]
	_second = Gen5Layout.family(game) == Gen5Layout.SECOND
	if _white:
		var pairs: PackedByteArray = Gen5Tables.of(files, &"zone_swaps")
		for at: int in range(0, pairs.size() - SWAPS + 1, SWAPS):
			_zones[pairs.decode_u16(at)] = pairs.decode_u16(at + 2)


func zone_of(zone: int) -> int: ## White has a few zones of its own.
	return _zones.get(zone, zone)


func area_of(zone: int, area: int) -> int: ## `ZoneData_GetAreaID`
	if not _second:
		return area
	if _white and zone == DESERT_RESORT.x:
		return DESERT_RESORT.y
	return FROZEN_AREAS[area][int(_white)] if FROZEN_AREAS.has(area) and is_replaced(FROZEN) else area


func matrix(number: int, season: int) -> Gen5Matrix:
	if _shown != Vector2i(number, season):
		_matrix = Gen5Matrix.of(_files, number, season, _white, _state)
		_shown = Vector2i(number, season)
	return _matrix


func forget() -> void:
	_shown = Vector2i(-1, -1)


func set_replaced(event: int, on: bool) -> void:
	Gen5Matrix.mark(_state, event, on)
	forget()


func is_replaced(event: int) -> bool:
	return Gen5Matrix.is_marked(_state, event)
