class_name Gen3Mods
extends RefCounted # [Gen2ModHost]'s side of a Generation 3 session: what mods read of the run, and what they ask of the field, spent while it stands free.

const PROGRESS_FRAMES: int = 16 # Between two readings of the run for [signal Gen2ModHost.progress_changed].
const MOD_ROW: String = "mod:" # Before a mod's own entry in [method start_rows].
const SOUNDS: Dictionary = { # [constant Gen2ModHost.NOTICE_SOUNDS]' names: `MUS_OBTAIN_ITEM`, `MUS_OBTAIN_KEY_ITEM`, `MUS_OBTAIN_BADGE` and `SE_SHOP`.
	&"ruby": {&"item": 370, &"key_item": 370, &"get_badge": 369, &"transaction": 95},
	&"emerald": {&"item": 370, &"key_item": 370, &"get_badge": 369, &"transaction": 95},
	&"firered": {&"item": 258, &"key_item": 318, &"get_badge": 260, &"transaction": 248},
}
const REQUESTS: Dictionary = { # What the field asks its session for, by the `runtime_request` kinds the world channel already carries.
	"mart": &"mart_requested", "wild_battle": &"battle_requested", "trainer_battle": &"battle_requested", "playslotmachine": &"slot_machine_requested",
	"phone_call": &"phone_call_requested", "ShowDiploma": &"diploma_requested", "Special_ShowDiploma": &"diploma_requested", "GameClear": &"hall_of_fame_requested",
	"ShowPokemonStorageSystemPC": &"pc_requested", "FieldShowRegionMap": &"town_map_requested", "ShowTownMap": &"town_map_requested",
	"DoInGameTradeScene": &"trade_requested", "SaveGame": &"quick_save_requested",
}

var notice: Gen3ModNotice
var on_map: Gen3WorldMods
var _game_ref: WeakRef
var _clock: int = 0
var _asked: Array = [] # By actors, and not yet begun.
var _fighting: Dictionary = {} # The actor's request a battle came of.
var _regional: Dictionary = {}


func _init(game: Gen3Game) -> void:
	_game_ref = weakref(game)
	notice = Gen3ModNotice.new(game.data, game.events)
	_regional = Gen3Dex.regional(game.data)
	on_map = Gen3WorldMods.new(game.field)
	var host: Gen2ModHost = Gen2ModHost.instance()
	host.set_inventory_source(_inventory)
	host.set_hidden_items_source(_hidden_items)
	host.set_progress_source(_progress)
	host.set_party_source(_party)
	host.set_roamers_source(_roamers)


static func close() -> void: # The session is over, so nothing answers for a run.
	var host: Gen2ModHost = Gen2ModHost.instance()
	for source: Callable in [host.set_inventory_source, host.set_hidden_items_source, host.set_progress_source, host.set_party_source, host.set_roamers_source]:
		source.call(Callable())


static func place(field: Gen3FieldScreen) -> Array:
	return [field.host.objects.camera.group, field.host.objects.camera.number]


static func start_rows(data: GameData, events: Gen3EventData) -> Array: # What stands above EXIT, as `{action, label, stays}`; one that `stays` opens over the lit field.
	var host: Gen2ModHost = Gen2ModHost.instance()
	var flags: Dictionary = Gen3FieldInput.FLAGS[Gen3FieldInput.ENGINES[events.game]]
	var out: Array = []
	if not Gen3FieldMoves.offers(data, events).is_empty():
		out.append({"action": "moves", "label": "MOVES"})
	if not host.option_mod_ids().is_empty() or host.view_ids().size() > 1:
		out.append({"action": "mods", "label": "MODS"})
	for entry: Dictionary in host.start_menu_entries({"party_count": events.party.size(), "pokedex": events.flag_get(int(flags["pokedex"])),
			"pokegear": events.flag_get(int(flags.get("pokenav", 0))), "challenge": events.in_challenge()}):
		out.append({"action": MOD_ROW + String(entry["kind"]), "label": String(entry["label"]), "stays": entry.has("handler") or entry.get("action", &"") == Gen2ModHost.START_ACTION_OPEN_PC})
	return out


