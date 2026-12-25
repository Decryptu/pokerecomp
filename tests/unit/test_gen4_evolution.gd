extends Gen4BattleTest

const NINCADA: int = 290
const NINJASK: int = 291
const EVOLVED: int = 2
const LEVEL: int = 5
const LONGEST: int = 3000


class Stage: # A cartridge whose first species becomes the second, which knows a move of its own at level 5; and Nincada.
	extends Cartridge

	func _init(name: StringName) -> void:
		id = name
		directory = "evolution of %s" % name # Fonts are kept by it.
		var letters := PackedByteArray()
		letters.resize(4096)
		letters.fill(1)
		for word: Array in [[0, 16], [4, 16], [8, 0]]:
			letters.encode_u32(word[0], word[1])
		var tiles := PackedByteArray() # Eighteen of them, for the windows' frames and the icons.
		tiles.resize(0x30 + 32 * 18)
		tiles.encode_u32(0x28, 32 * 18)
		var frames: Array[PackedByteArray] = []
		frames.resize(50)
		frames.fill(tiles)
		var picture := PackedByteArray() # Of any Pokémon, or its colours.
		picture.resize(0x30 + Gen4Pics.PIXELS / 2)
		picture.encode_u32(0x14, 0x18 + 32)
		var pictures: Array[PackedByteArray] = []
		pictures.resize(300 * 6)
		pictures.fill(picture)
		var icons: Array[PackedByteArray] = []
		icons.resize(8 + 300)
		icons.fill(tiles)
		var sheet: PackedByteArray = tiles.duplicate() # The naming page draws the icon far into its own.
		sheet.resize(0x30 + 32 * 1024)
		sheet.encode_u32(0x28, 32 * 1024)
		var sheets: Array[PackedByteArray] = []
		sheets.resize(11)
		sheets.fill(sheet)
		members = {
			&"namein": sheets,
			&"poke_icon": icons,
			&"pokegra": pictures, &"otherpoke": pictures, &"font": [letters, letters, letters, letters, letters] as Array[PackedByteArray], &"winframe": frames, &"growtbl": [Gen4BattleTest._growth()],
			&"shinka_demo_particle": [_sparks(13)], &"egg_demo_particle": [_sparks(4), _sparks(4)],
		}

	static func _sparks(kinds: int) -> PackedByteArray: # Emitters of nothing that are over after three steps.
		var out := PackedByteArray()
		out.resize(NdsParticleFile.HEADER + kinds * NdsParticleFile.EMITTER)
		out.encode_u32(0, 0x53504120)
		out.encode_u16(8, kinds)
		out.encode_u32(24, out.size())
		for kind: int in kinds:
			out.encode_u32(NdsParticleFile.HEADER + kind * NdsParticleFile.EMITTER, 1 << 14)
			out.encode_u16(NdsParticleFile.HEADER + kind * NdsParticleFile.EMITTER + 60, 3)
		return out

	func species(number: int) -> Dictionary:
		return super(number).merged({"learnset": [{"level": LEVEL, "move": EMBER}] if number == EVOLVED else []}, true)

	func evolutions(number: int) -> Array:
		return [{"method": Gen4Mon.Evolve.NINJASK, "parameter": 20, "target": NINJASK}, {"method": Gen4Mon.Evolve.SHEDINJA, "parameter": 20, "target": Gen4Mon.SHEDINJA}] \
				if number == NINCADA else [{"method": Gen4Mon.Evolve.TRADE_ITEM, "parameter": LEFTOVERS, "target": EVOLVED}]

	func move(number: int) -> Dictionary:
		return super(number).merged({"description": "", "contest_type": 0, "contest_effect": 0})

	func item(number: int) -> Dictionary:
		return super(number).merged({"pocket": 0})

	func gen4_text(_bank: int) -> PackedStringArray:
		return gen4_names(&"")


func _state(id: StringName, mon: Dictionary) -> Gen4State:
	var out := Gen4State.new(id)
	out.options["text_speed"] = 2
	out.party.append(mon)
	return out


func _mon(more: Dictionary = {}) -> Dictionary:
	return fighter({"level": LEVEL, "exp": LEVEL * LEVEL * LEVEL, "nickname": "MON1", "moves": [TACKLE], "pp": [10], "pp_ups": [0], "markings": 0}.merged(more, true))


