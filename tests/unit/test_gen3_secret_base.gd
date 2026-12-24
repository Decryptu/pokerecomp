extends GutTest # A made-up base of 8x8 cells, its player on (3, 3). DESK covers three cells by two and holds dolls on its upper row; MAT covers one and is walked over.

const HOENN: Array[StringName] = [RomRegistry.RUBY, RomRegistry.EMERALD]
const DESK: int = 1
const MAT: int = 60
const DOLL: int = 95
const BIG_DOLL: int = 111
const ROWS: Dictionary = {DESK: ["DESK", Gen3Decor.Permission.SOLID_FLOOR, 9, 0], MAT: ["MAT", Gen3Decor.Permission.PASS_FLOOR, 0, 4],
	DOLL: ["DOLL", Gen3Decor.Permission.SPRITE, 0, 6], BIG_DOLL: ["BIG DOLL", Gen3Decor.Permission.SPRITE, Gen3Decor.TALL, 6]}
const TILES: Dictionary = {DESK: [1, 1, 1, 2, 2, 2], MAT: [3]}
const ATTRIBUTES: Array[int] = [0, 0x1000 | Gen3Decor.MB_LARGE_STAND, 0x1000 | Gen3Decor.MB_IMPASSABLE, Gen3Decor.MB_SMALL_STAND]
const OFFSET := Gen3Decor.MAP_OFFSET
const A: int = PokeButton.A
const B: int = PokeButton.B
const UP: int = PokeButton.UP
const DOWN: int = PokeButton.DOWN
const LEFT: int = PokeButton.LEFT

var field: Gen3FieldScreen
var events: Gen3EventData
var decor: Gen3Decor


