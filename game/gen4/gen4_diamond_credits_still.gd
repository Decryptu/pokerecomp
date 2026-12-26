class_name Gen4DiamondCreditsStill
extends Gen4DiamondCreditsScene

## Something of the journey in sepia, in Diamond and Pearl's credits: the bag, the bicycle or the shoes.

const PLAIN: int = 34
const FADE: int = 32

var _lasts: int


func _init(owner: Gen4DiamondCreditsPage, map: int, lasts: int) -> void:
	super(owner)
	_lasts = lasts
	_lay(NEAR, map, PLAIN)


func run() -> bool:
	match _state:
		0:
			_light_up(FADE)
		1:
			if page.darkened():
				_next()
		2:
			if _passed(_lasts):
				_go_dark()
		3:
			return page.darkened()
	return false
