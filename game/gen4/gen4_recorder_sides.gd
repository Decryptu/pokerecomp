class_name Gen4RecorderSides
extends RefCounted

## What the Vs. Recorder's first screen says of a battle: the teams that fought in it (`ov62_02233B50`), or the profile
## of whoever kept it (`ov62_02231C78`).

const TEAMS_MAP: int = 82
const PAIRS_MAP: int = 81
const PROFILE_MAP: int = 80
const INKS := Vector2i(15, 13)
const NAME := Rect2i(4, 4, 24, 2)
const HALL := Rect2i(4, 6, 24, 4)
const STREAK := Rect2i(4, 11, 5, 2)
const BATTLES := Rect2i(4, 13, 5, 2)
const NUMBER := Rect2i(4, 21, 24, 2)
const MONTH := Rect2i(16, 8, 13, 2)
const PLACE := Rect2i(4, 11, 11, 2)
const COUNTRY := Rect2i(4, 13, 24, 2)
const REGION := Rect2i(4, 15, 24, 2)
const QUOTE := Rect2i(4, 17, 11, 2)
const QUOTED := Rect2i(4, 19, 24, 4)
const REGION_IN: int = 4
enum Said { STREAK = 9, BATTLES = 10, NUMBER = 11, LATER_NUMBER = 12, PROFILE = 13, MONTH = 15, PLACE = 16, QUOTE = 17, NOWHERE = 21, COUNTRY = 22, REGION = 23, HALL = 132 }

const MONTHS: Dictionary = {&"platinum": 414, &"heartgold": 239} ## Text banks,
const COUNTRIES: Dictionary = {&"platinum": 694, &"heartgold": 798}
const REGIONS: Array[int] = [9, 12, 28, 36, 43, 77, 193, 70, 71, 219, 94, 101, 103, 156, 166, 172, 199, 220] ## and before the last one that of each of these countries.

const ICONS_ROW: int = 5
const ICON: int = 1 ## Its sequence.
const ICON_IN := Vector2i(8, -12)
const TEAMS: Array[Vector2i] = [Vector2i(11, 13), Vector2i(14, 13), Vector2i(17, 13), Vector2i(20, 13), Vector2i(23, 13), Vector2i(26, 13),
	Vector2i(3, 19), Vector2i(6, 19), Vector2i(9, 19), Vector2i(12, 19), Vector2i(15, 19), Vector2i(18, 19)]
const PAIRS: Array[Vector2i] = [Vector2i(3, 17), Vector2i(6, 17), Vector2i(9, 17), Vector2i(5, 20), Vector2i(8, 20), Vector2i(11, 20),
	Vector2i(18, 17), Vector2i(21, 17), Vector2i(24, 17), Vector2i(20, 20), Vector2i(23, 20), Vector2i(26, 20)]
const PAIR: int = 3
const FAVOURITE_AT := Vector2i(76, 60)
const TRAINER_AT := Vector2i(40, 60)
const TRAINERS: StringName = &"wifi2dchar"
const TRAINER_ROW: int = 4
const TRAINER_CELLS: Array[int] = [9, 10]
const PLAYERS: Array[Vector2i] = [Vector2i(14, 13), Vector2i(16, 15)] ## Pictures and their colours, by gender.
const LOOKS: int = 16
const FIRST_LOOK: int = 17 ## Colours and a picture for each.

var _page: Gen4RecorderPage
var _surface: Gen4Surface
var _windows: Array[Gen4Window] = []
var _sprites: Array[Gen4Sprite] = []


func _init(page: Gen4RecorderPage) -> void:
	_page = page
	_surface = page.first
	_surface.sprite_colours.put(Gen4Pics.icon_colours(page.data), ICONS_ROW * Gen4Palette.ROW)


func clear() -> void:
	for made: Array in [_windows, _sprites]:
		for each: Node in made:
			_page.discard(each)
		made.clear()


func reveal() -> void: ## The background comes first.
	for sprite: Gen4Sprite in _sprites:
		sprite.visible = true


func teams(video: Dictionary) -> int: ## Answers the map to be under them.
	_write(NAME, _page.text(Gen4Recorder.OWNER, {0: _page.recorder.profile(video)["name"]}))
	_write(HALL, _page.text(Said.HALL + int(video["kind"])), 0)
	if int(video["streak"]) > 0:
		_write(STREAK, _page.text(Said.STREAK, {0: str(int(video["streak"]))}))
		_write(BATTLES, _page.text(Said.BATTLES))
	_write(NUMBER, _number(int(video["number"])))
	var pairs: bool = Gen4Recorder.in_pairs(video)
	var shown: Array[Array] = _placed(video["team"], PAIR if pairs else Gen4State.MOST_PARTY)
	for place: int in shown.size():
		if not shown[place].is_empty():
			_add_icon(shown[place][0], shown[place][1], false, (PAIRS if pairs else TEAMS)[place] * Nds2d.TILE + ICON_IN, shown.size() - place)
	return PAIRS_MAP if pairs else TEAMS_MAP


