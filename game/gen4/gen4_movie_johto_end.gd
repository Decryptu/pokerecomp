class_name Gen4MovieJohtoEnd
extends Gen4MovieJohtoScene

## The last scene of HeartGold's and SoulSilver's movie (`intro_movie_scene_5.c`).

const COME_IN: int = 18
const SHAPES := Vector2i(9, 5) ## Fade types: a shutter opens on the top screen, then the bottom one shows from below.
const FAR_LINE: int = 160
const NEAR_BY := Vector2i(0, -64)
const FAR_BY: Dictionary = {RomRegistry.HEARTGOLD: Vector2i(0, -64), RomRegistry.SOULSILVER: Vector2i(0, 64)}
const SCROLL: int = 73


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[0, _load], [1, _come_in], [41, _pass], [20, _fade.bind(true, 50, true, [top, bottom] as Array[Gen4Surface])], [52, _nothing]]


func _load() -> void:
	_open(true, Gen4Page.DARK)
	_colour(top, 31)
	_colour(bottom, 39)
	_lay(bottom, 1, ARCHIVE, 59, 63, 1)
	_lay(bottom, 2, ARCHIVE, 59, 61, 2, Vector2i(1, 2)).scroll.y = FAR_LINE
	_lay(top, 1, ARCHIVE, 60, 62, 1)
	_lay(top, 2, ARCHIVE, 60, 64, 2, Vector2i(1, 2)).scroll.y = FAR_LINE


func _come_in() -> void:
	page.wipe_in_turn(false, top, bottom, SHAPES, Callable(), COME_IN)


func _pass() -> void:
	var far: Vector2i = FAR_BY[page.data.id]
	_scroll(top.layer(1), NEAR_BY, SCROLL)
	for layer: Gen4Layer in [top.layer(2), bottom.layer(1), bottom.layer(2)]:
		_scroll(layer, far, SCROLL)
