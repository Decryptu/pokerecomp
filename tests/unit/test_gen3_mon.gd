extends GutTest


class Rows extends Gen3MenuFixture: # Species rows a test writes itself, over the fixture's own.
	var rows: Dictionary = {}
	var held: Dictionary = {} # Hold effects by item.


	func species(number: int) -> Dictionary:
		return super(number).merged({"egg_groups": [1, 1], "egg_cycles": 20, "ev_yield": {"attack": 2}}).merged(rows.get(number, {}), true)


	func species_count() -> int:
		return 40


	func evolutions(number: int) -> Array:
		return species(number)["evolutions"]


	func learnset(number: int) -> Array:
		return species(number)["learnset"]


	func item(number: int) -> Dictionary:
		return super(number).merged({"hold_effect": held.get(number, 0)}, true)


func _data(game: StringName = RomRegistry.EMERALD) -> Rows:
	var out := Rows.new()
	out.id = game
	out.generation = RomRegistry.GEN3
	return out


func _mon(more: Dictionary = {}) -> Dictionary:
	return Gen3MenuFixture.mon("PAL", more)


func test_stats_follow_level_values_and_nature_and_a_lost_hp_stays_lost() -> void:
	var data: Rows = _data()
	var mon: Dictionary = _mon({"exp": 5000, "ivs": [31, 31, 31, 31, 31, 31], "evs": [0, 252, 0, 0, 0, 0], "personality": 3, "hp": 20, "stats": [25, 0, 0, 0, 0, 0]})
	Gen3Mon.calculate_stats(data, mon)
	assert_eq(mon["level"], 50)
	assert_eq(mon["stats"], [125, 112, 70, 70, 63, 70], "ADAMANT raises ATTACK and lowers SP. ATK.")
	assert_eq(mon["hp"], 120)
	mon["hp"] = 0
	mon["exp"] = 6000
	Gen3Mon.calculate_stats(data, mon)
	assert_eq(mon["hp"], 0, "A level does not wake a fainted Pokémon.")


func test_a_species_with_no_personality_is_never_shiny() -> void:
	assert_eq([Gen3Mon.is_shiny({"species": 1}), Gen3Mon.is_shiny({"species": 1, "personality": 0, "ot_id": 0})], [false, true])


func test_a_form_with_stats_of_its_own_is_worked_out_from_them() -> void:
	var data: Rows = _data()
	var mon: Dictionary = _mon({"species": 5, "exp": 5000})
	data.rows[5] = {"form_stats": {"hp": 50, "attack": 95, "defense": 90, "speed": 180, "sp_attack": 95, "sp_defense": 90}}
	Gen3Mon.calculate_stats(data, mon)
	assert_eq(mon["stats"], [110, 100, 95, 185, 100, 95])


func test_a_mods_species_has_rows_in_every_table_and_is_kept_whole_while_its_mod_is_gone() -> void:
	Gen2ModHost.reset()
	var data := GameData.new()
	data.id = RomRegistry.EMERALD
	data.generation = RomRegistry.GEN3
	data._species = range(1, 41).map(func(number: int) -> Dictionary: return _data().species(number).merged({"dex": {"height": number, "pages": [""]}}))
	data._tmhm_moves = [53, 87]
	data._overlay = Gen2ContentOverlay.shared()
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.set_target_game(data.id)
	var own: int = host.first_content_number()
	assert_true(host.register_content(Gen2ContentOverlay.KIND_SPECIES, &"mod", own, {"name": "EMBERKIT", "like": 37, "teachable": [87], "egg_moves": [129], "learnset": [{"level": 1, "move": 52}],
		"stats": {"hp": 45, "attack": 60, "defense": 40, "speed": 70, "sp_attack": 65, "sp_defense": 50}, "growth_rate": 0})["ok"])
	assert_eq([data.gen3_species_id(own), data.gen3_species_number(440), data.species_like(own)], [440, own, 37])
	data._gen3_assets[&"mon"] = Gen3Assets.from_runs(Gen3MenuFixture.new()._mon_runs())
	data.gen3_added().lay(&"mon", data._gen3_assets[&"mon"])
	assert_eq([Gen3Mon.can_learn_machine(data, own, 0), Gen3Mon.can_learn_machine(data, own, 1), Gen3Mon.egg_moves(data, own)], [false, true, [129]])
	var mon: Dictionary = Gen3Mon.create(data, own, 20, Gen3Random.new())
	assert_eq([mon["nickname"], mon["level"], mon["moves"]], ["EMBERKIT", 20, [52]])
	var before: Dictionary = mon.duplicate(true)
	Gen2ModHost.reset()
	assert_eq([data.has_species(own), data.species(own)["name"], data.gen3_species_id(own)], [false, "????????", 440])
	Gen3Mon.calculate_stats(data, mon)
	assert_eq(mon, before)


