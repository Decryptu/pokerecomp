class_name Gen4AthleticsStandingsPage
extends Gen4AthleticsHostPage

## After each event of a Pokéathlon: who came where, and the points that gives (`ov96_021F7934` to
## `ov96_021F9234`).

const ROWS: StringName = &"a/1/6/0"
const ROW: Array[int] = [9, 8, 7, 6] ## Characters, cells, sequences and colours.
const PLATES: StringName = &"a/1/6/1"
const PLATE: Array[int] = [3, 2, 1, 0]
enum Look { PLACE = 5, PLATE = 17, CROWN }
const TEAM_ROW: int = 2 ## The first team's colours.
const NAME_ROW: int = 4
const TITLE := Rect2i(8, 1, 16, 2)
const HOST_AT := Vector2i(224, 112)
const LAST_Y: int = 172
const UP: int = 40 ## From one row to the next.
const FROM_X: int = 256
const PACE: int = 80
const BETWEEN: int = 10 ## Steps from the start of one row to the next, twice that before the first.
const NAME_AT := Vector2i(72, -16) ## In a row,
const SCORE_AT := Vector2i(72, 0) ## and its score.
const NAME_TILES := Vector2i(8, 2)
const SCORE_TILES := Vector2i(24, 2)
const SHADE: float = 0.5
const DARKEN: int = 16
const VARIETY: int = 5
enum Says { TITLE = 303, HOW = 246, WINNER = 253, CLOSE, POINTS, NEXT, SCORES = 291 }
enum Heard { ROW = 0x8D7, FIRST = 0x4B9 }
const MUSIC: int = 0x473

var _index: int ## Of the event.
var _rows: Array[Dictionary] = [] ## `{parts, x, wait, place}` from the last place to the first.
var _plates: Array[Array] = [] ## Three figures a team.


func _init(game_state: Gen4State, of: Gen4AthleticsRun, index: int) -> void:
	super(game_state, of)
	_index = index
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.load(files, ROWS, 0)
	for row: Array in [[top, 0, 3, 5, 3], [top, TEXT_LAYER, 3, 4, 0], [bottom, 0, 2, 1, 1]]:
		(row[0] as Gen4Surface).layer(row[1]).load_tiles(files, ROWS, row[2])
		(row[0] as Gen4Surface).layer(row[1]).load_map(files, ROWS, row[3])
		(row[0] as Gen4Surface).set_priority(row[1], row[4])
	bottom.set_priority(1, 0)
	Gen4AthleticsBanner.new(self, int(run.results[index]["event"]), 2, 1)
	var title: Gen4Window = text_window(bottom, 1, TITLE)
	title.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	Gen4Printer.new(title, Gen4Font.of(data), texts[Says.TITLE]).finish()
	person(ANNOUNCER, Pose.FACING, HOST_AT, top, 1, 2).play(1)
	bottom.sprite_colours.load(files, ROWS, ROW[3])
	top.sprite_colours.load(files, PLATES, PLATE[3])
	_add_plates()


func _add_plates() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, PLATES, PLATE[0], PLATE[1], PLATE[2])
	for team: int in TEAMS:
		var at := Vector2i(team * 64, 16)
		top.sprite(cells, 0, at, 0, 2).row = team
		_plates.append(range(3).map(func(figure: int) -> Gen4Sprite: return top.sprite(cells, 1, at + Vector2i(8 + 16 * figure, 8), 0, 1)))
		_letter(top, run.teams[team]["name"], Vector2i(team * 64, 0), NAME_TILES, 2, 0).row = NAME_ROW


func _letter(screen: Gen4Surface, text: String, at: Vector2i, tiles: Vector2i, indent: int, order: int) -> Gen4Sprite: ## Words that move as a sprite does.
	var size: Vector2i = tiles * Nds2d.TILE
	var window := Gen4Window.new(tiles)
	window.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	window.fill(0)
	window.write(Gen4Font.of(data), text, indent)
	var out: Gen4Sprite = screen.sprite(Gen4Cells.picture(window.pixels.get_data(), size.x, size.y), 0, at + size / 2, 0 if screen == top else 1, order)
	window.free()
	out.playing = false
	return out


