class_name Gen4MovieJohtoNotices
extends Gen4MovieJohtoScene

## The first scene of HeartGold's and SoulSilver's movie (`intro_movie_scene_1.c`): the notices, the maker's name, and
## the sun coming up over a lake with the cartridge's own bird before it.

const NOTICE := Vector3i(4, 14, 0) ## Tiles, map and priority.
const NAME := Vector3i(5, 13, 0)
const NAME_LINE: int = 128
const NAME_STEPS: int = 80
const NOTICE_STEPS: int = 60
const ROWS: int = 2
const MIDDLE_AT := Vector2i(128, 96)
## Colours of the bottom and of the top screen; tiles and map of the sky; tiles of the lake and maps of its three
## backgrounds; and the characters, colours, cells and sequences of the sun and the bird.
const MEMBERS: Dictionary = {
	RomRegistry.HEARTGOLD: {"colours": [0, 1], "sky": Vector3i(6, 15, 3), "lake": 7, "maps": [16, 17, 18], "bird": Vector4i(24, 23, 26, 25)},
	RomRegistry.SOULSILVER: {"colours": [2, 3], "sky": Vector3i(8, 19, 3), "lake": 9, "maps": [20, 21, 22], "bird": Vector4i(28, 27, 30, 29)},
}

var _sun: Gen4Sprite
var _bird: Gen4Sprite


func _init(of: Gen4MoviePage) -> void:
	super(of)
	_acts = [[0, page.title_music.bind(&"SEQ_GS_TITLE")], [1, _load], [1, _give_notice], [30, _blend_notices], [80, _name_maker], [111, _show_lake], [1, _rise], [248, _fly], [90, _fade.bind(true, 65, true, [top, bottom] as Array[Gen4Surface])], [67, _nothing]]


func _load() -> void:
	_open(true, 0)
	var row: Dictionary = MEMBERS[page.data.id]
	_colour(bottom, row["colours"][0])
	_colour(top, row["colours"][1])
	_put(bottom, 0, NOTICE)
	_put(bottom, 1, Vector3i(NOTICE.x, 12, 1))
	_put(bottom, 3, row["sky"])
	_put(top, 0, NAME)
	for number: int in [1, 2, 3]:
		_put(top, number, Vector3i(row["lake"], row["maps"][number - 1], number))
	_sun = _still(top, row["bird"], 0, MIDDLE_AT, 1, 0, ROWS)
	_bird = _still(top, row["bird"], 0, MIDDLE_AT, 0, 1, ROWS)
	_bird.upright = false


func _put(surface: Gen4Surface, number: int, members: Vector3i) -> void:
	_lay(surface, number, ARCHIVE, members.x, members.y, members.z).visible = false


func _give_notice() -> void:
	top.layer(0).scroll.y = NAME_LINE
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(0).visible = true


func _blend_notices() -> void:
	for surface: Gen4Surface in [top, bottom]:
		_blend_out(surface.layer(0), NOTICE_STEPS)


func _name_maker() -> void:
	page.listening = true
	bottom.layer(0).visible = false
	bottom.layer(1).visible = true
	top.layer(0).scroll.y = 0
	top.layer(0).add_up(BLEND, 0)


func _show_lake() -> void:
	for number: int in [1, 2, 3]:
		top.layer(number).visible = true
	bottom.layer(3).visible = true
	_sent.append(func() -> void: _sun.visible = true)


func _rise() -> void:
	_blend_out(top.layer(0), NAME_STEPS)
	_blend_out(bottom.layer(1), NAME_STEPS)
	_scroll(top.layer(1), Vector2i(0, -32), 240)
	_scroll(top.layer(2), Vector2i(0, -16), 240)
	_appear(_sun)


func _fly() -> void:
	_appear(_bird)
