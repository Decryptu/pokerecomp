class_name Gen5Field
extends NdsField
## The overworld of the Unova games, without any drawing: a page calls [method step] thirty times a second and does what [method take] says.

const NEEDS_FLASH: int = 1
const LIT: int = 2
const MUSIC_SWAPS: Dictionary[int, int] = {0x409: 0x40A} ## White's songs for Black's.
const GOES_ON: Dictionary[StringName, int] = Gen5ScriptSubway.AWAY ## The next time, the game goes on where a script said.
const AFTERWARDS: int = 0x4041 ## Set when a script then has more to tell.
const GO_ON: int = 0x83B
const OPENING := Vector2i(29, 30) ## The sequels' first two scripts, before the land is seen and after.
const FIRST_ITEMS: Array[Array] = [[621, 437], [626, 437]] ## An Xtransceiver, by the player's gender, and a Pal Pad.
const CLOCK_EVERY: int = 30
const STARTS: Dictionary[StringName, int] = {&"black": 391, &"black2": 427} ## Where a new game begins, on the square one flies to.

var zone: int = -1
var header: Dictionary = {}
var events := Gen5Events.new()
var ground: Gen5FieldGround
var crowd: Gen5Actors
var player: Gen5FieldPlayer
var camera: Gen5FieldCamera
var props: Gen5FieldProps
var clock: Gen5FieldClock
var lands: Gen5FieldLands
var fades := Gen5FieldFade.new()
var dex: Gen5Dex
var daycare: Gen5FieldDaycare
var story: Gen5FieldStory
var battles: Gen5FieldBattles
var pair: Gen5FieldPair
var scenes: Gen5FieldScenes
var roamers: Gen5FieldRoamers
var powers: Gen5PassPowers
var puzzle: Gen5FieldPuzzle ## Null in most zones.
var rush: Gen5CityRush ## Likewise.
var changes: Gen5FieldChanges
var input: Gen5FieldInput
var sight: Gen5FieldSight
var encounters: Gen5FieldEncounters
var grottoes: Gen5Grottoes
var funfest: Gen5Funfest
var music: Gen5FieldMusic
var pushing: Gen5FieldPushing
var rails: Gen5FieldRails
var flare: Gen5FieldFlare
var rides: Gen5FieldRides
var mount: Gen5FieldMount
var strides: Gen5FieldStrides
var travel: Gen5FieldTravel
var uses: Gen5FieldUses
var voices: Dictionary = {} ## The parts of the song the scripts let one hear.
var saved: bool = false ## This journey is on the disk already.
var host := Gen5FieldHost.new() ## Runs the scripts.
var continued: bool = false ## A saved game goes on here (`FieldStatus_CheckContinueFlag`), until its zone is there.
var weather: int = 0
var dark: bool = false ## The zone needs Flash.
var lit: bool = false ## And it has been used.
var dowses: bool = false ## The Dowsing MCHN is out.
var memory: Dictionary ## What the field saves besides: `state.extra.field`.
var _named: int = -1 ## The label shown last.
var _texts: Dictionary[int, PackedStringArray] = {}


func _init(game: GameData, saved: Gen4State) -> void:
	super(game, saved, Gen5Layout.family(game.id))
	memory = state.extra.get_or_add("field", {})
	clock = Gen5FieldClock.new(Gen5Tables.of(files, &"season_hours"))
	ground = Gen5FieldGround.new(files, null)
	lands = Gen5FieldLands.new(files, state, game.id)
	crowd = Gen5Actors.new(state, ground, _rows, family)
	crowd.looks = Gen5ActorLooks.new(files)
	crowd.fallen = memory.get_or_add("boulders", {})
	player = Gen5FieldPlayer.new(Gen5Actor.new(), crowd, family, state.gender == 1)
	camera = Gen5FieldCamera.new(self)
	props = Gen5FieldProps.new(self)
	dex = Gen5Dex.new(files, state)
	daycare = Gen5FieldDaycare.new(self)
	story = Gen5FieldStory.new(self)
	battles = Gen5FieldBattles.new(self)
	pair = Gen5FieldPair.new(self)
	scenes = Gen5FieldScenes.new(self)
	roamers = Gen5FieldRoamers.new(self)
	powers = Gen5PassPowers.new(files)
	changes = Gen5FieldChanges.new(self)
	input = Gen5FieldInput.new(self)
	sight = Gen5FieldSight.new(self)
	encounters = Gen5FieldEncounters.new(self)
	grottoes = Gen5Grottoes.new(self)
	funfest = Gen5Funfest.new(self)
	music = Gen5FieldMusic.new(self)
	pushing = Gen5FieldPushing.new(self)
	rails = Gen5FieldRails.new(self)
	flare = Gen5FieldFlare.new(self)
	rides = Gen5FieldRides.new(self)
	mount = Gen5FieldMount.new(self)
	strides = Gen5FieldStrides.new(self)
	travel = Gen5FieldTravel.new(self)
	uses = Gen5FieldUses.new(self)
	host = Gen5ScriptHost.new(self)


