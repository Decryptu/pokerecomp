class_name Gen4Mods
extends NdsMods
## What mods ask of a Generation 4 field.

const SOUNDS: Dictionary = { ## [constant Gen2ModHost.NOTICE_SOUNDS]' names, in Sinnoh and in HeartGold.
	&"item": [&"SEQ_FANFA4", &"SEQ_ME_ITEM"], &"key_item": [&"SEQ_FANFA4", &"SEQ_ME_KEYITEM"], &"get_badge": [&"SEQ_BADGE", &"SEQ_ME_BADGE"],
	&"transaction": [&"SEQ_SE_DP_REGI", &"SEQ_SE_DP_REGI"],
}
const REQUESTS: Dictionary = {
	"mart": &"mart_requested", "battle": &"battle_requested", "slot_machine": &"slot_machine_requested", "diploma": &"diploma_requested",
	"hall_of_fame": &"hall_of_fame_requested", "pc": &"pc_requested", "town_map": &"town_map_requested", "trade": &"trade_requested", "save": &"quick_save_requested",
}
const GIVE_ITEM: Array[int] = [2044, 2033] ## The common script that hands over an item with its words and its tune, in Sinnoh and in HeartGold.
const GIVEN: int = 0x8004 ## The variables it reads the item and how many from.


static func start_rows(on: Gen4Field) -> Array:
	return rows(not on.moves.offers().is_empty(), {"party_count": on.state.party.size(), "pokedex": on.state.extra.get("dex", {}).get("obtained", false)})


func _stand_on_map() -> NdsWorldMods:
	return Gen4WorldMods.new(page() as Gen4FieldPage)


func field() -> NdsField:
	return _on()


func _on() -> Gen4Field:
	return (page() as Gen4FieldPage).field


func _tell(notice: Dictionary) -> void:
	(page() as Gen4FieldPage).banner.tell(notice)


func _tune(name: StringName) -> Dictionary:
	return {"kind": "sound" if name == &"transaction" else "fanfare", "id": SOUNDS[name][int(_on().is_heartgold())]} if SOUNDS.has(name) else {}


func _hand_over(item: int, count: int) -> void:
	_on().run_script(GIVE_ITEM[int(_on().is_heartgold())])
	_on().scripts.set_variable(GIVEN, item)
	_on().scripts.set_variable(GIVEN + 1, count)


func _teach(values: Dictionary) -> void:
	var lesson: Dictionary = (_on().scripts.helper(Gen4ScriptBattles) as Gen4ScriptBattles).lesson(int(values["pokemon"]), int(values["level"]))
	await _on().battles.fight(lesson.merged({"mod_tag": values["mod_tag"]}), true)


func _say(text: String, asks: bool) -> bool:
	for part: String in text.split(Gen2TextStream.PAGE_BREAK):
		_on().put({"kind": "open_box"})
		await _on().ask({"kind": "say", "text": part})
	var out: bool = asks and int(await _on().ask({"kind": "yes_no"})) == 1
	_on().put({"kind": "close_box"})
	return out


func _fight(values: Dictionary) -> void:
	var on: Gen4Field = _on()
	if values["kind"] == &"wild":
		await on.battles.meet(on.encounters.wild.create(int(values["pokemon"]), int(values["level"])), &"wild", {"mod_tag": values["mod_tag"]})
		return
	var number: int = values["trainer_group"]
	var setup: Dictionary = Gen4BattleSetup.versus(on.data, on.battles.own({"mod_tag": values["mod_tag"]}), number)
	if int(values["trainer_id"]) > 0:
		var who: Dictionary = on.data.trainer(number).merged(on.data.trainer(number)["trainers"][values["trainer_id"]], true)
		setup.merge({"trainers": {1: who}, "enemy": Gen4Mon.trainer_party(on.data, number, who)}, true)
	await on.battles.fight(setup)
	if not on.battles.won():
		await on.battles.black_out()


static func _hidden_signs(on: Gen4Field) -> Array:
	return on.events.signs.filter(func(row: Dictionary) -> bool: return row.kind == Gen4Events.SignKind.HIDDEN_ITEM)


func _take_hidden(cell: Vector2i) -> bool:
	for row: Dictionary in _hidden_signs(_on()):
		if Vector2i(row.x, row.z) == cell and not _on().state.flag(_on().scripts.hidden_item_flag(row.script)):
			_on().run_script(row.script)
			return true
	return false


func _signs() -> Array:
	return hidden_items(_on())


static func hidden_items(on: Gen4Field) -> Array: ## This map's, by their squares, and whether each is `taken`.
	var scripts: Gen4ScriptHost = on.scripts
	return _hidden_signs(on).map(func(row: Dictionary) -> Dictionary:
		var found: Vector3i = scripts.hidden_item(row.script)
		var flag: int = scripts.hidden_item_flag(row.script)
		return {"cell": Vector2i(row.x, row.z), "item": found.x, "quantity": found.y, "flag": flag, "taken": on.state.flag(flag)})


func _made(species: int, level: int) -> Dictionary:
	var state: Gen4State = _on().state
	return Gen4Mon.create(_on().data, species, level, state.random,
		{"ot_id": state.trainer_id, "ot_name": state.player_name, "ot_gender": state.gender, "met_location": int(_on().header["label"])})


func _own(mon: Dictionary) -> void:
	_on().own(mon)


func take(row: Dictionary) -> void: ## The field's own requests, before anything answers them.
	var kind: String = row["screen"] if row["kind"] == "screen" else row["kind"]
	if REQUESTS.has(kind):
		publish_request(REQUESTS[kind], row)
	elif kind in ["map", "zone"]:
		publish_map(int(row["map"]), kind == "zone")


func battle_ended(setup: Dictionary, results: Dictionary) -> void:
	hear_end(setup, Gen4BattleMods.ended(setup, results))


func _place_roamer(request: Dictionary) -> StringName:
	var roamers: Gen4FieldRoamers = _on().roamers
	if int(request["slot"]) >= roamers.record.list.size():
		return &"no_such_roam_slot"
	if not roamers.record.list[int(request["slot"])].is_empty():
		return &"roam_slot_taken"
	if not _on().data.has_species(int(request["species"])):
		return &"unknown_wild_species"
	roamers.release(int(request["slot"]), int(request["species"]), int(request["level"]))
	return &""


func _abroad() -> Array:
	return _on().roamers.abroad()
