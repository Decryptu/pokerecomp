class_name Gen5Field
extends NdsField
## The overworld of the Unova games, without any drawing. A page calls [method step] thirty times a second, draws the
## people of [member crowd] from [member camera], darkens its screens as [member fades] says and does what the rows of
## [method take] say.

const LEAVES: StringName = &"plain" ## The kind of [method change_zone] that shows nothing.
const MUSIC_SWAPS: Dictionary[int, int] = {0x409: 0x40A} ## White's songs for Black's.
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
var scenes: Gen5FieldScenes
var roamers: Gen5FieldRoamers
var powers: Gen5PassPowers
var puzzle: Gen5FieldPuzzle ## Null in most zones.
var voices: Dictionary = {} ## The parts of the song the scripts let one hear.
var saved: bool = false ## This journey is on the disk already.
var host := Gen5FieldHost.new() ## Runs the scripts.
var continued: bool = false ## A script asked to go on with the next one.
var weather: int = 0
var memory: Dictionary ## What the field saves besides: `state.extra.field`.
var _texts: Dictionary[int, PackedStringArray] = {}


func _init(game: GameData, saved: Gen4State) -> void:
	super(game, saved, Gen5Layout.family(game.id))
	memory = state.extra.get_or_add("field", {})
	clock = Gen5FieldClock.new(Gen5Tables.of(files, &"season_hours"))
	ground = Gen5FieldGround.new(files, null)
	lands = Gen5FieldLands.new(files, state, game.id)
	crowd = Gen5Actors.new(state, ground, _rows, family)
	crowd.looks = Gen5ActorLooks.new(files)
	player = Gen5FieldPlayer.new(Gen5Actor.new(), crowd, family, state.gender == 1)
	camera = Gen5FieldCamera.new(self)
	props = Gen5FieldProps.new(self)
	dex = Gen5Dex.new(files, state)
	daycare = Gen5FieldDaycare.new(self)
	story = Gen5FieldStory.new(self)
	battles = Gen5FieldBattles.new(self)
	scenes = Gen5FieldScenes.new(self)
	roamers = Gen5FieldRoamers.new(self)
	powers = Gen5PassPowers.new(files)
	host = Gen5ScriptHost.new(self)


func close() -> void: ## Lets go of the parts, which all hold the field.
	host.close()
	daycare = null
	story = null
	battles = null
	scenes = null
	camera = null
	props = null
	host = null
	puzzle = null


func begin() -> void: ## Where the state says; a new game's first scripts lead indoors.
	var place: Dictionary = state.place
	if place.is_empty():
		enter_zone(fly_place(STARTS[family]))
		return
	enter_zone({"zone": int(place.map), "at": Vector3i(int(place.x), int(place.y), int(place.z)), "facing": int(place.facing)})
	player.restore(memory.get("player", {}))


func store() -> void: ## Writes everything into [member state], ready to be saved.
	var at: Vector3i = player.body.grid()
	state.place = {"map": zone, "x": at.x, "y": at.y, "z": at.z, "facing": player.body.facing}
	memory["player"] = player.to_dict()


func step(given: Gen4Pad) -> void: ## A thirtieth of a second.
	pad = given
	frame += 1
	if idle() and host.scene_script() >= 0:
		host.start(host.scene_script())
	passed.emit()
	if _tasks > 0:
		ticked.emit()
	if _tasks == 0 and host.running():
		host.step()
	if idle():
		player.track()
		player.move(pad, season())
	crowd.step_moves()
	crowd.step()
	_cross()
	powers.step()
	if puzzle != null:
		puzzle.step()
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
	var song: int = header.music[season()] if not header.is_empty() else 0
	return MUSIC_SWAPS.get(song, song) if data.id in [RomRegistry.WHITE, RomRegistry.WHITE2] else song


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
	return Vector3i(who.line, who.front, who.side)


func put_on_rail(who: Gen5Actor, on_line: int, front: int, side: int) -> void:
	who.set_rail(on_line, front, side)


func fade(out: bool, white: bool = false, quick: bool = false) -> void:
	fades.screens(out, white, quick)


func fade_screens(mode: int, from: int, to: int, slowness: int) -> void:
	fades.start(mode, from, to, slowness)


func fading() -> bool:
	return fades.running()


## Takes the player to `{zone, at or rail, facing}`: `&"plain"`, `&"warp"`, `&"warp_pad"`, `&"quicksand"`, `&"fake"`,
## `&"fly"` and `&"union"` differ in what is seen on the way.
func change_zone(kind: StringName, to: Dictionary) -> void:
	if kind != LEAVES:
		fade(true)
		while fading():
			await ticked
	enter_zone(to)
	if kind != LEAVES:
		fade(false)
		while fading():
			await ticked


func fly_place(number: int) -> Dictionary: ## `LoadZoneSpawnInfoCheckRail`
	var at: Array = header_of(number).fly_to
	return {"zone": number, "at": Vector3i(at[0], at[1], at[2]), "facing": Gen4Object.Way.SOUTH}


func set_replaced(event: int, on: bool) -> void: ## Changes the map for good; seen after [method reload_matrix].
	lands.set_replaced(event, on)


func is_replaced(event: int) -> bool:
	return lands.is_replaced(event)


func reload_matrix() -> void:
	ground.enter(lands.matrix(header.matrix, season()), header.type)
	put({"kind": "land_changed"})


func enter_zone(to: Dictionary) -> void:
	clock.season = clock.calendar()
	_load_zone(lands.zone_of(int(to.zone)))
	ground.enter(lands.matrix(header.matrix, season()), header.type)
	host.zone_init()
	if to.get("rail") != null:
		var rail: Vector3i = to.rail
		player.body.set_rail(rail.x, rail.y, rail.z)
		player.body.facing = to.facing
	else:
		player.body.rail = false
		player.body.put_on_grid(to.at, to.facing)
	player.forget_move()
	player.body.map = zone
	Gen5Refuges.discover(files, state, zone)
	crowd.enter_zone(zone, events)
	if puzzle != null:
		puzzle.leave()
	puzzle = Gen5FieldPuzzle.of(self)
	if puzzle != null:
		puzzle.enter()
	put({"kind": "zone", "zone": zone})
	host.zone_loaded(false)


func _load_zone(number: int) -> void:
	zone = number
	header = header_of(zone)
	events = Gen5Events.parse(files.member(&"zone_event", header.events))
	events.state = state
	player.shoes = header.running
	crowd.season = season()


func _cross() -> void: ## Into the zone next door, when the player has walked over its border.
	var body: Gen5Actor = player.body
	if body.rail or ground.matrix == null:
		return
	var next: int = lands.zone_of((ground.matrix as Gen5Matrix).zone(body.tile.x / ground.side, body.tile.z / ground.side, zone))
	if next == zone:
		return
	_load_zone(next)
	host.zone_init()
	body.map = zone
	crowd.enter_zone(zone, events)
	put({"kind": "zone", "zone": zone, "walked": true})
