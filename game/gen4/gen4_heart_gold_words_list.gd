class_name Gen4HeartGoldWordsList
extends Gen4WordsList
## HeartGold's words of a kind, with a CANCEL under them, for the pen and the pad.

const CANCEL_CURSOR: int = 16
const CANCEL_AT := Vector2i(224, 176)
const WORDS := Rect2i(32, 48, 72, 16) ## The first one,
const WORDS_APART := Vector2i(104, 24) ## and how far the others are.

var on_cancel: bool = false


func _place() -> void:
	arrows = [Vector2i(240, 80), Vector2i(240, 128)]
	arrow_sequences = [24, 26]
	plane = 0


func open(chosen_from: PackedInt32Array) -> void:
	on_cancel = false
	super(chosen_from)


func _down() -> Step:
	if on_cancel:
		return Step.STUCK
	var out: Step = super()
	if out == Step.STUCK:
		on_cancel = true
		return Step.MOVED
	return out


func _up() -> Step:
	if on_cancel:
		on_cancel = false
		return Step.MOVED
	return super()


func point() -> void:
	super()
	if on_cancel:
		_cursor.position = CANCEL_AT
		_cursor.play(CANCEL_CURSOR, true)


func choose(pen: Vector2i) -> bool: ## Whether a word is there, which the cursor then is on.
	for cell: int in mini(SHOWN * ACROSS, words.size() - top * ACROSS):
		var spot := Vector2i(cell % ACROSS, cell / ACROSS)
		if Rect2i(WORDS.position + spot * WORDS_APART, WORDS.size).has_point(pen):
			_spot = spot
			return true
	return false
