class_name Gen4AthleticsBench
extends RefCounted

## The two of the team that wait on the top screen while the third is at it, and the line that tells who is next
## (`ov96_022006BC`). As they change, the next goes down out of sight and comes back as the one that had its turn.

const X: int = 40
const PLACES: Array[int] = [136, 48] ## The rows of the next and of the one after.
const LEAVES: Array[int] = [168, 200, -40, -40, -40, -40, -40, -8, 24, 48] ## Those of the next as they change,
const FOLLOWS: Array[int] = [48, 48, 48, 48, 80, 112, 136, 136, 136, 136] ## and of the other.
const DRESSED: int = 3 ## The step the first is another from.
const LINE := Rect2i(0, 22, 16, 2)
const NEXT: int = 154 ## Of the event's texts.

var _event: Gen4AthleticsEvent
var _pictures: Array[Gen4Sprite] = [] ## The next first,
var _marks: Array[Gen4Sprite] = [] ## what is over them when they are tired,
var _shown: Array[int] = [1, 2] ## and which of the three they are.
var _line: Gen4Window
var _steps: int = 0


func _init(event: Gen4AthleticsEvent, priority: int, tired: Array[int] = [], sequence: int = 0) -> void: ## [param tired] is a sheet of the event's, if it tells who is.
	_event = event
	for place: int in PLACES.size():
		_pictures.append(event.top.sprite(null, 0, Vector2i(X, PLACES[place]), priority, 2))
		if not tired.is_empty():
			_marks.append(event.part(event.top, tired, sequence, 1, Vector2i(X, PLACES[place]), priority))
		_dress(place, _shown[place])
	_line = event.text_window(event.top, 0, LINE)
	_line.colours(Gen4AthleticsEvent.NAME_INK.x, Gen4AthleticsEvent.NAME_INK.y, 0)
	_tell(_shown[0])


func _dress(place: int, number: int) -> void:
	var mon: Dictionary = _event.run.teams[0]["mons"][number]
	var made: Array = Gen4Pics.of(_event.data, mon["species"], Gen4Mon.gender(_event.data, mon), Gen4Pics.Face.FRONT, Gen4Mon.is_shiny(mon), int(mon["form"]), int(mon["personality"]))
	_shown[place] = number
	_pictures[place].show_cells(made[0])
	_pictures[place].playing = false
	_pictures[place].palette = Gen4Palette.new(Gen4Palette.ROW)
	_pictures[place].palette.put(made[1])


func _tell(number: int) -> void:
	_line.fill(0)
	_line.write(Gen4Font.of(_event.data), Gen4Text.filled(_event.data.gen4_text(Gen4AthleticsEvent.TEXTS)[NEXT], {0: _event.run.teams[0]["mons"][number]["nickname"]}))


func step(left: int) -> bool: ## A step of their change, [param left] being the one that had its turn; whether that was the last.
	if _steps == DRESSED:
		_dress(0, left)
	_place(LEAVES[_steps], FOLLOWS[_steps])
	_steps += 1
	if _steps < LEAVES.size():
		return false
	_steps = 0
	for each: Array in [_pictures, _marks, _shown]:
		each.reverse()
	_tell(_shown[0])
	return true


func _place(first: int, other: int) -> void:
	for index: int in (_pictures + _marks).size():
		(_pictures + _marks)[index].position.y = first if index % PLACES.size() == 0 else other


func tire(tired: Array) -> void: ## By number of the three.
	for place: int in _marks.size():
		_marks[place].visible = tired[_shown[place]]
