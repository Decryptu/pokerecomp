class_name Gen4BerryGrowth
extends RefCounted

## How a berry grows, in a patch of Sinnoh's (`berry_patches.c`) or in one of Johto's pots (`ov16_02201760`). A
## record is `{berry, stage, stage_left, dry_left, turns, yield, moisture, rating, mulch}`, the berry being its
## number from 1.

enum Stage { NONE, PLANTED, SPROUTED, GROWING, BLOOMING, FRUIT }
enum Mulch { NONE, GROWTH, DAMP, STABLE, GOOEY }

const FIRST_BERRY: int = 149
const FIRST_MULCH: int = 95
const STAGES: int = 4 ## That a ripe berry stays.
const TURNS: int = 10
const MOIST: int = 100
const BEST: int = 5

var _files: Gen4Files


func _init(files: Gen4Files) -> void:
	_files = files


static func bare() -> Dictionary:
	return {"berry": 0, "stage": Stage.NONE, "stage_left": 0, "dry_left": 0, "turns": 0, "yield": 0, "moisture": 0, "rating": 0, "mulch": Mulch.NONE}


static func item_of(found: Dictionary) -> int:
	return int(found.berry) + FIRST_BERRY - 1 if int(found.berry) != 0 else 0


static func mulch_of(found: Dictionary) -> int:
	return int(found.mulch) + FIRST_MULCH - 1 if int(found.mulch) != Mulch.NONE else 0


static func moisture(found: Dictionary) -> int: ## `SOIL_*`: very dry, dry, moist.
	return 0 if int(found.moisture) == 0 else (1 if int(found.moisture) <= 50 else 2)


func clear(found: Dictionary) -> void:
	found.merge(bare(), true)


func plant(found: Dictionary, item: int) -> void:
	found.berry = item - FIRST_BERRY + 1
	found.merge({"stage": Stage.PLANTED, "dry_left": 0, "turns": 0, "yield": 0, "moisture": MOIST, "rating": BEST, "stage_left": duration(found)}, true)


func _record(found: Dictionary) -> PackedByteArray: ## Of the archive: yield, hours a stage and thirst at 3 to 5.
	return _files.member(&"nuts_data", int(found.berry) - 1)


func duration(found: Dictionary) -> int: ## Minutes in a stage.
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


func elapse(found: Dictionary, minutes: int) -> void:
	if int(found.berry) == 0 or int(found.stage) == Stage.NONE:
		return
	if minutes >= duration(found) * (1 + (3 + _ripe_stages(found)) * _most_turns(found)):
		clear(found)
		return
	var left: int = minutes
	while int(found.stage) != Stage.NONE and left != 0:
		var part: int = int(found.stage_left)
		if part > left:
			_dry(found, left)
			found.stage_left = part - left
			return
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
				clear(found)
				return
		_:
			found.stage = int(found.stage) + 1
	found.stage_left = duration(found) * (_ripe_stages(found) if int(found.stage) == Stage.FRUIT else 1)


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
