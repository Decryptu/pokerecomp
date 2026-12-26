extends Gen4FieldTest

const Fixture := preload("res://tests/unit/nds_model_fixture.gd")
const AT: int = 16 # Where the album lies in the synthetic save.
const NOW: Dictionary = {"year": 2026, "month": 12, "day": 26, "weekday": 6, "hour": 23, "minute": 5}
const SPOT: Array = [ROOM, 7, 40, 50, 0, 0, 3, 0xFFFF] # Map, icon, x, z, a spare, who is there, and the props left out.


func _mon(species: int, hp: int = 10, egg: bool = false) -> Dictionary:
	return {"species": species, "form": 1, "personality": 0x12345678, "ot_id": 0, "nickname": "MON%d" % species, "egg": egg, "hp": hp, "stats": [10, 0, 0, 0, 0, 0]}


func _photo(icon: int, many: int = 1) -> Dictionary:
	var party: Array = range(many).map(func(slot: int) -> Dictionary: return {"species": 150 + slot, "form": slot, "shiny": slot == 1, "gender": slot & 1})
	return {
		"trainer": "ETHAN", "gender": 1, "ride": 2, "lead": "Bob", "map": 60, "icon": icon, "x": 390, "z": 401, "someone": 0, "unseen": [3, 0xFFFF], "party": party,
		"date": [26, 12, 25], "weekday": 5, "hour": 13, "minute": 59,
	}


func _written(extra: Dictionary, over: PackedByteArray = PackedByteArray()) -> PackedByteArray:
	var bytes: PackedByteArray = over.duplicate()
	bytes.resize(AT + Gen4SramPhotos.FIRST_AT + Gen4SramPhotos.SIZE * Gen4Photos.MOST + 8)
	var block := Gen4SramBlock.new(null, bytes, true)
	Gen4SramPhotos.new(block, AT).run(extra)
	return block.bytes


func _read(bytes: PackedByteArray) -> Array:
	var out: Dictionary = {}
	Gen4SramPhotos.new(Gen4SramBlock.new(null, bytes, false), AT).run(out)
	return out[Gen4Photos.KEY]


func _johto(scripts: Array, people: Array = [0]) -> Gen4Field: # A spot for each of [param people]: the number of whoever stands there.
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, scripts, [person(CLERK, Vector2i(5, 4), 1)])
	from.members[Gen4Photos.SPOTS] = people.map(func(who: int) -> PackedByteArray: return bytes_of(SPOT.slice(0, 5) + [who] + SPOT.slice(6)))
	var state := Gen4State.new(from.id)
	state.place = {"map": ROOM, "x": 5, "y": 0, "z": 5, "facing": Gen4Object.Way.NORTH}
	state.party.assign([_mon(1, 0), _mon(2, 10, true), _mon(3), _mon(4)])
	return field(from, Vector2i(5, 5), state)


func test_an_album_holds_so_many_and_no_more() -> void:
	var state := Gen4State.new(RomRegistry.HEARTGOLD)
	assert_eq(Gen4Photos.all(state), [])
	for number: int in Gen4Photos.MOST + 2:
		assert_eq(Gen4Photos.full(state), number >= Gen4Photos.MOST)
		Gen4Photos.keep(state, {"icon": number})
	assert_eq([Gen4Photos.all(state).size(), Gen4Photos.all(state)[-1]], [Gen4Photos.MOST, {"icon": Gen4Photos.MOST - 1}])


func test_a_photo_is_of_the_spot_the_party_and_the_moment() -> void:
	var on: Gen4Field = _johto([[["end"]]], [0, 90])
	var photo: Dictionary = Gen4Photos.pose(on.data, on.state, 0, 1, NOW)
	assert_eq([photo.map, photo.icon, photo.x, photo.z, photo.unseen, photo.ride], [ROOM, 7, 40, 50, [3, 0xFFFF], 1])
	assert_eq([photo.date, photo.weekday, photo.hour, photo.minute], [[26, 12, 26], 6, 23, 5])
	assert_eq(photo.lead, "MON3", "The first that can fight.")
	assert_eq(photo.party.map(func(mon: Dictionary) -> int: return mon.species), [1, 0, 3, 4], "Nobody sees what is in an Egg.")
	var pair: Dictionary = Gen4Photos.pose(on.data, on.state, 1, 0, NOW)
	assert_eq([pair.someone, pair.party.map(func(mon: Dictionary) -> int: return mon.species)], [90, [3]], "Only the first joins somebody else.")
	on.close()


