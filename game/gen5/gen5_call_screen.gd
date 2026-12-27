class_name Gen5CallScreen
extends RefCounted

## Both screens of an Xtransceiver on which two or four [Gen5CallFace]s are seen (`local_tvt_graphic.c`), and the words of whoever
## talks. All of them get their next picture at once, when the last of them has it.

const ARCHIVE: StringName = &"tvt"
const NOBODY: int = 0xFF
const STRANGER: int = 8 ## Heard, not seen.
const FACES: int = 4
const PAIR: int = 2
const CLEAR_SKY: int = 3
const NOISE: int = 1 ## What is seen where nobody is.
const NOISE_TILES: int = 8
const NOISE_MAP: int = 13
const NOISE_ROW: int = 11
const PATTERN: int = 3 ## The lower screen's background.
const PATTERN_MAP: int = 14
const PATTERN_COLOURS: Array[int] = [7, 6] ## By the player's gender.
const MARK_COLOURS: int = 3
const MARK_AT := Vector2i(80, 16)
const PAIR_STEP: int = 6 ## Ticks that one's pictures take to be read,
const FOUR_STEP: int = 4
const ROWS: Dictionary[StringName, Dictionary] = {
	Gen5Layout.FIRST: {
		"girl": 5, "names": 198, "mark": [24, 20, 22], "pattern": 11,
		"people": [[20, 28, 51], [21, 30, 55], [22, 32, 59], [18, 24, 39], [23, 34, 43], [19, 26, 47]],
	},
	Gen5Layout.SECOND: {
		"girl": 13, "names": 393, "mark": [27, 21, 24], "pattern": 12,
		"people": [[2, 18, 56], [3, 20, 60], [4, 22, 64], [5, 24, 68], [0, 14, 44], [6, 26, 48], [8, 30, 76], [9, 32, 80], [7, 28, 72],
			[10, 34, 84], [11, 36, 88], [12, 38, 92], [13, 40, 96], [1, 16, 52]],
	},
}
const FIRST_PLACES: Array[Vector2i] = [Vector2i(0, 6), Vector2i(3, 12)] ## Colours and pictures: one and two for each part of the day.
const PLACES: int = 129
const ALIKE: int = 2 ## The first of the sequels' places are the same at any hour.
const HOURS: int = 3
const SKIES: Array[Array] = [[100, 101, 102, 103], [107, 108, 109, 110], [114, 115, 116, 117]] ## Rain, sand and snow, for two;
const SHORT_SKIES: int = 3 ## for four, the members after them that are not the colours.

var talk: Gen5Talk
var words: Dictionary ## What the messages name.
var _page: Gen4Page
var _row: Dictionary
var _faces: Array[Gen5CallFace] = [] ## Null for nobody.
var _mark: Gen4Sprite
var _names: PackedStringArray
var _hour: int
var _girl: bool
var _talker: int = -1
var _clock: int = 0


func _init(page: Gen4Page, state: Gen4State, hour: int, other_colours: bool = false) -> void:
	_page = page
	_row = ROWS[Gen5Layout.family(page.data.id)]
	_hour = hour
	_girl = state.gender == 1
	words = {0: state.player_name, 1: state.rival_name}
	_names = page.data.gen4_text(_row["names"])
	var pattern: Gen4Layer = page.bottom.layer(PATTERN)
	page.bottom.colours.load(page.files, ARCHIVE, PATTERN_COLOURS[int(_girl != other_colours)])
	pattern.load_tiles(page.files, ARCHIVE, _row["pattern"])
	pattern.load_map(page.files, ARCHIVE, PATTERN_MAP)
	page.top.colours.load(page.files, ARCHIVE, 0, NOISE_ROW, 1)
	var noise: Gen4Layer = page.top.layer(NOISE)
	noise.load_tiles(page.files, ARCHIVE, NOISE_TILES)
	noise.load_map(page.files, ARCHIVE, NOISE_MAP)
	noise.repaint(Rect2i(Vector2i.ZERO, noise.size), NOISE_ROW)
	page.top.set_priority(NOISE, 3)
	var mark: Array = _row["mark"]
	page.top.sprite_colours.load(page.files, ARCHIVE, MARK_COLOURS)
	_mark = page.top.sprite(Gen4Cells.open(page.files, ARCHIVE, mark[0], mark[1], mark[2]), 0, Vector2i.ZERO, Gen5CallFace.PEOPLE)
	_mark.visible = false
	page.top.set_priority(Gen5CallFace.NAMES, 0)
	page.top.set_priority(Gen5Talk.SYSTEM_LAYER, 0)
	talk = Gen5Talk.new(page, state.options)
	talk.text_x = 0
	talk.ticks = 2
	talk.by_touch = true
	talk.system_style = 1


