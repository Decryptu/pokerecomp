class_name Gen4HeartGoldWordsGroups
extends Gen4WordsGroups
## HeartGold's kinds of words and letters, which the pen chooses from too.

const KINDS := Rect2i(12, 56, 72, 16) ## The first one,
const KINDS_APART := Vector2i(80, 24) ## and how far the others are.
const LETTERS := Rect2i(44, 72, 16, 16)


func _place() -> void:
	low = 16
	high = 16
	shown = Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	letters_from = Vector2i(24, 8)
	kinds_at = Vector2i(48, 64)
	letters_at = Vector2i(26, 72)
	cancel_at = Vector2i(224, 176)
	cancels = []
	plane = 0


func under(pen: Vector2i) -> int: ## The kind or the letter there, or [constant CANCEL] for none.
	for index: int in _words.groups.size() if mode == Mode.KINDS else _words.letters.size():
		var area: Rect2i = LETTERS
		if mode == Mode.KINDS:
			area = KINDS
			area.position += Vector2i(index % KINDS_ACROSS, index / KINDS_ACROSS) * KINDS_APART
		else:
			area.position += _cell(index) * LETTER_APART
		if area.has_point(pen):
			return index
	return CANCEL
