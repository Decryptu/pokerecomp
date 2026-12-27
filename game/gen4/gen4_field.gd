class_name Gen4Field
extends RefCounted
## The overworld of one game, without any drawing. A page calls [method step] thirty times a second, draws the
## people of [member crowd] and does what the rows of [method take] say, which [Gen4FieldRequests] lists. While
## [member asking] is on, the last row of a kind that asks wants an [method answer].

signal ticked ## Once a frame, for whatever goes on through several.
signal passed ## Every frame, for what goes on beside scripts and tasks alike.

const NEW_GAME: int = 9600 ## `SCRIPT_ID(INIT_NEW_GAME, 0)`
const STARTS: Dictionary[StringName, Array] = { ## Where a game starts, and what lies outside: `[map, x, z, way]`.
	&"platinum": [[415, 4, 6, 1], [411, 116, 886, 1]], &"heartgold": [[64, 6, 6, 1], [60, 695, 397, 1]],
}
const SEEN_LEVEL: int = 50
const CLOCK_EVERY: int = 30 ## Frames between two looks at the clock.
const AWAY: Array[String] = ["screen", "party", "bag", "naming"] ## The field is taken down for these. [Gen4FieldBattles] sees to its own.
const PARTS: Array[String] = [
	"warps", "loader", "moves", "steps", "daycare", "encounters", "roamers", "berries", "honey", "contest", "park", "battles", "journal", "rings", "seeker", "features", "follower", "items", "input", "clock", "music", "ambience", "props",
]

var data: GameData
var state: Gen4State
var files: Gen4Files
var family: StringName
var map: int = -1
var header: Dictionary = {}
var events := Gen4Events.new() ## The scripts of the map change its rows.
var ground: Gen4FieldGround
var crowd: Gen4Objects
var player: Gen4FieldPlayer
var clock: Gen4FieldClock
var places: Gen4FieldPlaces
var music: Gen4FieldMusic
var props: Gen4FieldProps
var warps: Gen4FieldWarps
var loader: Gen4FieldLoader
var moves: Gen4FieldMoves
var steps: Gen4FieldSteps
var daycare: Gen4FieldDaycare
var encounters: Gen4FieldEncounters
var roamers: Gen4FieldRoamers
var berries: Gen4FieldBerries
var honey: Gen4FieldHoney
var contest: Gen4FieldBugContest
var park: Gen4FieldPark
var ambience: Gen4FieldAmbience
var battles: Gen4FieldBattles
var journal: Gen4FieldJournal
var rings: Gen4HeartGoldPhoneRings
var seeker: Gen4FieldSeeker
var features: Gen4FieldFeatures
var follower: Gen4FieldFollower
var items: Gen4FieldItems
var input: Gen4FieldInput
var scripts: Gen4ScriptHost
var approaching: Array[Gen4FieldApproach] = [] ## Trainers walking up to the player.
var pad := Gen4Pad.new()
var saved: bool = true ## Whether a save of this game exists.
var memory: Dictionary ## What the field saves besides: `state.extra.field`.
var watched: bool = false ## The pen is on the Pokétch, and the player looks at it.
var weather: int = 0
var camera: int = 0
var frame: int = 0
var asking: bool = false
var answered: Variant = null
var around := Callable() ## As [member Gen4Game.around].
var club: Dictionary = {} ## Who came along to the Colosseum: `{mode, cup, peers, seat, map}`.
var sounding: Callable ## Asked whether `&"effect"`, `&"fanfare"` or `&"cry"` still plays.
var _rows: Array[Dictionary] = []
var _tasks: int = 0
var _fade: int = 0
var _away: bool = false


