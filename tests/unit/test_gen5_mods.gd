extends Gen5BattleTest

const POTION: int = 17
const BALL: int = 4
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


class Announced: ## A cartridge of one move, whose name is in its lines.
	extends Gen5BattleTest.Cartridge

	func gen4_names(bank: StringName) -> PackedStringArray:
		return PackedStringArray(["", "", "", "It used\nMove 1!", "Move 1 used\nMove 1!", "Move 1 used\nMove 1!"]) if bank == &"battle_moves" else super(bank)

	func move(number: int) -> Dictionary:
		return super(number).merged({"name": "Move %d" % number})


class World:
	extends Gen5FieldTest.Cartridge # Whose games start in the yard, a door away from the room.

	var home: int = 0

	func map_count() -> int:
		return home + 1

	func world_map_header(group: int, number: int) -> Dictionary:
		return super(group, Gen5FieldTest.YARD if number == home else number) if number <= Gen5FieldTest.YARD or number == home else {}


func _world(scripts: Array, in_room: PackedByteArray) -> World:
	var from: Gen5FieldTest.Cartridge = Gen5FieldTest.cartridge(&"black2", scripts, [], in_room)
	var out := World.new()
	out.id = from.id
	out.generation = from.generation
	out.members = from.members
	out.home = Gen5Field.STARTS[Gen5Layout.SECOND]
	out.set_content_overlay(Gen2ContentOverlay.new())
	out._catalog = Gen2WorldCatalog.build(out)
	return out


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
	assert_eq(host.register_move_effect(&"mod", 0, [["ON_NOTHING", "boast"], ["ON_DAMAGE_END_2", "brag"], "boast"])["detail"],
			"0: ON_NOTHING boast, ON_DAMAGE_END_2 brag, boast")
	assert_true(host.register_move_effect(&"mod", 0, [["ON_DAMAGE_END_2", "boast"], ["ON_DAMAGE_END_2", "boast"], "effect:0"])["ok"])
	assert_eq(host.register_move_effect(&"other", 0, ["effect:0"])["reason"], &"duplicate_move_effect")
	_play(_battle([_mon(9, TACKLE)], [_mon(1, SPORE)]), 1)
	assert_eq(heard, [TACKLE, TACKLE, SPORE, SPORE], "both steps, for each side's move")


func test_a_mods_move_has_what_it_leaves_out() -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	var data := Shelf.new()
	var number: int = host.first_content_number()
	assert_true(host.register_content(Gen2ContentOverlay.KIND_MOVE, &"mod", number,
			{"name": "Boast", "effect": BOAST, "power": 20, "pp": 5, "animation": 33})["ok"])
	var spec := Gen5MoveSpec.of(data.move(number))
	assert_eq([spec.category, spec.power, spec.most_hits, spec.effect, data.move(number)["animation"]], [Gen5BattleIds.PHYSICAL, 20, 0, BOAST, 33])
	Gen2ModHost.reset()
	assert_eq(data.move(number)["name"], "????????", "its mod is gone")


func test_a_mods_move_is_announced_as_the_cartridges_are() -> void:
	_data = Announced.new()
	var said: Array = _play(_battle([_mon(9, TACKLE)], [_mon(1, SPORE)]), 1).map(func(row: Dictionary) -> String: return row.get("text", ""))
	assert_true(said.has("It used\nMove 33!"), str(said))
	assert_true(said.has("Move 1 used\nMove 147!"), "over whoever is called the same")


func test_a_mods_species_is_numbered_as_generation_5_does() -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	var data := Shelf.new()
	var number: int = host.first_content_number()
	assert_true(host.register_content(Gen2ContentOverlay.KIND_TYPE, &"mod", number, {"name": "Plasma", "like": &"electric"})["ok"])
	assert_true(host.register_content(Gen2ContentOverlay.KIND_SPECIES, &"mod", number, {"name": "Emberkit", "like": 37, "types": [&"fire"],
		"teachable": [TACKLE],
		"evolutions": [{"method": &"level", "parameter": 20, "target": 38}, {"method": &"item", "parameter": 82, "target": 38}],
		"dex": {"height": 200, "weight": 220}})["ok"])
	var row: Dictionary = data.species(number)
	assert_eq([data.type_like(number), row["types"], data.species_like(number), row["weight"], row["height"]],
			[Gen5Names.Type.ELECTRIC, [Gen5Names.Type.FIRE, Gen5Names.Type.FIRE], 37, 100, 6])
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


func test_an_item_of_a_script_is_a_site_that_waits_for_the_story() -> void:
	var give: Array = [["push_flag", Gen5FieldTest.FLAG], ["push", 1], ["stack_compare", 1], ["jump_if", Gen5ScriptContext.LAST_CONDITION, "no"],
			["item_add", POTION, 2, Gen5FieldTest.RESULT], ["no:"], ["end"]]
	for told: bool in [true, false]:
		var triggers: Array = [Gen5FieldTest.trigger(Vector2i(8, 8), 2)] if told else []
		var data: World = _world([give, [["flag_set", Gen5FieldTest.FLAG], ["end"]]], Gen5FieldTest.events([Gen5FieldTest.person(1, Vector2i(5, 7), 1)],
				[Gen5FieldTest.warp(Gen5FieldTest.DOOR, Gen5FieldTest.YARD, 0, Gen5Events.Transition.DOOR)], triggers))
		var rows: Array = data.catalog().rows().filter(func(row: Dictionary) -> bool: return row["kind"] == Gen2WorldCatalog.KIND_ITEM)
		assert_eq(rows.map(func(row: Dictionary) -> Array: return [row["item"], row["quantity"], row["cell"], row["requires"]]),
				[[POTION, 2, Vector2i(5, 7), [{"event": Gen5FieldTest.FLAG}]]])
		assert_eq(data.catalog().story().setters.map(func(row: Dictionary) -> Array: return row["sets"]), [["e:%d" % Gen5FieldTest.FLAG]] if told else [])
		var walk: Gen2WorldReachability = Gen2WorldReachability.build(data, data.catalog().story())
		var graph: Dictionary = walk.graph({})
		var reached := PackedByteArray()
		reached.resize(int(graph["count"]))
		Gen2WorldReachability.spread(graph, reached, Array(walk.place_nodes(graph, Gen2WorldProgression.start_place(data))), {})
		assert_eq(Array(walk.place_nodes(graph, [0, Gen5FieldTest.ROOM, 5, 6])).map(func(node: int) -> int: return reached[node]), [1], "Through the yard's door.")
		data._overlay.patch(Gen2ContentOverlay.KIND_CHECK, &"mod", int(rows[0]["id"]), {"item": BALL, "quantity": 5})
		var here: Gen5Field = Gen5FieldTest.field(data)
		here.state.set_flag(Gen5FieldTest.FLAG, told)
		Gen4FieldTest.walk(here, PokeButton.A, 1)
		Gen4FieldTest.run(here)
		assert_eq(here.state.item_counts(), {BALL: 5} if told else {}, "What the mod put there.")
		here.close()


func test_every_zones_table_has_a_number_of_its_own() -> void:
	var numbers: Dictionary = {}
	for zone: int in [61, 317, 573]:
		for season: int in 4:
			numbers[Gen2ContentOverlay.encounter_number(&"rustling_grass", 0, zone, season)] = true
	assert_eq([numbers.size(), numbers.has(-1)], [12, false])
	Gen2ModHost.instance().set_target_game(&"crystal")
	assert_eq(Gen2ContentOverlay.encounter_number(&"grass", 0, 317), -1, "A byte is all that map numbers had.")
