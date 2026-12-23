class_name Gen3HallOfFameScreen
extends Gen3Scene # hall_of_fame.c: the winning team one by one, the confetti, then the player. The game saves first, through [member wants_save] and [method saved].

enum State { FADE_IN, SAVING, STORED, ENTER, SLIDE, ANIMATE, SHOW, CHEER, BORDER, POSE, INFO, LEAVE }

const LOW_ROW: int = 112 # The band under the names; the other is the top two rows.
const HIGH_ROWS: int = 16
const BAND: Array[int] = [16, 7]
const SHOWN: int = 120
const CHEERING: int = 400
const CONFETTI_END: int = 110
const CONFETTI: int = 17
const DIM: int = 12
const ANIMATED: int = 34 # How long Emerald's second picture stays.
const HALF: int = 3
const NIDORAN: Array[int] = [29, 32]
const MALE: int = 0xB5
const FEMALE: int = 0xB6
const SLASH: int = 0xBA
const PLACES: Dictionary = { # `sHallOfFame_MonFullTeamPositions` and `sHallOfFame_MonHalfTeamPositions`, from and to.
	&"ruby": [[120, 210, 120, 40], [326, 220, 56, 40], [-86, 220, 184, 40], [120, -62, 120, 88], [-25, -62, 200, 88], [265, -62, 40, 88], [120, 214, 120, 64], [281, 214, 56, 64], [-41, 214, 184, 64]],
	&"firered": [[120, 210, 120, 40], [326, 220, 56, 40], [-86, 220, 184, 40], [120, -62, 120, 88], [-70, -92, 200, 88], [310, -92, 40, 88], [120, 234, 120, 64], [326, 244, 56, 64], [-86, 244, 184, 64]],
}
const ENGINES: Dictionary = { # `info` is where the number, the name's end, the species, the level and the ID go; `player` the player's window and its right edge.
	&"ruby": {"dim": 0x735F, "ink": [15, 8], "dark": [1, 8, 15], "info": [Vector2i(32, 120), Vector2i(134, 120), Vector2i(134, 120), Vector2i(56, 136), Vector2i(104, 136)], "player": Rect2i(2, 3, 13, 6), "rows": [Vector2i(0, 0), Vector2i(0, 16), Vector2i(0, 32)], "edge": 104, "pictures": [0, 1], "goal": 160, "songs": [436, 55, 105], "welcome": 128, "text": Rect2i(3, 15, 24, 4), "says": Vector2i(8, 0)},
	&"firered": {"dim": 0x7716, "ink": [1, 2], "dark": [2, 3, 1], "info": [Vector2i(32, 121), Vector2i(144, 121), Vector2i(144, 121), Vector2i(48, 137), Vector2i(112, 137)], "player": Rect2i(2, 2, 17, 6), "rows": [Vector2i(4, 3), Vector2i(4, 18), Vector2i(4, 32)], "edge": 130, "pictures": [135, 136], "goal": 192, "songs": [286, 48, 98], "welcome": 121},
	&"emerald": {"dim": 0x63B0, "ink": [1, 2], "dark": [2, 3, 1], "info": [Vector2i(32, 121), Vector2i(144, 121), Vector2i(144, 121), Vector2i(52, 137), Vector2i(120, 137)], "player": Rect2i(2, 2, 14, 6), "rows": [Vector2i(0, 1), Vector2i(0, 17), Vector2i(0, 33)], "edge": 112, "pictures": [71, 72], "goal": 192, "songs": [436, 55, 105], "welcome": 121},
}

var state: State = State.FADE_IN
var team: Array = [] # Rows of [method record].
var wants_save: bool = false # The host must save now, then call [method saved].
var _options: Dictionary
var _assets: Gen3Assets
var _look: Dictionary
var _random := Gen3Random.new()
var _box: Gen3SceneBox
var _inks := PackedInt32Array()
var _shown: int = 0
var _wait: int = 0
var _places: Array[Vector2i] = []
var _animated: int = 0
var _band: Array[int] = BAND.duplicate()
var _confetti: Array[Dictionary] = []
var _player_x: int = 120
var _words: Image
var _title: Image


