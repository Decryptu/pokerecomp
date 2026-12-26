class_name Gen4ScriptEvents
extends Gen4ScriptCommands
## What a Pokémon in the party opens by where it comes from, a gift of the time or the other version, and the scenes it
## leads to: Celebi's way through time and the shrine of the Sinjoh Ruins (`event_cutscene_celebi.c`,
## `event_cutscene_sinjoh.c`, `gymmick/sinjoh.c`).

enum Event { PICHU, ARCEUS_FROM_ORIGIN, ARCEUS_GIFT, CELEBI }
const SPECIES: Dictionary[Event, Array] = {
	Event.PICHU: [172, 25, 26], Event.ARCEUS_FROM_ORIGIN: [493], Event.ARCEUS_GIFT: [493], Event.CELEBI: [251],
}
const HALL_OF_ORIGIN: int = 86
const PAL_PARK: int = 55
const SINNOH: Array[String] = ["diamond", "pearl", "platinum"]
const RIVALS: Dictionary[int, String] = {382: "heartgold", 383: "soulsilver"} ## Kyogre and Groudon, and where each is met.
const SCENE: int = 72 ## Tags, up to the three of a scene.
const CIRCLES: Array[Array] = [[79, [80, 81]], [82, [83, 84]], [85, [86, 87]]]
const CIRCLES_TURN: int = 100
const CIRCLES_CLOSE: int = 150
const EGGS: Array[Array] = [[88, [100, 90, 91, 89]], [92, [100, 94, 95, 93]], [96, [100, 98, 99, 97]]]
const TIME: Array = [75, [76, 78, 77]]
const TIME_STILL: int = 30
const TIME_TURNS: int = 180
const TIME_SEEN: int = 80
const TIME_FADES: int = 30
const LAMP: Array = [0, [1, 2]]
const LAMP_AT := Vector3(136.0, 0.0, 160.0)
const LAMP_SOUNDS: Dictionary[int, int] = {0: 0, 30: 0, 50: 0, 60: 64, 70: 128, 80: 192} ## Frames, and how much higher.
const LAMP_LASTS: int = 90
const LAMP_WHITE: int = 60


func cmd_follower_poke_is_event_trigger(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var mon: Dictionary = state.party[values[1]] if values[1] < state.party.size() else {}
	set_result(values[2], values[0] < SPECIES.size() and opens(mon, values[0] as Event, int(mon.get("ot_id", 0)) == state.trainer_id))
	return false


static func opens(mon: Dictionary, event: Event, mine: bool) -> bool: ## `MonMetadataMatchesEvent`, and the species it is for.
	if mon.is_empty() or mon.get("egg", false) or int(mon.species) not in SPECIES[event]:
		return false
	if event == Event.PICHU and not Gen4Mon.is_shiny(mon):
		return false
	var hatched: bool = int(mon.get("egg_location", 0)) != 0
	var place: int = int(mon.get("met_location", 0))
	var gift: bool = not hatched and place != PAL_PARK and bool(mon.get("fateful", false))
	if event != Event.ARCEUS_FROM_ORIGIN:
		return gift
	return not hatched and not gift and not mine and place == HALL_OF_ORIGIN and String(mon.get("met_game", "")) in SINNOH


func cmd_check_kyogre_groudon_in_party(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], has_both(state.party))
	return false


static func has_both(party: Array) -> bool:
	return RIVALS.keys().all(func(species: int) -> bool:
		return party.any(func(mon: Dictionary) -> bool:
			return int(mon.species) == species and not mon.get("egg", false) and int(mon.get("egg_location", 0)) == 0 and String(mon.get("met_game", "")) == RIVALS[species]))


# --- Scenes ----------------------------------------------------------------------------------------------------

func _white(out: bool, steps: int) -> void:
	field.start_fade(out, steps, 1, 0 if out else 1, true)
	await field.wait_fade()


func _partner() -> Gen4Object:
	var partner: Gen4Object = field.follower.body()
	return partner if partner != null else field.player.body


