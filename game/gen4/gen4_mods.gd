class_name Gen4Mods
extends RefCounted

## [Gen2ModHost]'s side of a Generation 4 session, as [Gen3Mods] is of Generation 3's: what mods
## read of the run, and what they ask of the field, spent while it stands free.

const PROGRESS_STEPS: int = 8 ## Between two readings of the run for [signal Gen2ModHost.progress_changed].
const MOD_ROW: String = "mod:" ## Before a mod's own entry in [method start_rows].
const SOUNDS: Dictionary = { ## [constant Gen2ModHost.NOTICE_SOUNDS]' names, in Sinnoh and in HeartGold.
	&"item": [&"SEQ_FANFA4", &"SEQ_ME_ITEM"], &"key_item": [&"SEQ_FANFA4", &"SEQ_ME_KEYITEM"], &"get_badge": [&"SEQ_BADGE", &"SEQ_ME_BADGE"],
	&"transaction": [&"SEQ_SE_DP_REGI", &"SEQ_SE_DP_REGI"],
}
const REQUESTS: Dictionary = { ## What the field asks its page for, by the `runtime_request` kinds the world channel already carries.
	"mart": &"mart_requested", "battle": &"battle_requested", "slot_machine": &"slot_machine_requested", "diploma": &"diploma_requested",
	"hall_of_fame": &"hall_of_fame_requested", "pc": &"pc_requested", "town_map": &"town_map_requested", "trade": &"trade_requested", "save": &"quick_save_requested",
}
const SOURCES: Dictionary = {
	&"set_inventory_source": &"_inventory", &"set_progress_source": &"_progress", &"set_party_source": &"_party",
	&"set_hidden_items_source": &"_hidden_items", &"set_roamers_source": &"_roamers",
}
const GIVE_ITEM: Array[int] = [2044, 2033] ## The common script that hands over an item with its words and its tune, in Sinnoh and in HeartGold.
const GIVEN: int = 0x8004 ## The variables it reads the item and how many from.

var on_map: Gen4WorldMods ## Null without a host.
var _page_ref: WeakRef
var _clock: int = 0
var _asked: Array[Dictionary] = [] ## What actors wait for.
var _fighting: Dictionary = {} ## The actor's request whose battle this is.


func _init(page: Gen4FieldPage) -> void:
	_page_ref = weakref(page)
	var host: Gen2ModHost = Gen2ModHost.instance()
	for source: StringName in SOURCES if host != null else {}:
		host.call(source, Callable(self, SOURCES[source]))
	if host != null:
		on_map = Gen4WorldMods.new(page)


static func close() -> void: ## The session is over, so nothing answers for a run.
	var host: Gen2ModHost = Gen2ModHost.instance()
	for source: StringName in SOURCES if host != null else {}:
		host.call(source, Callable())


static func start_rows(field: Gen4Field) -> Array: ## What stands above EXIT besides HOME, as `{action, label, entry}`.
	var state: Gen4State = field.state
	var host: Gen2ModHost = Gen2ModHost.instance()
	var out: Array = []
	if host == null:
		return out
	if not field.moves.offers().is_empty():
		out.append({"action": &"moves", "label": "MOVES"})
	if not host.option_mod_ids().is_empty() or host.view_ids().size() > 1:
		out.append({"action": &"mods", "label": "MODS"})
	for entry: Dictionary in host.start_menu_entries({"party_count": state.party.size(), "pokedex": state.extra.get("dex", {}).get("obtained", false), "pokegear": false, "challenge": false}):
		out.append({"action": StringName(MOD_ROW + String(entry["kind"])), "label": String(entry["label"]), "entry": entry})
	return out


func step() -> void: ## After each of the field's own.
	var host: Gen2ModHost = Gen2ModHost.instance()
	if host == null:
		return
	_page().sounds.append_array(on_map.step())
	for request: Dictionary in on_map.actors.take_requests():
		if request["kind"] == Gen2WorldActors.REQUEST_CRY:
			_page().sounds.append({"kind": "cry", "species": int(request["species"]), "form": 0})
		else:
			_asked.append(request)
	_clock += 1
	if _clock % PROGRESS_STEPS == 0:
		host.refresh_progress()
	if _page().stands_free():
		_spend(host)


func _page() -> Gen4FieldPage:
	return _page_ref.get_ref()