func _init(game_data: GameData, options: Dictionary = {}) -> void: # Options: `party`, `player_name`, `gender`, `trainer_id`, `play_time`, `national_dex` (default true), `save` (default true) and `frame`.
	super(game_data)
	_options = options
	_assets = data.gen3_assets(&"hall_of_fame")
	_look = ENGINES[engine]
	_inks = colors_of("text_palette", ui)
	team = record(options.get("party", []))
	fade(0, 16, 0)


static func record(party: Array) -> Array: # What the save keeps of a team, `HallofFameMon` by `HallofFameMon`.
	return party.map(func(mon: Dictionary) -> Dictionary:
		return {"species": int(mon["species"]), "personality": int(mon.get("personality", 0)), "ot_id": int(mon.get("ot_id", 0)), "level": int(mon.get("level", 1)), "nickname": String(mon.get("nickname", "")), "egg": bool(mon.get("egg", false))})


func saved(_ok: bool) -> void: # The engine goes on either way.
	if not wants_save:
		return
	wants_save = false
	play(_look["songs"][1])
	_wait = 33
	state = State.STORED


func _step() -> void:
	_wait = maxi(_wait - 1, 0)
	_animated = maxi(_animated - 1, 0)
	if state < State.CHEER:
		_step_team()
	else:
		_step_player()
	_step_confetti()


func _step_team() -> void:
	match state:
		State.FADE_IN:
			if not fading():
				music(_look["songs"][0])
				state = State.SAVING if bool(_options.get("save", true)) else State.ENTER
				if state == State.SAVING:
					_say("saving")
					wants_save = true
		State.STORED:
			if _wait == 0:
				state = State.ENTER
		State.ENTER:
			_words = null
			_box = null
			if team.is_empty():
				_cheer()
				return
			_places.append(_place(_shown, 0))
			state = State.SLIDE
		State.SLIDE: _slide()
		State.ANIMATE:
			if _wait == 0:
				_present()
		State.SHOW:
			if _wait == 0:
				_shown += 1
				if _shown < team.size():
					state = State.ENTER
				else:
					_cheer()


func _place(index: int, half: int) -> Vector2i: # Its start for [param half] 0, its goal for 1.
	var row: Array = (PLACES[&"ruby"] if engine == &"ruby" else PLACES[&"firered"])[index if team.size() > HALF else index + 6]
	var low: int = 10 if half == 1 and engine == &"emerald" and bool(team[index]["egg"]) else 0
	return Vector2i(row[half * 2], int(row[half * 2 + 1]) + low)


func _slide() -> void:
	var goal: Vector2i = _place(_shown, 1)
	var at: Vector2i = _places[_shown]
	if at == goal:
		_arrive()
		return
	for part: Array in [[Vector2i.AXIS_X, 15], [Vector2i.AXIS_Y, 10]]:
		at[part[0]] += signi(goal[part[0]] - at[part[0]]) * mini(part[1], absi(goal[part[0]] - at[part[0]]))
	_places[_shown] = at


func _arrive() -> void:
	if not bool(team[_shown]["egg"]):
		cry(int(team[_shown]["species"]))
	if engine == &"emerald":
		_animated = ANIMATED
		_wait = ANIMATED
		state = State.ANIMATE
	else:
		_present()


func _present() -> void:
	_words = _info(team[_shown])
	_wait = SHOWN + 1
	state = State.SHOW


func _cheer() -> void:
	_words = _layer(func(image: Image) -> void:
		var text: PackedByteArray = _assets.bytes("welcome")
		write(image, Vector2i((Gen3Canvas.SIZE.x - font.width(text, Gen3Font.NORMAL)) / 2, _look["welcome"]), text, _inks, _look["ink"]))
	play(_look["songs"][2])
	_wait = CHEERING + 1
	state = State.CHEER


