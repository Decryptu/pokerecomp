extends Gen4BattleTest

const METAL_COAT: int = 233
const EVERSTONE: int = 229
const HAUNTER: int = 93
const GENGAR: int = 94
const ONIX: int = 95
const STEELIX: int = 208


class Console:
	extends Cartridge

	func evolutions(number: int) -> Array:
		return {HAUNTER: [{"method": Gen4Mon.Evolve.TRADE, "parameter": 0, "target": GENGAR}], ONIX: [{"method": Gen4Mon.Evolve.TRADE_ITEM, "parameter": METAL_COAT, "target": STEELIX}]}.get(number, [])

	func item(number: int) -> Dictionary:
		return super(number).merged({"hold_effect": Gen4Mon.HOLD_NO_EVOLVE} if number == EVERSTONE else {}, true)

	func gen4_names(bank: StringName) -> PackedStringArray:
		var out: PackedStringArray = super(bank)
		if bank == &"item_names" and id == &"diamond":
			out.resize(465)
			out[Gen4Mon.GRISEOUS_ORB] = Gen4LinkTrade.UNKNOWN
		return out


var _written: Array = [] # Whose save, and the species of the party in it.
var _broken: String = ""


func _console(id: StringName, mons: Array) -> Array: # The cartridge and the save; each of [param mons] a species and what it holds.
	var plain: Cartridge = cartridge(id)
	var data := Console.new()
	data.id = id
	data.members = plain.members
	var state := Gen4State.new(id)
	state.player_name = String(id)
	state.set_flag(Gen4Journal.FLAG, true)
	for row: Array in mons:
		state.party.append(Gen4Mon.create(data, row[0], 20, Gen3Random.new(), {"item": row[1], "egg": row[0] == 0}))
	return [data, state]


func _keep(state: Gen4State) -> bool:
	_written.append([state.player_name, _species(state)])
	return state.player_name != _broken


func _species(state: Gen4State) -> Array:
	return state.party.map(func(mon: Dictionary) -> int: return int(mon["species"]))


func test_a_trade_is_in_both_saves_or_in_neither() -> void:
	for broken: String in ["platinum", "heartgold", ""]:
		var own: Array = _console(&"platinum", [[1, 0], [HAUNTER, 0]])
		var other: Array = _console(&"heartgold", [[7, 0], [8, 0]])
		var peer := Gen4Peer.new(other[0], other[1], _keep)
		var before: Array = [own[1].to_dict(), other[1].to_dict()]
		_broken = broken
		_written.clear()
		assert_eq(Gen4LinkTrade.move(own[0], own[1], peer, _keep.bind(own[1]), 1, 0), broken.is_empty())
		if broken.is_empty():
			assert_eq([_species(own[1]), _species(other[1])], [[1, 7], [GENGAR, 8]])
			assert_eq(_written, [["platinum", [1, 7]], ["heartgold", [GENGAR, 8]]])
		else:
			assert_eq([own[1].to_dict(), other[1].to_dict()], before)
			assert_eq(_written.filter(func(row: Array) -> bool: return row[0] == "platinum").back(), ["platinum", [1, HAUNTER]] if broken == "heartgold" else ["platinum", [1, 7]])


func test_who_may_not_be_traded() -> void:
	var own: Array = _console(&"platinum", [[1, 0], [0, 0]])
	var party: Array = own[1].party
	assert_eq([Gen4LinkTrade.stuck(party, 0), Gen4LinkTrade.stuck(party, 1), Gen4LinkTrade.stuck(party.slice(0, 1), 0)], [true, false, true])
	var diamond: GameData = _console(&"diamond", [])[0]
	for row: Array in [[{}, false, false], [{"item": Gen4Mon.GRISEOUS_ORB}, true, true], [{"item": 500}, true, false], [{"species": Gen4Mon.ROTOM, "form": 2}, true, false], [{"species": 172, "form": 1}, true, true], [{"species": 201, "form": 5}, false, false]]:
		var mon: Dictionary = (party[0] as Dictionary).merged(row[0], true)
		assert_eq([Gen4LinkTrade.stays(mon, diamond), Gen4LinkTrade.stays(mon, own[0])], [row[1], row[2]], str(row[0]))