func _game() -> Gen3Game:
	return _game_ref.get_ref()


func frame() -> void: # After each of the field's own frames.
	notice.frame()
	for row: Dictionary in on_map.frame():
		_game().music.take(row)
	for request: Dictionary in on_map.actors.take_requests():
		if request["kind"] == Gen2WorldActors.REQUEST_CRY:
			_game().music.take({"kind": "cry", "species": int(request["species"])})
		else:
			_asked.append(request)
	_clock += 1
	if _clock % PROGRESS_FRAMES == 0:
		Gen2ModHost.instance().refresh_progress()
	if _game().field.stands_free():
		_spend()


func _spend() -> void: # One thing a frame, since each may take the field.
	var host: Gen2ModHost = Gen2ModHost.instance()
	for request: Dictionary in host.take_world_requests():
		_grant(request)
	if notice.state == Gen3MapPopup.State.GONE:
		var asked: Dictionary = host.take_notice_request()
		if not asked.is_empty():
			_game().popup.hide()
			notice.tell(asked)
			_play(asked["sound"])
	if not _asked.is_empty():
		_answer_actor(_asked.pop_front())
		return
	var gifts: Array[Dictionary] = host.take_item_gift_requests()
	if not gifts.is_empty():
		_game().field.host.give_item(int(gifts[0]["item"]), int(gifts[0]["quantity"]))
		host.requeue_item_gifts(gifts.slice(1))
		return
	var cells: Array[Vector2i] = host.take_hidden_item_requests()
	for index: int in cells.size():
		if _game().field.host.take_hidden_item(cells[index]):
			host.requeue_hidden_items(cells.slice(index + 1))
			return


func _answer_actor(request: Dictionary) -> void:
	var actor: Object = request["actor"]
	var told: Dictionary = {"ok": true, "kind": request["kind"], "tag": request.get("tag", &"")}
	match request["kind"]:
		Gen2WorldActors.REQUEST_POKEMON_GIFT:
			var given: Dictionary = give(request)
			publish(given)
			Gen2WorldActors.answer(actor, given)
		Gen2WorldActors.REQUEST_TEXT:
			_game().actions.tell(String(request["text"]), func() -> void: Gen2WorldActors.answer(actor, told))
		Gen2WorldActors.REQUEST_YES_NO:
			_game().actions.ask(String(request["text"]), func(yes: bool) -> void: Gen2WorldActors.answer(actor, told.merged({"accepted": yes})))
		_:
			_fighting = request
			for row: Dictionary in _game().field.host.meet(_battle_row(request)):
				_game().take(row.merged({"kind": "trainer_battle"}, true) if row.has("opponent_a") else row)


func _battle_row(request: Dictionary) -> Dictionary: # An actor's `battle` or `catch_demo` as the field asks for one.
	var values: Dictionary = request["values"]
	if values["kind"] == &"trainer":
		return {"opponent_a": _game().data.gen3_trainer(int(values["trainer_group"]), int(values["trainer_id"])), "opponent_b": 0, "defeat_a": 0, "defeat_b": 0, "victory": 0, "style": "", "mod_tag": values["mod_tag"]}
	var out: Dictionary = values.merged({"species": int(values["pokemon"])})
	if request["kind"] == Gen2WorldActors.REQUEST_CATCH_DEMO:
		out["style"] = "old_man" if _game().field.host.avatar.frlg else "wally"
		if out["style"] == "wally":
			out["lent"] = [Gen3PartySpecials.wally_mon(_game().data, _game().events)] # Or the player's own would fight.
	return out


