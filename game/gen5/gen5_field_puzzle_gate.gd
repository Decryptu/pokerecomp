class_name Gen5FieldPuzzleGate
extends Gen5FieldPuzzle
## The board in a gate: up to seven lines of news run over it, one behind the other, and scripts have the camera look at them (`field_gimmick_gate.c`).

enum Slot { DATE, WEATHER, SWARM, NEWS, WEEKDAY = 6 }

const MODELS: StringName = &"field_gimmick_gate"
const BOARDS: StringName = &"field_gimmick_gate_zone_data" ## `{zone, version, place, way, lines[19], places[4], picture, on}`, words.
const NEWS: StringName = &"gate_boards" ## `{version, flag, once, line, kind, zones[4]}`
const SCENE: int = 1
const PICTURES: int = 7 ## Its first animation that is not a line's.
const TEXTURE: String = "gelboard_%d"
const TILES: int = 128
const LETTER: int = 13
const TEXT_AT := Vector2i(8 * 14, 1)
const TEXT_ENDS: int = 8 * LETTER ## Past its width, when the last of a line is gone;
const GAP: int = 3 * LETTER ## and when the next one follows.
const ACROSS: float = TILES * 8.0
const INKS := Vector2i(3, 2)
const SHADES: Array[String] = ["0000c618730d1f02", "00000821730d1f02", "0000c618f30d1f03", "00000821f30d1f03"]
const SHADE_FRAMES: int = 8
const LINES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 38, Gen5Layout.SECOND: 43} ## Of `msg`,
const MONTHS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 278, Gen5Layout.SECOND: 480}
const WEATHERS: Array[int] = [181, 182, 183, 184, 186, 187, 190, 191, 189, 188, 188, 188, 185, 188, 188]
const WEATHER_OF: int = 192 ## one place's, and from the next on so many places together.
const CHAMPION: int = 205 ## With one Pokémon.
const CLEARED: int = 0x960
const DAYS_NEWS: Array[int] = [9, 6, 3, 7, 4, 8, 5] ## Among the board's own lines, from Sunday on; two more follow it.
const DAYS_LAST: Array[int] = [18, 12, 13, 14, 15, 16, 17]
const LIST: int = 2 ## A kind of news of which three may be shown.
const VERSIONS: Dictionary[StringName, int] = {RomRegistry.WHITE: 20, RomRegistry.BLACK: 21, RomRegistry.WHITE2: 22, RomRegistry.BLACK2: 23}
const BLACK_GATES: Array[int] = [375, 379]
const ICIRRUS: int = 113
const ROUTE_8: int = 345
const TOLD: Array[int] = [Gen5ZoneWeather.THUNDERSTORM, Gen5ZoneWeather.GUSTY_RAIN, Gen5ZoneWeather.DIAMOND_DUST] ## The weathers of Icirrus that make news.
const EAST: int = 3
const CLOSE: Dictionary = {"pitch": 0xEE5, "distance": 134.0}
const TO_BOARD: int = 108
const UP: int = 27
const KEYS: Array[int] = [PokeButton.LEFT, PokeButton.RIGHT, PokeButton.DOWN, PokeButton.B]

var _board: PackedByteArray
var _words: PackedStringArray
var _order: Array[int] = [] ## The slots in use.
var _lengths: Dictionary[int, Vector2] = {} ## By slot: pictures until the next may come, and until it is gone.


func enter() -> void:
	_board = _own_board()
	lay(MODELS, SCENE)
	place(0, Vector3(_word(2), _word(3), _word(4))).turn = Basis(Vector3.UP, [PI, 0.0, -PI / 2.0, PI / 2.0][_word(5)])
	things[0].play(PICTURES + _word(29), true)
	if _word(30) == 0:
		return
	_words = Gen5Text.bank(field.files.member(&"msg", LINES[field.family]))
	for flag: Variant in kept.get("news", []):
		field.state.set_flag(int(flag))
	_gather()
	if not _order.is_empty():
		things[0].play(_order[0])


func _word(index: int) -> int:
	return _board.decode_u32(index * 4)


func _own_board() -> PackedByteArray:
	for index: int in field.files.count(BOARDS):
		var row: PackedByteArray = field.files.member(BOARDS, index)
		if row.decode_u32(0) == field.zone and row.decode_u32(4) in [0, VERSIONS[field.data.id]]:
			var other: bool = field.family == Gen5Layout.SECOND and field.zone in BLACK_GATES
			other = other and Gen5Keys.city(field.state, field.data.id) == Gen5Keys.City.BLACK
			return field.files.member(BOARDS, index + int(other))
	return PackedByteArray()


# The lines.


func _gather() -> void: ## `GimmickGate_SetupMessages`
	var news: Array[String] = _champion()
	if news.is_empty():
		news = _news()
	if news.is_empty():
		_general()
		for index: int in 3:
			_show(Slot.NEWS + index, _words[_word(6 + DAYS_NEWS[_weekday()] + index)])
	else:
		for index: int in news.size():
			_show(Slot.NEWS + index, news[index])
		_general()
	_show(Slot.WEEKDAY, _words[_word(6 + DAYS_LAST[_weekday()])])


