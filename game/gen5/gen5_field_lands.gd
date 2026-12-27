class_name Gen5FieldLands
extends RefCounted
## Which zone, which matrix and which chunks of it the version, the season and the story make of a zone's header.

const SWAPS: int = 4

var _files: Gen4Files
var _state: Gen4State
var _white: bool
var _zones: Dictionary[int, int] = {}
var _shown := Vector2i(-1, -1)
var _matrix: Gen5Matrix


func _init(files: Gen4Files, state: Gen4State, game: StringName) -> void:
	_files = files
	_state = state
	_white = game in [RomRegistry.WHITE, RomRegistry.WHITE2]
	if _white:
		var pairs: PackedByteArray = Gen5Tables.of(files, &"zone_swaps")
		for at: int in range(0, pairs.size() - SWAPS + 1, SWAPS):
			_zones[pairs.decode_u16(at)] = pairs.decode_u16(at + 2)


func zone_of(zone: int) -> int: ## White has a few zones of its own.
	return _zones.get(zone, zone)


func matrix(number: int, season: int) -> Gen5Matrix:
	if _shown != Vector2i(number, season):
		_matrix = Gen5Matrix.of(_files, number, season, _white, _state)
		_shown = Vector2i(number, season)
	return _matrix


func forget() -> void: ## Something has been marked: it is read anew.
	_shown = Vector2i(-1, -1)


func set_replaced(event: int, on: bool) -> void:
	Gen5Matrix.mark(_state, event, on)
	forget()


func is_replaced(event: int) -> bool:
	return Gen5Matrix.is_marked(_state, event)
