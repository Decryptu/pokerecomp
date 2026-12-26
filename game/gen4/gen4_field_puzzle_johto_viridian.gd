class_name Gen4FieldPuzzleJohtoViridian
extends Gen4FieldPuzzleJohto
## Viridian Gym's arrows (`viridian.c`): each that whirls the player along lights up. [Gen4FieldWarps] whirls them.

const MODELS: StringName = &"a/2/5/5" ## Four animations, then their models.
const ARROWS: Dictionary[int, int] = {0x40: 2, 0x41: 0, 0x42: 3, 0x43: 1} ## By the square's behaviour.
const STOP: int = 0x4D ## `TILE_BEHAVIOR_STOP_SLIDING`
const FIRST_MODEL: int = 4
const MOST: int = 3 ## Lit at a time.

var _next: int = 0


func light(tile: int) -> void: ## `ViridianGymmick_HandleTileAction`
	var arrow: int = ARROWS[tile]
	field.put({
		"kind": "model_add", "tag": PROP + _next, "archive": MODELS, "model": FIRST_MODEL + arrow, "animations": PackedInt32Array([arrow]),
		"at": spot(field.player.body.position),
	})
	_next = (_next + 1) % MOST
