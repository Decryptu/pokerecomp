class_name Gen4BattlePanelBalls
extends RefCounted

## The rows of small Poké Balls over the battle's action buttons: a ball each for the player's
## Pokémon, which wiggles when a level is near, and for those of a trainer's.

const ARCHIVE: StringName = &"batt_obj"
const OURS: int = 207 ## Cells, characters and animation.
const THEIRS: int = 204
const DIAMOND_SHIFT: int = -64
const SEQUENCES: Array[int] = [0, 1, 3, 2] ## By [enum Gen4PartyGauge.Ball].
const SLOTS: int = 6
const OURS_AT := Vector2i(12, 13)
const THEIRS_AT := Vector2i(246, 9)
const APART: Array[int] = [19, -12]
const ORDERS: Array[int] = [10, 11]
const NEAR: int = 87 ## Percent of the way to the next level (`SysTask_AnimatePartyBalls`).
const WAIT: int = 12
const WAIT_MORE: int = 8
const SWINGS: Array[int] = [1, 2, 1, 0, -1, -2, -1, 0, 1, 0, -1, 0]
const SWING_X: int = 0x180
const SWING_TURN: float = TAU / 32

var _balls: Array[Gen4Sprite] = [] ## Ours, then theirs.
var _near: Array[bool] = []
var _steps: Array[int] = [] ## Under 0 until it wiggles.


func _init(page: Gen4Page) -> void:
	var shift: int = DIAMOND_SHIFT if Gen4Layout.family(page.data.id) == &"diamond" else 0
	for side: int in 2:
		var first: int = [OURS, THEIRS][side] + shift
		var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, first + 1, first, first + 2)
		for slot: int in SLOTS:
			var ball: Gen4Sprite = page.bottom.sprite(cells, 0, [OURS_AT, THEIRS_AT][side] + Vector2i(APART[side] * slot, 0), 1, ORDERS[side])
			ball.row = side
			ball.visible = false
			_balls.append(ball)


## [param ours] and [param theirs] are [enum Gen4PartyGauge.Ball]s, none of theirs for a wild Pokémon, [param percents]
## how far ours are to their next level, [param places] how many of ours can be.
func show(ours: Array[int], theirs: Array[int], percents: Array[int], places: int = SLOTS) -> void:
	for slot: int in SLOTS:
		_balls[slot].play(SEQUENCES[ours[slot] if slot < ours.size() else Gen4PartyGauge.Ball.NONE])
		_balls[slot].visible = slot < places
		_balls[SLOTS + slot].play(SEQUENCES[theirs[slot] if slot < theirs.size() else Gen4PartyGauge.Ball.NONE])
		_balls[SLOTS + slot].visible = not theirs.is_empty()
	_near.assign(percents.map(func(percent: int) -> bool: return percent >= NEAR))
	_steps.assign(percents.map(func(_percent: int) -> int: return _pause()))


func hide() -> void:
	_near.clear()
	for ball: Gen4Sprite in _balls:
		ball.visible = false


static func _pause() -> int:
	return -WAIT - randi() % WAIT_MORE


func step() -> void:
	for slot: int in _near.size():
		if not _near[slot]:
			continue
		_steps[slot] += 1
		var swing: int = SWINGS[_steps[slot]] if _steps[slot] >= 0 else 0
		_balls[slot].position = OURS_AT + Vector2i(APART[0] * slot + swing * SWING_X / 0x100, 0)
		_balls[slot].rotation = swing * SWING_TURN
		if _steps[slot] == SWINGS.size() - 1:
			_steps[slot] = _pause()