static func _placed(team: Array, of: int) -> Array[Array]: ## Each party's Pokémon without the gaps between them.
	var out: Array[Array] = []
	for first: int in range(0, team.size(), of):
		var there: Array = team.slice(first, first + of).filter(func(row: Array) -> bool: return int(row[0]) > 0)
		for index: int in of:
			out.append(there[index] if index < there.size() else [])
	return out


func _number(number: int) -> String:
	var group: int = 100000
	var most: int = number / group / group
	var entry: int = Said.LATER_NUMBER if most / 10 % 10 == 0 and number != 0 else Said.NUMBER
	return _page.text(entry, {0: "%02d" % (most % 100), 1: "%05d" % (number / group % group), 2: "%05d" % (number % group)})


func profile(video: Dictionary) -> int:
	var who: Dictionary = _page.recorder.profile(video)
	_write(NAME, _page.text(Said.PROFILE, {0: who["name"]}))
	_write(MONTH, _page.text(Said.MONTH, {0: _page.data.gen4_text(MONTHS[_family()])[clampi(int(who["month"]), 1, 12) - 1]}))
	_write(PLACE, _page.text(Said.PLACE))
	_write_place(int(who["country"]), int(who["region"]))
	_write(QUOTE, _page.text(Said.QUOTE))
	_write(QUOTED, _page.recorder.quote(who, _page.data), 0)
	_add_trainer(who, video.is_empty() or not video.has("name"))
	if int(who["species"]) > 0:
		_add_icon(int(who["species"]), int(who["form"]), bool(who["egg"]), FAVOURITE_AT, 0)
	return PROFILE_MAP


func _family() -> StringName:
	return Gen4Layout.family(_page.data.id)


func _write_place(country: int, region: int) -> void:
	var bank: int = COUNTRIES[_family()]
	var countries: PackedStringArray = _page.data.gen4_text(bank)
	if country <= 0 or country >= countries.size():
		_write(COUNTRY, _page.text(Said.NOWHERE), 0)
		return
	_write(COUNTRY, _page.text(Said.COUNTRY, {0: countries[country]}), 0)
	var regions: PackedStringArray = _page.data.gen4_text(bank - REGIONS.size() + REGIONS.find(country)) if country in REGIONS else PackedStringArray()
	if region > 0 and region < regions.size():
		_write(REGION, _page.text(Said.REGION, {0: regions[region]}), REGION_IN)


func _write(area: Rect2i, words: String, x: int = -1) -> void: ## In the middle without an [param x].
	var out: Gen4Window = _surface.window(2, area, Gen4RecorderPage.PAPER_ROW)
	out.colours(INKS.x, INKS.y, 0)
	if x < 0:
		out.write_centred(Gen4Font.of(_page.data), words)
	else:
		out.write(Gen4Font.of(_page.data), words, x)
	_windows.append(out)


func _add_icon(species: int, form: int, egg: bool, at: Vector2i, order: int) -> void:
	_add(Gen4Pics.icon(_page.data, species, form, egg), at, order, ICONS_ROW + Gen4Pics.icon_row(_page.data, species, form, egg))


func _add_trainer(who: Dictionary, own: bool) -> void:
	var look: int = int(who["appearance"]) if int(who["appearance"]) < LOOKS else 0
	var members: Vector2i = PLAYERS[clampi(int(who["gender"]), 0, 1)] if own else Vector2i(FIRST_LOOK + 1, FIRST_LOOK) + Vector2i.ONE * 2 * look
	_surface.sprite_colours.load(_page.files, TRAINERS, members.y, TRAINER_ROW, 1)
	_add(Gen4Cells.open(_page.files, TRAINERS, members.x, TRAINER_CELLS[0], TRAINER_CELLS[1]), TRAINER_AT, 1, TRAINER_ROW)


func _add(cells: Gen4Cells, at: Vector2i, order: int, row: int) -> void:
	var out: Gen4Sprite = _surface.sprite(cells, ICON, at, 0, order)
	out.row = row
	out.visible = false
	_sprites.append(out)