func _spend(host: Gen2ModHost) -> void: ## One thing a step, since each may take the field.
	for request: Dictionary in host.take_world_requests():
		if request["kind"] == &"pokemon_gift":
			publish(give(request))
		else:
			var refused: StringName = &"no_gs_ball_event" if request["kind"] == &"gs_ball" else _place_roamer(request)
			if refused != &"":
				host.refuse_world_request(request, refused)
	var asked: Dictionary = host.take_notice_request()
	if not asked.is_empty():
		_page().banner.tell(asked)
		var heard: Array = SOUNDS.get(asked.get("sound", &""), [])
		if not heard.is_empty():
			_page().sounds.append({"kind": "sound" if asked["sound"] == &"transaction" else "fanfare", "id": heard[int(_page().field.is_heartgold())]})
	if not _asked.is_empty():
		_page().field.run_task(_answer_actor.bind(_asked.pop_front()))
		return
	var gifts: Array[Dictionary] = host.take_item_gift_requests()
	if not gifts.is_empty():
		var field: Gen4Field = _page().field
		field.run_script(GIVE_ITEM[int(field.is_heartgold())])
		field.scripts.set_variable(GIVEN, int(gifts[0]["item"]))
		field.scripts.set_variable(GIVEN + 1, int(gifts[0]["quantity"]))
		host.requeue_item_gifts(gifts.slice(1))
		return
	var cells: Array[Vector2i] = host.take_hidden_item_requests()
	for index: int in cells.size():
		if _take_hidden(cells[index]):
			host.requeue_hidden_items(cells.slice(index + 1))
			return


func _answer_actor(request: Dictionary) -> void: ## A task of the field.
	var field: Gen4Field = _page().field
	var told: Dictionary = {"ok": true, "kind": request["kind"], "tag": request.get("tag", &"")}
	match request["kind"]:
		Gen2WorldActors.REQUEST_POKEMON_GIFT:
			told = give(request)
			publish(told)
		Gen2WorldActors.REQUEST_BATTLE:
			_fighting = request
			await _fight(field, request["values"])
			return
		Gen2WorldActors.REQUEST_CATCH_DEMO:
			_fighting = request
			var lesson: Dictionary = (field.scripts.helper(Gen4ScriptBattles) as Gen4ScriptBattles).lesson(int(request["values"]["pokemon"]), int(request["values"]["level"]))
			await field.battles.fight(lesson.merged({"mod_tag": request["values"]["mod_tag"]}), true)
			return
		Gen2WorldActors.REQUEST_TEXT, Gen2WorldActors.REQUEST_YES_NO:
			for page: String in String(request["text"]).split(Gen2TextStream.PAGE_BREAK):
				field.put({"kind": "open_box"})
				await field.ask({"kind": "say", "text": page})
			if request["kind"] == Gen2WorldActors.REQUEST_YES_NO:
				told["accepted"] = int(await field.ask({"kind": "yes_no"})) == 1
			field.put({"kind": "close_box"})
		_:
			told = {"ok": false, "kind": request["kind"], "tag": request.get("tag", &""), "reason": &"unsupported_generation"}
	Gen2WorldActors.answer(request["actor"], told)


func _fight(field: Gen4Field, values: Dictionary) -> void: ## A wild Pokémon, or one of the persons under a trainer's number.
	if values["kind"] == &"wild":
		await field.battles.meet(field.encounters.wild.create(int(values["pokemon"]), int(values["level"])), &"wild", {"mod_tag": values["mod_tag"]})
		return
	var number: int = values["trainer_group"]
	var data: GameData = _page().data
	var setup: Dictionary = Gen4BattleSetup.versus(data, field.battles.own({"mod_tag": values["mod_tag"]}), number)
	if int(values["trainer_id"]) > 0:
		var who: Dictionary = data.trainer(number).merged(data.trainer(number)["trainers"][values["trainer_id"]], true)
		setup.merge({"trainers": {1: who}, "enemy": Gen4Mon.trainer_party(data, number, who)}, true)
	await field.battles.fight(setup)
	if not field.battles.won():
		await field.battles.black_out()


static func _hidden_signs(field: Gen4Field) -> Array:
	return field.events.signs.filter(func(row: Dictionary) -> bool: return row.kind == Gen4Events.SignKind.HIDDEN_ITEM)


