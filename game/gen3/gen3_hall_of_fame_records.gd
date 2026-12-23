class_name Gen3HallOfFameRecords
extends Gen3HallOfFameScreen # The PC's HALL OF FAME: every team the save keeps, the newest first, UP and DOWN through its Pokémon.

const OPENED: int = 12 # `Task_ComputerScreenOpenEffect`'s frames.
const HINT: Array[int] = [3, 17] # Ruby's own words for the buttons: their first tile, and tiles a row.
const HINT_LEFT: int = 13

var _teams: Array
var _current: int
var _entry: int
var _open: int = 0
var _closing: bool = false


func _init(game_data: GameData, options: Dictionary = {}) -> void: # Options: `teams`, each from [method record] and the oldest first, `entries`, the times the player has entered, and `national_dex`.
	super(game_data, options.merged({"party": []}, true))
	_teams = options.get("teams", [])
	_current = _teams.size() - 1
	_entry = int(options.get("entries", _teams.size()))
	state = State.SHOW
	_fader.reset_fade()
	shade = 0
	if _current >= 0:
		_show_team()


func _step() -> void:
	_open += -1 if _closing else 1
	if _closing and _open <= 0 or _teams.is_empty():
		finish({})
	if _closing or _open < OPENED:
		return
	if _open == OPENED:
		_show_mon(0)
	if hit(PokeButton.B) or (hit(PokeButton.A) and _current == 0):
		_closing = true
		_open = OPENED
	elif hit(PokeButton.A):
		_current -= 1
		_entry = maxi(_entry - 1, 0)
		_show_team()
		_show_mon(0)
	elif hit(PokeButton.UP) and _shown > 0:
		_show_mon(_shown - 1)
	elif hit(PokeButton.DOWN) and _shown < team.size() - 1:
		_show_mon(_shown + 1)


func _show_team() -> void:
	team = _teams[_current]
	_places.clear()
	for index: int in team.size():
		_places.append(_place(index, 1))
	_images.clear()
	_shown = -1
	_title = _bar()


func _show_mon(index: int) -> void:
	_shown = index
	_words = _info(team[index])
	if not bool(team[index]["egg"]):
		cry(int(team[index]["species"]))


func _bar() -> Image:
	if engine != &"ruby":
		var text: PackedByteArray = filled(_assets.bytes("entry"), {2: str(_entry).lpad(3) if engine == &"emerald" else str(_entry)})
		return top_bar(text, _assets.bytes("pick" if _current == 0 else "pick_next"), colors_of("bar_palette", _assets))
	return _layer(func(image: Image) -> void:
		var x: int = write(image, Vector2i.ZERO, _assets.bytes("entry"), _inks, _look["ink"])
		write(image, Vector2i(x, 0), str(_entry), _inks, _look["ink"], {"cell": 6}))


func _band_tiles(rows: Array) -> Image:
	var out: Image = super(rows)
	if engine == &"ruby" and rows[0] == 0:
		for row: int in 2:
			out.blit_rect(_tile(HINT[0] + HINT[1] * row, HINT[1]), Rect2i(0, 0, HINT[1] * 8, 8), Vector2i(HINT_LEFT, row) * 8)
	return out


func picture() -> Image:
	var image: Image = super()
	if _open < OPENED:
		var canvas := Gen3Canvas.new()
		var rise: int = clampi((_open - 8) * 20, 0, 80)
		var half: int = clampi((_open - 2) * 20, 0, 119)
		if rise > 0:
			canvas.image.blit_rect(image, Rect2i(0, 80 - rise, 240, rise * 2), Vector2i(0, 80 - rise))
		elif half > 0:
			canvas.fill(Rect2i(120 - half, 80, half * 2, 1), Gen3FieldVram.rgba(WHITE))
		return canvas.image
	return image