func _step_player() -> void:
	match state:
		State.CHEER:
			var left: int = _wait - 1
			if left & 3 == 0 and left > CONFETTI_END:
				_throw()
			if _wait == 0:
				_words = null
				_band = [0, 7]
				state = State.BORDER
		State.BORDER:
			if _band[1] < 16:
				_band[1] += 1
			else:
				_wait = SHOWN + 1
				state = State.POSE
		State.POSE:
			if _wait > 0:
				return
			if _player_x != int(_look["goal"]):
				_player_x += 1
				return
			_words = _layer(_draw_player)
			_say("champion")
			state = State.INFO
		State.INFO:
			if hit(PokeButton.A):
				fade_music(4)
				fade(8, 0, 16)
				state = State.LEAVE
		State.LEAVE:
			if not fading():
				finish({"team": team})


func _throw() -> void: # `CreateHofConfettiSprite`.
	var x: int = _random.next() % Gen3Canvas.SIZE.x
	var y: int = -(_random.next() % 8)
	_confetti.append({"at": Vector2i(x, y), "cel": _random.next() % CONFETTI, "extra": 0 if _random.next() & 3 else 1, "drop": 0, "sway": 0, "angle": 0})


func _step_confetti() -> void:
	_confetti = _confetti.filter(func(piece: Dictionary) -> bool: return piece["drop"] <= 120)
	for piece: Dictionary in _confetti:
		piece["drop"] += 1 + int(piece["extra"])
		piece["sway"] = (_random.next() % 4 + 8) * int(Gen3ObjectEvents.SINE[int(piece["angle"]) & 0xFF]) / 256
		piece["angle"] += 4


func _say(text: String) -> void:
	if engine != &"ruby":
		_box = Gen3SceneBox.dialogue(self)
		_box.start(_assets.bytes(text), 0)
		return
	var canvas := Gen3Canvas.new(0)
	canvas.frame(window_frame(int(_options.get("frame", 0))), _look["text"], _inks[_look["dark"][2]])
	_box = Gen3SceneBox.plain(self, _look["text"], _inks, _look["dark"], {"top": _look["says"] if text == "champion" else Vector2i.ZERO, "frame": canvas.image})
	_box.start(_assets.bytes(text), 0)


func _layer(paint: Callable) -> Image:
	var image: Image = Image.create_empty(Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y, false, Image.FORMAT_RGBA8)
	paint.call(image)
	return image


func _info(mon: Dictionary) -> Image: # `HallOfFame_PrintMonInfo`.
	return _layer(func(image: Image) -> void:
		var at: Array = _look["info"]
		var nickname: String = mon["nickname"]
		var width: int = font.width(Gen3Text.encode(nickname), Gen3Font.NORMAL)
		if mon["egg"]:
			var left: int = (at[1].x - width / 2) if engine != &"emerald" else (Gen3Canvas.SIZE.x - width) / 2
			write(image, Vector2i(left if engine != &"ruby" else 72, at[1].y), nickname, _inks, _look["ink"])
			return
		var x: int = write(image, at[0], _assets.bytes("number"), _inks, _look["ink"])
		write(image, Vector2i(x, at[0].y), _dex_number(int(mon["species"])), _inks, _look["ink"])
		write(image, Vector2i(72 if engine == &"ruby" else at[1].x - width, at[1].y), nickname, _inks, _look["ink"])
		write(image, at[2], _species_text(mon), _inks, _look["ink"])
		x = write(image, at[3], _assets.bytes("level"), _inks, _look["ink"])
		write(image, Vector2i(x, at[3].y), str(int(mon["level"])), _inks, _look["ink"], {"cell": 6} if engine == &"ruby" else {})
		x = write(image, at[4], _assets.bytes("id"), _inks, _look["ink"])
		write(image, Vector2i(x, at[4].y), "%05d" % (int(mon["ot_id"]) & 0xFFFF), _inks, _look["ink"]))


func _dex_number(species: int) -> String: # `SpeciesToPokedexNum`.
	var number: int = species
	if not bool(_options.get("national_dex", true)):
		number = species if engine == &"firered" and species <= 151 else 0 if engine == &"firered" else int(data.species(species).get("hoenn_number", 0))
		if number > 202:
			number = 0
	return "%03d" % number if number > 0 else "???"