func test_cameron_takes_one_unless_the_album_is_full() -> void:
	var on: Gen4Field = _johto([[
		["photo_album_is_full", 0x4001], ["count_saved_photos", 0x4002], ["cameron_photo", 0], ["open_photo_album"], ["end"],
	]])
	assert_eq(run(on).size(), 0)
	on.run_script(1)
	var rows: Array[Dictionary] = run(on).filter(func(row: Dictionary) -> bool: return row["kind"] == "screen")
	assert_eq(rows.map(func(row: Dictionary) -> String: return row["screen"]), ["shoot", "album"])
	assert_eq([rows[0]["photo"]["map"], on.state.variable(0x4001), on.state.variable(0x4002)], [ROOM, 0, 0])
	for number: int in Gen4Photos.MOST:
		Gen4Photos.keep(on.state, _photo(number))
	on.run_script(1)
	rows = run(on).filter(func(row: Dictionary) -> bool: return row["kind"] == "screen")
	assert_eq(rows.map(func(row: Dictionary) -> String: return row["screen"]), ["album"])
	assert_eq([on.state.variable(0x4001), on.state.variable(0x4002)], [1, Gen4Photos.MOST])
	on.close()


func test_a_cartridge_gives_the_photos_back() -> void:
	var photos: Array = [_photo(1), _photo(2, 6), _photo(3, 3)]
	var bytes: PackedByteArray = _written({Gen4Photos.KEY: photos})
	assert_eq(_read(bytes), photos)
	assert_eq(_read(_written({Gen4Photos.KEY: JSON.parse_string(JSON.stringify(photos))})), photos, "As a save of the game's own gives them.")
	photos.remove_at(0)
	assert_eq(_read(_written({Gen4Photos.KEY: photos}, bytes)), photos)
	assert_eq(_read(_written({}, bytes)), [])


func test_a_photo_that_stays_keeps_what_nobody_reads() -> void:
	var photos: Array = [_photo(1), _photo(2)]
	var bytes: PackedByteArray = _written({Gen4Photos.KEY: photos})
	var spare: int = AT + Gen4SramPhotos.FIRST_AT + 0x64
	bytes[spare] = 0x5A
	bytes[spare + Gen4SramPhotos.SIZE] = 0x5A
	photos[1] = _photo(9)
	var after: PackedByteArray = _written({Gen4Photos.KEY: photos}, bytes)
	assert_eq([after[spare], after[spare + Gen4SramPhotos.SIZE]], [0x5A, 0])


func test_the_frames_of_sinnoh_ask_for_what_hangs_in_them() -> void:
	var from: Cartridge = cartridge(RomRegistry.PLATINUM, [[["show_dress_up_photo", 1, 0x4001], ["open_contest_photo", 4, 0x4002], ["open_contest_photo", 3, 0x4003], ["end"]]])
	var on: Gen4Field = field(from)
	on.state.extra["dress_up_photos"] = [{}, {"rank": 0}]
	on.state.extra["contest_photos"] = [{}, {}, {}, {}, {"rank": 2}]
	on.run_script(1)
	var rows: Array[Dictionary] = run(on).filter(func(row: Dictionary) -> bool: return row["kind"] == "screen")
	assert_eq(rows.map(func(row: Dictionary) -> Array: return [row["screen"], row["slot"], row["contest"], row["photo"]]), [["photo", 1, false, {"rank": 0}], ["photo", 4, true, {"rank": 2}]])
	assert_eq([1, 2, 3].map(func(index: int) -> int: return on.state.variable(0x4000 + index)), [0, 0, 1])
	on.close()


