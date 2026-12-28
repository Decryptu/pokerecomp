class_name Gen5FilmRecordsPage
extends Gen5FilmListPage

## The monitor of the films that were seen (`pokestar_record_monitor.c`): what each brought in at best, and with whom.
## Answers the films that were looked at.

enum Upper { WORDS, CLOSED, WALL, FRAME }
enum Part { HEADING, RECORD, FEATURING, TITLE, LINE, GROSS, PLAYER }
const TILES: int = 22
const MAPS: int = 33
const AREAS: Array[Rect2i] = [
	Rect2i(2, 1, 27, 2), Rect2i(2, 11, 28, 2), Rect2i(2, 17, 18, 2), Rect2i(3, 4, 27, 2), Rect2i(3, 6, 27, 4), Rect2i(9, 14, 21, 2), Rect2i(20, 17, 10, 2),
]
const LABEL_ROW: int = 1 ## The first label's; the next two have the rows behind.
const LABEL_INKS := Vector2i(1, 2)
const WORDS_ROW: int = 10
const WORDS_INKS := Vector3i(13, 10, 11)
const ICON_ROW: int = 5
const MARK_ROW: int = 8
const COVERS_AT: Array[Vector2i] = [Vector2i(128, 16), Vector2i(128, 96), Vector2i(128, 144)]
const CAST_AT := Vector2i(24, 168)
const FAMOUS_AT := Vector2i(30, 166)
const CAST_STEP: int = 40
const HIGHEST_AT := Vector2i(156, 116)
const STARS_AT := Vector2i(244, 38)
const STAR_STEP: int = 18
const STARS: Array[Gen5Studio.List] = [Gen5Studio.List.HIT, Gen5Studio.List.FLOP, Gen5Studio.List.STRANGE]
const LIMITS := Vector2i(-9998, 9999)
const TOUCHED: StringName = &"SEQ_SE_SELECT1"

var _studio: Gen5Studio
var _highest: Array = []
var _looked_at: Array = []
var _open: bool = false
var _windows: Array[Gen4Window] = []
var _shown: Array[Node] = []


func _init(game_data: GameData, state: Gen5State) -> void:
	_studio = Gen5Studio.new(game_data.gen4_files(), state)
	var seen: Array = _studio.record.lists[Gen5Studio.List.SEEN].duplicate()
	seen.sort()
	super(game_data, state, seen)
	var most: int = seen.map(_score).reduce(func(one: int, other: int) -> int: return maxi(one, other), 0)
	_highest = seen.filter(func(of: int) -> bool: return _score(of) == most)


func _score(of: int) -> int:
	return clampi(int(_studio.best(of).score), LIMITS.x, LIMITS.y)


func _tell() -> void:
	if films.is_empty():
		finish({"films": []})
		return
	_paint()
	_open_list()
	fade(DARK, 0, WIPE)
	await shaded()
	var pushed: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	while pushed != Gen5TouchBar.Round.RETURN:
		if not _open and (not by_pen or not pad.pressed.is_empty()):
			await _uncover()
		await stepped
		if _step_list():
			if by_pen:
				sound(TOUCHED)
			by_pen = false
			_list.show_cursor(true)
			if _open:
				_show_film()
		pushed = heed(_at_rest())
	leave({"films": _looked_at}, DARK, WIPE)


