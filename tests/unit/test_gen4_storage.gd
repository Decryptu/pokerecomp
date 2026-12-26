extends Gen4BattleTest

const SURF: int = 57
const GRASS_MAIL: int = 137
const POTION: int = 17
const Says := Gen4Storage.Says


class Attic:
	extends Cartridge

	func gen4_text(_bank: int) -> PackedStringArray:
		var out := PackedStringArray()
		for entry: int in 80:
			out.append("LINE%d" % entry)
		return out

	func item(number: int) -> Dictionary:
		return {"name": "ITEM%d" % number, "pocket": 0, "hold_effect": 0}


var _data: Attic
var _state: Gen4State
var _storage: Gen4Storage


func before_each() -> void:
	_start(&"platinum")


func _start(id: StringName) -> void:
	_data = Attic.new()
	_data.id = id
	_data.members = {&"growtbl": [_growth()]}
	_state = Gen4State.new(id)
	_state.party.assign([fighter({"nickname": "FIRST"}), fighter({"nickname": "SECOND"})])
	_storage = Gen4Storage.new(_data, _state)


func _in_party(slot: int) -> Vector2i:
	return Vector2i(Gen4Storage.PARTY, slot)


func _fill(box: int, slot: int, more: Dictionary = {}) -> Vector2i:
	_state.boxes[box][slot] = _storage.boxed(fighter(more))
	return Vector2i(box, slot)


func test_a_new_game_has_eighteen_named_boxes_with_the_first_wallpapers() -> void:
	assert_eq([_state.boxes.size(), (_state.boxes[17] as Array).size(), _storage.current], [18, 30, 0])
	assert_eq([_storage.name_of(0), _storage.name_of(17)], ["LINE6", "LINE23"])
	assert_eq([_storage.wallpaper(15), _storage.wallpaper(16)], [15, 0])
	_storage.current = -1
	assert_eq(_state.extra["storage"]["current"], 17)


func test_every_family_numbers_the_wallpapers_that_are_gifts_its_own_way() -> void:
	for row: Array in [[&"diamond", 17, 17], [&"platinum", 25, 25], [&"heartgold", 33, 17]]:
		_start(row[0])
		_state.extra["storage"]["unlocked"] = 0b10
		assert_eq(_storage.gifts(), [17] as Array[int])
		_storage.paper(3, 17)
		assert_eq([_state.extra["storage"]["wallpapers"][3], _storage.wallpaper(3), _storage.colour_of(3)], [row[1], row[2], 17])


func test_the_boxes_turn_the_shorter_way() -> void:
	assert_eq([Gen4Storage.direction(0, 1), Gen4Storage.direction(0, 17), Gen4Storage.direction(16, 1), Gen4Storage.direction(0, 9)], [1, -1, 1, -1])


func test_a_box_heals_and_keeps_nothing_of_the_party() -> void:
	_state.party[0].merge({"hp": 3, "status": 8, "pp": [0, 1, 2], "pp_ups": [1, 0, 0]}, true)
	assert_eq(_storage.store(_in_party(0), 4), 0)
	var kept: Dictionary = _state.boxes[4][0]
	assert_eq([kept["nickname"], kept["hp"], kept["stats"][0], kept["status"], kept["pp"]], ["FIRST", 110, 110, 0, [12, 10, 10]])
	assert_eq(_state.party.size(), 1)


func test_one_that_only_leaves_the_party_for_a_moment_is_as_it_was() -> void:
	_state.party[0]["hp"] = 3
	_storage.lift(_in_party(0))
	assert_eq([_storage.hand["nickname"], _state.party.size()], ["FIRST", 1])
	assert_eq(_storage.put_down(_in_party(5)), _in_party(1), "it goes after the others")
	assert_eq([_state.party[1]["nickname"], _state.party[1]["hp"], _storage.hand], ["FIRST", 3, {}])