func test_a_new_pokemon_knows_the_last_four_moves_its_level_offers() -> void:
	var data: Rows = _data()
	data.rows[4] = {"learnset": [[1, 10], [1, 11], [4, 12], [7, 10], [9, 13], [12, 14], [30, 15]].map(func(row: Array) -> Dictionary: return {"level": row[0], "move": row[1]})}
	assert_eq(Gen3Mon.create(data, 4, 12, Gen3Random.new())["moves"], [11, 12, 13, 14])


func test_experience_stops_at_level_100_and_effort_at_its_limits() -> void:
	var data: Rows = _data()
	var mon: Dictionary = _mon({"exp": 9850, "level": 98})
	assert_eq(Gen3Mon.gain_exp(data, mon, 99999), 2)
	assert_eq([mon["exp"], mon["level"]], [10000, 100])
	mon["evs"] = [0, 254, 0, 0, 0, 0]
	mon["pokerus"] = 1
	Gen3Mon.gain_evs(data, mon, 2)
	assert_eq(mon["evs"][1], 255)
	mon["evs"] = [255, 0, 253, 0, 0, 0]
	Gen3Mon.gain_evs(data, mon, 2)
	assert_eq(Gen3Mon.ev_total(mon), 510)


func test_evolution_reads_the_clock_only_where_there_is_one_and_an_everstone_refuses() -> void:
	for game: StringName in [RomRegistry.EMERALD, RomRegistry.FIRERED]:
		var data: Rows = _data(game)
		data.rows[1] = {"evolutions": [{"method": Gen3Mon.Evolve.FRIENDSHIP_DAY, "parameter": 0, "target": 5}, {"method": Gen3Mon.Evolve.FRIENDSHIP_NIGHT, "parameter": 0, "target": 6}]}
		var mon: Dictionary = _mon({"friendship": 220})
		var clock: bool = game == RomRegistry.EMERALD
		assert_eq(Gen3Mon.level_evolution(data, mon, true), 5 if clock else 0)
		assert_eq(Gen3Mon.level_evolution(data, mon, false), 6 if clock else 0)
		data.held[7] = Gen3Mon.HOLD_PREVENT_EVOLVE
		mon["item"] = 7
		assert_eq(Gen3Mon.level_evolution(data, mon, true), 0)


func test_an_items_effect_is_refused_where_it_would_change_nothing() -> void:
	var data: Rows = _data()
	var mon: Dictionary = _mon({"hp": 5})
	assert_true(Gen3ItemEffect.use(data, mon, Gen3MenuFixture.POTION))
	assert_eq(mon["hp"], 25)
	assert_false(Gen3ItemEffect.use(data, mon, Gen3MenuFixture.REVIVE))
	Gen3ItemEffect.use(data, mon, Gen3MenuFixture.POTION)
	assert_eq(mon["hp"], 30)
	assert_false(Gen3ItemEffect.use(data, mon, Gen3MenuFixture.POTION))
	mon["hp"] = 0
	assert_false(Gen3ItemEffect.use(data, mon, Gen3MenuFixture.POTION))
	assert_true(Gen3ItemEffect.use(data, mon, Gen3MenuFixture.REVIVE))
	assert_eq(mon["hp"], 15)


class Snack extends Rows:
	func gen3_assets(_section: StringName) -> Gen3Assets: # An X item: nothing for the party but five friendship below 100.
		return Gen3Assets.from_runs({"item_effects": PackedByteArray([0x01, 0, 0, 0, 0, 0x20, 5, 0, 0, 0])})


func test_what_helped_a_battler_draws_it_closer() -> void:
	var data := Snack.new()
	data.id = RomRegistry.EMERALD
	for worked: bool in [false, true]:
		var mon: Dictionary = _mon({"friendship": 70})
		assert_eq(Gen3ItemEffect.use(data, mon, Gen3ItemEffect.FIRST_ITEM, 0, -1, 0, worked), worked)
		assert_eq(mon["friendship"], 75 if worked else 70)


func _couple(data: Rows, first: Dictionary, second: Dictionary) -> Gen3Daycare:
	var events: Gen3EventData = Gen3MenuFixture.events_for(data, [_mon(), _mon(first), _mon(second)])
	var out := Gen3Daycare.new(data, events)
	out.store(1)
	out.store(1)
	return out


func test_the_daycare_judges_a_couple_by_group_gender_species_and_trainer() -> void:
	var data: Rows = _data()
	data.rows = {3: {"egg_groups": [2, 2]}, 4: {"egg_groups": [15, 15]}, Gen3Daycare.DITTO: {"egg_groups": [13, 13], "gender_ratio": 255}}
	var male: Dictionary = {"species": 1, "personality": 0xFF}
	for row: Array in [[{"species": 1, "ot_id": 9}, 70], [{"species": 1}, 50], [{"species": 2, "ot_id": 9}, 50], [{"species": 2}, 20], [{"species": 3}, 0],
			[{"species": 4}, 0], [{"species": 1, "personality": 0xFF}, 0], [{"species": Gen3Daycare.DITTO, "ot_id": 9}, 50]]:
		assert_eq(_couple(data, male, row[0]).compatibility(), row[1], str(row))