func _paint() -> void:
	top.colours.load(files, ART, Colours.MONITOR)
	top.colours.load(files, ART, Colours.PLAYER, WORDS_ROW, 1)
	for ground: Upper in [Upper.CLOSED, Upper.WALL, Upper.FRAME]:
		paint(top, ground, ART, TILES, MAPS + ground - Upper.CLOSED, Upper.WALL if ground == Upper.FRAME else Upper.FRAME)
		top.layer(ground).visible = ground == Upper.CLOSED
	top.set_priority(Upper.WORDS, 1)
	top.layer(Upper.WORDS).visible = false
	for index: int in AREAS.size():
		var label: bool = index <= Part.FEATURING
		_windows.append(top.window(Upper.WORDS, AREAS[index], LABEL_ROW + index if label else WORDS_ROW))
		if label:
			_windows[index].colours(LABEL_INKS.x, LABEL_INKS.y, 0)
		else:
			_windows[index].colours(WORDS_INKS.x, WORDS_INKS.y, WORDS_INKS.z)
	_windows[Part.HEADING].write_centred(Gen5Font.of(data), texts[Text.HIGHEST])
	_windows[Part.RECORD].write(Gen5Font.of(data), texts[Text.RECORD])
	_windows[Part.FEATURING].write(Gen5Font.of(data), texts[Text.FEATURING])
	_windows[Part.PLAYER].write_right(Gen5Font.of(data), _state.player_name, AREAS[Part.PLAYER].size.x * Nds2d.TILE)
	top.sprite_colours.put(Gen5Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW, Gen4Palette.ROW * 3)
	top.sprite_colours.load(files, ART, Colours.MARKS, MARK_ROW, 6)


func _uncover() -> void:
	_open = true
	top.layer(Upper.WALL).visible = false
	var covers: Array[Gen4Sprite] = []
	for index: int in COVERS_AT.size():
		covers.append(_upper_mark(Look.COVER + index, COVERS_AT[index], 2))
	while covers.any(func(cover: Gen4Sprite) -> bool: return cover.playing):
		await stepped
	top.layer(Upper.CLOSED).visible = false
	top.layer(Upper.WALL).visible = true
	top.layer(Upper.FRAME).visible = true
	_show_film()


func _upper_mark(look: int, at: Vector2i, priority: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = top.sprite(marks, look, at, priority)
	out.row = MARK_ROW
	out.speed = Gen4Sprite.SPEED
	return out


func _mark_of(of: int) -> int:
	var best: Dictionary = _studio.best(of)
	if not best.known:
		return Look.NEW
	return int(Look.RECORD) if best.new else NO_LOOK


func _reveal(on: bool) -> void: ## The pen puts what was told out of sight, until it touches a film.
	if not on:
		top.layer(Upper.WORDS).visible = false
		_clear()


func _clear() -> void:
	for node: Node in _shown:
		node.queue_free()
	_shown.clear()


func _show_film() -> void:
	if not _open or by_pen:
		return
	var own: int = film()
	var best: Dictionary = _studio.best(own)
	if own not in _looked_at:
		_looked_at.append(own)
	var star: int = int(best.cast[0].species) if not best.cast.is_empty() else 0
	_write(Part.TITLE, texts[Text.TITLES + own])
	_write(Part.LINE, Gen5FilmTitlePage.line(texts, own, _state.gender == 1, Gen4Records.species_name(data, star)))
	var wide: int = AREAS[Part.GROSS].size.x * Nds2d.TILE
	var gross: String = Gen5FilmTitlePage.gross(texts, _score(own))
	_write(Part.GROSS, gross, wide - Gen5Font.of(data).text_width(gross))
	top.layer(Upper.WORDS).visible = true
	_clear()
	for place: int in best.cast.size():
		_show_actor(best.cast[place], Vector2i(place * CAST_STEP, 0))
	if own in _highest:
		_shown.append(_upper_mark(Look.BEST, HIGHEST_AT, 1))
		_shown.append(_upper_mark(Look.CROWN, HIGHEST_AT))
	for index: int in STARS.size():
		if _studio.has(STARS[index], own):
			_shown.append(_upper_mark(Look.HIT + index, STARS_AT + Vector2i(0, index * STAR_STEP)))


func _show_actor(actor: Dictionary, along: Vector2i) -> void:
	var icon: Gen4Sprite = top.sprite(Gen5Pics.icon(data, int(actor.species), int(actor.gender), int(actor.form)), 1, CAST_AT + along, 1, 1)
	icon.row = ICON_ROW + Gen5Pics.icon_row(data, int(actor.species), int(actor.gender), int(actor.form))
	_shown.append(icon)
	if actor.get("famous", false):
		_shown.append(_upper_mark(Look.FAMOUS, FAMOUS_AT + along))


func _write(window: Part, text: String, x: int = 0) -> void:
	_windows[window].fill(0)
	_windows[window].write(Gen5Font.of(data), text, x)