func test_one_out_of_a_box_is_made_anew() -> void:
	var place: Vector2i = _fill(0, 7, {"exp": 51 * 51 * 51})
	_state.boxes[0][7].merge({"level": 1, "hp": 1, "stats": [1, 1, 1, 1, 1, 1]}, true)
	_storage.lift(place)
	assert_eq(_storage.mon(place), {})
	_storage.put_down(_in_party(2))
	assert_eq([_state.party[2]["level"], _state.party[2]["hp"]], [51, _state.party[2]["stats"][0]])
	assert_gt(int(_state.party[2]["hp"]), 100)


func test_the_hand_swaps_with_the_party_and_with_a_box() -> void:
	var place: Vector2i = _fill(0, 0, {"nickname": "BOXED"})
	_storage.lift(place)
	_storage.swap(_in_party(1))
	assert_eq([_storage.hand["nickname"], _storage.hand_from_party, _state.party[1]["nickname"]], ["SECOND", true, "BOXED"])
	_fill(0, 1, {"nickname": "OTHER"})
	_storage.swap(Vector2i(0, 1))
	assert_eq([_storage.hand["nickname"], _storage.hand_from_party, _state.boxes[0][1]["nickname"]], ["OTHER", false, "SECOND"])


func test_only_the_party_keeps_what_a_juice_does() -> void:
	_start(&"heartgold")
	for slot: int in 2:
		_state.party[slot].merge({"aprijuice": [slot, 0, 0, 0, 9], "mood": 40}, true)
	_storage.move(_in_party(0), _in_party(1))
	_storage.move(_in_party(0), _in_party(2))
	assert_eq(_state.party.map(func(row: Dictionary) -> Array: return [row["nickname"], row["aprijuice"][0], row["mood"]]), [["FIRST", 0, 40], ["SECOND", 1, 40]])
	_storage.move(_fill(0, 0, {"nickname": "BOXED", "mood": -7}), _in_party(1))
	_storage.store(_in_party(0), 4)
	var kept: Array = [_state.party[0], _state.boxes[0][0], _state.boxes[4][0]].map(func(row: Dictionary) -> Array: return [row["nickname"], row.has("aprijuice"), row["mood"]])
	assert_eq(kept, [["BOXED", false, -7], ["SECOND", false, 0], ["FIRST", false, 40]])


func test_the_last_one_able_to_fight_stays() -> void:
	_state.party[1]["hp"] = 0
	assert_eq([_storage.refuses_lift(_in_party(0)), _storage.refuses_store(_in_party(0)), _storage.refuses_release(_in_party(0))], [Says.LAST, Says.LAST, Says.LAST])
	assert_eq(_storage.refuses_lift(_in_party(1)), Says.NOTHING, "the fainted one may go")
	_state.party[1] = fighter({"egg": true})
	assert_eq(_storage.refuses_lift(_in_party(0)), Says.LAST, "an egg is no help")
	assert_eq(_storage.refuses_lift(_in_party(1)), Says.NOTHING)


func test_it_only_swaps_for_one_that_can_fight() -> void:
	_state.party[1]["hp"] = 0
	_storage.lift(_in_party(1))
	assert_eq(_storage.refuses_swap(_in_party(0)), Says.LAST)
	_storage.put_down(Vector2i(0, 0))
	_storage.lift(Vector2i(0, 0))
	assert_eq(_storage.refuses_swap(_in_party(0)), Says.NOTHING, "a box has healed it")
	_storage.hand["egg"] = true
	assert_eq(_storage.refuses_swap(_in_party(0)), Says.LAST)


func test_mail_and_ball_capsules_do_not_go_into_a_box() -> void:
	_state.party[0]["item"] = GRASS_MAIL
	_state.party[1]["capsule"] = 2
	assert_eq([_storage.refuses_store(_in_party(0)), _storage.refuses_store(_in_party(1))], [Says.MAIL, Says.CAPSULE])
	assert_eq([_storage.refuses_release(_in_party(0)), _storage.refuses_release(_in_party(1))], [Says.MAIL, Says.CAPSULE])
	_storage.lift(_in_party(0))
	assert_eq(_storage.refuses_leaving_party(), Says.MAIL)


