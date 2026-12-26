class_name Gen4PoketchDayCareChecker
extends Gen4PoketchApp
## `daycare_checker`: who is at the day care, with their levels, and whether there is an egg. It is read again
## when the screen is touched.

const PLACES: Array[Vector2i] = [Vector2i(56, 128), Vector2i(168, 128)]
const EGG := Vector2i(112, 136)
const LEVELS: Array[Vector2i] = [Vector2i(48, 40), Vector2i(152, 40)]
const GENDERS: Array[Vector2i] = [Vector2i(96, 40), Vector2i(200, 40)]
const GENDER: int = 10 ## The sequence of a male; then a female and none.
const LEFT: int = 6 ## Moving, as the icon is drawn.
const RIGHT: int = 7
const STILL: int = 4
const FIRST_ROW: int = 1
const EGG_SPECIES: int = 1 ## An egg looks the same whoever is in it, bar Manaphy.
const COARSE: int = 10
const EVERY: int = 4 ## Steps for each size of the mosaic.
const RELOAD: StringName = &"SEQ_SE_DP_DENSI12"

var _mosaic: Gen4PoketchMosaic
var _since: int = 0


func open() -> void:
	paper(81, 80)
	colour_icons(FIRST_ROW)
	_mosaic = Gen4PoketchMosaic.new()
	surface.add_child(_mosaic)
	_read()


func close() -> void:
	_mosaic.queue_free()


func _read() -> void: ## `LoadDaycareSummary`
	clear_sprites()
	var care: Gen4FieldDaycare = watch.field().daycare
	var signs: Gen4Cells = cells(84, 82, 83)
	for slot: int in care.record.mons.size():
		var mon: Dictionary = care.guests()[slot]
		var way: int = LEFT if slot == 1 or bool(Gen4Mon.record(watch.data, int(mon.species), int(mon.form)).no_flip) else RIGHT
		icon(int(mon.species), int(mon.form), false, way, PLACES[slot], 0, FIRST_ROW)
		write(add_row(signs, 3, LEVELS[slot]), mini(care.level_of(slot), 100)) # Its zeros show, although `SetLevelSprites` hides them: `DrawSprites` shows them again.
		add(signs, GENDER + Gen4Mon.gender(watch.data, mon), GENDERS[slot])
	if care.has_egg():
		icon(EGG_SPECIES, 0, true, STILL, EGG, 0, FIRST_ROW)


func step() -> void:
	if _mosaic.grain > 0:
		_since += 1
		if _since == 1 and _mosaic.grain == COARSE:
			_read()
		elif _since > EVERY:
			_since = 1
			_mosaic.grain -= 1
	elif tapped() != Gen4Pad.NO_TOUCH:
		_mosaic.grain = COARSE
		_since = 0
		sound(RELOAD)
