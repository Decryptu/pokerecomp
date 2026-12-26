class_name Gen4AthleticsBench
extends RefCounted

## The two of the team that wait on the top screen while the third is at it, and the line that tells who is next
## (`ov96_022006BC`). As they change, the next goes down out of sight and comes back as the one that had its turn.

enum Kind { RACES, BLOCKS, RING } ## Block Smash and Ring Drop have ways of their own.
const X: int = 40
const PLACES: Array[int] = [136, 48] ## The rows of the next and of the one after.
const LEAVES: Array[Array] = [[168, 200, -40, -40, -40, -40, -40, -8, 24, 48], [170, 195, 214, 216, 216, 216, 216, 216, 216, 216, -40, 4, 26, 37, 48],
	[170, 195, 214, 216, -40, 26, 42, 46, 47, 48, 49, 48]] ## Those of the next as they change,
const FOLLOWS: Array[Array] = [[48, 48, 48, 48, 80, 112, 136, 136, 136, 136], [48, 48, 48, 48, 48, 48, 48, 48, 48, 48, 48, 92, 114, 125, 136],
	[48, 48, 48, 48, 48, 114, 130, 134, 135, 136, 137, 136]] ## and of the other.
const DRESSED: Array[int] = [3, 10, 4] ## The step the first is another from.
const OVER: int = 24 ## where the marks are over their heads.
const LINE := Rect2i(0, 22, 16, 2)
const NEXT: int = 154 ## Of the event's texts.

var _event: Gen4AthleticsEvent
var _pictures: Array[Gen4Sprite] = [] ## The next first,
var marks: Array[Gen4Sprite] = [] ## what is over them when they are tired,
var _shown: Array[int] = [1, 2] ## and which of the three they are.
var _line: Gen4Window
var _steps: int = 0
var _kind: Kind


func _init(event: Gen4AthleticsEvent, priority: int, tired: Array[int] = [], sequence: int = 0, layer: int = 0, kind: Kind = Kind.RACES) -> void: ## [param tired] is a sheet of the event's, if it tells who is.
	_event = event
	_kind = kind
	for place: int in PLACES.size():
		_pictures.append(event.top.sprite(null, 0, Vector2i(X, PLACES[place]), priority, 2 - place * int(kind != Kind.RACES)))
		if not tired.is_empty():
			marks.append(event.part(event.top, tired, sequence, int(kind != Kind.BLOCKS), Vector2i(X, PLACES[place]), priority - int(kind == Kind.RING)))
		_dress(place, _shown[place])
	_place(PLACES[0], PLACES[1])
	_line = event.text_window(event.top, layer, LINE)
	_line.colours(Gen4AthleticsEvent.NAME_INK.x, Gen4AthleticsEvent.NAME_INK.y, 0)
	tell(_shown[0])


func _dress(place: int, number: int) -> void:
	_shown[place] = number
	_event.portray(_pictures[place], number)


func tell(number: int) -> void:
	_line.fill(0)
	_line.write(Gen4Font.of(_event.data), Gen4Text.filled(_event.data.gen4_text(Gen4AthleticsEvent.TEXTS)[NEXT], {0: _event.run.teams[0]["mons"][number]["nickname"]}))


func step(left: int) -> bool: ## A step of their change, [param left] being the one that had its turn; whether that was the last.
	if _steps == DRESSED[_kind]:
		_dress(0, left)
	if _kind == Kind.RING and _steps == DRESSED[_kind] - 1: # Text is seen a step before pictures.
		tell(_shown[1])
	_place(LEAVES[_kind][_steps], FOLLOWS[_kind][_steps])
	_steps += 1
	if _steps < LEAVES[_kind].size():
		return false
	_steps = 0
	for each: Array in [_pictures, marks, _shown]:
		each.reverse()
	if _kind != Kind.RING:
		tell(_shown[0])
	return true


func _place(first: int, other: int) -> void:
	for place: int in PLACES.size():
		_pictures[place].position.y = first if place == 0 else other
		if place < marks.size():
			marks[place].position.y = _pictures[place].position.y - OVER * int(_kind != Kind.RACES)


func tire(tired: Array) -> void: ## By number of the three.
	for place: int in marks.size():
		marks[place].visible = tired[_shown[place]]