func _texts(lines: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for line: String in lines:
		out.append_array(Gen3Text.encode(line))
	return out


func _live(game: StringName = RomRegistry.EMERALD, map_type: int = Gen3Decor.MAP_TYPE) -> void:
	var data: Gen3FieldFixture = Gen3FieldFixture.cartridge_with_maps(game)
	var table: PackedByteArray = Gen3FieldFixture._blank(Gen3FieldAssets.DECOR_COUNT * Gen3FieldAssets.DECOR_BYTES)
	var tiles: PackedByteArray = Gen3FieldFixture._blank(Gen3FieldAssets.DECOR_COUNT * Gen3FieldAssets.DECOR_TILES * 2)
	for id: int in ROWS:
		var name: PackedByteArray = Gen3Text.encode(ROWS[id][0])
		for at: int in name.size():
			table[id * Gen3FieldAssets.DECOR_BYTES + 1 + at] = name[at]
		for at: int in 3:
			table[id * Gen3FieldAssets.DECOR_BYTES + 17 + at] = ROWS[id][at + 1]
		for at: int in TILES.get(id, []).size():
			tiles.encode_u16((id * Gen3FieldAssets.DECOR_TILES + at) * 2, TILES[id][at])
	data.sections[&"field"] = Gen3Assets.from_runs({"decorations": table, "decor_tiles": tiles, "decor_kinds": _texts(range(8).map(func(at: int) -> String: return "KIND %d" % at)),
		"decor_actions": _texts(["PLACE", "STORE", "TOSS", "LEAVE"]), "decor_action_notes": _texts(["1", "2", "3", "4"]), "list_end": _texts(["EXIT"])})
	var attributes := PackedByteArray()
	attributes.resize(ATTRIBUTES.size() * 2)
	for at: int in ATTRIBUTES.size():
		attributes.encode_u16(at * 2, ATTRIBUTES[at])
	data._world_tilesets["tilesets"]["2"] = (data._world_tilesets["tilesets"]["2"] as Dictionary).merged({"metatile_offset": Gen3Decor.SECONDARY, "attribute_tail": {"bytes": attributes}, "metatile_tail": {"bytes": Gen3FieldFixture._blank(ATTRIBUTES.size() * 16)}}, true)
	data._world_headers["0:0"]["map_type"] = map_type
	field = Gen3FieldScreen.open(data, 0, 0, Vector2i(3, 3))
	events = field.host.objects.events
	events.decorations.assign(ROWS.keys())
	decor = Gen3Decor.new(field.host.avatar)


func _tile(x: int, y: int) -> int:
	return field.host.objects.camera.grid.metatile_id_at(x + OFFSET.x, y + OFFSET.y)


func _run(special: String) -> void:
	field.host.secret_base.run(special)


func _open(options: Dictionary = {}) -> Gen3DecorationScreen:
	var data: Gen3FieldFixture = field.data
	data.sections[&"mart_ui"] = Gen3Assets.from_runs({"decor_menu_palette": Gen3FieldFixture._blank(0x20), "decor_marks": Gen3FieldFixture._blank(0x40)})
	data.sections[&"bag_ui"] = Gen3Assets.from_runs({"info_icons": Gen3FieldFixture._blank(0x2000), "arrows_palette": Gen3FieldFixture._blank(0x20)})
	var page := Gen3DecorationScreen.new(data, events, {"decor": Gen3Decor.new(field.host.avatar), "look": Callable(self, "_look")}.merged(options))
	Gen3MenuFixture.settle(page)
	return page


func _look() -> Image:
	return Image.create_empty(Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y, false, Image.FORMAT_RGBA8)


func _press(page: Gen3Screen, buttons: Array) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(page, button, 80)


func test_furniture_takes_bare_floor_away_from_the_player() -> void:
	_live()
	assert_true(decor.can_place(DESK, OFFSET + Vector2i(0, 6)))
	assert_false(decor.can_place(DESK, OFFSET + Vector2i(2, 4)), "its upper row is where the player stands")
	assert_true(decor.can_place(MAT, OFFSET + Vector2i(3, 3)), "a mat goes under their feet")
	decor.place(DESK, OFFSET + Vector2i(0, 6))
	assert_eq([_tile(0, 5), _tile(2, 5), _tile(0, 6), _tile(2, 6)], [0x201, 0x201, 0x202, 0x202])
	assert_false(decor.can_place(DESK, OFFSET + Vector2i(2, 7)), "over the first desk")
	assert_eq(events.base_decorations, [[DESK, 0, 6]])
	assert_eq(events.room_decorations, [])


func test_a_doll_stands_on_furniture_and_leaves_with_it() -> void:
	_live()
	assert_false(decor.can_place(DOLL, OFFSET + Vector2i(1, 5)), "not on the floor")
	decor.place(DESK, OFFSET + Vector2i(0, 6))
	decor.place(MAT, OFFSET + Vector2i(6, 1))
	assert_true(decor.can_place(DOLL, OFFSET + Vector2i(6, 1)))
	assert_false(decor.can_place(BIG_DOLL, OFFSET + Vector2i(6, 1)), "too big for a mat")
	assert_true(decor.can_place(BIG_DOLL, OFFSET + Vector2i(1, 5)))
	assert_false(decor.can_place(DOLL, OFFSET + Vector2i(1, 6)), "the front of the desk holds nothing")
	decor.place(DOLL, OFFSET + Vector2i(1, 5))
	assert_eq(decor.under(OFFSET + Vector2i(1, 5)), [[DOLL, 1, 5]])
	var taken: Array = decor.under(OFFSET + Vector2i(2, 6))
	assert_eq(taken, [[DESK, 0, 6], [DOLL, 1, 5]])
	decor.put_away(taken)
	assert_eq(events.base_decorations, [[MAT, 6, 1]])
	assert_eq([_tile(0, 5), _tile(2, 6), _tile(6, 1)], [0, 0, 0x203])


func test_the_view_stops_where_the_room_does() -> void:
	_live()
	var wide := Vector2i(3, 2)
	assert_true(decor.inside(OFFSET + Vector2i(5, 1), wide, Vector2i.RIGHT))
	assert_false(decor.inside(OFFSET + Vector2i(6, 1), wide, Vector2i.RIGHT))
	assert_false(decor.inside(OFFSET + Vector2i(-1, 1), wide, Vector2i.LEFT))
	assert_true(decor.inside(OFFSET + Vector2i(0, 1), wide, Vector2i.UP))
	assert_false(decor.inside(OFFSET + Vector2i(0, 0), wide, Vector2i.UP))
	assert_false(decor.inside(OFFSET + Vector2i(0, 8), wide, Vector2i.DOWN))


func test_every_spot_has_a_room_of_its_kind() -> void:
	_live()
	var maps: Array = []
	for tens: int in 24:
		events.current_secret_base = tens * 10 + 1
		_run("EnterSecretBase")
		assert_eq(field.host.warps.destination["group"], Gen3SecretBase.GROUP)
		maps.append(field.host.warps.destination["number"])
	assert_eq(maps.slice(0, 5), [0, 6, 12, 18, 1], "red caves, then the first brown one")
	maps.sort()
	assert_eq(maps, range(24))


func test_moving_out_sends_everything_back_to_the_pc() -> void:
	for game: StringName in HOENN:
		_live(game)
		events.current_secret_base = 41
		_run("SetPlayerSecretBase")
		_run("CheckPlayerHasSecretBase")
		assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 1)
		_run("IsCurSecretBaseOwnedByAnotherPlayer")
		assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 0)
		_run("EnterNewlyCreatedSecretBase")
		assert_eq([field.host.warps.destination["x"], field.host.warps.destination["y"]], [2, 3], "before a brown cave's computer")
		decor.place(DESK, OFFSET + Vector2i(0, 6))
		_run("MoveOutOfSecretBase")
		_run("CheckPlayerHasSecretBase")
		assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), 0)
		assert_eq([events.base_decorations, events.decorations.size()], [[], ROWS.size()])
		assert_eq(int(events.stats.get(Gen3SecretBase.STAT_MOVED, 0)), 1)


