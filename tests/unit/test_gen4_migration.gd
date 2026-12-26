extends Gen4BattleTest

const TIME: int = 800000000
const ORAN: int = 139 # In Generation 3; here the second row of the archives.
const WAITING_AT: int = 0xC7F0


class Sender:
	extends Cartridge

	func species(number: int) -> Dictionary: # Only the second has two abilities there.
		return super(number).merged({"abilities": [1, 2 if number == 2 else 0]}, true)


class Receiver:
	extends Cartridge

	func species(number: int) -> Dictionary:
		return super(number).merged({"abilities": [1, 2]}, true)


func _mon(species: int, more: Dictionary = {}) -> Dictionary:
	return {
		"species": species, "nickname": "MAY%d" % species, "egg": false, "personality": 0x01020303, "ot_id": 77, "ot_name": "MAY", "ot_gender": 1, "exp": 27000, "level": 30, "friendship": 12, "item": 0,
		"ivs": [1, 2, 3, 4, 5, 6], "evs": [6, 5, 4, 3, 2, 1], "contest": [0, 0, 0, 0, 0, 9], "ability_num": 1, "ball": 4, "met_location": 16, "met_level": 7, "met_game": "emerald", "pokerus": 0,
		"markings": 5, "ribbons": {"beauty": 2, "champion": 1, "world": 1}, "status": 0, "hp": 0, "stats": [0, 0, 0, 0, 0, 0], "moves": [TACKLE, EMBER], "pp": [0, 1], "pp_ups": [0, 3],
	}.merged(more, true)


func _migration(mons: Array) -> Gen4Migration: # [param mons] in the second box.
	var plain: Cartridge = cartridge(&"platinum")
	var to := Receiver.new()
	to.id = plain.id
	to.generation = plain.generation
	to.members = plain.members
	to.members[&"table/item_archives"] = [PackedInt32Array([0, 0, 0, ORAN << 16]).to_byte_array()]
	var from := Sender.new()
	from.id = &"emerald"
	var boxes := Gen3Storage.new(from)
	for slot: int in mons.size():
		boxes.boxes[1][slot] = mons[slot]
	var slot := Gen2SaveData.new()
	slot.gen3 = {"events": {"trainer_id": 77, "storage": boxes.to_row()}}
	var out := Gen4Migration.new(to, Gen4State.new(to.id), from, slot)
	out.clock = func() -> int: return TIME
	out.keep = func(_state: Gen4State) -> bool: return true
	out.keep_slot = func(_slot: Gen2SaveData, _from: GameData) -> bool: return true
	return out


func _six() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for slot: int in Gen4Migration.MONS:
		out.append(Vector2i(1, slot))
	return out


func test_who_may_not_come() -> void:
	var files: Gen4Files = _migration([]).data.gen4_files()
	var said: Array = [{}, {"egg": true}, {"moves": [57]}, {"item": 5}, {"item": 289}, {"item": 339}, {"item": ORAN}].map(func(more: Dictionary) -> int: return Gen4Migration.refusal(files, _mon(16, more)))
	var none: int = Gen4Migration.Refusal.NONE
	var never: int = Gen4Migration.Refusal.NOT_ALLOWED
	assert_eq(said, [none, Gen4Migration.Refusal.EGG, Gen4Migration.Refusal.HIDDEN_MOVE, never, never, never, none])


func test_six_leave_the_boxes_and_the_next_have_a_day_to_wait() -> void:
	var on: Gen4Migration = _migration([_mon(2, {"item": ORAN}), _mon(16), _mon(201), _mon(386), _mon(5), _mon(6), _mon(7)])
	assert_eq(on.status(), Gen4Migration.Status.READY)
	assert_true(on.move(_six()))
	var there: Array = on.state.extra["migrants"]
	assert_eq(there.map(func(mon: Dictionary) -> Array: return [mon["species"], mon["form"], mon["item"], mon["ability"]]), [[2, 0, 1, 2], [16, 0, 0, 1], [201, 27, 0, 1], [386, 3, 0, 1], [5, 0, 0, 1], [6, 0, 0, 1]])
	var first: Dictionary = there[0]
	assert_eq([first["level"], first["friendship"], first["pp"], first["met_game"], first["met_level"], first["contest"][5]], [30, 70, [10, 16], 3, 7, 9])
	assert_eq(first["hp"], first["stats"][0])
	assert_eq(first["ribbons"], {"hoenn": 0b11 << 4 | 1 << 20 | 1 << 31})
	assert_eq([on.storage.count(1), on.slot.gen3["events"]["storage"]["boxes"][1][0]], [1, {}])
	assert_eq(on.state.extra["migrations"], [[77, TIME]])
	on.state.extra.erase("migrants")
	on.clock = func() -> int: return TIME + 60
	assert_eq(on.status(), Gen4Migration.Status.WAIT)
	on.clock = func() -> int: return TIME + Gen4Migration.DAY
	assert_eq(on.status(), Gen4Migration.Status.TOO_FEW)


func test_nobody_is_lost_when_the_other_game_cannot_be_saved() -> void:
	var on: Gen4Migration = _migration(range(1, 7).map(_mon))
	on.keep_slot = func(_slot: Gen2SaveData, _from: GameData) -> bool: return false
	assert_false(on.move(_six()))
	assert_eq([on.state.extra["migrants"], on.state.extra["migrations"], on.storage.count(1)], [[], [], 6])
	assert_eq(on.status(), Gen4Migration.Status.READY)


func test_a_cartridge_save_keeps_who_waits() -> void:
	var on: Gen4Migration = _migration(range(1, 7).map(_mon))
	on.move(_six())
	var bytes := PackedByteArray()
	bytes.resize(0xCF2C)
	var write := Gen4SramBlock.new(on.data, bytes, true)
	assert_eq(Gen4SramMigration.run(write, Gen4SramMons.new(on.data, &"platinum", true), &"platinum", on.state.extra), "")
	assert_eq([write.bytes.decode_u32(WAITING_AT + 0x588), write.bytes.decode_s64(WAITING_AT + 0x5D8)], [77, TIME])
	var back: Dictionary = {}
	assert_eq(Gen4SramMigration.run(Gen4SramBlock.new(on.data, write.bytes, false), Gen4SramMons.new(on.data, &"platinum", false), &"platinum", back), "")
	assert_eq(back["migrations"], [[77, TIME]])
	assert_eq(back["migrants"].map(func(mon: Dictionary) -> Array: return [mon["species"], mon["nickname"], mon["ribbons"]["hoenn"]]), on.state.extra["migrants"].map(func(mon: Dictionary) -> Array: return [mon["species"], mon["nickname"], mon["ribbons"]["hoenn"]]))