func _init(game: GameData, saved: Gen4State) -> void:
	data = game
	state = saved
	files = game.gen4_files()
	family = Gen4Layout.family(game.id)
	memory = state.extra.get_or_add("field", {})
	places = Gen4FieldPlaces.new(files, state, memory.get_or_add("places", {}), family)
	clock = Gen4FieldClock.new(self)
	music = Gen4FieldMusic.new(files, state, family, put)
	music.night = clock.night
	props = Gen4FieldProps.new(files, family, put)
	loader = Gen4FieldLoader.new(self)
	ground = loader.ground_of(0)
	crowd = Gen4Objects.new(state, ground, _rows, family)
	player = Gen4FieldPlayer.new(Gen4Object.new(), crowd, family, state.gender)
	crowd.player = player.body
	warps = Gen4FieldWarps.new(self)
	moves = Gen4FieldMoves.new(self)
	steps = Gen4FieldSteps.new(self)
	daycare = Gen4FieldDaycare.new(self)
	encounters = Gen4FieldEncounters.new(self)
	roamers = Gen4FieldRoamers.new(self)
	berries = Gen4FieldBerries.new(self)
	honey = Gen4FieldHoney.new(self)
	contest = Gen4FieldBugContest.new(self)
	park = Gen4FieldPark.new(self)
	ambience = Gen4FieldAmbience.new(self)
	battles = Gen4FieldBattles.new(self)
	journal = Gen4FieldJournal.new(self)
	rings = Gen4HeartGoldPhoneRings.new(self)
	seeker = Gen4FieldSeeker.new(self)
	features = Gen4FieldFeatures.new(self)
	follower = Gen4FieldFollower.new(self)
	items = Gen4FieldItems.new(self)
	input = Gen4FieldInput.new(self)
	scripts = Gen4ScriptHost.new(self)


func close() -> void: ## Lets go of the parts, which all hold the field.
	scripts.close()
	features.close()
	for part: String in PARTS:
		set(part, null)


static func outside(of_family: StringName) -> Dictionary: ## The first place in the open.
	var start: Array = STARTS.get(of_family, STARTS[&"platinum"])[1]
	return Gen4FieldPlaces.place(start[0], Gen4FieldPlaces.NO_WARP, start[1], start[2], start[3])


static func room(of_family: StringName) -> Dictionary: ## The player's own.
	var start: Array = STARTS.get(of_family, STARTS[&"platinum"])[0]
	return Gen4FieldPlaces.place(start[0], Gen4FieldPlaces.NO_WARP, start[1], start[2], start[3])


func begin() -> void: ## A new game when nothing was saved, and home again once the Champion was beaten.
	if state.place.is_empty():
		state.random.value = int(Time.get_ticks_usec()) & 0xFFFFFFFF if state.random.value == 0 else state.random.value
		places.remember("exit", outside(family))
		map = room(family).map
		header = header_of(map)
		Gen4FieldFlags.start(state, is_heartgold())
		scripts.run_at_once(NEW_GAME)
		state.extra["started"] = clock.date()
		saved = false
		loader.enter(room(family))
	elif memory.get("home", false):
		memory["home"] = false
		journal.open_day(room(family).map)
		state.set_flag(Gen4FieldFlags.CLUB, false)
		loader.enter(room(family))
	elif state.flag(Gen4FieldFlags.CLUB) and not places.recall("special").is_empty(): # The console was switched off in a challenge.
		state.set_flag(Gen4FieldFlags.CLUB, false)
		journal.open_day(places.recall("special").map)
		loader.enter(places.recall("special"))
	else:
		loader.wake()
		journal.open_day(map)
	run_task(warps.fade.bind(false))


func store() -> void: ## Writes everything into [member state], ready to be saved.
	var body: Gen4Object = player.body
	state.place = {"map": map, "x": body.tile.x, "y": body.tile.y, "z": body.tile.z, "facing": body.facing}
	memory["player"] = player.to_dict()
	memory["weather"] = weather
	memory["camera"] = camera
	var people: Array = []
	for who: Gen4Object in crowd.list:
		if who != player.body:
			people.append(who.to_dict())
	memory["people"] = people


