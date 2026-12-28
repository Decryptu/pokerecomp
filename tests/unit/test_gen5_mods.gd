extends Gen5BattleTest

const BOAST: int = 700 ## An effect no move of the cartridge has.


class Duels:
	extends RefCounted

	func takes_battle(told: Dictionary) -> bool:
		return told["battle_kind"] == &"trainer" and told["generation"] == RomRegistry.GEN5

	func create_battle() -> Node:
		return Duel.new()


class Duel:
	extends Node
	signal finished(answer: Dictionary)
	var context: Dictionary

	func start(given: Dictionary) -> void:
		context = given

	func advance_frame() -> void:
		var mon: Dictionary = context["player_party"][0]
		mon["exp"] = Gen5Mon.exp_for_level(context["data"], mon["species"], int(mon["level"]) + 1)
		mon.merge({"hp": 7, "level": int(mon["level"]) + 1}, true)

	func handle_button(_button: int) -> void:
		finished.emit({"outcome": &"won", "seen": [1]})


class Shelf: ## Nothing but what mods add.
	extends GameData

	func _init() -> void:
		id = &"black2"
		generation = RomRegistry.GEN5
		_overlay = Gen2ContentOverlay.shared()


func before_each() -> void:
	Gen2ModHost.reset()
	Gen2ModHost.instance().set_target_game(&"black2")


func after_all() -> void:
	Gen2ModHost.reset()


func test_a_mods_effect_answers_the_moments_of_a_battle() -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	var heard: Array[int] = []
	assert_true(host.register_effect_command(&"mod", &"boast", func(_battle: Gen5Battle, event: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
		if event.attacker == mon:
			heard.append(hook.id))["ok"])
	assert_eq(host.register_effect_command(&"mod", &"effect:3", func() -> void: pass)["reason"], &"reserved_effect_command")
	assert_eq(host.register_move_effect(&"mod", 0, [["ON_NOTHING", "boast"], ["ON_DAMAGE_END_2", "brag"], "boast"])["detail"], "0: ON_NOTHING boast, ON_DAMAGE_END_2 brag, boast")
	assert_true(host.register_move_effect(&"mod", 0, [["ON_DAMAGE_END_2", "boast"], ["ON_DAMAGE_END_2", "boast"], "effect:0"])["ok"])
	assert_eq(host.register_move_effect(&"other", 0, ["effect:0"])["reason"], &"duplicate_move_effect")
	_play(_battle([_mon(9, TACKLE)], [_mon(1, SPORE)]), 1)
	assert_eq(heard, [TACKLE, TACKLE, SPORE, SPORE], "both steps, for each side's move")


func test_a_mods_move_has_what_it_leaves_out() -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	var data := Shelf.new()
	var number: int = host.first_content_number()
	assert_true(host.register_content(Gen2ContentOverlay.KIND_MOVE, &"mod", number, {"name": "Boast", "effect": BOAST, "power": 20, "pp": 5, "animation": 33})["ok"])
	var spec := Gen5MoveSpec.of(data.move(number))
	assert_eq([spec.category, spec.power, spec.most_hits, spec.effect, data.move(number)["animation"]], [Gen5BattleIds.PHYSICAL, 20, 0, BOAST, 33])
	Gen2ModHost.reset()
	assert_eq(data.move(number)["name"], "????????", "its mod is gone")


func test_a_mods_species_is_numbered_as_generation_5_does() -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	var data := Shelf.new()
	var number: int = host.first_content_number()
	assert_true(host.register_content(Gen2ContentOverlay.KIND_TYPE, &"mod", number, {"name": "Plasma", "like": &"electric"})["ok"])
	assert_true(host.register_content(Gen2ContentOverlay.KIND_SPECIES, &"mod", number, {"name": "Emberkit", "like": 37, "types": [&"fire"], "teachable": [TACKLE],
		"evolutions": [{"method": &"level", "parameter": 20, "target": 38}, {"method": &"item", "parameter": 82, "target": 38}], "dex": {"height": 200, "weight": 220}})["ok"])
	var row: Dictionary = data.species(number)
	assert_eq([data.type_like(number), row["types"], data.species_like(number), row["weight"], row["height"]], [Gen5Names.Type.ELECTRIC, [Gen5Names.Type.FIRE, Gen5Names.Type.FIRE], 37, 100, 6])
	assert_eq(data.evolutions(number).map(func(way: Dictionary) -> int: return Gen4Mon.evolution_method(data, way)), [Gen4Mon.Evolve.LEVEL, Gen4Mon.Evolve.ITEM])
	assert_true(Gen5Mon.is_taught(data, {"species": number, "form": 0}, 0, 0, TACKLE))
	assert_false(Gen5Mon.is_taught(data, {"species": number, "form": 0}, 0, 0, SPORE))
	assert_eq(host.register_content(Gen2ContentOverlay.KIND_MOVE, &"mod", number, {"name": "Haze", "type": &"mystery"})["reason"], &"unknown_content_word")


func test_a_mods_battle_stands_in_and_the_engine_settles_its_answer() -> void:
	Gen2ModHost.instance().register_battle_takeover(&"mod", Duels.new())
	var own: Dictionary = _mon(9, TACKLE)
	var setup: Dictionary = _battle([own], [_mon(1, SPORE), _mon(2, SPORE)], {"trainer_a": {"id": 3, "money": 10}}).setup
	assert_null(Gen5TakeoverPage.of(_data, setup.merged({"partner": {}})), "rules of its own")
	assert_null(Gen5TakeoverPage.of(_data, setup.merged({"type": Gen5BattleIds.FACILITY}, true)))
	var page: Gen5TakeoverPage = Gen5TakeoverPage.of(_data, setup)
	page.mount(self)
	page.step(Gen4Pad.new())
	var pressed: Array[int] = [PokeButton.A]
	page.step(Gen4Pad.new().step(pressed, pressed))
	assert_true(page.finished)
	assert_eq([page.result["outcome"], page.result["seen"], page.result["leveled"], page.result["money"]], ["won", [1, 2], [0], LEVEL * 10 * 4])
	assert_eq([own["hp"], own["level"]], [7, LEVEL + 1])
	page.close()
