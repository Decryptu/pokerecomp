class_name Gen4FieldPuzzleJohtoSinjoh
extends Gen4FieldPuzzleJohto
## The floor of the Mystri Stage (`gymmick/sinjoh.c`): the circles of Dialga, Palkia and Giratina, which light up when
## Cynthia asks about them.

const CIRCLES: Array[Array] = [[101, [102, 103], Vector3(200, 16, 248)], [104, [105, 106], Vector3(328, 16, 248)], [107, [108, 109], Vector3(264, 16, 136)]]
const ROUND: int = 30
const DULL := Vector2i(0, ROUND)
const CHOSEN := Vector2i(ROUND, ROUND * 2)
const NONE: int = 0
const CHOICE: String = "choice" ## From 1.

var _laid: int = 0


func enter() -> void:
	_laid = field.frame
	for index: int in CIRCLES.size():
		var circle: Array = CIRCLES[index]
		field.put({
			"kind": "model_add", "tag": PROP + index, "archive": Gen4FieldGoldShows.ARCHIVE, "model": circle[0], "animations": PackedInt32Array(circle[1]),
			"at": circle[2], "loops": 0, "span": _light(index),
		})


func _light(index: int) -> Vector2i:
	return CHOSEN if int(kept.get(CHOICE, NONE)) == index + 1 else DULL


func work(choice: int = 0) -> void: ## Seen once the light has gone its round.
	kept[CHOICE] = choice
	await field.wait(ROUND - (field.frame - _laid) % ROUND)
	for index: int in CIRCLES.size():
		field.put({"kind": "model_set", "tag": PROP + index, "span": _light(index)})


func put_out() -> void: ## `SinjohGymmick_FreezeAllModels`
	for index: int in CIRCLES.size():
		field.put({"kind": "model_remove", "tag": PROP + index})