func test_a_full_box_takes_nobody() -> void:
	for slot: int in Gen4State.BOX_SLOTS:
		_fill(2, slot)
	assert_eq([_storage.store(_in_party(0), 2), _storage.count(2), _state.party.size()], [-1, 30, 2])
	_storage.release(Vector2i(2, 12))
	assert_eq([_storage.store(_in_party(0), 2), _state.party.size()], [12, 1])


func test_a_battle_knows_the_first_box_with_room_and_its_name() -> void:
	for slot: int in Gen4State.BOX_SLOTS:
		_fill(3, slot)
	_storage.current = 3
	_storage.rename(3, "FULL")
	var setup: Dictionary = Gen4BattleSetup.player(_data, _state)
	assert_eq([setup.box, setup.free_box, setup.box_names[3], setup.box_names[4], setup.storage_full], [3, 4, "FULL", _storage.name_of(4), false])
	while _state.party.size() < Gen4State.MOST_PARTY:
		_state.party.append(fighter())
	assert_eq(_state.keep(fighter()), {"destination": &"box", "box": 4})


func test_an_egg_is_never_released_and_a_needed_move_comes_back() -> void:
	assert_eq(_storage.refuses_release(_fill(0, 0, {"egg": true})), Says.EGG_STAYS)
	var place: Vector2i = _fill(0, 1, {"moves": [SURF]})
	assert_true(_storage.comes_back(place))
	_fill(9, 3, {"moves": [SURF], "egg": true})
	assert_true(_storage.comes_back(place), "an egg cannot use it")
	_state.party[1]["moves"] = [TACKLE, SURF]
	assert_false(_storage.comes_back(place))
	_storage.lift(place)
	_storage.release(_in_party(1))
	assert_true(_storage.comes_back(Gen4Storage.HAND), "the hand counts")


func test_several_are_carried_as_they_stood() -> void:
	for slot: int in [7, 8, 13]:
		_fill(0, slot, {"nickname": "N%d" % slot})
	_storage.lift_group(0, Rect2i(1, 1, 2, 2))
	assert_eq([_storage.group.size(), _storage.count(0)], [3, 0])
	_fill(1, 0)
	assert_false(_storage.group_fits(1, Vector2i(0, 0)))
	assert_true(_storage.group_fits(1, Vector2i(3, 3)))
	_fill(1, 28)
	assert_true(_storage.group_fits(1, Vector2i(3, 3)), "nobody is carried over that place")
	_storage.put_down_group(1, Vector2i(3, 3))
	assert_eq([_state.boxes[1][21]["nickname"], _state.boxes[1][22]["nickname"], _state.boxes[1][27]["nickname"], _storage.group.size()], ["N7", "N8", "N13", 0])


func test_items_go_from_hand_to_hand() -> void:
	var place: Vector2i = _fill(0, 0, {"item": POTION})
	_storage.exchange_items(place)
	assert_eq([_storage.hand_item, _storage.mon(place)["item"]], [POTION, 0])
	assert_eq(_storage.refuses_item(_fill(0, 1, {"egg": true}), POTION), Says.EGG_ITEM)
	assert_eq(_storage.refuses_item(_fill(0, 2, {"item": GRASS_MAIL}), POTION), Says.KEEPS_MAIL)
	assert_eq(_storage.refuses_item(place, Gen4Mon.GRISEOUS_ORB), Says.CANNOT_HOLD)
	assert_eq(_storage.refuses_item(_fill(0, 3, {"species": Gen4Mon.GIRATINA}), Gen4Mon.GRISEOUS_ORB), Says.NOTHING)
	_storage.exchange_items(_in_party(0))
	assert_eq([_storage.hand_item, _state.party[0]["item"]], [0, POTION])