func close() -> void: ## Lets go of the parts, which all hold the field.
	host.close()
	daycare = null
	story = null
	battles = null
	pair = null
	scenes = null
	camera = null
	props = null
	host = null
	puzzle = null
	rush = null
	changes = null
	input = null
	sight = null
	encounters = null
	grottoes = null
	funfest = null
	music = null
	pushing = null
	rails = null
	flare = null
	rides = null
	mount = null
	strides = null
	travel = null
	uses = null


func begin() -> void: ## Where the state says; a new game's first scripts lead indoors.
	fade_screens(Gen5FieldFade.MAIN_BLACK | Gen5FieldFade.SUB_BLACK, Gen5FieldFade.FULL, Gen5FieldFade.FULL, 0)
	var place: Dictionary = state.place
	if place.is_empty():
		var now: Dictionary = clock.now.call()
		state.extra["started"] = [now.year, now.month, now.day]
		host.run_at_once(Gen5ScriptHost.NEW_GAME)
		enter_zone(fly_place(STARTS[family]))
		if family == Gen5Layout.SECOND:
			_begin_unseen()
		else:
			Gen4Mail.box(state)[0] = Gen5Mail.from_bianca(data).kept()
			run_task(_appear.bind(Gen5FieldChanges.Look.BLACK))
		return
	var elsewhere: Variant = state.extra.get(Gen5ScriptMaps.NEXT_ZONE)
	var led: bool = state.flag(GOES_ON[family]) and elsewhere is Dictionary
	state.set_flag(GOES_ON[family], false)
	if led:
		var at: Array = elsewhere.at
		enter_zone({"zone": int(elsewhere.zone), "at": Vector3i(int(at[0]), int(at[1]), int(at[2])), "facing": int(elsewhere.facing)})
		player.restore(memory.get("player", {}))
	else:
		var was: Dictionary = memory.get("player", {})
		var rail: Array = was.get("rail", [])
		enter_zone({"zone": int(place.map), "at": Vector3i(int(place.x), int(place.y), int(place.z)), "facing": int(place.facing), "again": true,
			"rail": Gen5FieldChanges.spot(rail) if not rail.is_empty() else null})
		player.restore(was)
		encounters.phenomenon.restore(memory.get("phenomenon", {}))
	if led and state.variable(AFTERWARDS) != 0:
		run_script(GO_ON)
	else:
		run_task(_appear.bind(Gen5FieldChanges.Look.SEASON))


func _begin_unseen() -> void: ## `EventFieldFirst_Callback`: a script sets the scene in the dark, and another plays it.
	for item: int in FIRST_ITEMS[state.gender]:
		Gen4Bag.add(data, state, item)
	player.body.hidden = true
	run_script(OPENING.x)
	host.after = run_task.bind(func() -> void:
		await changes.uncover(Gen5FieldChanges.Look.BLACK)
		run_script(OPENING.y))


func _appear(look: Gen5FieldChanges.Look) -> void:
	await changes.uncover(look, season() - 1)
	show_name()


func store() -> void: ## Writes everything into [member state], ready to be saved.
	var at: Vector3i = player.body.grid()
	state.place = {"map": zone, "x": at.x, "y": at.y, "z": at.z, "facing": player.body.facing}
	memory["player"] = player.to_dict()
	memory["phenomenon"] = encounters.phenomenon.to_dict()
	memory["people"] = crowd.to_rows()
	memory["weather"] = weather


func step(given: Gen4Pad) -> void: ## A thirtieth of a second.
	pad = given
	frame += 1
	_fade = maxi(_fade - 1, 0)
	passed.emit()
	if _tasks > 0:
		ticked.emit()
	if _tasks == 0 and host.running():
		host.step()
	if idle() and not input.check():
		rails.change_over(player.way_from(pad))
		player.move(pad, season())
		if frame % CLOCK_EVERY == 0:
			Gen5Days.catch_up(self)
	sight.step()
	crowd.heed(pad, sight.is_seen_by)
	crowd.step_moves()
	crowd.step()
	_cross()
	powers.step()
	if puzzle != null:
		puzzle.step()
	if rush != null:
		rush.step()
	props.step()
	camera.step()
	flare.step()
	music.step()
	for blank: int in Gen5FieldFade.BLANKS:
		fades.step()


func idle() -> bool: ## The player may walk.
	return _tasks == 0 and not host.running() and not asking


func run_script(script: int, who: Gen5Actor = null) -> void:
	host.start(script, who)


func header_of(number: int) -> Dictionary:
	return data.world_map_header(0, number)