func test_a_boarder_is_charged_a_level_at_a_time_and_an_egg_is_its_mothers_first_form() -> void:
	var data: Rows = _data()
	data.rows = {2: {"evolutions": [{"method": Gen3Mon.Evolve.LEVEL, "parameter": 16, "condition": 0, "target": 3}]}, 3: {"learnset": []}}
	var daycare: Gen3Daycare = _couple(data, {"species": 1, "personality": 0xFF}, {"species": 3})
	daycare.boarder(0)["steps"] = 250
	assert_eq([daycare.levels_gained(daycare.boarder(0)), daycare.fee(daycare.boarder(0))], [2, 300])
	daycare._events.daycare["personality"] = 0x1234
	assert_eq(daycare.state(), 1)
	var egg: Dictionary = daycare.give_egg()
	assert_eq([egg["species"], egg["egg"], egg["friendship"], daycare.state()], [1, true, 20, 3])
	assert_eq(daycare._events.party.back(), egg)
	assert_eq(daycare.take(0)["level"], 12)


func test_a_stat_struck_off_an_eggs_list_leaves_its_last_row_behind() -> void:
	var stats: Array = range(6)
	Gen3Daycare._strike(stats, 4)
	assert_eq(stats, [0, 1, 2, 3, 5, 5], "What stood past the shortened list stays there.")
	Gen3Daycare._strike(stats, 0)
	assert_eq(stats, [1, 2, 3, 5, 5, 5])


func test_only_emerald_settles_an_eggs_whole_personality_when_it_is_laid() -> void:
	for game: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var daycare: Gen3Daycare = _couple(_data(game), {"species": 1, "personality": 0xFF}, {"species": 1})
		daycare._events.random.next()
		daycare._lay_egg()
		var laid: int = daycare._events.daycare["personality"]
		assert_eq(laid >> 16 != 0, game == RomRegistry.EMERALD, game)
		var egg: Dictionary = daycare.give_egg()
		assert_eq([egg["personality"] & 0xFFFF, egg["personality"] >> 16 != 0], [laid & 0xFFFF, true], game)


func test_an_egg_hatches_on_the_cycle_after_its_last() -> void:
	var data: Rows = _data(RomRegistry.RUBY)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data, [_mon({"egg": true, "friendship": 1})])
	var daycare := Gen3Daycare.new(data, events)
	var hatched: Array = []
	for step: int in 512:
		if daycare.step() >= 0:
			hatched.append(step)
	assert_eq(hatched, [510])


func test_a_day_passes_once_and_only_once_the_clock_is_set() -> void:
	var events: Gen3EventData = Gen3MenuFixture.events_for(_data(), [_mon({"pokerus": 0x12})])
	var daily: int = Gen3Clock.DAILY_FLAGS[&"emerald"]
	events.flag_set(daily)
	Gen3Clock.set_local(events, 10, 30, 1000000)
	assert_eq(Gen3Clock.local(events, 1000000 + 14 * 3600), {"days": 1, "hours": 0, "minutes": 30, "seconds": 0})
	Gen3Clock.update(events, 1000000 + Gen3Clock.DAY)
	assert_true(events.flag_get(daily))
	events.flag_set(Gen3Clock.CLOCK_SET[&"emerald"])
	Gen3Clock.update(events, 1000000 + Gen3Clock.DAY)
	assert_false(events.flag_get(daily))
	assert_eq([events.party[0]["pokerus"], events.var_get(Gen3Clock.VAR_BIRCH_STATE)], [0x11, 1])
	Gen3Clock.update(events, 1000000 + Gen3Clock.DAY + 60)
	assert_eq(events.var_get(Gen3Clock.VAR_BIRCH_STATE), 1)


func test_a_roamer_moves_between_neighbours_and_never_back_to_where_the_player_was() -> void:
	var data: Rows = _data()
	data.sections[&"field"] = Gen3Assets.from_runs({"roamer_locations": PackedByteArray([20, 21, 22, 255, 255, 255, 21, 20, 22, 255, 255, 255, 22, 20, 21, 255, 255, 255, 255, 255, 255, 255, 255, 255])})
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	Gen3Roamer.create(data, events, 1)
	assert_eq([events.roamer["mon"]["species"], events.roamer["mon"]["level"]], [381, 40])
	for step: int in 200:
		var was: int = events.roamer["number"]
		events.roamer["history"] = [0, 21, 0]
		Gen3Roamer.arrive(data, events, Vector2i(0, 5), false)
		assert_true(int(events.roamer["number"]) in [20, 21, 22] and int(events.roamer["number"]) != was)
	var met: int = 0
	for step: int in 400:
		met += int(not Gen3Roamer.encounter(data, events, Vector2i(0, int(events.roamer["number"]))).is_empty())
	assert_between(met, 60, 140)
	Gen3Roamer.finish(data, events, events.roamer["mon"], true)
	assert_eq(Gen3Roamer.encounter(data, events, Vector2i(0, 20)), {})