func test_items_come_from_the_bag_and_go_back_to_it() -> void:
	Gen4Bag.add(_data, _state, POTION)
	var place: Vector2i = _fill(0, 0)
	assert_eq(_storage.give_from_bag(place, POTION), Says.NOTHING)
	assert_eq([_storage.mon(place)["item"], Gen4Bag.count(_data, _state, POTION)], [POTION, 0])
	assert_eq(_storage.to_bag(place), Says.NOTHING)
	assert_eq([_storage.mon(place)["item"], Gen4Bag.count(_data, _state, POTION)], [0, 1])
	Gen4Bag.add(_data, _state, POTION, 998)
	_storage.hand_item = POTION
	assert_eq([_storage.to_bag(place), _storage.hand_item], [Says.BAG_FULL, POTION])
	assert_eq(_storage.to_bag(_fill(0, 1, {"item": GRASS_MAIL})), Says.BAG_FULL, "the hand's goes first")


func _cursor(mode: Gen4Storage.Mode = Gen4Storage.Mode.MOVE) -> Gen4StorageCursor:
	return Gen4StorageCursor.new(_storage, mode)


func test_the_hand_goes_round_the_box_and_through_the_buttons() -> void:
	var cursor: Gen4StorageCursor = _cursor()
	cursor.move(Vector2i.LEFT)
	assert_eq(cursor.spot, Vector2i(5, 0))
	cursor.move(Vector2i.UP)
	assert_eq(cursor.at, Gen4StorageCursor.At.HEADER)
	assert_false(cursor.move(Vector2i.RIGHT), "that is the way to the next box")
	cursor.move(Vector2i.UP)
	assert_eq(cursor.at, Gen4StorageCursor.At.CLOSE, "from the last column")
	cursor.move(Vector2i.RIGHT)
	assert_eq(cursor.at, Gen4StorageCursor.At.PARTY_BUTTON)
	cursor.move(Vector2i.UP)
	assert_eq([cursor.at, cursor.spot], [Gen4StorageCursor.At.BOX, Vector2i(5, 4)])


func test_the_hand_goes_down_the_party_to_its_exit() -> void:
	var cursor: Gen4StorageCursor = _cursor(Gen4Storage.Mode.DEPOSIT)
	cursor.move(Vector2i.RIGHT)
	assert_eq(cursor.slot, 1)
	assert_false(cursor.move(Vector2i.RIGHT))
	for step: int in 3:
		cursor.move(Vector2i.DOWN)
	assert_eq(cursor.slot, Gen4StorageCursor.LEAVE)
	cursor.move(Vector2i.DOWN)
	assert_eq([cursor.slot, cursor.under()["nickname"]], [0, "FIRST"])


func test_the_party_opens_on_its_first_free_place_for_what_the_hand_holds() -> void:
	var cursor: Gen4StorageCursor = _cursor()
	_storage.lift(_fill(0, 0))
	cursor.to_party()
	assert_eq(cursor.slot, 2)
	assert_eq(cursor.subject(), Gen4Storage.HAND)


func test_a_block_is_marked_out_and_carried_within_the_box() -> void:
	var cursor: Gen4StorageCursor = _cursor()
	cursor.spot = Vector2i(2, 1)
	cursor.start_block()
	assert_eq(cursor.stretch_block(Vector2i.LEFT), Gen4StorageCursor.Went.ON)
	assert_eq(cursor.stretch_block(Vector2i.DOWN), Gen4StorageCursor.Went.ON)
	assert_eq(cursor.block(), Rect2i(1, 1, 2, 2))
	_fill(0, 8, {"nickname": "KEPT"})
	_storage.lift_group(0, cursor.block())
	assert_eq(cursor.carry_block(Vector2i.LEFT), Gen4StorageCursor.Went.ON)
	assert_eq(cursor.block_corner(), Vector2i(0, 1))
	assert_eq(cursor.carry_block(Vector2i.LEFT), Gen4StorageCursor.Went.LEFT_BOX)
	cursor.carry_block(Vector2i.UP)
	assert_eq(cursor.carry_block(Vector2i.UP), Gen4StorageCursor.Went.STOPPED)
	_storage.put_down_group(0, cursor.block_corner())
	assert_eq(_storage.mon(Vector2i(0, 1))["nickname"], "KEPT")


