class_name Gen4MovieTwinkles
extends Gen4MovieSparkles

## The sparkles on the series' name in Sinnoh's movies: two every few steps, fewer once there is more to see.

const SPRITES: int = 16
const LIFE: int = 8
const AREA := Rect2i(10, 58, 224, 56)
const OFTEN: int = 4 ## Steps from two of them to the next,
const SELDOM: int = 16 ## and later.

var every: int = OFTEN
var _beat: int = 0


func _init(random: Gen3Random) -> void:
	super(random, LIFE)
	shown = false


func step() -> void:
	super()
	if _beat == 0:
		scatter(2, AREA)
	_beat = (_beat + 1) % every
