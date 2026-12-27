class_name Gen5FieldPuzzleChasm
extends Gen5FieldPuzzle
## The deepest cave of the Giant Chasm in Black 2 and White 2, where Kyurem takes a dragon into itself: the lights and
## the ice of it with their sounds, and the dragon that hangs in the air beside N.

const ARCHIVE: StringName = &"gimmick_giant_chasm_6"
const MIDDLE := Vector3(256, 0, 256)
const BEFORE := Vector3(248, 0, 312)
const PLACES: Array[Vector3] = [MIDDLE, MIDDLE, BEFORE, BEFORE]
const ICE: int = 2 ## A thing: it comes, and the next one goes.
const SOUNDS: Array[Dictionary] = [ ## By frame, of the two lights and of the ice.
	{0: &"SEQ_SE_SW_GIANTHOLE_01", 120: &"SEQ_SE_SW_GIANTHOLE_02", 290: &"SEQ_SE_SW_GIANTHOLE_03", 370: &"SEQ_SE_SW_GIANTHOLE_04",
		480: &"SEQ_SE_SW_GIANTHOLE_05", 498: &"SEQ_SE_SW_GIANTHOLE_06"},
	{5: &"SEQ_SE_SW_GIANTHOLE_09"},
	{10: &"SEQ_SE_FLD_167", 13: &"SEQ_SE_FLD_168", 35: &"SEQ_SE_FLD_167", 38: &"SEQ_SE_FLD_168", 60: &"SEQ_SE_FLD_167", 63: &"SEQ_SE_FLD_168",
		85: &"SEQ_SE_FLD_167", 88: &"SEQ_SE_FLD_168"},
]
const SWING: float = 3.0 ## Units, either way from
const HANGS: float = 13.5
const SWINGS: int = 35 ## frames.

var _sounds: Dictionary = {}
var _frame: int = 0


func enter() -> void:
	lay(ARCHIVE)
	for index: int in things.size():
		place(index, PLACES[index], false)


func step() -> void:
	super()
	if _sounds.has(_frame):
		field.sound(_sounds[_frame])
	_frame += 1


func _start(index: int) -> void:
	only(index, range(things[index].motions.size()))
	_sounds = SOUNDS[mini(index, ICE)]
	_frame = 0


func plugin14_show_gc6_model(values: PackedInt32Array) -> void: ## One of the lights, as it was left.
	for index: int in ICE:
		things[index].shown = index == mini(values[0], 1)


func plugin14_play_gc6_model(values: PackedInt32Array) -> void:
	_start(mini(values[0], 1))


func plugin14_play_gc6_model23(values: PackedInt32Array) -> void:
	_start(ICE if values[0] == 1 else ICE + 1)


func plugin14_hide_gc6_model3(_values: PackedInt32Array) -> void:
	things[ICE + 1].shown = false


func plugin14_start_actor_hover(values: PackedInt32Array) -> void:
	_hover(values[0])


func _hover(id: int) -> void: ## For as long as it is there.
	var frame: int = 0
	var who: Gen4Object = field.crowd.find(id)
	while who != null and field.crowd.find(id) == who:
		frame += 1
		who.nudge.y = int((HANGS + SWING * sin(TAU * frame / SWINGS)) * Gen4Object.UNIT)
		await field.passed


func plugin14_shift_actor(values: PackedInt32Array) -> void: ## So many units beside where it stands.
	var who: Gen5Actor = field.crowd.find(values[0]) as Gen5Actor
	if who != null:
		who.position += Vector3i(_signed(values[1]), 0, _signed(values[2])) * Gen4Object.UNIT


static func _signed(value: int) -> int:
	return value - 0x10000 if value >= 0x8000 else value


func plugin14_reset_lcd_to_black(_values: PackedInt32Array) -> void: ## The land alone: what is said is read on it.
	field.fades.hold(-Gen5FieldFade.FULL, true)