func _species_text(mon: Dictionary) -> PackedByteArray:
	var species: int = mon["species"]
	var out: PackedByteArray = filled(PackedByteArray([SLASH, Gen3Text.PLACEHOLDER, 1]), {1: String(data.species(species)["name"])})
	var gender: int = Gen3Mon.gender_of(data, species, mon["personality"])
	if engine == &"ruby":
		out.append(0)
	if species not in NIDORAN and gender != Gen3Mon.GENDERLESS:
		out.append(MALE if gender == Gen3Mon.GENDER_MALE else FEMALE)
	return out


func _draw_player(image: Image) -> void: # `HallOfFame_PrintPlayerInfo`.
	var window: Rect2i = _look["player"]
	var canvas := Gen3Canvas.new(0)
	canvas.frame(window_frame(-1 if engine == &"firered" else int(_options.get("frame", 0))), window, _inks[_look["dark"][2]])
	image.blend_rect(canvas.image, Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
	var values: Array = [String(_options.get("player_name", "")), "%05d" % (int(_options.get("trainer_id", 0)) & 0xFFFF), _time()]
	for index: int in 3:
		var at: Vector2i = window.position * 8 + _look["rows"][index]
		write(image, at, _assets.bytes(["name", "player_id", "time"][index]), _inks, _look["dark"])
		var width: int = font.width(Gen3Text.encode(values[index]), Gen3Font.NORMAL)
		write(image, Vector2i(window.position.x * 8 + int(_look["edge"]) - width, at.y), values[index], _inks, _look["dark"])


func _time() -> String:
	var text: String = played(_options.get("play_time", 0), engine == &"ruby")
	return text.lpad(5, "0") if engine == &"emerald" else text


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(cached("paper", func() -> Image: return _ground(2, [0, 20])), Vector2i.ZERO)
	if engine == &"ruby":
		_draw_team(canvas, true)
	if _band[1] < 16:
		for rows: Array in [[0, HIGH_ROWS / 8], [LOW_ROW / 8, 6]]:
			Gen3Light.mix(canvas.image, cached(rows, func() -> Image: return _band_tiles(rows)), Vector2i(0, int(rows[0]) * 8), _band[0], _band[1])
	if engine != &"ruby":
		_draw_team(canvas, true)
	_draw_team(canvas, false)
	if state >= State.POSE:
		centered(canvas, Gen3Pictures.trainer(data, _look["pictures"][clampi(int(_options.get("gender", 0)), 0, 1)]), Vector2i(_player_x, 72))
	if _title != null:
		canvas.draw(_title, Vector2i.ZERO)
	if _words != null:
		canvas.draw(_words, Vector2i.ZERO)
	if _box != null:
		_box.draw(canvas)
	for piece: Dictionary in _confetti:
		var cel: int = piece["cel"]
		centered(canvas, cached(["confetti", cel], func() -> Image: return Gen3Canvas.tiles(_assets.bytes("confetti"), colors_of("confetti_palette", _assets), 1, cel, 1)), piece["at"] + Vector2i(piece["sway"], piece["drop"]))
	return shaded(canvas)


func _ground(tile: int, rows: Array) -> Image:
	var cell: Image = _tile(tile, 1)
	var out: Image = Image.create_empty(Gen3Canvas.SIZE.x, int(rows[1]) * 8, false, Image.FORMAT_RGBA8)
	for index: int in 30 * int(rows[1]):
		out.blit_rect(cell, Rect2i(0, 0, 8, 8), Vector2i(index % 30, index / 30) * 8)
	return out


func _band_tiles(rows: Array) -> Image:
	return _ground(1, rows)


func _tile(first: int, count: int) -> Image:
	return Gen3Canvas.tiles(_assets.bytes("tiles"), colors_of("palette", _assets, true), count, first, count)


func _dim(index: int) -> bool:
	return state > State.CHEER or (state < State.CHEER and index != _shown)


func _draw_team(canvas: Gen3Canvas, dim: bool) -> void:
	var order: Array = range(_places.size())
	if engine != &"ruby":
		order.reverse()
	for index: int in order:
		if _dim(index) == dim:
			var second: int = 1 if index == _shown and _animated > 0 else 0
			var sprite: Image = cached(["mon", index, second], func() -> Image: return Gen3Pictures.mon(data, team[index], false, second))
			centered(canvas, tinted(["mon", index, second], sprite, DIM if dim else 0, _look["dim"]), _places[index])