## Plays [param page] to its end and answers the steps it took. [param pressed] is given each step and the text on show, and answers the button to press or -1.
func _play(page: Gen4ScenePage, pressed: Callable = Callable()) -> int:
	var pad := Gen4Pad.new()
	var steps: int = 0
	while not page.finished and steps < LONGEST:
		var button: int = int(pressed.call(steps)) if pressed.is_valid() else -1
		var held: Array[int] = []
		if button >= 0:
			held.append(button)
		page.advance(pad.step(held, held))
		for row: Array in page.opened: # A move is chosen in the summary: the second.
			(row[0] as Gen4Page).close()
			(row[1] as Callable).call({"slot": 1})
		page.opened = []
		steps += 1
	assert_true(page.finished)
	page.close()
	return steps


func test_b_stops_a_new_level_and_nothing_else() -> void:
	for row: Array in [[{}, false], [{"reason": &"level", "can_stop": false}, true], [{"reason": &"item"}, true], [{"reason": &"item", "can_stop": true}, false], [{"reason": &"trade"}, true]]:
		var mon: Dictionary = _mon()
		var before: Dictionary = mon.duplicate(true)
		var state: Gen4State = _state(&"platinum", mon)
		var page := Gen4EvolutionPage.new(Stage.new(&"platinum"), state, mon, EVOLVED, row[0])
		_play(page, func(step: int) -> int: return PokeButton.B if step % 2 == 0 else -1)
		assert_eq(page.result, {"evolved": row[1]}, str(row[0]))
		assert_eq(mon == before, not row[1])
		assert_eq(state.dex_caught.has(EVOLVED), row[1])


func test_the_record_the_dex_and_the_records_change() -> void:
	for id: StringName in [&"diamond", &"platinum", &"heartgold"]:
		var mon: Dictionary = _mon({"item": LEFTOVERS})
		var named: Dictionary = _mon({"nickname": "OWN", "item": DRACO_PLATE})
		var state: Gen4State = _state(id, mon)
		for one: Dictionary in [mon, named]:
			_play(Gen4EvolutionPage.new(Stage.new(id), state, one, EVOLVED, {"reason": &"trade"}))
		assert_eq([mon["species"], mon["nickname"], mon["item"], mon["moves"], mon["pp"]], [EVOLVED, "MON2", 0, [TACKLE, EMBER], [10, 10]])
		assert_eq([named["species"], named["nickname"], named["item"]], [EVOLVED, "OWN", DRACO_PLATE])
		assert_true(state.dex_seen.has(EVOLVED) and state.dex_caught.has(EVOLVED))
		assert_eq(Gen4FieldRecords.value(state, 13 if id == &"heartgold" else 12), 2)
		assert_eq(Gen4FieldRecords.value(state, Gen4FieldRecords.SCORE[id]), 2 * 20)


func test_a_fifth_move_takes_the_place_of_the_one_chosen_or_is_given_up() -> void:
	for keeps: bool in [true, false]:
		var mon: Dictionary = _mon({"moves": [TACKLE, QUICK_ATTACK, EARTHQUAKE, 9], "pp": [1, 2, 3, 4], "pp_ups": [3, 3, 3, 3]})
		var page := Gen4EvolutionPage.new(Stage.new(&"platinum"), _state(&"platinum", mon), mon, EVOLVED, {"reason": &"item"})
		var asked: Array[int] = [0]
		_play(page, func(_step: int) -> int:
			var asking: bool = page.top.layer(2).get_child_count() > 0
			asked[0] += int(asking)
			return -1 if not asking else PokeButton.B if keeps and asked[0] == 1 else PokeButton.A)
		assert_eq(mon["moves"], [TACKLE, QUICK_ATTACK, EARTHQUAKE, 9] if keeps else [TACKLE, EMBER, EARTHQUAKE, 9])
		assert_eq([mon["pp"][1], mon["pp_ups"][1]], [2, 3] if keeps else [10, 0])