func line(bank: int, index: int) -> String: ## Of the scripts' texts, with its codes.
	if not _texts.has(bank):
		_texts[bank] = Gen5Text.bank(files.member(&"scr_msg", bank))
	return _texts[bank][index] if index >= 0 and index < _texts[bank].size() else ""


func below(limit: int) -> int:
	return state.random.below(limit)


func eye_song(trainer_class: int) -> int:
	return Gen5Records.eye_song(files, trainer_class)


func season() -> int:
	return clock.season


func day_part() -> int:
	return clock.part()


func own_song() -> int: ## The zone's, whatever is heard now.
	return song_of(header) if not header.is_empty() else 0


func song_of(there: Dictionary) -> int:
	var song: int = there.music[season()]
	return MUSIC_SWAPS.get(song, song) if data.id in [RomRegistry.WHITE, RomRegistry.WHITE2] else song


func heal_party() -> void:
	for mon: Dictionary in state.party:
		Gen5Mon.heal(data, mon)


func actor(id: int) -> Gen5Actor: ## The player for 0xFF, whoever follows them for 0xF2, or null.
	return (crowd.follower() if id == Gen5Actors.FOLLOWER else crowd.find(id)) as Gen5Actor


func run_moves(who: Gen5Actor, bytes: PackedByteArray, from: int) -> void:
	crowd.run_moves(who, bytes, from)


func moves_done() -> bool:
	return crowd.moves_done()


func slide(who: Gen5Actor, to: Vector3, frames: int) -> void: ## To the middle of a square; over when the body has finished.
	who.glide = Gen5ActorGlide.along(who, _middle(to), frames)


func leap(who: Gen5Actor, to: Vector3) -> void:
	sound(Gen5ActorGlide.SOUND_LEAP)
	who.glide = Gen5ActorGlide.leap(who, _middle(to))


func lift(who: Gen5Actor, height: int, frames: int, absolute: bool = false) -> void: ## By some units, or to a height.
	var by: int = height * Gen4Object.UNIT - (who.position.y if absolute else 0)
	who.glide = Gen5ActorGlide.lift(who, by, frames)


static func _middle(square: Vector3) -> Vector3i:
	return Vector3i(Gen4FieldGround.centre(int(square.x)), int(square.y) * Gen4FieldGround.TILE, Gen4FieldGround.centre(int(square.z)))


func rail_of(who: Gen5Actor) -> Vector3i: ## The line, how far along and how far aside.
	return who.place


func put_on_rail(who: Gen5Actor, place: Vector3i) -> void:
	who.rails = rails.here
	who.set_rail(place)


func fade(out: bool, white: bool = false, quick: bool = false) -> void:
	fades.screens(out, white, quick)


func fade_screens(mode: int, from: int, to: int, slowness: int) -> void:
	fades.start(mode, from, to, slowness)


func fading() -> bool:
	return fades.running() or super()


func fall(who: Gen5Actor, frames: int, height: float) -> void: ## From there down to where it stands.
	travel.fall(who, frames, height)


func spin_away(who: Gen5Actor, frames: int, height: float) -> void:
	travel.spin_away(who, frames, height)


func slip_down(who: Gen5Actor) -> void: ## `EventRailSlipdown_Create`
	rails.slide_down(who, who.facing)


func set_weather(id: int, now: bool = false) -> void: ## Until the next zone.
	weather = id
	put({"kind": "weather", "id": id, "now": now})
	if id == Gen5ZoneWeather.DIAMOND_DUST and family == Gen5Layout.SECOND:
		Gen5Medals.give(state, Gen5Medals.DIAMOND_DUST)


func set_lit(on: bool) -> void: ## `FieldStatus_SetFlashUsed`
	lit = on
	memory["lit"] = on
	put({"kind": "flash", "on": on})


func show_name(again: bool = false) -> void: ## `PlaceName_OnZoneChange`: a place's own that was shown last only when it is to be seen [param again].
	if header.label_window in [1, 3] and (again or header.label != _named):
		put({"kind": "place_name", "map": zone})
	_named = header.label


func has_phenomenon(square: Vector3i) -> bool:
	return encounters.phenomenon.is_at(square)


## To `{zone, at or rail, facing}`: `&"plain"`, `&"warp"`, `&"warp_pad"`, `&"quicksand"`, `&"fake"`, `&"fly"` or `&"union"`.
func change_zone(kind: StringName, to: Dictionary) -> void:
	await changes.change(kind, to)


func fly_place(number: int) -> Dictionary: ## `LoadZoneSpawnInfoCheckRail`
	var at: Array = header_of(number).fly_to
	return {"zone": number, "rail" if Gen5FieldRails.lands_on(files, number) else "at": Vector3i(at[0], at[1], at[2]), "facing": Gen4Object.Way.SOUTH}