func test_what_the_other_player_receives_evolves_unseen() -> void:
	for row: Array in [[HAUNTER, 0, GENGAR, 0], [HAUNTER, EVERSTONE, HAUNTER, EVERSTONE], [ONIX, METAL_COAT, STEELIX, 0], [ONIX, 0, ONIX, 0]]:
		var own: Array = _console(&"platinum", [[1, 0], [row[0], row[1]]])
		var other: Array = _console(&"diamond", [[ONIX, METAL_COAT]])
		_broken = ""
		assert_true(Gen4LinkTrade.move(own[0], own[1], Gen4Peer.new(other[0], other[1], _keep), _keep.bind(own[1]), 1, 0))
		var got: Dictionary = other[1].party[0]
		assert_eq([got["species"], got["item"], got["nickname"]], [row[2], row[3], "MON%d" % row[2]])
		assert_eq([own[1].party[1]["species"], own[1].party[1]["item"]], [ONIX, METAL_COAT])
		assert_eq((other[1] as Gen4State).dex_caught.keys(), [row[0], row[2]] if row[0] != row[2] else [row[0]])


func test_records_mixed_twice_are_kept_once() -> void:
	var own: Array = _console(&"platinum", [[1, 0]])
	var other: Array = _console(&"diamond", [[7, 0]])
	var peer := Gen4Peer.new(other[0], other[1], _keep)
	_broken = ""
	for one: Array in [own, other]:
		Gen4RecordGroups.new(one[1]).rename("OF " + String(one[1].game).left(4))
		Gen4RecordGroups.new(one[1]).found()
		one[1].extra["dress_up_photos"] = [{"trainer": one[1].player_name}]
	for time: int in 2:
		Gen4Television.new(other[1]).tell(Gen4Television.Kind.RECORDS, 1, PackedByteArray([time]))
		assert_true(Gen4RecordMixPage.exchange(own[0], own[1], peer, _keep.bind(own[1])))
	var groups := Gen4RecordGroups.new(own[1])
	var television := Gen4Television.new(own[1])
	assert_eq([groups.name_of(Gen4RecordGroups.Entry.QUEUE_1), groups.exists(Gen4RecordGroups.Entry.QUEUE_2)], ["OF diam", false])
	assert_eq(own[1].extra["dress_up_photos"], [{"trainer": "platinum"}, {"trainer": "diamond"}])
	assert_eq(Gen4Rankings.board(own[1], &"platinum", Gen4Rankings.Record.CAUGHT, false).map(func(row: Dictionary) -> String: return row["name"]), ["platinum", "diamond"])
	assert_eq([television.segment_of(Gen4Television.Kind.RECORDS, 129), television.segment_of(Gen4Television.Kind.RECORDS, 130), television.segment_of(Gen4Television.Kind.RECORDS, 131)], [1, 1, 0])
	assert_eq(television.who(Gen4Television.Kind.RECORDS, 129), "diamond")


func test_eggs_spun_are_in_both_saves_or_in_neither() -> void:
	for broken: String in ["platinum", "heartgold", ""]:
		var own: Array = _console(&"platinum", [[1, 0], [HAUNTER, 0]])
		var other: Array = _console(&"heartgold", [[ONIX, 0], [8, 0]])
		own[1].party[1]["egg"] = true
		other[1].party[0]["egg"] = true
		var before: Array = [own[1].to_dict(), other[1].to_dict()]
		_broken = broken
		var slots := Vector2i(Gen4SpinTradePage.egg_of(own[1].party), Gen4SpinTradePage.egg_of(other[1].party))
		assert_eq(slots, Vector2i(1, 0))
		assert_eq(Gen4SpinTradePage.exchange(own[0], own[1], Gen4Peer.new(other[0], other[1], _keep), _keep.bind(own[1]), slots, [159, 0]), broken.is_empty())
		if not broken.is_empty():
			assert_eq([own[1].to_dict(), other[1].to_dict()], before)
			continue
		assert_eq([_species(own[1]), _species(other[1])], [[1, ONIX], [HAUNTER, 8]], "An egg does not evolve.")
		assert_eq([own[1].party[1]["egg"], own[1].party[1]["met_location"]], [true, Gen4LinkTrade.EGG_PLACE])
		assert_eq([own[1].item_counts(), other[1].item_counts()], [{159: 1}, {}])
		assert_eq([Gen4FieldRecords.value(own[1], 119), Gen4FieldRecords.value(other[1], 120)], [1, 1])