func _general() -> void:
	var swarm: int = Gen5Wild.swarm(field).get("zone", -1)
	if swarm >= 0 and not (swarm == ROUTE_8 and field.season() == Gen5FieldClock.Season.WINTER):
		_show(Slot.SWARM, Gen4Text.filled(_words[_word(8)], {0: _place_name(swarm)}))
	var now: Dictionary = field.clock.now.call()
	var month: String = Gen5Text.message(field.files.member(&"msg", MONTHS[field.family]), int(now.month) - 1)
	_show(Slot.DATE, Gen4Text.filled(_words[_word(6)], {0: month, 1: now.day, 2: "%02d" % (int(now.year) % 100)}))
	var places: Dictionary = {}
	for zone: int in _places():
		places[places.size()] = Gen4Text.filled(_words[WEATHER_OF], {0: _place_name(zone), 1: _words[WEATHERS[Gen5ZoneWeather.of(field, zone)]]})
	_show(Slot.WEATHER, Gen4Text.filled(_words[WEATHER_OF + places.size()], places))


func _weekday() -> int:
	return int(field.clock.now.call().weekday)


func _place_name(zone: int) -> String:
	return field.host.word(&"locations", int(field.header_of(zone).label))


func _places() -> Array[int]: ## Those with a storm, or the board's own.
	var out: Array[int] = []
	var wanderer: int = field.roamers.zone_of(int(field.data.id == RomRegistry.BLACK)) if field.family == Gen5Layout.FIRST else -1
	if wanderer >= 0:
		out.append(wanderer)
	if Gen5ZoneWeather.of(field, ICIRRUS) in TOLD:
		out.append(ICIRRUS)
	for index: int in 4:
		if out.size() == index and _is_zone(_word(25 + index)):
			out.append(_word(25 + index))
	return out


func _is_zone(number: int) -> bool:
	return not field.header_of(number).is_empty()


func _champion() -> Array[String]:
	var hall: Array = field.state.extra.get("hall_of_fame", [])
	if not field.state.flag(CLEARED) or hall.is_empty() or field.clock.seconds() > int(field.memory.get(Gen5FieldStory.CROWNED, 0)) + Gen5FieldStory.CELEBRATED:
		return []
	var names: Dictionary = {6: field.state.player_name}
	for mon: Dictionary in hall.back().team:
		names[names.size() - 1] = field.host.word(&"species_names", int(mon.species))
	return [Gen4Text.filled(_words[CHAMPION + names.size() - 2], names)]


func _news() -> Array[String]: ## What the story has a flag for, shown once each.
	var out: Array[String] = []
	var told: Array = []
	for index: int in field.files.count(NEWS):
		var row: PackedInt32Array = field.files.member(NEWS, index).to_int32_array()
		var zones: PackedInt32Array = row.slice(5)
		var here: bool = field.zone in zones or not Array(zones).any(_is_zone)
		if not here or not field.state.flag(row[1]) or row[0] not in [0, VERSIONS[field.data.id]]:
			continue
		out.append(_words[row[3]])
		told.append(row[1])
		if row[2] == 1:
			field.state.set_flag(row[1], false)
		if row[4] != LIST or out.size() == 3:
			break
	kept["news"] = told
	return out


func _show(slot: int, text: String) -> void:
	var font: Gen4Font = Gen5Font.of(field.data)
	things[0].painted[TEXTURE % (slot + 1)] = Gen5Plate.lettered(font, text, TILES, INKS, TEXT_AT, SHADES[slot % SHADES.size()].hex_decode())
	var width: int = font.text_width(text) + Gen4Text.plain(text).length()
	_lengths[slot] = Vector2(width + GAP, width + TEXT_ENDS) / ACROSS * things[0].motions[slot].frames
	things[0].motions[slot].rest()
	_order.append(slot)


func step() -> void:
	super()
	for index: int in _order.size():
		var motion: Gen5Thing.Motion = things[0].motions[_order[index]]
		if motion.paused:
			continue
		var length: Vector2 = _lengths[_order[index]]
		var next: Gen5Thing.Motion = things[0].motions[_order[(index + 1) % _order.size()]]
		if motion.at > length.x and next.paused and motion.at - 1.0 <= length.x:
			next.start()
		if motion.at > length.y or motion.ended:
			motion.rest()
		var shade: int = int(motion.at) / SHADE_FRAMES % SHADES.size()
		things[0].painted[TEXTURE % (_order[index] + 1)].like = TEXTURE % (shade + 1)


# A closer look.


func gimmick_gate_view_board(values: PackedInt32Array) -> void:
	var camera: Gen5FieldCamera = field.camera
	var was: Dictionary = {"pitch": camera.pitch, "yaw": camera.yaw, "distance": camera.distance, "offset": camera.offset}
	var aside: bool = _word(5) == EAST
	field.sound(&"SEQ_SE_MESSAGE")
	camera.go(CLOSE.merged({"yaw": 0x3FFF if aside else 0, "offset": Vector3(-TO_BOARD, UP, 0) if aside else Vector3(0, UP, -TO_BOARD)}), values[0])
	while camera.moving():
		await field.passed
	while not KEYS.any(field.pad.hit):
		await field.passed
	camera.go(was, values[0])
	while camera.moving():
		await field.passed


func rail_board_camera(values: PackedInt32Array) -> void: ## Black and White's name for it.
	await gimmick_gate_view_board(values)