func _take_hidden(cell: Vector2i) -> bool: ## As if the player had pressed A before it.
	var field: Gen4Field = _page().field
	for row: Dictionary in _hidden_signs(field):
		if Vector2i(row.x, row.z) == cell and not field.state.flag(field.scripts.hidden_item_flag(row.script)):
			field.run_script(row.script)
			return true
	return false


func give(request: Dictionary) -> Dictionary: ## A Pokémon given with no script to say so.
	var page: Gen4FieldPage = _page()
	var state: Gen4State = page.state
	var species: int = int(request["species"])
	var out: Dictionary = {"type": &"pokemon_gift", "species": species, "level": int(request["level"]), "tag": request.get("tag", &""), "id": request.get("id", &""), "ok": false}
	if not page.data.has_species(species):
		return out.merged({"reason": &"invalid_pokemon_gift"})
	var known: bool = state.dex_caught.has(species)
	var mon: Dictionary = Gen4Mon.create(page.data, species, int(request["level"]), state.random,
		{"ot_id": state.trainer_id, "ot_name": state.player_name, "ot_gender": state.gender, "met_location": int(page.field.header["label"])})
	var kept: Dictionary = state.keep(mon)
	if kept.is_empty():
		return out.merged({"reason": &"storage_full"})
	page.field.own(mon)
	return out.merged(kept).merged({"ok": true, "newly_caught": not known}, true)


func take(row: Dictionary) -> void: ## The field's own requests, before anything answers them.
	var kind: String = row["screen"] if row["kind"] == "screen" else row["kind"]
	if REQUESTS.has(kind):
		publish({"event": {"type": &"runtime_request", "request": row.merged({"kind": REQUESTS[kind]}, true)}})
	elif kind in ["map", "zone"]:
		publish({"events": [{"type": &"map_entered", "map": Vector2i(0, int(row["map"])), "connected": kind == "zone"}]})


func battle_begins() -> void:
	if Gen2ModHost.instance() != null:
		Gen2ModHost.instance().set_battle_messages_open(true)


func battle_ended(setup: Dictionary, results: Dictionary) -> void:
	if Gen2ModHost.instance() != null:
		Gen2ModHost.instance().set_battle_messages_open(false)
	var ended: Dictionary = Gen4BattleMods.ended(setup, results)
	Gen2ModHost.publish(Gen2ModHost.CHANNEL_BATTLE, ended)
	if setup.has("visible_encounter"):
		on_map.encounters.battle_finished(StringName(setup["visible_encounter"]), ended)
	if not _fighting.is_empty():
		Gen2WorldActors.answer(_fighting["actor"], ended.merged({"ok": true, "kind": _fighting["kind"], "tag": _fighting["values"]["mod_tag"]}, true))
		_fighting = {}


static func publish(event: Dictionary) -> void:
	Gen2ModHost.publish(Gen2ModHost.CHANNEL_WORLD, event)


func _inventory() -> Dictionary:
	return {} if _page() == null else _page().state.item_counts()


func _hidden_items() -> Array:
	return [] if _page() == null else hidden_items(_page().field)


static func hidden_items(field: Gen4Field) -> Array: ## This map's, by their squares, and whether each is `taken`.
	var scripts: Gen4ScriptHost = field.scripts
	return _hidden_signs(field).map(func(row: Dictionary) -> Dictionary:
		var found: Vector3i = scripts.hidden_item(row.script)
		var flag: int = scripts.hidden_item_flag(row.script)
		return {"cell": Vector2i(row.x, row.z), "item": found.x, "quantity": found.y, "flag": flag, "taken": field.state.flag(flag)})


func _place_roamer(request: Dictionary) -> StringName: ## What stands in the way, if anything.
	var roamers: Gen4FieldRoamers = _page().field.roamers
	if int(request["slot"]) >= roamers.record.list.size():
		return &"no_such_roam_slot"
	if not roamers.record.list[int(request["slot"])].is_empty():
		return &"roam_slot_taken"
	if not _page().data.has_species(int(request["species"])):
		return &"unknown_wild_species"
	roamers.release(int(request["slot"]), int(request["species"]), int(request["level"]))
	return &""


func _roamers() -> Array: ## [method Gen2ModHost.roamers]' rows.
	return [] if _page() == null else _page().field.roamers.abroad()


func _progress() -> Dictionary:
	return {} if _page() == null else Gen2ModProgress.of_gen4(_page().state, _page().data)


func _party() -> Array:
	return [] if _page() == null else Gen2ModProgress.party_of_mons(_page().state.party)
