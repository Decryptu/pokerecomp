class_name Gen3FrontierTest
extends GutTest # The Frontier's shared fixture: trainer n is of class n % 10 and brings the four species from n % 40 * 4 + 1 on; Pokémon row n is species n + 1, holding one of nine items.

const CLASSES: int = 10
const SETS: int = 40


class FrontierCartridge extends Gen3FieldFixture:
	func trainer_party(_number: int, _class: int = 0) -> Dictionary:
		return {"name": "ANABEL", "picture": 9, "class": 9, "class_name": "LADY", "party": []}

	func _runs_of(section: StringName) -> Dictionary:
		if section == &"field":
			return _field()
		if section == &"battle":
			return {"type_chart": PackedByteArray([1, 2, 20, 1, 3, 5, 4, 2, 0, 0xFF, 0xFF, 0])}
		if section == &"dome":
			return {"text_round_0": Gen3Text.encode("FIRST"), "text_round_1": Gen3Text.encode("SECOND"), "text_round_2": Gen3Text.encode("THIRD"), "text_round_3": Gen3Text.encode("FINAL")}
		return _tower() if section == &"battle_tower" else super(section)

	static func _texts(name: String, count: int) -> PackedByteArray:
		var out := PackedByteArray()
		for row: int in count:
			out.append_array(Gen3Text.encode("%s%d" % [name, row]))
		return out

	func _field() -> Dictionary:
		var goods: PackedByteArray = _blank(34 * 2)
		var moves: PackedByteArray = _blank(20 * 2)
		for row: int in 34:
			goods.encode_u16(row * 2, 100 + row)
		for row: int in 20:
			moves.encode_u16(row * 2, 200 + row)
		return {"exchange_goods": goods, "frontier_tutors": moves, "exchange_notes": _texts("GOODS", 34), "tutor_notes": _texts("MOVE", 22), "nature_girl": _texts("NATURE", 25), "brain_texts": _texts("WORDS", 28),
			"tower_joints": _texts("", 7), "frontier_results": _texts("ROW", 28)}

	func _mon_runs() -> Dictionary:
		var tutors: PackedByteArray = _blank(30 * 2)
		for tutor: int in 30:
			tutors.encode_u16(tutor * 2, 229 - tutor)
		return super().merged({"tutor_moves": tutors})

	func _tower() -> Dictionary:
		var trainers: PackedByteArray = _blank(300 * Gen3BattleTowerAssets.FRONTIER_TRAINER_BYTES)
		var mons: PackedByteArray = _blank(SETS * 4 * Gen3BattleTowerAssets.MON_BYTES)
		var sets := PackedByteArray()
		for number: int in 300:
			trainers[number * Gen3BattleTowerAssets.FRONTIER_TRAINER_BYTES] = number % CLASSES
			trainers[number * Gen3BattleTowerAssets.FRONTIER_TRAINER_BYTES + 4] = Gen3Text.EOS
			for row: int in 4:
				sets.append_array(_word(number % SETS * 4 + row).slice(0, 2))
			sets.append_array([0xFF, 0xFF])
		for row: int in SETS * 4:
			mons.encode_u16(row * Gen3BattleTowerAssets.MON_BYTES, row + 1)
			mons.encode_u16(row * Gen3BattleTowerAssets.MON_BYTES + 2, Gen3Facility.FRUSTRATION if row % 2 == 0 else 33)
			mons[row * Gen3BattleTowerAssets.MON_BYTES + 10] = row % 9
			mons[row * Gen3BattleTowerAssets.MON_BYTES + 11] = 0b000011
			mons[row * Gen3BattleTowerAssets.MON_BYTES + 12] = 3
		var items: PackedByteArray = _blank(63 * 2)
		for row: int in 9:
			items.encode_u16(row * 2, 200 + row)
		var ranges: PackedByteArray = _blank(64)
		for row: int in 16:
			ranges.encode_u16(row * 4, 0 if row < 8 else 100)
			ranges.encode_u16(row * 4 + 2, 99 if row < 8 else 139)
		var brains: PackedByteArray = _blank(7 * 2 * 3 * Gen3Frontier.BRAIN_MON_BYTES)
		for row: int in 42:
			brains.encode_u16(row * Gen3Frontier.BRAIN_MON_BYTES, 300 + row)
		var rentals: PackedByteArray = _blank(64)
		for row: int in 16:
			rentals.encode_u16(row * 4, row * 10)
			rentals.encode_u16(row * 4 + 2, row * 10 + 9)
		var points: PackedByteArray = _blank(30 * 7 * 4)
		for row: int in 30:
			points[row * 28] = row + 1
			points[row * 28 + 1] = row + 11
		var floors: PackedByteArray = _blank(4 * Gen3FrontierPike.WILD_BYTES)
		var tuned: PackedByteArray = _blank(2 * Gen3FrontierPike.WILD_LEVELS)
		for header: int in 4:
			floors[header * Gen3FrontierPike.WILD_BYTES + 48] = 10
			for slot: int in 12:
				floors[header * Gen3FrontierPike.WILD_BYTES + slot * 4] = 5
				floors[header * Gen3FrontierPike.WILD_BYTES + slot * 4 + 1] = 5
				floors.encode_u16(header * Gen3FrontierPike.WILD_BYTES + slot * 4 + 2, 40 + header)
			for level: int in 2:
				tuned.encode_u16(level * Gen3FrontierPike.WILD_LEVELS + header * 36, 40 + header)
				tuned[level * Gen3FrontierPike.WILD_LEVELS + header * 36 + 2] = 4 + level
				tuned.encode_u16(level * Gen3FrontierPike.WILD_LEVELS + header * 36 + 4, 60 + header)
		return {"pike_wild_slots": floors, "pike_wild_mons": tuned, "pike_people": PackedByteArray([50, 0, 0, 1, 2, 0, 0, 0]), "pike_speeches": _blank(3 * Gen3FrontierPike.SPEECH_BYTES),
			"pike_hints": PackedByteArray([3, 1, 1, 2, 1, 4, 3, 2, 0]), "pike_healed": PackedByteArray([0, 1, 2, 0, 2, 1, 1, 0, 2, 1, 2, 0, 2, 0, 1, 2, 1, 0]), "trainers": trainers, "mons": mons, "mon_sets": sets, "items": items, "ranges": ranges, "brain_mons": brains, "points": points,
			"rental_ranges": rentals, "factory_ivs": PackedByteArray([3, 6, 6, 9, 9, 12, 12, 15, 15, 18, 21, 31, 31, 31, 31, 31, 110, 0]), "style_moves": PackedByteArray([201, 0, 0, 0, 202, 0, 0, 0, 203, 0, 0, 0, 204, 0, 0, 0, 205, 0, 0, 0, 206, 0, 0, 0, 207, 0, 0, 0]),
			"male_classes": PackedByteArray(range(5)), "male_people": PackedByteArray(range(20, 25)), "female_classes": PackedByteArray(range(5, 10)), "female_people": PackedByteArray(range(30, 35)),
			"slateport_trainers": trainers.slice(0, 30 * Gen3BattleTowerAssets.FRONTIER_TRAINER_BYTES), "slateport_mons": mons, "slateport_mon_sets": sets, "slateport_prizes": PackedByteArray([23, 0]),
			"verdanturf_trainers": trainers.slice(0, 30 * Gen3BattleTowerAssets.FRONTIER_TRAINER_BYTES), "verdanturf_mons": mons, "verdanturf_mon_sets": sets, "verdanturf_prizes": PackedByteArray([8, 0]),
			"early_prizes": PackedByteArray([63, 0, 64, 0]), "late_prizes": PackedByteArray([180, 0, 181, 0]), "banned": PackedByteArray([150, 0]), "class_pictures": PackedByteArray(range(CLASSES)), "class_numbers": PackedByteArray(range(CLASSES)),
			"class_names": _blank(Gen3Layout.TRAINER_CLASS_NAME_SIZE * CLASSES), "dome_moves": _blank(355 * 16), "dome_styles": _blank(31 * 16), "brain_streaks": PackedByteArray([35, 70, 35, 1, 4, 9, 5, 0]) + _blank(12) + PackedByteArray([28, 140, 56, 1]) + _blank(4), "brain_people": _blank(14), "brain_trainers": _blank(14),
			"partner_classes": PackedByteArray(range(CLASSES)), "partner_texts": _texts("PARTNER", CLASSES * 5)}


var events: Gen3EventData
var tower: Gen3FrontierTower
var state: Dictionary


func before_each() -> void:
	var field: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	var data := FrontierCartridge.new()
	data.id = RomRegistry.EMERALD
	events = field.host.battle_specials.events
	events.bag = Gen3Bag.new(data, events)
	tower = field.host.battle_specials.tower
	tower.data = data
	tower._assets = data.gen3_assets(&"battle_tower")
	state = Gen3Frontier.of(events)


func _call(special: String, asked: int, field: int = 0, value: int = 0) -> int:
	events.var_set(0x8004, asked)
	events.var_set(0x8005, field)
	events.var_set(0x8006, value)
	tower.run(special)
	return events.var_get(Gen3ScriptServices.VAR_RESULT)


func _enter(mode: int, level: int = 0, site: int = Gen3Frontier.Site.TOWER, special: String = "CallBattleTowerFunc") -> void:
	events.var_set(Gen3Frontier.VAR_SITE, site)
	events.var_set(Gen3Frontier.VAR_MODE, mode)
	state["level_mode"] = level
	_call(special, 0)


func _requested(kind: String) -> Array:
	return tower.requests.filter(func(row: Dictionary) -> bool: return row["kind"] == kind)
