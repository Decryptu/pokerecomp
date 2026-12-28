class_name NdsMods
extends RefCounted
## [Gen2ModHost]'s side of a session of a DS game, as [Gen3Mods] is of Generation 3's: what mods
## read of the run, and what they ask of the field, spent while it stands free.

const PROGRESS_STEPS: int = 8 ## Between two readings of the run for [signal Gen2ModHost.progress_changed].
const MOD_ROW: String = "mod:" ## Before a mod's own entry in [method rows].
const RENEW: String = "REPEL's effect wore off.\nUse another %s?"
const SOURCES: Dictionary = {
	&"set_inventory_source": &"_inventory", &"set_progress_source": &"_progress", &"set_party_source": &"_party",
	&"set_hidden_items_source": &"_hidden_items", &"set_roamers_source": &"_roamers",
}

var on_map: NdsWorldMods ## Null without a host.
var _page_ref: WeakRef
var _clock: int = 0
var _asked: Array[Dictionary] = [] ## What actors wait for.
var _fighting: Dictionary = {} ## The actor's request whose battle this is.


func _init(page: NdsFieldPage) -> void:
	_page_ref = weakref(page)
	var host: Gen2ModHost = Gen2ModHost.instance()
	for source: StringName in SOURCES if host != null else {}:
		host.call(source, Callable(self, SOURCES[source]))
	if host != null:
		on_map = _stand_on_map()


static func close() -> void: ## The session is over, so nothing answers for a run.
	var host: Gen2ModHost = Gen2ModHost.instance()
	for source: StringName in SOURCES if host != null else {}:
		host.call(source, Callable())


# --- What each generation has its own way with -----------------------------------------------------------------------

func _stand_on_map() -> NdsWorldMods:
	return null


func field() -> NdsField:
	return null


func _tell(_notice: Dictionary) -> void:
	pass


func _tune(_name: StringName) -> Dictionary: ## The row of one of [constant Gen2ModHost.NOTICE_SOUNDS], empty for none.
	return {}


func _hand_over(_item: int, _count: int) -> void: ## With its words and its tune.
	pass


func _take_hidden(_cell: Vector2i) -> bool: ## As if the player had pressed A before it.
	return false


func _signs() -> Array: ## The hidden items of this map, as [method Gen2ModHost.hidden_items] has them.
	return []


func _place_roamer(_request: Dictionary) -> StringName: ## What stands in the way, if anything.
	return &"no_such_roam_slot"


func _abroad() -> Array:
	return []


func _made(_species: int, _level: int) -> Dictionary: ## A Pokémon of the player's own, caught here.
	return {}


func _own(_mon: Dictionary) -> void: ## The Pokédex hears of it.
	pass


func _fight(_values: Dictionary) -> void: ## A wild Pokémon, or one of the persons under a trainer's number.
	pass


func _teach(_values: Dictionary) -> void: ## Somebody shows how to catch one.
	pass


func _say(_text: String, _asks: bool) -> bool: ## A window; whether yes was the answer.
	return false


# --- The rest --------------------------------------------------------------------------------------------------------

static func rows(knows_moves: bool, state: Dictionary) -> Array: ## What stands in the start menu besides the cartridge's own and HOME, as `{action, label, entry}`.
	var host: Gen2ModHost = Gen2ModHost.instance()
	var out: Array = []
	if host == null:
		return out
	if knows_moves:
		out.append({"action": &"moves", "label": "MOVES"})
	if not host.option_mod_ids().is_empty() or host.view_ids().size() > 1:
		out.append({"action": &"mods", "label": "MODS"})
	for entry: Dictionary in host.start_menu_entries(state.merged({"pokegear": false, "challenge": false})):
		out.append({"action": StringName(MOD_ROW + String(entry["kind"])), "label": String(entry["label"]), "entry": entry})
	return out


static func renewal(state: Gen4State, data: GameData, among: Array) -> int: ## [method Gen2ModHost.register_repel_renewal]'s offer, in place of the cartridge's line.
	var held: Dictionary = state.item_counts()
	var repels: Dictionary = {}
	for item: int in among:
		if held.has(item):
			repels[item] = int(data.item(item).get("hold_effect_parameter", 0))
	return Gen2ModHost.instance().repel_renewal_item(held, repels) if not repels.is_empty() and Gen2ModHost.instance() != null else 0


func page() -> NdsFieldPage:
	return _page_ref.get_ref()