func test_only_johto_keeps_the_last_that_can_fly() -> void:
	for row: Array in [[&"platinum", false], [&"heartgold", true]]:
		_start(row[0])
		assert_eq(_storage.comes_back(_fill(0, 0, {"moves": [Gen4Storage.FLY, 0, 0]})), row[1])


func test_one_goes_from_a_box_to_the_party_in_one_go() -> void:
	var from: Vector2i = _fill(0, 4, {"nickname": "THIRD"})
	assert_eq(_storage.move(from, _in_party(5)), _in_party(2))
	assert_eq([_state.party[2]["nickname"], _storage.mon(from)], ["THIRD", {}])
	assert_eq(_storage.move(_in_party(0), Vector2i(3, 7)), Vector2i(3, 7))
	assert_eq([_state.party.size(), _state.party[0]["nickname"], _state.boxes[3][7]["nickname"]], [2, "SECOND", "FIRST"])


func test_two_change_places_in_one_go() -> void:
	var from: Vector2i = _fill(0, 4, {"nickname": "THIRD", "hp": 1})
	assert_eq(_storage.move(from, _in_party(1)), _in_party(1))
	assert_eq([_state.party[1]["nickname"], _state.boxes[0][4]["nickname"], _state.party.size()], ["THIRD", "SECOND", 2])
	assert_eq(_storage.move(from, from), from)


func test_a_move_in_one_go_is_refused_as_the_hand_is() -> void:
	var free := Vector2i(0, 0)
	var egg: Vector2i = _fill(0, 1, {"egg": true})
	var able: Vector2i = _fill(0, 2)
	assert_eq(_storage.refuses_move(_in_party(0), free), Says.NOTHING)
	_state.party[1]["hp"] = 0
	assert_eq([free, egg, able].map(func(to: Vector2i) -> Says: return _storage.refuses_move(_in_party(0), to)), [Says.LAST, Says.LAST, Says.NOTHING])
	assert_eq([_storage.refuses_move(egg, _in_party(0)), _storage.refuses_move(_in_party(0), _in_party(1))], [Says.LAST, Says.NOTHING])
	_state.party[1]["item"] = GRASS_MAIL
	assert_eq([_storage.refuses_move(_in_party(1), free), _storage.refuses_move(able, _in_party(1)), _storage.refuses_move(able, free)], [Says.MAIL, Says.MAIL, Says.NOTHING])


func _grid() -> Gen4HeartGoldStorageGrid: # Four places in a column for every layout; the last goes back to where the hand came from.
	var out := PackedByteArray()
	out.resize(Gen4HeartGoldStorageGrid.INDEX + Gen4HeartGoldStorageGrid.Layout.size() * Gen4HeartGoldStorageGrid.INDEX_ROW)
	var spots: int = 64
	for place: int in 4:
		for index: int in 4:
			out[place * 4 + index] = [place * 20, place * 20 + 16, 100, 140][index]
		var ways: Array = [maxi(place - 1, 0), mini(place + 1, 3), place, place] if place != 3 else [0x82, 3, 3, 3]
		for index: int in 8:
			out[spots + place * 8 + index] = ([120, place * 20, 0, 0] + ways)[index]
	out[16] = Gen4HeartGoldStorageGrid.END
	for layout: int in Gen4HeartGoldStorageGrid.Layout.size():
		out.encode_u32(Gen4HeartGoldStorageGrid.INDEX + layout * 12, Gen4HeartGoldStorageGrid.BASE)
		out.encode_u32(Gen4HeartGoldStorageGrid.INDEX + layout * 12 + 4, Gen4HeartGoldStorageGrid.BASE + spots)
	return Gen4HeartGoldStorageGrid.new(out)


