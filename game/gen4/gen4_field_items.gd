class_name Gen4FieldItems
extends RefCounted
## Items used on the map, from the bag or by a button: [Gen4ItemUse] judges, this does what follows.

const FULL_SCREENS: Array[StringName] = [
	&"town_map", &"journal", &"poffin_case", &"pal_pad", &"vs_recorder", &"apricorn_box", &"berry_pots", &"unown_report", &"read_mail", &"dowsing_machine",
]
const FLUTE_MAPS: Array[int] = [220, 584, 585] ## Spear Pillar, `MapHeader_IsAzureFluteAllowed`.
const VAR_ARCEUS_EVENT: int = 0x4045
const ARCEUS_MARK: int = 0x1123
const RADAR_SCRIPT: int = 8970 ## `SCRIPT_ID(POKE_RADAR, 0)`

var kit: Gen4FieldUnderground
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field
	kit = Gen4FieldUnderground.new(field)


func usable(item: int) -> int: ## [enum Gen4ItemUse.Refusal] for here and now.
	return Gen4ItemUse.refusal(_field.data, item, place())


func place() -> Dictionary: ## What [method Gen4ItemUse.refusal] asks about.
	var state: Gen4State = _field.state
	var player: Gen4FieldPlayer = _field.player
	var body: Gen4Object = player.body
	var cycling: bool = player.ride == Gen4FieldPlayer.Ride.BIKE
	var bridge: bool = body.on_bridge and (Gen4FieldTiles.bike_bridge_vertical(body.under) or Gen4FieldTiles.bike_bridge_horizontal(body.under))
	var road: bool = not _field.is_heartgold() and state.flag(Gen4FieldFlags.CYCLING_ROAD)
	var ahead: int = _field.input.tile_looked_at()
	return {
		"partner": state.flag(Gen4FieldFlags.PARTNER), "costume": player.ride == Gen4FieldPlayer.Ride.COSTUME, "cycling": cycling,
		"surfing": player.ride == Gen4FieldPlayer.Ride.SURF, "locked": bridge or road or not _field.is_heartgold() and state.flag(Gen4FieldFlags.GATE_BIKE),
		"cycling_road": road, "closed": state.flag(Gen4FieldFlags.SAFARI) or state.flag(Gen4FieldFlags.PARKS[_field.family]), "under": body.under, "ahead": ahead,
		"water": body.on_water(_field.ground, ahead), "elevated": body.on_bridge, "header": _field.header, "occupied": _on_event(body.tile),
		"distortion": _field.features.distorted(), "patch": _field.berries.at(_field.input.facing_object()), "flute": _hears_flute(), "alph": _field.features.waiting_chamber(),
	}


func _on_event(tile: Vector3i) -> bool: ## `Field_IsPlayerOnEvent...`: warps, triggers and signs keep the Explorer Kit out.
	if _field.events.warp_at(tile.x, tile.z) >= 0:
		return true
	return _field.events.triggers.any(func(row: Dictionary) -> bool: return Rect2i(row.x, row.z, row.width, row.length).has_point(Vector2i(tile.x, tile.z)))


func _hears_flute() -> bool: ## `CanUseAzureFlute`
	var ready: bool = _field.state.flag(Gen4FieldFlags.CLEARED) and _field.state.variable(VAR_ARCEUS_EVENT) == ARCEUS_MARK
	return ready and _field.national_dex() and _field.map in FLUTE_MAPS


func use(item: int, button: bool = false) -> bool: ## Whether anything came of it.
	var row: Dictionary = Gen4ItemUse.use(_field.data, _field.state, item, place(), button)
	if row.action in FULL_SCREENS:
		_field.run_task(_show.bind({"kind": "screen", "screen": row.action, "item": item}))
		return true
	match row.action:
		&"message":
			_field.run_task(_show.bind({"kind": "notice", "text": row.text}))
		&"gb_sounds":
			_field.play_music()
			_field.run_task(_show.bind({"kind": "notice", "text": row.text}))
		&"party":
			_field.run_task(_show.bind({"kind": "party", "how": row.how}))
		&"script":
			_field.run_script(row.script, _field.input.facing_object())
			_field.scripts.give(row.values)
		&"fish":
			_field.run_task(_field.encounters.fish.bind(row.rod))
		&"bicycle":
			_field.run_task(_cycle)
		&"honey":
			_field.run_task(_field.moves.spread_scent)
		&"escape_rope":
			_field.run_task(_field.warps.travel.bind(_field.places.recall("exit"), Gen4FieldWarps.Travel.ESCAPE_ROPE))
		&"explorer_kit":
			_field.run_task(kit.set_out)
		&"poke_radar":
			_field.run_task(_search)
		_:
			return false
	return true


func _show(row: Dictionary) -> void:
	await _field.ask(row)


func _cycle() -> void: ## `MountOrUnmountBicycle`
	var player: Gen4FieldPlayer = _field.player
	await _field.ticked
	if player.ride == Gen4FieldPlayer.Ride.BIKE:
		player.change(Gen4FieldPlayer.Ride.WALK)
		_field.music.ride_bicycle(false)
		_field.follower.pops = true
	else:
		await _field.follower.go_in(true)
		_field.follower.pops = false
		if not _field.music.on_air:
			_field.music.ride_bicycle(true)
		player.change(Gen4FieldPlayer.Ride.BIKE)
		_field.encounters.break_chain()
	if not _field.music.on_air:
		_field.turn_music(1)
	await _field.ticked


func _search() -> void: ## `RadarSpawnPatchesTask`: a script says why nothing stirs.
	var why: int = await _field.encounters.radar.use()
	if why != Gen4FieldRadar.Result.DONE:
		_field.run_script(RADAR_SCRIPT + why - 1)
		_field.scripts.give([_field.encounters.radar.missing()])