func step(given: Gen4Pad) -> void: ## `FieldSystem_Main`, a thirtieth of a second.
	pad = given
	frame += 1
	if idle():
		if frame % CLOCK_EVERY == 0:
			clock.catch_up()
		player.track()
		if input.process(pad):
			put({"kind": "hide_place_name"})
			player.forget_move()
			rings.interrupt()
		else:
			player.move(-1, pad, watched)
	passed.emit()
	if _tasks > 0:
		ticked.emit()
	if _tasks == 0 and scripts.running():
		scripts.step()
	for one: Gen4FieldApproach in approaching:
		if one.started and not one.done():
			one.step(crowd)
			if one.done():
				features.fought(one.who)
	loader.follow_player()
	if header.matrix == 0 and not is_heartgold():
		places.pass_by(player.body.tile, player.body.facing)
	scripts.move_people()
	crowd.player_runs = player.runs()
	crowd.step()
	features.step()
	follower.step()
	rings.step()
	music.step()
	_fade = maxi(_fade - 1, 0)


func idle() -> bool: ## The player may walk.
	return _tasks == 0 and not scripts.running() and not asking


func take() -> Array[Dictionary]: ## The rows since the last call.
	var out: Array[Dictionary] = _rows.duplicate()
	_rows.clear()
	return out


func put(row: Dictionary) -> void:
	_rows.append(row)
	_away = _away or row.kind in AWAY or row.get("leaves", false)


func ask(row: Dictionary) -> Variant: ## For tasks: goes on in the frame after the answer.
	put(row)
	asking = true
	while asking:
		await ticked
	return answered


func answer(value: Variant = null) -> void: ## What the page found out, or null when it only had to finish.
	answered = value
	asking = false
	if _away:
		_away = false
		loader.come_back()


func run_task(task: Callable) -> void: ## `FieldSystem_CreateTask`: starts with this frame's tasks, or the next one's.
	_tasks += 1
	await ticked
	await task.call()
	_tasks -= 1


func wait(frames: int) -> void:
	for left: int in frames:
		await ticked


func go_on(frames: int) -> void: ## As [method wait], beside whatever else runs.
	for left: int in frames:
		await passed


func run_script(id: int, who: Gen4Object = null) -> void: ## `ScriptManager_Set`
	scripts.start(id, who)


func sound(id: Variant) -> void:
	put({"kind": "sound", "id": id})


func sounds(kind: StringName) -> bool:
	return sounding.is_valid() and sounding.call(kind)


func below(bound: int) -> int: ## `LCRNG_RandMod`, which divides, and HeartGold's `LCRandRange`, which does not.
	if bound <= 1:
		return 0
	var drawn: int = state.random.next()
	return drawn % bound if is_heartgold() else drawn / (0xFFFF / bound + 1)


func start_fade(out: bool, count: int, frames: int, wipe: int, white: bool = false) -> void: ## `StartScreenFade`
	_fade = Gen4Wipe.last(wipe, count) * frames + 1
	put({"kind": "fade", "out": out, "steps": count, "frames": frames, "type": wipe, "white": white})


func fading() -> bool:
	return _fade > 0


func wait_fade() -> void:
	while fading():
		await ticked


func is_heartgold() -> bool:
	return family == &"heartgold"


func header_of(number: int) -> Dictionary:
	return data.world_map_header(0, number)


func line(bank: int, index: int) -> String:
	var bank_lines: PackedStringArray = data.gen4_text(bank)
	return bank_lines[index] if index >= 0 and index < bank_lines.size() else ""


func here() -> Dictionary: ## The player's own place.
	var tile: Vector3i = player.body.tile
	return Gen4FieldPlaces.place(map, Gen4FieldPlaces.NO_WARP, tile.x, tile.z, player.body.facing)


func settle(body: Gen4Object) -> void:
	body.find_ground(ground)


