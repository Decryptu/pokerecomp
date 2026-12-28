class_name Gen5Mods
extends NdsMods
## What mods ask of a field in Unova.

const SOUNDS: Dictionary[StringName, StringName] = { ## [constant Gen2ModHost.NOTICE_SOUNDS]' names.
	&"item": &"SEQ_ME_ITEM", &"key_item": &"SEQ_ME_KEYITEM", &"get_badge": &"SEQ_ME_BADGE", &"transaction": &"SEQ_SE_SYS_22",
}
const REQUESTS: Dictionary[String, StringName] = {
	"shop": &"mart_requested", "battle": &"battle_requested", "diploma": &"diploma_requested", "national_diploma": &"diploma_requested",
	"hall_of_fame": &"hall_of_fame_requested", "pc": &"pc_requested",
	"town_map": &"town_map_requested", "trade": &"trade_requested", "save": &"quick_save_requested",
}
const GIVE_ITEM: int = 2807 ## The common script that hands over an item with its words and its tune.


static func start_rows(on: Gen5Field) -> Array:
	return rows(not on.uses.offers().is_empty(), {"party_count": on.state.party.size(), "pokedex": on.state.flag(Gen5FieldMenu.Flag.POKEDEX)})


func _stand_on_map() -> NdsWorldMods:
	return Gen5WorldMods.new(_shown())


func _shown() -> Gen5FieldPage:
	return page() as Gen5FieldPage


func field() -> NdsField:
	return _on()


func _on() -> Gen5Field:
	return _shown().field


func _tell(notice: Dictionary) -> void:
	_shown().notes.tell(notice)


func _tune(name: StringName) -> Dictionary:
	return {"kind": "sound" if name == &"transaction" else "fanfare", "id": SOUNDS[name]} if SOUNDS.has(name) else {}


func _hand_over(item: int, count: int) -> void:
	_on().run_script(GIVE_ITEM)
	var given: Array[int] = [item, count]
	_on().host.give(given)


static func _hidden_signs(on: Gen5Field) -> Array:
	return on.events.signs.filter(func(row: Dictionary) -> bool: return row.kind == Gen5Events.HIDDEN)


func _take_hidden(cell: Vector2i) -> bool:
	for row: Dictionary in _hidden_signs(_on()):
		if Vector2i(row.x, row.z) == cell and not _on().state.flag(Gen5ItemScripts.flag(_on().family, row.script)):
			_on().run_script(row.script)
			return true
	return false


func _signs() -> Array:
	return hidden_items(_on())


static func hidden_items(on: Gen5Field) -> Array: ## This zone's, by their squares, and whether each is `taken`.
	return _hidden_signs(on).map(func(row: Dictionary) -> Dictionary:
		var found: Vector2i = Gen5ItemScripts.held(on.files, row.script, on.data.gen4_sites())
		var flag: int = Gen5ItemScripts.flag(on.family, row.script)
		return {"cell": Vector2i(row.x, row.z), "item": found.x, "quantity": found.y, "flag": flag, "taken": on.state.flag(flag)})


func _place_roamer(request: Dictionary) -> StringName:
	var roamers: Gen5FieldRoamers = _on().roamers
	if int(request["slot"]) >= roamers.slots():
		return &"no_such_roam_slot"
	if roamers.mood(int(request["slot"])) == Gen5FieldRoamers.Mood.AWAKE:
		return &"roam_slot_taken"
	if not _on().data.has_species(int(request["species"])):
		return &"unknown_wild_species"
	roamers.release(int(request["slot"]), int(request["species"]), int(request["level"]))
	return &""


func _abroad() -> Array:
	return _on().roamers.abroad()


func _made(species: int, level: int) -> Dictionary:
	var state: Gen5State = _on().state
	return Gen5Mon.create(_on().data, species, level, state.random, state.owner().merged({"met_location": int(_on().header["label"])}))


func _own(mon: Dictionary) -> void:
	_on().dex.take(mon)


func _teach(values: Dictionary) -> void:
	_on().battles.show_catching(Vector2i(int(values["pokemon"]), int(values["level"])))
	await _until_back()
	_on().battles.come_back()


func _until_back() -> void:
	while _on().battles.busy():
		await _on().passed


func _fight(values: Dictionary) -> void:
	var on: Gen5Field = _on()
	if values["kind"] == &"wild":
		var maker := Gen5Wild.new(on, PackedByteArray(), Gen5Wild.Kind.GRASS, true)
		await on.encounters.meet_one({"mod_tag": values["mod_tag"], "wild": [maker.create(int(values["pokemon"]), int(values["level"]), 0)]})
		return
	on.battles.trainers({"one": int(values["trainer_group"]), "two": 0, "flags": 0, "mod_tag": values["mod_tag"]})
	await _until_back()
	if on.battles.won():
		on.battles.come_back()
	else:
		await on.story.black_out()


func _say(text: String, asks: bool) -> bool:
	for part: String in text.split(Gen2TextStream.PAGE_BREAK):
		await _on().ask({"kind": "say", "window": "system", "text": part})
	var out: bool = asks and int(await _on().ask({"kind": "yes_no"})) == 0
	_on().put({"kind": "close_window"})
	return out


func take(row: Dictionary) -> void: ## The field's own requests, before anything answers them.
	var kind: String = String(row.get("screen", "")) if row["kind"] == "screen" else String(row["kind"])
	if REQUESTS.has(kind):
		publish_request(REQUESTS[kind], row)
	elif kind == "zone":
		publish_map(int(row["zone"]), bool(row.get("walked", false)))


func battle_ended(setup: Dictionary, results: Dictionary) -> void:
	hear_end(setup, Gen5BattleMods.ended(setup, results))