func fought(request: Dictionary, ended: Dictionary) -> void: # The battle [param request] asked for is over.
	if request.has("visible_encounter"):
		on_map.encounters.battle_finished(StringName(request["visible_encounter"]), ended)
	if not _fighting.is_empty() and request.has("mod_tag"):
		Gen2WorldActors.answer(_fighting["actor"], ended.merged({"ok": true, "kind": _fighting["kind"]}))
		_fighting = {}


func _play(sound: StringName) -> void:
	var game: Gen3Game = _game()
	var number: int = int((SOUNDS[game.field.host.input.engine] as Dictionary).get(sound, 0))
	if number > 0:
		game.music.take({"kind": "sound" if sound == &"transaction" else "fanfare", "id": number})


func _grant(request: Dictionary) -> void:
	if request["kind"] == &"pokemon_gift":
		publish(give(request))
		return
	var refused: StringName = &"no_gs_ball_event" if request["kind"] == &"gs_ball" else _place_roamer(request)
	if refused != &"":
		Gen2ModHost.instance().refuse_world_request(request, refused)


func give(request: Dictionary) -> Dictionary: # A Pokémon given with no script to say so.
	var game: Gen3Game = _game()
	var species: int = int(request["species"])
	var out: Dictionary = {"type": &"pokemon_gift", "species": species, "level": int(request["level"]), "tag": request.get("tag", &""), "id": request.get("id", &""), "ok": false}
	if game.data.species(species).is_empty():
		return out.merged({"reason": &"invalid_pokemon_gift"})
	var known: bool = game.events.dex_caught.has(species)
	var mon: Dictionary = Gen3Mon.create(game.data, species, int(request["level"]), game.events.random, {"ot_id": game.events.trainer_id, "ot_name": game.events.player_name,
		"ot_gender": game.events.gender, "met_location": game.section()})
	match game.field.host.services.give(mon):
		Gen3ScriptServices.Given.NOWHERE: return out.merged({"reason": &"storage_full"})
		Gen3ScriptServices.Given.PARTY: out["destination"] = &"party"
		_: out.merge({"destination": &"box", "box": int(Gen3Storage.of(game.data, game.events).sent["box"])})
	return out.merged({"ok": true, "newly_caught": not known}, true)


func _place_roamer(request: Dictionary) -> StringName: # This generation keeps one, in slot 0.
	var game: Gen3Game = _game()
	if int(request["slot"]) != 0:
		return &"no_such_roam_slot"
	if not game.events.roamer.is_empty():
		return &"roam_slot_taken"
	if game.data.species(int(request["species"])).is_empty():
		return &"unknown_wild_species"
	Gen3Roamer.release(game.data, game.events, int(request["species"]), int(request["level"]))
	return &""


func take(row: Dictionary) -> void: # The field's own requests, before anything answers them.
	var kind: String = String(row.get("name", "")) if row["kind"] == "field_special" else String(row["kind"])
	if REQUESTS.has(kind):
		publish({"event": {"type": &"runtime_request", "request": row.merged({"kind": REQUESTS[kind]}, true)}})
	elif kind in ["map_loaded", "map_crossed"]:
		publish({"events": [{"type": &"map_entered", "map": Vector2i(int(row["group"]), int(row["number"])), "connected": kind == "map_crossed"}]})


static func publish(event: Dictionary) -> void:
	Gen2ModHost.publish(Gen2ModHost.CHANNEL_WORLD, event)


func _inventory() -> Dictionary:
	return {} if _game() == null else _game().events.bag.counts()


func _hidden_items() -> Array:
	return [] if _game() == null else _game().field.host.hidden_items()


func _progress() -> Dictionary:
	return {} if _game() == null else Gen2ModProgress.of_events(_game().events, _regional)


func _party() -> Array:
	return [] if _game() == null else Gen2ModProgress.party_of_events(_game().events)


func _roamers() -> Array:
	return [] if _game() == null else Gen3Roamer.abroad(_game().data, _game().events)