func song_of(number: int) -> Variant: ## What will be heard on another map.
	var there: Dictionary = header_of(number)
	var own: Variant = music.of_map(number, there, Vector2i(player.body.tile.x, player.body.tile.z), map)
	return music.effective(number, own, player.ride)


func own_song() -> Variant: ## The map's, whatever is heard now.
	return music.of_map(map, header, Vector2i(player.body.tile.x, player.body.tile.z), int(places.recall("previous").get("map", -1)))


func play_music(back: bool = false) -> void: ## [param back] from a page that left it alone, or from a battle.
	var own: Variant = own_song()
	var id: Variant = music.effective(map, own, player.ride)
	if music.resume(id, own) if back else music.play(id, own):
		ambience.forget()


func turn_music(frames: int) -> void:
	music.turn_to(song_of(map), frames, player.ride == Gen4FieldPlayer.Ride.BIKE)


func change_map(to: Dictionary) -> void:
	loader.enter(to)
	await ticked


func show_name() -> void:
	if int(header.get("label_window", 0)) != 0:
		put({"kind": "place_name", "map": map})


func connection(x: int, z: int) -> Dictionary: ## `Field_GetMapConnection`: where the warp on a square leads, or nothing.
	var number: int = events.warp_at(x, z)
	if number < 0:
		return {}
	var gate: Dictionary = events.warps[number]
	var to: Dictionary = Gen4FieldPlaces.place(gate.map, gate.warp)
	if gate.warp == Gen4FieldPlaces.DYNAMIC:
		to = places.recall("special")
	places.remember("entrance", Gen4FieldPlaces.place(map, number, x, z, player.body.facing))
	return to


func others() -> Array[Gen4Peer]: ## The consoles within reach.
	return around.call() if around.is_valid() else ([] as Array[Gen4Peer])


func remember_exit(to: int) -> void: ## Where an escape rope leads: the last square in the open.
	if int(header.matrix) == 0 and int(header_of(to).get("matrix", 0)) != 0:
		var place: Dictionary = here()
		place.way = Gen4Object.Way.SOUTH
		if player.body.facing == Gen4Object.Way.NORTH:
			place.z += 1
		places.remember("exit", place)


func able_mons() -> int:
	var out: int = 0
	for mon: Dictionary in state.party:
		out += 1 if int(mon.hp) > 0 and not mon.egg else 0
	return out


func knower_of(move: int) -> int: ## `Party_HasMonWithMove`: a party slot, or -1.
	for slot: int in state.party.size():
		if not state.party[slot].egg and move in state.party[slot].moves:
			return slot
	return -1


func has_room() -> bool: ## For one more Pokémon, in the party or a box.
	return state.party.size() < Gen4State.MOST_PARTY or state.free_box() >= 0


func dex() -> Dictionary: ## `{obtained, national, letters}`, the last being the Unown caught.
	return state.extra.get_or_add("dex", {"obtained": false, "national": false})


func national_dex() -> bool:
	return dex().get("national", false)


func knows_letter(letter: int) -> bool:
	return dex().get("letters", []).any(func(own: Variant) -> bool: return int(own) == letter)


func see(species: int) -> void: ## `FieldSystem_WriteSpeciesSeen`: any one of them.
	Gen4PokedexRecords.meet(data, state, Gen4Mon.create(data, species, SEEN_LEVEL, state.random))


func own(mon: Dictionary) -> void:
	Gen4PokedexRecords.own(data, state, mon)


func use_registered(which: int) -> bool:
	var item: int = state.registered[which]
	return item != 0 and not contest.on() and items.use(item, true)


func open_menu() -> void:
	run_task(_open_menu)


func _open_menu() -> void:
	var wish: Variant = await ask({"kind": "start_menu"})
	if not wish is Dictionary:
		return
	if wish.has("script"):
		run_script(wish.script)
	elif wish.has("item"):
		items.use(wish.item)
	elif wish.has("fly"):
		moves.fly(wish.slot, wish.fly)
	elif wish.has("move"):
		moves.use(wish.move, wish.slot)