func _add_rows() -> void:
	var places: Array = run.event_places(_index)
	var order: Array = Gen4AthleticsRun.ranking(places)
	order.reverse()
	var cells: Gen4Cells = Gen4Cells.open(files, ROWS, ROW[0], ROW[1], ROW[2])
	var plates: Gen4Cells = Gen4Cells.open(files, ROWS, ROW[0], ROW[1], ROW[2]).one_row()
	var event: int = run.results[_index]["event"]
	for index: int in TEAMS:
		var team: int = order[index]
		var place: int = places[team]
		var y: int = LAST_Y - UP * index
		var plate: Gen4Sprite = bottom.sprite(plates, Look.PLATE, Vector2i(128, y), 1, 4)
		plate.row = TEAM_ROW + team
		var score: Dictionary = Gen4Athletics.figures(event, run.results[_index]["scores"][team], 2 if event == Gen4Athletics.RELAY else 3)
		var parts: Array[Gen4Sprite] = [
			plate, bottom.sprite(cells, Look.PLACE + place, Vector2i(16, y), 1, 0),
			person(trainer(team), Pose.OWN_FACING if team == 0 else Pose.FACING, Vector2i(48, y - 4), bottom, 1, 2),
			_letter(bottom, run.teams[team]["name"], Vector2i(0, y) + NAME_AT, NAME_TILES, 0, 3),
			_letter(bottom, Gen4Text.filled(texts[Says.SCORES + event], score), Vector2i(0, y) + SCORE_AT, SCORE_TILES, 0, 3),
		]
		if place == 0:
			parts.append(bottom.sprite(cells, Look.CROWN, Vector2i(48, y), 1, 1))
		for part: Gen4Sprite in parts:
			part.speed = Gen4Sprite.SPEED
			part.position.x += FROM_X
		_rows.append({"parts": parts, "x": FROM_X, "wait": BETWEEN * (index + 1 + int(place == 0)), "first": place == 0})


func _play() -> void:
	music(MUSIC)
	fade(DARK, 0)
	await lit()
	await tell(Says.HOW + _index)
	_add_rows()
	await _slide()
	await wait(BETWEEN)
	var places: Array = run.event_places(_index)
	if places.count(0) > 1:
		await tell(Says.CLOSE)
	else:
		await tell(Says.WINNER, {0: run.teams[places.find(0)]["name"]})
	await _darken()
	await tell(Says.POINTS)
	for team: int in TEAMS:
		var figures: String = "%03d" % int(run.results[_index]["points"][team])
		for figure: int in figures.length():
			(_plates[team][figure] as Gen4Sprite).play(int(figures[figure]) + 1)
	fade(WHITE, 0, DARKEN, 1, Callable(), [top])
	await lit()
	var left: int = run.events.size() - 1 - _index
	await tell(Says.NEXT + VARIETY * maxi(Gen4Athletics.TEAM - 1 - left, 0) + run.random.next() % VARIETY)
	sounds.append({"kind": "fade_out_music", "frames": 12})
	leave({}, WHITE, 12)


func _slide() -> void: ## `ov96_021F81CC`: one after the other from the right.
	var cheered: bool = false
	while _rows.any(func(row: Dictionary) -> bool: return int(row["x"]) > 0):
		for row: Dictionary in _rows:
			if int(row["wait"]) > 0:
				row["wait"] -= 1
				continue
			if int(row["x"]) == FROM_X:
				sound(Heard.ROW)
			var to: int = maxi(int(row["x"]) - PACE, 0)
			for part: Gen4Sprite in row["parts"]:
				part.position.x += to - int(row["x"])
			if row["first"] and to == 0 and not cheered:
				cheered = true
				sounds.append({"kind": "fanfare", "id": Heard.FIRST})
			row["x"] = to
		await stepped


func _darken() -> void: ## The bottom screen, under the page's own fades.
	var shade := ColorRect.new()
	shade.size = Gen4Surface.SIZE
	shade.z_index = Gen4Surface.depth(0, -1)
	bottom.add_child(shade)
	for step_number: int in DARKEN:
		shade.color = Color(Color.BLACK, SHADE * (step_number + 1) / DARKEN)
		await stepped
