extends GutTest

const LEVEL: int = 50
const STAT: int = 50
const ROW: int = 17 ## Of the made-up type chart: Fire is strong against Normal, Grass weak, Ghost without effect.
const TACKLE: int = 33
const QUICK_ATTACK: int = 98
const FIRE: int = 1000
const GRASS: int = 1001
const GHOST: int = 1002
const SPORE: int = 147


class Cartridge:
	extends GameData

	var files: Gen4Files
	var blank := PackedStringArray()

	func _init() -> void:
		id = &"black2"
		generation = RomRegistry.GEN5
		blank.resize(4000)
		var chart := PackedByteArray()
		chart.resize(ROW * ROW)
		chart.fill(4)
		chart[Gen5Names.Type.FIRE * ROW] = 8
		chart[Gen5Names.Type.GRASS * ROW] = 2
		chart[Gen5Names.Type.GHOST * ROW] = 0
		var lists := PackedByteArray()
		lists.resize(0x400)
		var growth := PackedInt32Array()
		for level: int in 101:
			growth.append(level * level * level)
		files = Gen4Files.from_members({&"growtbl": [growth.to_byte_array()], &"table/type_chart": [chart], &"table/battle_lists": [lists],
			&"table/ai_item_parties": [lists], &"table/ai_absorbers": [lists], &"table/friendship_changes": [lists]})

	func gen4_files() -> Gen4Files:
		return files

	func gen4_names(_bank: StringName) -> PackedStringArray:
		return blank

	func species(number: int) -> Dictionary: ## The higher its number, the faster.
		return {"name": "", "growth_rate": 0, "abilities": [0, 0], "hidden_ability": 0, "types": [0, 0], "gender_ratio": 255, "friendship": 70, "weight": 100,
			"stats": {"hp": STAT, "attack": STAT, "defense": STAT, "speed": number * 10, "sp_attack": STAT, "sp_defense": STAT},
			"base_exp": 608, "learnset": [], "tmhm": [], "items": [0, 0, 0], "first_form": 0, "forms": 1}

	func move(number: int) -> Dictionary:
		var out: Dictionary = {"number": number, "pp": 35, "priority": int(number == QUICK_ATTACK), "condition": 0, "effect_chance": 0, "duration": 0,
			"turns": [0, 0], "heal": 0, "target": 0, "stat_changes": [], "flags": 0, "effect": 0, "type": 0, "quality": 0, "class": 1, "power": 50,
			"accuracy": 101, "hits": [0, 0], "critical": 0, "flinch": 0, "drain": 0}
		out["type"] = {FIRE: Gen5Names.Type.FIRE, GRASS: Gen5Names.Type.GRASS, GHOST: Gen5Names.Type.GHOST}.get(number, 0)
		return out

	func item(_number: int) -> Dictionary:
		return {}


var _data := Cartridge.new()


func _mon(species: int, move: int, level: int = LEVEL) -> Dictionary:
	return Gen5Mon.create(_data, species, level, _dice(1), {"personality": 0, "nature": 0, "iv": 31, "moves": [move]})


func _dice(value: int) -> Gen5Random:
	var out := Gen5Random.new()
	out.value = value
	return out


func _battle(mine: Array, theirs: Array, more: Dictionary = {}) -> Gen5Battle:
	return Gen5Battle.new(_data, {"player": mine, "enemy": theirs, "type": Gen5BattleIds.TRAINER, "random": _dice(7), "no_experience": true,
		"options": {"battle_style": 1}}.merged(more, true))


func _reply(battle: Gen5Battle) -> Dictionary: ## The first move at the first target, and whoever can follow.
	match str(battle.request["kind"]):
		"action":
			return {"action": "fight"}
		"target":
			return {"target": (battle.request["choices"] as Array)[0]}
		"switch":
			for slot: int in 6:
				if slot < battle.clients[0].party.size() and slot not in battle.request["blocked"]:
					return {"party": slot}
		"yes_no":
			return {"yes": true}
		"rotation":
			return {"turned": 0, "slot": 0}
	return {"slot": 0}


