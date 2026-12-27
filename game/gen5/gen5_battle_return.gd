class_name Gen5BattleReturn
extends RefCounted
## What becomes of the party once a battle is over (`battle_event_battle_return.c`), as far as nobody is asked.

const CHANCES: int = 9
const RARE: int = 20 ## Where the two lists begin, in bytes.
const COMMON: int = 42
const RAREST: int = 98 ## Of a hundred: the two rare things.
const LAST_LEVELS: int = 9
const HONEY: int = 94
const BURMY: int = 412
const GROWS_AFTER: Array[String] = ["won", "fled", "caught"]


static func apply(b: Gen5Battle) -> void:
	if b.type > Gen5BattleIds.TRAINER:
		return
	var party: Array = b.setup["player"]
	if not b.setup.has("dream_ball"):
		_look_after(b, party)
	if not (b.results["caught"] as Dictionary).is_empty():
		var setup: Dictionary = b.setup
		var owner: Dictionary = {"ot_id": setup.get("ot_id", 0), "ot_name": setup.get("player_name", ""), "ot_gender": setup.get("player_gender", 0)}
		Gen5Mon.set_catch_data(b.data, b.results["caught"], owner, b.results["caught_ball"], int(setup.get("location", 0)), 0,
			setup.get("date", [0, 0, 0]))
	if b.results["outcome"] in GROWS_AFTER:
		b.results["evolutions"] = _evolutions(b, party)


static func _look_after(b: Gen5Battle, party: Array) -> void:
	Gen4Mon.apply_pokerus(party, b.random)
	Gen4Mon.spread_pokerus(party, b.random)
	if b.results["outcome"] == "won":
		for mon: Dictionary in party:
			_find(b, mon)
	for slot: int in b.results["appeared"]:
		_cloak(b, party[slot])
		if int(party[slot]["species"]) == Gen5Mon.SHAYMIN: # One that froze is seen in its other form.
			(b.results["met"] as Array).append(party[slot])
	for mon: Dictionary in party:
		if int(mon["ability"]) == Gen5BattleIds.Ability.NATURAL_CURE and not bool(mon["egg"]):
			mon["status"] = 0


static func _find(b: Gen5Battle, mon: Dictionary) -> void: ## `EventBattleReturn_PickupItems`
	if bool(mon["egg"]) or int(mon["item"]) != 0:
		return
	var table: PackedByteArray = Gen5Tables.of(b.data.gen4_files(), &"pickup")
	var levels: int = mini((int(mon["level"]) - 1) / 10, LAST_LEVELS)
	match int(mon["ability"]):
		Gen5BattleIds.Ability.PICKUP:
			if b.random.below(10) == 0:
				mon["item"] = found(table, levels, b.random.below(100))
		Gen5BattleIds.Ability.HONEY_GATHER:
			if b.random.below(100) < table[CHANCES + levels]:
				mon["item"] = HONEY


static func found(table: PackedByteArray, levels: int, roll: int) -> int: ## By Pickup, at so many tens of levels.
	if roll >= RAREST:
		return table.decode_u16(RARE + (levels + 99 - roll) * 2)
	for index: int in CHANCES:
		if roll < table[index]:
			return table.decode_u16(COMMON + (levels + index) * 2)
	return 0


static func _cloak(b: Gen5Battle, mon: Dictionary) -> void: ## `burmyTransform`: a Burmy that came out dresses in what lies around.
	if int(mon["species"]) != BURMY:
		return
	var files: Gen4Files = b.data.gen4_files()
	var ground: int = Gen5Arena.place_row(files, Gen5Layout.family(b.data.id) == Gen5Layout.SECOND, int(b.setup.get("background", 0)), b.terrain)["stage"]
	var cloaks: PackedByteArray = Gen5Tables.of(files, &"burmy_cloaks")
	for at: int in range(0, cloaks.size(), 4):
		if cloaks.decode_u16(at) == ground:
			Gen5Mon.set_form(b.data, mon, cloaks.decode_u16(at + 2))
			return


static func _evolutions(b: Gen5Battle, party: Array) -> Array[Dictionary]: ## In the party's order, for the field to play.
	var out: Array[Dictionary] = []
	var slots: Array = b.results["leveled"].duplicate()
	slots.sort()
	for slot: int in slots:
		var row: Dictionary = Gen5Mon.level_evolution_row(b.data, party[slot], not bool(b.setup.get("night", false)), party,
			int(b.setup.get("evolution_place", 0)))
		if not row.is_empty():
			out.append({"slot": slot, "species": int(row["target"]), "method": int(row["method"])})
	return out