func test_a_base_is_furnished_again_on_the_way_in() -> void:
	_live()
	events.base_decorations.append_array([[DESK, 0, 6], [DOLL, 1, 5]])
	Gen3SecretBase.furnish(field.host.objects.camera, events, false)
	assert_eq([_tile(1, 5), _tile(1, 6)], [0x201, 0x202])


func test_the_menu_places_one_and_stores_it_again() -> void:
	for game: StringName in HOENN:
		_live(game)
		var page: Gen3DecorationScreen = _open()
		_press(page, [A, DOWN, DOWN, DOWN, DOWN, A, A])
		assert_true(field.host.avatar.object().invisible, "the view leaves the player")
		_press(page, [LEFT, DOWN, A, A])
		assert_eq(events.base_decorations, [[MAT, 2, 4]])
		assert_false(field.host.avatar.object().invisible)
		_press(page, [A, A])
		assert_eq(events.base_decorations.size(), 1, "it is out already")
		_press(page, [B, B, DOWN, A, LEFT, DOWN, A, A])
		assert_eq(events.base_decorations, [])
		_press(page, [A, B, A, B])
		assert_eq(page.result, {"action": "close"})


func test_a_no_leaves_the_decoration_in_hand() -> void:
	_live()
	var page: Gen3DecorationScreen = _open()
	_press(page, [A, A, A, A, A])
	assert_eq(events.base_decorations, [], "the player stands in the way of a desk")
	_press(page, [DOWN, DOWN, A, DOWN, A])
	assert_eq(events.base_decorations, [])
	_press(page, [LEFT, A, A])
	assert_eq(events.base_decorations, [[DESK, 2, 5]])


func test_throwing_away_asks_first_and_spares_what_is_out() -> void:
	_live()
	decor.place(DESK, OFFSET + Vector2i(0, 6))
	var page: Gen3DecorationScreen = _open()
	_press(page, [DOWN, DOWN, A, A, A, A])
	assert_has(events.decorations, DESK)
	_press(page, [B, DOWN, DOWN, DOWN, DOWN, A, A, DOWN, A])
	assert_has(events.decorations, MAT)
	_press(page, [A, A, A])
	assert_does_not_have(events.decorations, MAT)


func test_a_room_takes_dolls_alone() -> void:
	_live(RomRegistry.EMERALD, 8)
	assert_eq(decor.limit, Gen3Decor.ROOM_LIMIT)
	field.host.objects.camera.grid.set_metatile_id(OFFSET.x + 5, OFFSET.y + 3, 0x203)
	var page: Gen3DecorationScreen = _open()
	_press(page, [A, A, A])
	assert_true(page.talking, "a desk is refused")
	_press(page, [A, B, UP, UP, UP, A, A, PokeButton.RIGHT, PokeButton.RIGHT, A, A])
	assert_eq([events.base_decorations, events.room_decorations], [[], [[DOLL, 5, 3]]])


func test_the_trader_is_given_one_kept_in_the_pc() -> void:
	_live(RomRegistry.EMERALD, 8)
	events.base_decorations.append([DESK, 0, 6])
	var page: Gen3DecorationScreen = _open({"trade": true})
	_press(page, [A, A])
	assert_eq(page.result, {"decoration": 0xFFFF})
	page = _open({"trade": true})
	_press(page, [DOWN, DOWN, DOWN, DOWN, A, A])
	assert_eq(page.result, {"decoration": MAT})
	page = _open({"trade": true})
	_press(page, [B])
	assert_eq(page.result, {"decoration": 0})