func _play(battle: Gen5Battle, turns: int = 100) -> Array[Dictionary]:
	var out: Array[Dictionary] = battle.run()
	while not battle.over and battle.turn < turns:
		battle.answer(_reply(battle))
		out.append_array(battle.run())
	return out


func _attackers(shown: Array[Dictionary]) -> Array:
	return shown.filter(func(row: Dictionary) -> bool: return row["kind"] == "animation").map(func(row: Dictionary) -> int: return row["attacker"])


func test_a_blow_follows_the_formula_and_the_type_chart() -> void:
	for row: Array in [[TACKLE, 30, 36], [FIRE, 40, 48], [GRASS, 10, 12]]:
		for dice: int in 20:
			var battle: Gen5Battle = _battle([_mon(9, row[0])], [_mon(1, SPORE)], {"random": _dice(dice)})
			var first: Dictionary = _play(battle, 1).filter(func(shown: Dictionary) -> bool: return shown["kind"] == "hit")[0]["targets"][0]
			var lost: int = first["from"] - first["to"]
			assert_true(lost >= row[1] and lost <= row[2] or lost >= row[1] * 2 and lost <= row[2] * 2 + 1, "%d took %d" % [row[0], lost])


func test_ghosts_do_not_touch_a_normal_one() -> void:
	var shown: Array[Dictionary] = _play(_battle([_mon(9, GHOST)], [_mon(1, GHOST)]), 3)
	assert_true(shown.filter(func(row: Dictionary) -> bool: return row["kind"] == "hit").is_empty())


func test_priority_comes_before_speed() -> void:
	assert_eq(_attackers(_play(_battle([_mon(1, TACKLE)], [_mon(9, TACKLE)]), 1)), [1, 0])
	assert_eq(_attackers(_play(_battle([_mon(1, QUICK_ATTACK)], [_mon(9, TACKLE)]), 1)), [0, 1])


func test_one_that_comes_asleep_wakes_up() -> void:
	for dice: int in 20:
		var sleeper: Dictionary = _mon(9, TACKLE)
		sleeper["status"] = 1
		var battle: Gen5Battle = _battle([sleeper], [_mon(1, GHOST)], {"random": _dice(dice)})
		_play(battle, 1)
		assert_true(battle.mons[0].has(Gen5BattleIds.SLEEP))
		_play(battle, 4)
		assert_false(battle.mons[0].has(Gen5BattleIds.SLEEP))


func test_another_follows_the_one_that_falls() -> void:
	var battle: Gen5Battle = _battle([_mon(1, GHOST), _mon(9, FIRE)], [_mon(5, FIRE), _mon(5, GHOST)])
	var shown: Array[Dictionary] = _play(battle)
	assert_eq(battle.results["outcome"], "won")
	assert_eq(shown.filter(func(row: Dictionary) -> bool: return row["kind"] == "faint").map(func(row: Dictionary) -> int: return row["number"]), [0, 6, 7])


func test_a_party_of_one_can_stand_in_a_double_battle() -> void:
	var battle: Gen5Battle = _battle([_mon(9, FIRE)], [_mon(1, TACKLE)], {"style": Gen5BattleIds.DOUBLES})
	_play(battle)
	assert_eq(battle.results["outcome"], "won")


func test_the_same_dice_make_the_same_battle() -> void:
	var fights: Array = range(2).map(func(_time: int) -> Array:
		return _play(_battle([_mon(4, TACKLE), _mon(5, FIRE)], [_mon(5, TACKLE), _mon(4, GRASS)], {"style": Gen5BattleIds.DOUBLES})))
	assert_eq(str(fights[0]), str(fights[1]))


func test_black_and_white_lose_the_top_of_a_great_experience() -> void:
	var earned: Callable = func(id: StringName) -> int:
		_data.id = id
		var shown: Array[Dictionary] = _play(_battle([_mon(9, FIRE, 99)], [_mon(1, GHOST, 100)], {"no_experience": false}))
		return shown.filter(func(row: Dictionary) -> bool: return row["kind"] == "exp_gained")[0]["amount"]
	assert_between(earned.call(&"black"), 4000, 6000)
	assert_between(earned.call(&"black2"), 18000, 19000)