func _press(button: int) -> Gen4Pad:
	return Gen4Pad.new().step([button], [button])


func test_the_touch_screen_is_laid_out_by_its_table() -> void:
	var grid: Gen4HeartGoldStorageGrid = _grid()
	grid.lay_out(Gen4HeartGoldStorageGrid.Layout.MARKS, 1)
	assert_eq([grid.at, grid.areas.size(), grid.areas[2], grid.spots[2]], [1, 4, Rect2i(100, 40, 40, 16), Vector2i(120, 40)])
	assert_eq([grid.part(5), grid.part(6), grid.place_of(Gen4HeartGoldStorageGrid.Part.CLOSE), grid.place_of(Gen4HeartGoldStorageGrid.Part.BOX)],
		[Vector2i(Gen4HeartGoldStorageGrid.Part.MARK, 5), Vector2i(Gen4HeartGoldStorageGrid.Part.DO, 0), 7, Gen4HeartGoldStorageGrid.NOTHING])


func test_pen_and_buttons_take_turns_on_the_touch_screen() -> void:
	var grid: Gen4HeartGoldStorageGrid = _grid()
	grid.lay_out(Gen4HeartGoldStorageGrid.Layout.MARKS)
	assert_eq([grid.step(Gen4Pad.new().step([], [], Vector2i(110, 45))), grid.at, grid.awake], [2, 2, false])
	assert_eq([grid.step(_press(PokeButton.A)), grid.awake], [Gen4HeartGoldStorageGrid.WOKEN, true])
	assert_eq([grid.step(_press(PokeButton.A)), grid.step(_press(PokeButton.B))], [2, Gen4HeartGoldStorageGrid.CANCEL])
	assert_eq(grid.step(Gen4Pad.new().step([], [], Vector2i(10, 45))), Gen4HeartGoldStorageGrid.NOTHING)


func test_the_hand_skips_what_is_off_and_goes_back_where_it_came_from() -> void:
	var grid: Gen4HeartGoldStorageGrid = _grid()
	grid.lay_out(Gen4HeartGoldStorageGrid.Layout.MARKS)
	grid.off = [1]
	assert_eq([grid.step(_press(PokeButton.DOWN)), grid.at], [Gen4HeartGoldStorageGrid.MOVED, 2])
	grid.put(3, 0)
	assert_eq([grid.step(_press(PokeButton.UP)), grid.at], [Gen4HeartGoldStorageGrid.MOVED, 0])
	grid.put(3)
	assert_eq([grid.step(_press(PokeButton.UP)), grid.at], [Gen4HeartGoldStorageGrid.MOVED, 2])
	assert_eq(grid.step(_press(PokeButton.LEFT)), Gen4HeartGoldStorageGrid.NOTHING)


func test_four_words_open_a_wallpaper_for_the_player_they_were_made_for() -> void: ## Worked out by `wallpaper_passwords.c` itself, with a list of 300 words from 1000 on.
	_data.members[&"pms_aikotoba"] = [PackedInt32Array(range(1000, 1300)).to_byte_array()]
	assert_eq(Gen4Passwords.gift(_data, 0x1234 << 16 | 16551, [1054, 1069, 1023, 1061]), 7)
	assert_eq(Gen4Passwords.gift(_data, 39309, [1163, 1104, 1000, 1167]), 0)
	assert_eq(Gen4Passwords.gift(_data, 39310, [1163, 1104, 1000, 1167]), Gen4Passwords.WRONG, "somebody else's")
	assert_eq(Gen4Passwords.gift(_data, 39309, [1163, 1104, 999, 1167]), Gen4Passwords.WRONG, "a word that is not listed")