func test_goldenrods_studio_gives_the_first_frame_its_title() -> void:
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[["dress_up_photo_has_data", 0, 0x4001], ["dress_up_photo_has_data", 1, 0x4002], ["set_dress_up_photo_title", 7], ["show_dress_up_photo", 0, 0x4003], ["end"]]])
	var on: Gen4Field = field(from)
	on.state.extra["dress_up_photos"] = [{"rank": 0}]
	on.run_script(1)
	var rows: Array[Dictionary] = run(on).filter(func(row: Dictionary) -> bool: return row["kind"] == "screen")
	assert_eq([1, 2].map(func(index: int) -> int: return on.state.variable(0x4000 + index)), [1, 0])
	assert_eq(rows.map(func(row: Dictionary) -> Array: return [row["screen"], row["photo"]]), [["photo", {"rank": 0, "title": 7}]])
	on.close()


func test_goldenrods_stall_sells_what_still_fits() -> void:
	var from: Cartridge = cartridge(RomRegistry.HEARTGOLD, [[
		["has_all_stall_accessories", 0x4001], ["get_random_stall_accessory", 0x4002], ["has_all_stall_backdrops", 0x4003], ["get_random_stall_backdrop", 0x4004], ["end"],
	]])
	from.members[&"table/stall_accessories"] = [PackedByteArray([3, 70])] as Array[PackedByteArray]
	var on: Gen4Field = field(from)
	on.state.extra.merge({"accessories": {3: 8, 70: 1}, "backdrops": {}})
	for backdrop: int in range(14).filter(func(number: int) -> bool: return number != 5):
		on.state.extra["backdrops"][backdrop] = backdrop
	on.run_script(1)
	run(on)
	assert_eq([1, 3, 4].map(func(index: int) -> int: return on.state.variable(0x4000 + index)), [0, 0, 5], "nine of a common one fit")
	assert_has([3, 70], on.state.variable(0x4002))
	on.state.extra["accessories"][3] = 9
	on.state.extra["backdrops"][5] = 14
	on.run_script(1)
	run(on)
	assert_eq([1, 3].map(func(index: int) -> int: return on.state.variable(0x4000 + index)), [1, 1])
	on.close()


func test_flash_and_defog_clear_the_weather_of_their_own_family() -> void:
	for row: Array in [[&"platinum", 14, 16, 0], [&"heartgold", 9, 11, 12]]:
		var state := Gen4State.new(row[0])
		assert_eq([Gen4FieldLoader.cleared(state, row[0], row[1]), Gen4FieldLoader.cleared(state, row[0], row[2])], [row[1], row[2]])
		state.set_flag(Gen4FieldFlags.DEFOG[row[0]])
		state.set_flag(Gen4FieldFlags.FLASH[row[0]])
		assert_eq([Gen4FieldLoader.cleared(state, row[0], row[1]), Gen4FieldLoader.cleared(state, row[0], row[2]), Gen4FieldLoader.cleared(state, row[0], 2)], [0, row[3], 2])


func test_a_model_tells_the_box_it_fills() -> void:
	var file: PackedByteArray = Fixture.file({"MDL0": Fixture.model(PackedByteArray([1]), [Fixture.words([0])], [Fixture.node(Vector3.ZERO)])})
	assert_eq(NdsModel.parse(file).box, AABB())
	var block: int = NdsModelDict.block(file, NdsModel.BLOCK_MAGIC)
	var at: int = block + file.decode_u32(NdsModelDict.read(file, block + 8).offsets[0]) + NdsModel.INFO + 24
	for side: int in 6:
		file.encode_s16(at + side * 2, Fixture.fixed([-2, 0, 1, 4, 3, 1][side]))
	file.encode_s32(at + 12, Fixture.fixed(16.0))
	assert_eq(NdsModel.parse(file).box, AABB(Vector3(-32, 0, 16), Vector3(64, 48, 16)))