func _show(tag: int, scene: Array, at: Vector3, more: Dictionary) -> void:
	put({"kind": "model_add", "tag": tag, "archive": Gen4FieldGoldShows.ARCHIVE, "model": scene[0], "animations": PackedInt32Array(scene[1]), "at": at}.merged(more))


func _play(tag: int) -> void:
	put({"kind": "model_set", "tag": tag, "shown": true, "plays": true})


func cmd_start_celebi_time_travel(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(_through_time)
	return true


func _through_time() -> void: ## `Task_CelebiTimeTravelCutscene`
	await _white(true, 4)
	var partner: Gen4Object = _partner()
	_show(SCENE, TIME, Vector3(partner.position) / Gen4Object.UNIT, {"plays": false, "stays": true})
	partner.hidden = partner != field.player.body
	await _white(false, 4)
	_play(SCENE)
	await field.wait(TIME_STILL)
	put({"kind": "camera_roll", "turns": -1.0, "frames": TIME_TURNS})
	var ends: int = field.frame + TIME_TURNS
	await field.wait(TIME_SEEN)
	await _white(true, TIME_FADES)
	while field.frame < ends:
		await field.ticked
	put({"kind": "model_remove", "tag": SCENE})


func cmd_hg_1cb(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(_light_lamp)
	return true


func _light_lamp() -> void: ## `ov02_02245BC8`: Ampharos lights Olivine's lighthouse.
	_show(SCENE, LAMP, LAMP_AT, {"loops": 0})
	for frame: int in LAMP_LASTS:
		await field.ticked
		if LAMP_SOUNDS.has(frame):
			put({"kind": "sound", "id": &"SEQ_SE_DP_FW411", "pitch": LAMP_SOUNDS[frame]})
		if frame == 50:
			field.sound(&"SEQ_SE_DP_F207")
	field.start_fade(true, 24, 2, 0, true)
	await field.wait_fade()
	await field.wait(LAMP_WHITE)
	put({"kind": "model_remove", "tag": SCENE})
	put({"kind": "light", "number": Gen4MapViewLight.LIGHTHOUSE_LIT})
	field.start_fade(false, 18, 1, 1, true)
	await field.wait_fade()


func cmd_unown_circle(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(_circle)
	return true


func _circle() -> void: ## `Task_SinjohCutscene`
	await _white(true, 2)
	var at: Vector3 = Vector3(_partner().position) / Gen4Object.UNIT
	for index: int in CIRCLES.size():
		_show(SCENE + index, CIRCLES[index], at, {"plays": false, "stays": true, "shown": index < CIRCLES.size() - 1})
	await _white(false, 2)
	_play(SCENE)
	_play(SCENE + 1)
	put({"kind": "model_set", "tag": SCENE + 2, "shown": true})
	await field.wait(CIRCLES_TURN)
	_play(SCENE + 2)
	await field.wait(CIRCLES_CLOSE)
	await _white(true, 2)
	for index: int in CIRCLES.size():
		put({"kind": "model_remove", "tag": SCENE + index})


func cmd_start_sinjoh_egg_cutscene(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_hatch.bind(EGGS[values[0]]))
	return true


func _hatch(egg: Array) -> void: ## `Task_SinjohGetEggCutscene`
	await _white(true, 2)
	_show(SCENE, egg, Vector3(_partner().position) / Gen4Object.UNIT, {"plays": false, "stays": true})
	await _white(false, 2)
	_play(SCENE)
	await field.wait(Gen4MapViewModels.length(field.files, Gen4FieldGoldShows.ARCHIVE, PackedInt32Array(egg[1])) + 1)
	put({"kind": "model_remove", "tag": SCENE})


func cmd_mystri_stage_gymmick_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.features.begin(&"sinjoh")
	return false


func cmd_sinjoh_set_chosen_legend(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.features.press.bind(values[0]))
	return true


func cmd_sinjoh_freeze_all_models(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var floor_lights := field.features.puzzle as Gen4FieldPuzzleJohtoSinjoh
	if floor_lights != null:
		floor_lights.put_out()
	return false
