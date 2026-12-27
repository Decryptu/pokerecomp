class_name Gen5TestResultPage
extends Gen5PlacardPage

## What a Battle Test was worth (`trial_house_award.c`): its kind, the points, a star more for each rank, and who took it, to
## the jingle of its rank, or none when it is looked at again.

const ARCHIVE: StringName = &"th_award"
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 461, Gen5Layout.SECOND: 661} ## A script's bank.
const STAR_COLOURS: int = 1
const BACKDROP_LAYER: int = 1
const FRAME_LAYER: int = 2
const WORDS_LAYER: int = 3
const WORDS_ROW: int = 2
const STAR := Vector3i(3, 6, 7)
const STARS: Array[Vector2i] = [
	Vector2i(48, 114), Vector2i(69, 107), Vector2i(92, 103), Vector2i(116, 101), Vector2i(140, 103), Vector2i(163, 107), Vector2i(184, 114),
]
const JINGLES: Array[StringName] = [ ## By rank.
	&"SEQ_ME_HYOUKA1", &"SEQ_ME_HYOUKA1", &"SEQ_ME_HYOUKA2", &"SEQ_ME_HYOUKA3", &"SEQ_ME_HYOUKA4", &"SEQ_ME_HYOUKA5", &"SEQ_ME_HYOUKA6",
]
const ICONS_ROW: int = 1
const TEAM_Y: int = 152
const TEAM_X: Array[Array] = [[88, 128, 168], [80, 112, 144, 176]] ## In a single battle, and a double.
const KIND := Rect2i(1, 4, 30, 2)
const POINTS := Rect2i(4, 8, 24, 2)
const RANK := Rect2i(4, 14, 24, 2)
const GAP: int = 8

enum Line {SINGLE = 38, DOUBLE, RESULT, POINTS, NUMBER, RANKS}

var _row: Dictionary


func _init(game_data: GameData, state: Gen4State, row: Dictionary) -> void:
	super(game_data, state)
	_row = row
	if row.has("points") and row.get("jingle", true):
		_jingle = JINGLES[Gen5TrialHouse.rank_of(int(row["points"]))]


func _draw_picture() -> void:
	top.colours.load(files, ARCHIVE, 0, 0, WORDS_ROW)
	paint(top, BACKDROP_LAYER, ARCHIVE, 2, 5, 2)
	paint(top, FRAME_LAYER, ARCHIVE, 2, 4, 1)
	top.set_priority(WORDS_LAYER, 0)
	if _row.has("points"):
		_write(int(_row["points"]))
		_award(Gen5TrialHouse.rank_of(int(_row["points"])) + 1)
		_gather(_row.get("team", []), TEAM_X[int(bool(_row.get("doubles", false)))])


func _write(points: int) -> void:
	var texts: PackedStringArray = data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + TEXTS[Gen5Layout.family(data.id)])
	top.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), WORDS_ROW * Gen4Palette.ROW)
	_pair(KIND, texts[Line.DOUBLE if _row.get("doubles", false) else Line.SINGLE], texts[Line.RESULT])
	_pair(POINTS, Gen4Text.filled(texts[Line.NUMBER], {0: points}), texts[Line.POINTS])
	_line(RANK).write_centred(Gen5Font.of(data), texts[Line.RANKS + Gen5TrialHouse.rank_of(points)])


func _line(area: Rect2i) -> Gen4Window:
	var window: Gen4Window = top.window(WORDS_LAYER, area, WORDS_ROW)
	window.colours(1, 2, 0)
	return window


func _pair(area: Rect2i, first: String, second: String) -> void: ## Centred together.
	var font: Gen4Font = Gen5Font.of(data)
	var window: Gen4Window = _line(area)
	var left: int = (area.size.x * Nds2d.TILE - font.text_width(first) - GAP - font.text_width(second)) / 2
	window.write(font, first, left)
	window.write(font, second, left + font.text_width(first) + GAP)


func _award(count: int) -> void:
	top.sprite_colours.load(files, ARCHIVE, STAR_COLOURS, 0, 1)
	for index: int in count:
		var star: Gen4Sprite = top.sprite(Gen4Cells.open(files, ARCHIVE, STAR.x, STAR.y, STAR.z), 0, STARS[index])
		star.speed = Gen4Sprite.SPEED


func _gather(team: Array, places: Array) -> void:
	top.sprite_colours.put(Gen5Pics.icon_colours(data), ICONS_ROW * Gen4Palette.ROW)
	for index: int in mini(team.size(), places.size()):
		var mon: Dictionary = team[index]
		var who: Array = [data, int(mon["species"]), Gen5Mon.gender(data, mon), int(mon["form"])]
		var icon: Gen4Sprite = top.sprite(Gen5Pics.icon.callv(who), 1, Vector2i(places[index], TEAM_Y))
		icon.row = ICONS_ROW + int(Gen5Pics.icon_row.callv(who))
