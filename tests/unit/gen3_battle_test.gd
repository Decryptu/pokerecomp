class_name Gen3BattleTest
extends GutTest # What the battle's tests share: a cartridge with a handful of scripts, two sides and a battle that always rolls 1.

const SCRIPT_BYTES: int = 0x8000
const FREE: int = 0x7000 # Past every script the engine asks for by name.
const NO_THOUGHT: int = 0x7F00 # An AI script that likes every move alike.
const TACKLE: int = 1
const QUICK_ATTACK: int = 2
const EMBER: int = 3
const RANDOM: int = 0x02000000


class Dice:
	extends Gen3Random

	func next() -> int: # Always 1: hits, never a critical hit, 99 per cent damage.
		return 1


class Cartridge:
	extends GameData

	var runs: Dictionary = {}

	func species(number: int) -> Dictionary:
		return {"name": "MON%d" % number, "index": number, "growth_rate": 0, "abilities": [0, 0], "types": [0, 0] if number == 1 else [12, 12], "gender_ratio": 127, "friendship": 70, "catch_rate": 255, "base_exp": 70,
			"stats": {"hp": 50, "attack": 50, "defense": 50, "speed": 50, "sp_attack": 50, "sp_defense": 50}, "ev_yield": {}, "learnset": [], "evolutions": []}

	func move(number: int) -> Dictionary:
		return {"name": "MOVE%d" % number, "effect": 0, "power": 40, "type": 10 if number == EMBER else 0, "accuracy": 100, "pp": 10, "effect_chance": 0, "target": 0, "priority": 1 if number == QUICK_ATTACK else 0, "flags": 0}

	func item(number: int) -> Dictionary:
		return {"name": "ITEM%d" % number, "hold_effect": 0, "hold_effect_parameter": 0, "pocket": 0, "type": 0, "battle_usage": 0, "secondary_id": 0}

	func gen3_assets(_section: StringName) -> Gen3Assets:
		return Gen3Assets.from_runs(runs)


func _code(lines: Array) -> PackedByteArray: # `[command, operands...]` as the cartridge writes them.
	var out := PackedByteArray()
	for line: Array in lines:
		var opcode: int = -1
		var sizes: String = ""
		for index: int in Gen3BattleCommands.COMMANDS.size():
			var words: PackedStringArray = Gen3BattleCommands.COMMANDS[index].split(":")
			if words[0] == line[0]:
				opcode = index
				sizes = words[1] if words.size() > 1 else ""
				break
		out.append(opcode)
		for at: int in sizes.length():
			for byte: int in int(sizes[at]):
				out.append(int(line[at + 1]) >> byte * 8 & 0xFF)
	return out


func _place(scripts: PackedByteArray, at: int, lines: Array) -> void:
	for byte: int in _code(lines):
		scripts[at] = byte
		at += 1


func _named(name: String) -> int:
	return Gen3BattleAssets.SCRIPTS[name][2]


func _cartridge(more: Array = []) -> Cartridge:
	var out := Cartridge.new()
	out.id = &"emerald"
	out.generation = RomRegistry.GEN3
	var scripts := PackedByteArray()
	scripts.resize(SCRIPT_BYTES)
	scripts.fill(_code([["end2"]])[0])
	scripts.encode_u32(0, Gen3BattleState.ROM_BASE + FREE)
	_place(scripts, FREE, [["attackcanceler"], ["attackstring"], ["ppreduce"], ["critcalc"], ["damagecalc"], ["typecalc"], ["adjustnormaldamage"], ["healthbarupdate", 0], ["datahpupdate", 0],
		["tryfaintmon", 0, 0, 0], ["end"]])
	_place(scripts, _named("FaintTarget"), [["dofaintanimation", 0], ["return"]])
	_place(scripts, _named("FaintAttacker"), [["return"]])
	_place(scripts, _named("HandleFaintedMon"), [["checkteamslost", 0], ["end2"]])
	_place(scripts, FREE + 0x100, more)
	scripts[NO_THOUGHT] = Gen3BattleAi.AI_COMMANDS.find("end . .")
	for logic: int in 32:
		scripts.encode_u32(Gen3BattleAssets.AI_SCRIPTS[2] + logic * 4, Gen3BattleState.ROM_BASE + NO_THOUGHT)
	var ratios := PackedByteArray([10, 40, 10, 35, 10, 30, 10, 25, 10, 20, 10, 15, 10, 10, 15, 10, 20, 10, 25, 10, 30, 10, 35, 10, 40, 10])
	var odds := PackedByteArray()
	for chance: int in [16, 8, 4, 3, 2]:
		odds.append_array([chance, 0])
	out.runs = {"scripts": scripts, "string_ids": PackedByteArray([0, 0]), "stage_ratios": ratios, "type_chart": PackedByteArray([10, 12, 20, 0, 12, 5, 0xFF, 0xFF, 0]), "type_items": PackedByteArray(),
		"critical_odds": odds, "strings": PackedByteArray([0xFF]), "text_no_energy": Gen3Text.encode("NO ENERGY"), "text_already_in_battle": Gen3Text.encode("ALREADY OUT")}
	return out


func _mon(more: Dictionary = {}) -> Dictionary:
	return Gen3MenuFixture.mon("A", {"level": 50, "hp": 100, "stats": [100, 100, 100, 100, 100, 100], "moves": [TACKLE, QUICK_ATTACK, EMBER, TACKLE], "pp": [10, 10, 10, 10], "pp_ups": [0, 0, 0, 0]}.merged(more, true))


func _foe(more: Dictionary = {}) -> Dictionary:
	return _mon({"moves": [TACKLE, TACKLE, TACKLE, TACKLE]}.merged(more, true))


func _battle(player: Array, enemy: Array, more: Array = [], options: Dictionary = {}) -> Gen3Battle:
	return Gen3Battle.new(_cartridge(more), {"kind": "wild", "flags": 0, "player": player, "enemy": enemy, "random": Dice.new(), "player_name": "ASH", "ot_id": 0, "badges": 0}.merged(options, true))


func _started(player: Array, enemy: Array, more: Array = []) -> Gen3Battle:
	var battle: Gen3Battle = _battle(player, enemy, more)
	battle.advance()
	return battle


func _fight(battle: Gen3Battle, slot: int) -> Array[Dictionary]:
	battle.answer({"action": "fight"})
	battle.advance()
	battle.answer({"slot": slot, "target": 1})
	return battle.advance()


func _losses(events: Array[Dictionary]) -> Array:
	return events.filter(func(event: Dictionary) -> bool: return event["kind"] == "hp").map(func(event: Dictionary) -> Array: return [event["battler"], int(event["from"]) - int(event["to"])])
