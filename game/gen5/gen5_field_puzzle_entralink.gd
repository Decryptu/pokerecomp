class_name Gen5FieldPuzzleEntralink
extends Gen5FieldPuzzleForest
## The Entralink outside its forest: how far its two levels are lit up, and in the sequels the machinery of the Funfest Missions
## (`gimmick_funfest_levels.c`).

enum Show { IDLE = 10, BESIDE, START, LEAVE } ## Of the sequels.

const MODELS: StringName = &"item_collector_model"
const LIT: Dictionary[StringName, Dictionary] = { ## The first model by each level, white and black; so many levels light one more, up to the last.
	Gen5Layout.FIRST: {"from": [10, 0], "each": 3, "last": 9, "at": Vector3(504, 32, 440)},
	Gen5Layout.SECOND: {"from": [5, 0], "each": 6, "last": 4, "at": Vector3(504, 32, 504)},
}
const SHOW_AT := Vector3(512, 0, 512)
const COLUMN: float = 504.0 ## Whoever walks there
const BESIDE := Vector2(552, 568) ## between these two sets it off, once
const AWAY: float = 584.0 ## until they were here.
const SOUND_BESIDE: StringName = &"SEQ_SE_SW_FES_14"
const SOUND_START: StringName = &"SEQ_SE_SW_FES_15"
const SOUND_LEAVE: StringName = &"SEQ_SE_SW_FES_16"

var _beside: bool = false


func enter() -> void:
	super()
	lay(MODELS)
	for thing: Gen5Thing in things:
		thing.shown = false
	var row: Dictionary = LIT[field.family]
	var levels: Array = field.funfest.record().levels
	for side: int in 2:
		place(row.from[side] + mini(int(levels[side]) / int(row.each), row.last), row.at)
	if field.family == Gen5Layout.SECOND:
		_beside = _stands_beside()
		_show(Show.IDLE, true)


func step() -> void:
	super()
	if field.family == Gen5Layout.FIRST:
		return
	if not _beside and _stands_beside():
		_beside = true
		_show(Show.BESIDE)
		field.sound(SOUND_BESIDE)
	elif _beside and where(body()).x == COLUMN and where(body()).z == AWAY:
		_beside = false


func _stands_beside() -> bool:
	var at: Vector3 = where(body())
	return at.x == COLUMN and at.z >= BESIDE.x and at.z <= BESIDE.y


func start_mission() -> void:
	_show(Show.START)
	things[Show.START].play(2, true)
	field.sound(SOUND_START)


func leave_mission() -> void:
	_show(Show.LEAVE)
	field.sound(SOUND_LEAVE)


func _show(which: Show, loops: bool = false) -> void:
	place(which, SHOW_AT).play_all(loops)