func test_nincada_leaves_its_shell_to_a_free_ball_and_a_free_place() -> void:
	for row: Array in [[1, 1, 2], [0, 1, 1], [1, Gen4Mon.PARTY_SIZE, Gen4Mon.PARTY_SIZE]]:
		var data := Stage.new(&"heartgold")
		var mon: Dictionary = _mon({"species": NINCADA, "nickname": "ZOE", "item": DRACO_PLATE, "ball": 7, "status": Gen4Mon.POISON, "markings": 3, "leaves": 5})
		var state: Gen4State = _state(&"heartgold", mon)
		while state.party.size() < int(row[1]):
			state.party.append(_mon())
		if int(row[0]) > 0:
			Gen4Bag.add(data, state, POKE_BALL, row[0])
		_play(Gen4EvolutionPage.new(data, state, mon, NINJASK))
		assert_eq([mon["species"], mon["nickname"], mon["item"]], [NINJASK, "ZOE", DRACO_PLATE])
		assert_eq(state.party.size(), row[2])
		assert_eq(state.dex_caught.has(Gen4Mon.SHEDINJA), row[2] == 2)
		if int(row[2]) == 2:
			var shell: Dictionary = state.party[1]
			assert_eq([shell["species"], shell["nickname"], shell["item"], shell["ball"], shell["status"], shell["markings"], shell["leaves"], shell["hp"]],
					[Gen4Mon.SHEDINJA, "MON292", 0, POKE_BALL, 0, 0, 0, 1])
			assert_eq([shell["personality"], shell["ivs"], shell["moves"]], [mon["personality"], mon["ivs"], mon["moves"]])
			assert_eq(Gen4Bag.count(data, state, POKE_BALL), 0)


func test_after_a_battle_they_evolve_one_after_another() -> void:
	var data := Stage.new(&"platinum")
	var state: Gen4State = _state(&"platinum", _mon())
	state.party.append(_mon())
	state.party.append(_mon())
	var over := Gen4ScenePage.new(data, state)
	var told: Array[int] = [0]
	Gen4EvolutionPage.after_battle(over, state, [{"slot": 0, "species": EVOLVED, "method": 4}, {"slot": 2, "species": EVOLVED, "method": 4}], func() -> void: told[0] += 1)
	for slot: int in [0, 2]:
		assert_eq([told[0], over.opened.size()], [0, 1])
		var row: Array = over.opened.pop_back()
		assert_same((row[0] as Gen4EvolutionPage).mon, state.party[slot])
		_play(row[0])
		(row[1] as Callable).call((row[0] as Gen4Page).result)
	assert_eq([told[0], over.opened.size()], [1, 0])
	assert_eq(state.party.map(func(mon: Dictionary) -> int: return mon["species"]), [EVOLVED, 1, EVOLVED])
	over.close()


func test_who_hatches_may_be_named() -> void:
	for named: bool in [true, false]:
		var state: Gen4State = _state(&"platinum", _mon())
		var page := Gen4HatchPage.new(Stage.new(&"platinum"), state, state.party[0])
		var pad := Gen4Pad.new()
		var steps: int = 0
		while not page.finished and steps < LONGEST:
			var asking: bool = page.top.layer(Gen4ScenePage.TEXT_LAYER).get_child_count() > 1
			var held: Array[int] = []
			if asking:
				held.append(PokeButton.A if named else PokeButton.B)
			page.advance(pad.step(held, held))
			for row: Array in page.opened:
				assert_true(named and row[0] is Gen4NamingPage)
				(row[0] as Gen4Page).close()
				(row[1] as Callable).call({"name": "ZOE"})
			page.opened = []
			steps += 1
		assert_true(page.finished)
		assert_eq(page.result, {"name": "ZOE" if named else ""})
		assert_eq(Gen4FieldRecords.value(state, Gen4HatchPage.NICKNAMED), int(named))
		page.close()


func test_colours_whiten_by_two_sixteenths_and_the_text_is_spared() -> void:
	var data := Stage.new(&"platinum")
	var page := Gen4ScenePage.new(data, _state(&"platinum", _mon()))
	page.top.colours.set_colour(5, Color.BLACK)
	page.keep_colours(page.top.colours)
	page.talk.open_box()
	for every: int in [0, 2, 4]:
		page.tint(0, 16, every)
		var steps: int = 0
		while page.tinting():
			page.advance(Gen4Pad.new().step([], []))
			steps += 1
		assert_eq(steps, 1 + 7 * (every + 1))
		assert_eq(page.top.colours.colour(5), Color.WHITE)
	page.tint(16, 0, 0)
	assert_eq(page.top.colours.colour(5), Color.WHITE)
	for step: int in 8:
		page.advance(Gen4Pad.new().step([], []))
	assert_eq(page.top.colours.colour(5), Color.BLACK)
	page.close()