func step() -> void: ## After each of the field's own.
	var host: Gen2ModHost = Gen2ModHost.instance()
	if host == null:
		return
	page().sounds.append_array(on_map.step())
	for request: Dictionary in on_map.actors.take_requests():
		if request["kind"] == Gen2WorldActors.REQUEST_CRY:
			page().sounds.append({"kind": "cry", "species": int(request["species"]), "form": 0})
		else:
			_asked.append(request)
	_clock += 1
	if _clock % PROGRESS_STEPS == 0:
		host.refresh_progress()
	if page().stands_free():
		_spend(host)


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
		_tell(asked)
		var heard: Dictionary = _tune(asked.get("sound", &""))
		if not heard.is_empty():
			page().sounds.append(heard)
	if not _asked.is_empty():
		field().run_task(_answer_actor.bind(_asked.pop_front()))
		return
	var gifts: Array[Dictionary] = host.take_item_gift_requests()
	if not gifts.is_empty():
		_hand_over(int(gifts[0]["item"]), int(gifts[0]["quantity"]))
		host.requeue_item_gifts(gifts.slice(1))
		return
	var cells: Array[Vector2i] = host.take_hidden_item_requests()
	for index: int in cells.size():
		if _take_hidden(cells[index]):
			host.requeue_hidden_items(cells.slice(index + 1))
			return


func _answer_actor(request: Dictionary) -> void: ## A task of the field.
	var told: Dictionary = {"ok": true, "kind": request["kind"], "tag": request.get("tag", &"")}
	match request["kind"]:
		Gen2WorldActors.REQUEST_POKEMON_GIFT:
			told = give(request)
			publish(told)
		Gen2WorldActors.REQUEST_BATTLE:
			_fighting = request
			await _fight(request["values"])
			return
		Gen2WorldActors.REQUEST_CATCH_DEMO:
			_fighting = request
			await _teach(request["values"])
			return
		Gen2WorldActors.REQUEST_TEXT:
			await _say(request["text"], false)
		Gen2WorldActors.REQUEST_YES_NO:
			told["accepted"] = await _say(request["text"], true)
		_:
			told = {"ok": false, "kind": request["kind"], "tag": request.get("tag", &""), "reason": &"unsupported_generation"}
	Gen2WorldActors.answer(request["actor"], told)


func give(request: Dictionary) -> Dictionary: ## A Pokémon given with no script to say so.
	var state: Gen4State = field().state
	var species: int = int(request["species"])
	var out: Dictionary = {"type": &"pokemon_gift", "species": species, "level": int(request["level"]), "tag": request.get("tag", &""), "id": request.get("id", &""), "ok": false}
	if not field().data.has_species(species):
		return out.merged({"reason": &"invalid_pokemon_gift"})
	var known: bool = state.dex_caught.has(species)
	var mon: Dictionary = _made(species, int(request["level"]))
	var kept: Dictionary = state.keep(mon)
	if kept.is_empty():
		return out.merged({"reason": &"storage_full"})
	_own(mon)
	return out.merged(kept).merged({"ok": true, "newly_caught": not known}, true)


func battle_begins() -> void:
	if Gen2ModHost.instance() != null:
		Gen2ModHost.instance().set_battle_messages_open(true)


func hear_end(setup: Dictionary, ended: Dictionary) -> void: ## [param ended] is the battle channel's last event.
	if Gen2ModHost.instance() != null:
		Gen2ModHost.instance().set_battle_messages_open(false)
	Gen2ModHost.publish(Gen2ModHost.CHANNEL_BATTLE, ended)
	if setup.has("visible_encounter"):
		on_map.encounters.battle_finished(StringName(setup["visible_encounter"]), ended)
	if not _fighting.is_empty():
		Gen2WorldActors.answer(_fighting["actor"], ended.merged({"ok": true, "kind": _fighting["kind"], "tag": _fighting["values"]["mod_tag"]}, true))
		_fighting = {}


static func publish(event: Dictionary) -> void:
	Gen2ModHost.publish(Gen2ModHost.CHANNEL_WORLD, event)


static func publish_map(map: int, on_foot: bool) -> void:
	publish({"events": [{"type": &"map_entered", "map": Vector2i(0, map), "connected": on_foot}]})


static func publish_request(kind: StringName, row: Dictionary) -> void: ## What the field asks its page for, by the kinds the world channel already carries.
	publish({"event": {"type": &"runtime_request", "request": row.merged({"kind": kind}, true)}})


func _inventory() -> Dictionary:
	return {} if page() == null else field().state.item_counts()


func _hidden_items() -> Array:
	return [] if page() == null else _signs()


func _roamers() -> Array:
	return [] if page() == null else _abroad()


func _progress() -> Dictionary:
	return {} if page() == null else Gen2ModProgress.of_ds(field().state, field().data)


func _party() -> Array:
	return [] if page() == null else Gen2ModProgress.party_of_mons(field().state.party)