## Each of [param people] is `{person, place, sky, name}`: numbers of the archive's, `sky` [constant CLEAR_SKY] and `name` left out for their own.
func show(people: Array[Dictionary]) -> void:
	var tall: int = Gen4Surface.SIZE.y / (1 if people.size() == PAIR else 2)
	for index: int in people.size():
		var how: Dictionary = people[index]
		var person: int = _row["girl"] if how["person"] == 0 and _girl else how["person"]
		if person == NOBODY:
			_faces.append(null)
			continue
		var files: Array = _row["people"][person]
		var made: Dictionary = {"person": [files[0], files[1], files[1] + 1], "place": _place(how["place"]), "parts": files[2]}
		if how.get("sky", CLEAR_SKY) != CLEAR_SKY:
			made["sky"] = (SKIES[how["sky"]] as Array).map(func(member: int) -> int:
				return member + (SHORT_SKIES if people.size() != PAIR and member != SKIES[how["sky"]][0] else 0))
		made["name"] = Gen4Text.filled(_names[how.get("name", person)], words)
		_faces.append(Gen5CallFace.new(_page, Rect2i(index % 2 * 128, index / 2 * 96, 128, tall), made))


func _place(number: int) -> Array: ## Its colours and its pictures.
	if Gen5Layout.family(_page.data.id) == Gen5Layout.FIRST:
		var first: Vector2i = FIRST_PLACES[number]
		return [first.x + _hour, first.y + _hour * 2, first.y + _hour * 2 + 1]
	var at: int = PLACES + (number if number < ALIKE else ALIKE + (number - ALIKE) * HOURS + _hour) * 2
	return [at, at + 1]


func say(index: int, text: String) -> void:
	_talker = index
	var corner := Vector2i(index % 2, index / 2) * Vector2i(128, 96)
	_mark.position = corner + MARK_AT + Vector2i(_faces[index].name_width / 2, 0)
	_mark.visible = true
	_mark.play(0, true)
	talk.inform(Gen4Text.filled(text, words), Gen5Talk.Place.BOTTOM if index < 2 else Gen5Talk.Place.TOP)
	for other: int in _faces.size():
		if _faces[other] != null:
			_faces[other].show_name(other >= 2 or talk.place != Gen5Talk.Place.TOP)


func step(pad: Gen4Pad) -> void:
	_page.top.layer(NOISE).scroll = Vector2i(randi() & 0xFF, randi() & 0xFF)
	talk.step(pad)
	for tick: int in 2:
		_tick()
	_mark.advance(2.0)


func _tick() -> void:
	var took: int = PAIR_STEP if _faces.size() == PAIR else FOUR_STEP
	for index: int in _faces.size():
		var face: Gen5CallFace = _faces[index]
		if face == null:
			continue
		if _clock == index * took:
			face.take()
		face.busy = _clock / took == index
		if index == _talker:
			face.talking = talk.printing() and not talk.waiting()
		face.tick()
	_clock += 1
	if _clock > _faces.size() * took:
		_clock = 0
		for face: Gen5CallFace in _faces:
			if face != null:
				face.turn()


func quiet() -> void: ## They have said it. The sequels leave the box where it is.
	_faces[_talker].hush()
	_talker = -1
	_mark.visible = false
	if Gen5Layout.family(_page.data.id) == Gen5Layout.FIRST:
		talk.close_box(true)
		for face: Gen5CallFace in _faces:
			if face != null:
				face.show_name(true)


func hang_up() -> void: ## Nobody is there any more.
	talk.close()
	for face: Gen5CallFace in _faces:
		if face != null:
			face.close()
	_faces.clear()
	_clock = 0
