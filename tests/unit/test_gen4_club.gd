extends Gen4FieldTest

const BABY: int = 1 # Whose first is itself; 2 grew from it.
const HEAVY: int = 4
const LEGEND: int = 150
const ITEM: int = 5


class Desk:
	extends Cartridge

	func species(number: int) -> Dictionary:
		return {"name": "MON%d" % number}


func _desk(scripts: Array = [[["end"]]]) -> Desk:
	var plain: Cartridge = cartridge(&"platinum", scripts, [person(CLERK, Vector2i(5, 4), 1)])
	var out := Desk.new()
	out.id = plain.id
	out.generation = 4
	out.members = plain.members
	out.members[&"zone_event"][YARD] = events([person(CLERK, Vector2i(9, 2), 1)], [[3, 3, ROOM, 0, 0, 0]])
	var firsts: Array = range(500).map(func(number: int) -> int: return BABY if number == 2 else number)
	out.members[&"pms"] = [bytes_of(firsts)]
	out.members[&"zukan_data"] = [bytes_of(range(500).map(func(_number: int) -> int: return 10), 4), bytes_of(range(500).map(func(number: int) -> int: return 5000 if number == HEAVY else 100), 4)]
	return out


func _mon(species: int, level: int = 5, item: int = 0, egg: bool = false) -> Dictionary:
	return {"species": species, "level": level, "item": item, "egg": egg}


func _peers(count: int, data: GameData) -> Array[Gen4Peer]:
	var out: Array[Gen4Peer] = []
	for index: int in count:
		var state := Gen4State.new(&"platinum")
		state.player_name = "PEER%d" % index
		state.party = [_mon(1), _mon(3), _mon(5)]
		out.append(Gen4Peer.new(data, state))
	return out


func test_a_cup_takes_the_teams_its_rules_allow() -> void:
	var data: Desk = _desk()
	var three: Array = [_mon(1), _mon(3), _mon(5)]
	for row: Array in [
		[Gen4LinkRules.FREE, [_mon(LEGEND, 100)], Gen4LinkRules.Fault.NONE], [0, three, Gen4LinkRules.Fault.NONE], [0, three.slice(1), Gen4LinkRules.Fault.TOO_FEW],
		[0, [_mon(1, 51), _mon(3), _mon(5)], Gen4LinkRules.Fault.BANNED], [0, [_mon(1), _mon(LEGEND), _mon(5)], Gen4LinkRules.Fault.BANNED], [0, [_mon(1), _mon(3), _mon(5, 5, 0, true)], Gen4LinkRules.Fault.BANNED],
		[0, [_mon(1), _mon(1), _mon(5)], Gen4LinkRules.Fault.SAME_POKEMON], [0, [_mon(1, 5, ITEM), _mon(3), _mon(5, 5, ITEM)], Gen4LinkRules.Fault.SAME_ITEMS], [0, [_mon(2), _mon(3), _mon(5)], Gen4LinkRules.Fault.NONE],
		[Gen4LinkRules.LITTLE, [_mon(2), _mon(3), _mon(5)], Gen4LinkRules.Fault.BANNED], [1, [_mon(1, 30), _mon(3, 30), _mon(5, 21)], Gen4LinkRules.Fault.TOO_HIGH], [3, [_mon(1), _mon(3), _mon(HEAVY)], Gen4LinkRules.Fault.BANNED],
		[4, three, Gen4LinkRules.Fault.TOO_FEW], [11, three + [_mon(LEGEND, 100)], Gen4LinkRules.Fault.NONE], [11, three + [_mon(151, 100)], Gen4LinkRules.Fault.BANNED],
		[11, [_mon(1), _mon(LEGEND), _mon(249), _mon(250)], Gen4LinkRules.Fault.LEGENDS], [11, three + [_mon(7, 5, Gen4LinkRules.SOUL_DEW)], Gen4LinkRules.Fault.SOUL_DEW],
	]:
		assert_eq(Gen4LinkRules.new(data, row[0]).fault(row[1]), row[2], str(row))
	var rules := Gen4LinkRules.new(data, 0)
	var party: Array = [_mon(1, 5, ITEM), _mon(1), _mon(3, 5, ITEM), _mon(5), _mon(7)]
	assert_eq(rules.team_of(party), [party[0], party[3], party[4]], "The first that breaks no rule")
	assert_eq(rules.why_not([_mon(1), _mon(1), _mon(3)]), Gen4LinkRules.Fault.TOO_FEW)
	assert_eq(Gen4LinkRules.new(data, 1).why_not([_mon(1, 30), _mon(3, 30), _mon(5, 30)]), Gen4LinkRules.Fault.TOO_HIGH)


func test_the_desk_takes_the_other_saves_to_the_colosseum_and_back() -> void:
	for row: Array in [[Gen4ScriptClub.Mode.SINGLE, 1, Gen4ScriptClub.GATHERED], [Gen4ScriptClub.Mode.MULTI, 3, Gen4ScriptClub.GATHERED], [9, 3, Gen4ScriptClub.CANCELLED]]:
		var data: Desk = _desk([[["start_battle_server", row[0], 0, 0, 0x4001], ["end"]], [["warp_to_colosseum", YARD, 0, 7, 11, 0], ["end"]]])
		data.members[&"scr_seq"][SCRIPTS + YARD - 1] = written(&"platinum", [[["leave_colosseum"], ["end"]]])
		var on: Gen4Field = field(data, Vector2i(5, 5))
		on.around = _peers.bind(3, data)
		on.run_script(1)
		run(on, _yes_to_all(), 900)
		assert_eq(on.state.vars[1], row[2], str(row))
		if row[2] == Gen4ScriptClub.CANCELLED:
			assert_eq(on.club, {})
			continue
		assert_eq(on.club.peers.size(), row[1])
		on.run_script(2)
		run(on)
		assert_eq([on.map, on.features.puzzle is Gen4FieldPuzzleClub], [YARD, true])
		on.run_script(1)
		run(on)
		assert_eq([on.map, on.features.puzzle, on.club, on.player.body.tile], [ROOM, null, {}, Vector3i(5, 0, 5)])


func _yes_to_all() -> Array:
	return range(60).map(func(_index: int) -> int: return 1)
