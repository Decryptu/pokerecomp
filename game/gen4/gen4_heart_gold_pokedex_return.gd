class_name Gen4HeartGoldPokedexReturn
extends Gen4HeartGoldPokedexView

## The last page of an entry's details, which only leads back to the list (`PokedexApp_MainSeq_89`).

enum Member { SUB_MAP = 101, SUB_TILES = 102, MAIN_MAP = 103, MAIN_TILES = 104 }
enum Line { CANCEL = 173, TO_LIST = 174 }
const TITLE: Array[int] = [1, 2, 0, 9, 2, 2]
const TO_LIST: Array[int] = [1, 10, 10, 15, 2, 1]
const LIGHT := Vector2i(15, 12)
const BUTTON := Rect2i(6, 9, 20, 4)
const ROWS := Vector2i(11, 10)


func open() -> void:
	top.background(2, Member.MAIN_TILES, Member.MAIN_MAP, 3)
	top.surface.set_priority(1, 1)
	top.window(TITLE).write(top.font(), top.say(Line.CANCEL))
	bottom.background(3, Member.SUB_TILES, Member.SUB_MAP, 3)
	bottom.print_in(TO_LIST, bottom.say(Line.TO_LIST), 60, LIGHT, true)


func step(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A) or pad.touched_in(Rect2i(BUTTON.position * Nds2d.TILE, BUTTON.size * Nds2d.TILE)):
		_sound.call(&"SEQ_SE_GS_GEARCANCEL")
		light(3, BUTTON, ROWS, func() -> void: asked = &"grid")