func set_replaced(event: int, on: bool) -> void: ## Changes the map for good; seen after [method reload_matrix].
	lands.set_replaced(event, on)


func is_replaced(event: int) -> bool:
	return lands.is_replaced(event)


func reload_matrix() -> void:
	ground.enter(lands.matrix(header.matrix, season()), header.type)
	props.forget_land()
	put({"kind": "land_changed"})


## At `{zone}` and `{warp, from}`, or `{at or rail, facing}`; a saved game goes on `again` with the people it had (`EventFieldContinue_Callback`).
func enter_zone(to: Dictionary) -> void:
	var again: bool = to.get("again", false) and memory.has("people")
	clock.season = clock.calendar()
	Gen5Days.catch_up(self)
	Gen5Days.turn_season(self)
	roamers.move()
	var last: int = zone
	if puzzle != null:
		puzzle.leave()
	rush = null
	_load_zone(lands.zone_of(int(to.zone)))
	ground.enter(lands.matrix(header.matrix, season()), header.type)
	props.enter_zone(Gen5Area.of(files, header.area, season(), family))
	if zone != last:
		_begin_anew()
	_put_down(to)
	puzzle = Gen5FieldPuzzle.of(self, not to.get("again", false))
	ground.puzzle = puzzle
	strides.enter_zone()
	if again:
		host.enter(zone)
		crowd.come_back(zone, events, memory.people)
		funfest.places.clear()
	else:
		_people_zone(false)
	if puzzle != null:
		puzzle.enter()
	encounters.enter_zone()
	set_weather(Gen5ZoneWeather.again(self, zone) if again else Gen5ZoneWeather.of(self, zone), true)
	music.begin(zone)
	camera.open(header.camera)
	flare.choose(last)
	put({"kind": "zone", "zone": zone})
	continued = again
	host.zone_loaded(again)
	continued = false


func _people_zone(on_foot: bool) -> void:
	Gen5Refuges.discover(files, state, zone)
	host.zone_init()
	sight.forget_rematches()
	crowd.shadowless = zone in Gen5FieldLands.SHADOWLESS[family]
	crowd.enter_zone(zone, events, on_foot)
	funfest.enter_zone()


func _begin_anew() -> void: ## What is forgotten in another zone.
	var rows: PackedByteArray = files.member(&"mapeff_skill", 0)
	var light: int = 0
	for at: int in range(0, rows.size() - 3, 4):
		light = rows.decode_u16(at + 2) if rows.decode_u16(at) == zone else light
	dark = light & NEEDS_FLASH != 0
	lit = light & LIT != 0 or dark and memory.get("lit", false)
	memory["lit"] = lit and dark
	state.set_flag(Gen5FieldPushing.STRONG, false)
	strides.enter_zone()


func _put_down(to: Dictionary) -> void:
	var place: Dictionary = to
	if int(to.get("warp", -1)) in range(events.warps.size()):
		place = Gen5Events.arrival(events.warps[int(to.warp)], Gen5FieldChanges.spot(to.get("from", Vector3i.ZERO)))
	var body: Gen5Actor = player.body
	body.rail = false
	body.hidden = false
	if place.get("rail") != null:
		var rail: Vector3i = Gen5FieldChanges.spot(place.rail)
		body.set_rail(rail)
		body.facing = int(place.facing)
	else:
		body.put_on_grid(Gen5FieldChanges.spot(place.at), int(place.facing))
		body.position.y = int(place.get("height", body.position.y))
	player.forget_move()
	body.map = zone


func _load_zone(number: int) -> void:
	zone = number
	header = header_of(zone).duplicate()
	header.area = lands.area_of(zone, header.area)
	events = Gen5Events.parse(files.member(&"zone_event", header.events))
	events.state = state
	player.shoes = state.flag(Gen5ScriptProgress.RUNNING_SHOES)
	crowd.season = season()
	camera.limits = Gen5CameraLimits.of(files, header.boundary)
	rails.enter_zone()


func _cross() -> void: ## Into the zone next door, when the player has walked over its border.
	var body: Gen5Actor = player.body
	if body.rail or ground.matrix == null:
		return
	var next: int = lands.zone_of(ground.matrix.header(body.tile.x / ground.side, body.tile.z / ground.side, zone))
	if next == zone or header_of(next).is_empty():
		return
	_load_zone(next)
	roamers.move()
	encounters.enter_zone()
	state.set_flag(Gen5FieldPushing.STRONG, false)
	if player.form() != Gen5FieldPlayer.Form.SURF:
		music.change_to(zone)
	set_weather(Gen5ZoneWeather.of(self, zone))
	if idle():
		show_name()
	body.map = zone
	_people_zone(true)
	put({"kind": "zone", "zone": zone, "walked": true})


func _come_back() -> void:
	if puzzle != null:
		puzzle.come_back()
