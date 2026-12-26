class_name Gen4AthleticsBench
extends RefCounted

## The two of the team that wait on the top screen while the third is at it, and the line that tells who is next
## (`ov96_022006BC`). As they change, the next goes down out of sight and comes back as the one that had its turn.

const X: int = 40
const PLACES: Array[int] = [136, 48] ## The rows of the next and of the one after.
const LEAVES: Array[int] = [168, 200, -40, -40, -40, -40, -40, -8, 24, 48] ## Those of the next as they change,
const FOLLOWS: Array[int] = [48, 48, 48, 48, 80, 112, 136, 136, 136, 136] ## and of the other.
const DRESSED: int = 3 ## The step the first is another from.
const QUICK_LEAVES: Array[int] = [170, 195, 214, 216, 216, 216, 216, 216, 216, 216, -40, 4, 26, 37, 48] ## The same in Block Smash,
const QUICK_FOLLOWS: Array[int] = [48, 48, 48, 48, 48, 48, 48, 48, 48, 48, 48, 92, 114, 125, 136]
const QUICK_DRESSED: int = 10
const OVER: int = 24 ## where the marks are over their heads.
const LINE := Rect2i(0, 22, 16, 2)
const NEXT: int = 154 ## Of the event's texts.

var _event: Gen4AthleticsEvent
var _pictures: Array[Gen4Sprite] = [] ## The next first,
var marks: Array[Gen4Sprite] = [] ## what is over them when they are tired,
var _shown: Array[int] = [1, 2] ## and which of the three they are.
var _line: Gen4Window
var _steps: int = 0
var _is_quick: bool


func _init(event: Gen4AthleticsEvent, priority: int, tired: Array[int] = [], sequence: int = 0, layer: int = 0, quick: bool = false) -> void: ## [param tired] is a sheet of the event's, if it tells who is.
	_event = event
	_is_quick = quick
	for place: int in PLACES.size():
		_pictures.append(event.top.sprite(null, 0, Vector2i(X, PLACES[place]), priority, 2 - place * int(quick)))
		if not tired.is_empty():
			marks.append(event.part(event.top, tired, sequence, 1 - int(quick), Vector2i(X, PLACES[place]), priority))
		_dress(place, _shown[place])
	_place(PLACES[0], PLACES[1])
	_line = event.text_window(event.top, layer, LINE)
	_line.colours(Gen4AthleticsEvent.NAME_INK.x, Gen4AthleticsEvent.NAME_INK.y, 0)
	tell(_shown[0])


func _dress(place: int, number: int) -> void:
	var mon: Dictionary = _event.run.teams[0]["mons"][number]
	var made: Array = Gen4Pics.of(_event.data, mon["species"], Gen4Mon.gender(_event.data, mon), Gen4Pics.Face.FRONT, Gen4Mon.is_shiny(mon), int(mon["form"]), int(mon["personality"]))
	_shown[place] = number
	_pictures[place].show_cells(made[0])
	_pictures[place].playing = false
	_pictures[place].palette = Gen4Palette.new(Gen4Palette.ROW)
	_pictures[place].palette.put(made[1])


func tell(number: int) -> void:
	_line.fill(0)
	_line.write(Gen4Font.of(_event.data), Gen4Text.filled(_event.data.gen4_text(Gen4AthleticsEvent.TEXTS)[NEXT], {0: _event.run.teams[0]["mons"][number]["nickname"]}))


func step(left: int) -> bool: ## A step of their change, [param left] being the one that had its turn; whether that was the last.
	var leaves: Array[int] = QUICK_LEAVES if _is_quick else LEAVES
	if _steps == (QUICK_DRESSED if _is_quick else DRESSED):
		_dress(0, left)
	_place(leaves[_steps], QUICK_FOLLOWS[_steps] if _is_quick else FOLLOWS[_steps])
	_steps += 1
	if _steps < leaves.size():
		return false
	_steps = 0
	for each: Array in [_pictures, marks, _shown]:
		each.reverse()
	tell(_shown[0])
	return true


func _place(first: int, other: int) -> void:
	for place: int in PLACES.size():
		_pictures[place].position.y = first if place == 0 else other
		if place < marks.size():
			marks[place].position.y = _pictures[place].position.y - OVER * int(_is_quick)


func tire(tired: Array) -> void: ## By number of the three.
	for place: int in marks.size():
		marks[place].visible = tired[_shown[place]]
