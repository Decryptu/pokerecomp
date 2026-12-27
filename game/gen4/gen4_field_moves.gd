class_name Gen4FieldMoves
extends RefCounted
## Moves used on the map, and what happens before a step because of them (`ov5_021DFB54.c`, `field_move_tasks.c`).

enum Refusal { NONE, PLACE, BADGE, PARTNER, STATE, COSTUME } ## `FIELD_MOVE_ERROR_*`: why a move cannot be used.
enum Id { CUT = 15, FLY = 19, SURF = 57, STRENGTH = 70, DIG = 91, TELEPORT = 100, WATERFALL = 127, FLASH = 148, SWEET_SCENT = 230, HEADBUTT = 29, ROCK_SMASH = 249,
	WHIRLPOOL = 250, DEFOG = 432, ROCK_CLIMB = 431, CHATTER = 448 }

const BOULDER: int = 0x54 ## `OBJ_EVENT_GFX_*`
const ROCK: int = 0x55
const TREE: int = 0x56
const SNOWBALL: int = 0x76
const MUD_TURNS: int = 5
const HOLES_ROW: int = 10
const BOULDER_FELL: int = 10015 ## HeartGold's Ice Path.
const BOULDERS_LIE: int = 238 ## The floor they fall to, where Strength is no use.
## The script a move runs, by family, given the slot of who knows it; and the badge it wants, -1 for none.
const SCRIPTS: Dictionary[int, Array] = {
	Id.CUT: [10008, 10007], Id.ROCK_SMASH: [10009, 10008], Id.STRENGTH: [10010, 10009], Id.ROCK_CLIMB: [10011, 10010], Id.SURF: [10012, 10011],
	Id.WATERFALL: [10013, 10012], Id.DEFOG: [10014, 0], Id.FLASH: [10015, 10013], Id.WHIRLPOOL: [0, 10017], Id.HEADBUTT: [0, 10018],
	Id.CHATTER: [8900, 8900],
}
const BADGES: Dictionary[int, Array] = {
	Id.CUT: [1, 1], Id.FLY: [2, 4], Id.SURF: [3, 3], Id.STRENGTH: [5, 2], Id.DEFOG: [4, -1], Id.ROCK_SMASH: [0, 0], Id.WATERFALL: [7, 7], Id.ROCK_CLIMB: [6, 15],
	Id.WHIRLPOOL: [-1, 6],
}

const TYPE_NORMAL: int = 0
const TYPE_FLYING: int = 2
const TYPE_GROUND: int = 4
const TYPE_WATER: int = 11
const TYPE_PSYCHIC: int = 14
const CHAMBER_SCRIPT: int = 3 ## A wall of the Ruins of Alph opens.
const SCENTLESS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 9, 10, 13, 14, 15, 16, 17, 21, 22, 24, 25]
const SCENT_LOST: int = 20
const NO_SCENT: Dictionary[StringName, int] = {&"diamond": 2028, &"platinum": 2028, &"heartgold": 2018} ## The script when nobody comes; the next one, when the scent is lost.

const OFFERED: Array[int] = [Id.CUT, Id.FLY, Id.SURF, Id.STRENGTH, Id.DEFOG, Id.ROCK_SMASH, Id.WATERFALL, Id.ROCK_CLIMB, Id.WHIRLPOOL, Id.FLASH] ## What an item may stand for.

var _field: Gen4Field
var _ice: Gen4FieldIceBlocks


func _init(field: Gen4Field) -> void:
	_field = field
	_ice = Gen4FieldIceBlocks.new(field)


func item_for(move: int) -> int: ## The bag's item that names [param move] as its `field_move`, or its HM while a mod allows that; or 0.
	if move not in OFFERED:
		return 0
	var by_machine: bool = Gen2ModHost.allows_item_field_move(move)
	for pocket: Array in _field.state.bag:
		for row: Array in pocket:
			var item: int = int(row[0])
			if by_machine and Gen4BagRules.is_hidden_machine(item) and Gen4BagRules.machine_move(_field.data, item) == move or int(_field.data.item(item).get("field_move", 0)) == move:
				return item
	return 0


func doer(move: int) -> int: ## Who uses it: [method Gen4Field.knower_of], or whoever leads the party where an item stands for the move.
	var slot: int = _field.knower_of(move)
	return slot if slot >= 0 or item_for(move) == 0 else _field.state.party.find_custom(func(mon: Dictionary) -> bool: return not mon.egg)


func offers() -> Array: ## What only an item can do here and now, as `{move, item, label, value}`.
	var out: Array = []
	for move: int in OFFERED:
		var item: int = item_for(move) if _field.knower_of(move) < 0 and refusal(move) == Refusal.NONE else 0
		if item != 0:
			out.append({"move": move, "item": item, "label": String(_field.data.move(move)["name"]), "value": _field.data.item_name(item)})
	return out


func before_step(way: int) -> bool: ## `sub_021DFDE0`: whether something began instead of the step.
	var player: Gen4FieldPlayer = _field.player
	if _ice.shove():
		return true
	if player.forced:
		_smash_ahead()
		return false
	if not player.can_start(way):
		return false
	if way >= 0:
		if _field.features.on_way(way) or _push(way) or _descend(way) or _land(way):
			return true
	if way < 0 or player.out_of_mud:
		return false
	var under: int = player.body.under
	if under != Gen4FieldTiles.MUD_DEEP and under != Gen4FieldTiles.MUD_DEEP_GRASS:
		return false
	_field.run_task(_wade.bind(under == Gen4FieldTiles.MUD_DEEP_GRASS))
	return true


func _smash_ahead() -> void: ## Snowpoint Gym's snowballs give way to a slide, whatever key is held (`ov5_021E06A8`).
	var player: Gen4FieldPlayer = _field.player
	if player.speed < 1 or not player.body.ready():
		return
	var rock: Gen4Object = _field.crowd.at(player.body.ahead(player.body.moving), player.body)
	if rock != null and rock.gfx == SNOWBALL:
		_field.put({"kind": "field_effect", "effect": "crumble", "object": rock, "x": rock.tile.x, "z": rock.tile.z})
		_field.crowd.remove(rock)
		_field.sound(&"SEQ_SE_DP_FW291")


func _push(way: int) -> bool: ## `ov5_021DFE68`, with Strength.
	var player: Gen4FieldPlayer = _field.player
	if not _field.state.flag(Gen4FieldFlags.STRENGTH) or player.body.facing != way:
		return false
	var boulder: Gen4Object = _field.crowd.at(player.body.ahead(way), player.body)
	if boulder == null or boulder.gfx != BOULDER:
		return false
	if boulder.collision(_field.ground, _field.crowd.list, way) & ~Gen4Object.OUT_OF_RANGE != 0:
		return false
	_field.run_task(roll.bind(boulder, way))
	return true


func roll(boulder: Gen4Object, way: int) -> void:
	var player: Gen4FieldPlayer = _field.player
	while not boulder.ready() or not player.body.ready() and not player.marks_time():
		await _field.ticked
	boulder.order(Gen4ObjectAction.WALK_SLOW + way)
	player.act(Gen4ObjectAction.SPOT + way)
	_field.sound(&"SEQ_SE_DP_UG_023")
	Gen4FieldDeeds.did(_field.state, _field.family, Gen4FieldDeeds.Deed.BOULDER)
	await _field.ticked
	while not boulder.finished() or not player.body.finished():
		await _field.ticked
	boulder.release()
	player.body.release()
	if _field.is_heartgold():
		_drop(boulder)


func _drop(boulder: Gen4Object) -> void: ## `ov01_021F2184`: down a hole, to the floor below.
	var rows: PackedByteArray = _field.files.member(&"table/boulder_holes")
	for at: int in range(0, rows.size() - HOLES_ROW + 1, HOLES_ROW):
		var here: bool = rows.decode_u16(at) == _field.map and rows.decode_u16(at + 6) == boulder.id
		if here and rows.decode_u16(at + 2) == boulder.tile.x and rows.decode_u16(at + 4) == boulder.tile.z:
			_field.crowd.remove(boulder, true)
			_field.state.set_flag(rows.decode_u16(at + 8), false)
			_field.run_script(BOULDER_FELL)
			return


func _descend(way: int) -> bool: ## Over the edge of a waterfall.
	var player: Gen4FieldPlayer = _field.player
	if player.ride != Gen4FieldPlayer.Ride.SURF or way != Gen4Object.Way.SOUTH or player.tile_ahead(way) != Gen4FieldTiles.WATERFALL:
		return false
	if doer(Id.WATERFALL) < 0:
		return false
	_field.run_task(climb_waterfall.bind(way))
	return true


func _land(way: int) -> bool: ## `ov5_021DFFBC`: from the water onto firm ground.
	var player: Gen4FieldPlayer = _field.player
	if player.ride != Gen4FieldPlayer.Ride.SURF or player.heading() != way and player.move_state != Gen4FieldPlayer.Move.MOVING:
		return false
	var stopped: int = player.collision(way)
	if stopped & Gen4FieldPlayer.WATER != 0 or stopped != 0:
		return false
	if player.body.on_water(_field.ground, player.tile_ahead(way)):
		return false
	_field.run_task(_go_ashore.bind(way))
	return true


func _go_ashore(way: int) -> void:
	var player: Gen4FieldPlayer = _field.player
	player.put_on(Gen4FieldPlayer.Dress.WALK)
	await _hop(way)
	player.change(Gen4FieldPlayer.Ride.WALK)
	_field.follower.call_back(true)
	_field.turn_music(1)


func _hop(way: int) -> void:
	var player: Gen4FieldPlayer = _field.player
	while not player.body.ready():
		await _field.ticked
	player.act(Gen4ObjectAction.JUMP + way if player.guide == null else player.guide.hop(way))
	await _finished()


func _finished() -> void:
	var body: Gen4Object = _field.player.body
	await _field.ticked
	while not body.finished():
		await _field.ticked
	body.release()


func _wade(grassy: bool) -> void: ## `ov5_021E00EC`: five changes of direction to get out of deep mud.
	var player: Gen4FieldPlayer = _field.player
	var last: int = -1
	Gen4FieldDeeds.did(_field.state, _field.family, Gen4FieldDeeds.Deed.MUD)
	_field.sound(&"SEQ_SE_DP_ZUPO")
	var turns: int = 0
	while turns < MUD_TURNS:
		var way: int = player.way_from(_field.pad)
		if way < 0 or way == last or not player.body.ready():
			await _field.ticked
			continue
		last = way
		turns += 1
		player.body.dry_feet = turns == MUD_TURNS
		player.act((Gen4ObjectAction.JUMP_ON_SPOT_FAST if turns == MUD_TURNS else Gen4ObjectAction.SPOT_FASTER) + way)
		await _finished()
		if grassy and turns < MUD_TURNS and _field.encounters.in_mud():
			return
	_field.sound(&"SEQ_SE_DP_ZUPO2")
	player.out_of_mud = true


func cut_in(slot: int) -> void: ## `FieldMoveCutIn`
	await _field.ask({"kind": "cut_in", "slot": slot})


func _call_help(slot: int, type: int) -> void: ## For what a step ahead begins; HeartGold's Pokémon behind the player goes first if it is the one.
	var follower: Gen4FieldFollower = _field.follower
	if not _field.is_heartgold():
		_field.player.put_on(Gen4FieldPlayer.Dress.FIELD_MOVE)
	if follower.serves(slot) and follower.beside():
		await follower.cheer(type)
		await follower.leap_ahead()
		return
	await cut_in(slot)
	await follower.go_in(false)


func _call_bird(slot: int) -> void: ## `SysTask_CutInFly`, HeartGold's `sub_02067C30`: ends with the player gone and the screens white.
	var follower: Gen4FieldFollower = _field.follower
	var row: Dictionary = {"kind": "cut_in", "slot": slot, "fly": true}
	if follower.serves(slot):
		await follower.cheer(TYPE_FLYING)
		follower.stay_in()
		row["mate"] = follower.body()
	else:
		await follower.go_in(false)
	if _field.is_heartgold():
		_field.player.act(Gen4ObjectAction.SPOT + Gen4Object.Way.SOUTH)
		await _finished()
	await _field.ask(row)


func surf(way: int, slot: int) -> void: ## `sub_0205E5B8`
	var player: Gen4FieldPlayer = _field.player
	_field.music.special = Gen4FieldMusic.NONE
	await _call_help(slot, TYPE_WATER)
	player.change(Gen4FieldPlayer.Ride.SURF)
	if not _field.music.on_air:
		_field.turn_music(1)
	await _hop(way)
	_field.follower.call_back(true)


func climb_rock(way: int, slot: int) -> void: ## `sub_0205E6D4`
	var player: Gen4FieldPlayer = _field.player
	await _call_help(slot, TYPE_NORMAL)
	player.put_on(Gen4FieldPlayer.Dress.WALK)
	_field.sound(&"SEQ_SE_DP_UG_023")
	await _hop(way)
	var wall: int = Gen4FieldTiles.ROCK_CLIMB_NORTH_SOUTH if way < Gen4Object.Way.WEST else Gen4FieldTiles.ROCK_CLIMB_EAST_WEST
	while player.tile_ahead(way) == wall:
		player.act(Gen4ObjectAction.WALK_FAST + way)
		await _finished()
	await _hop(way)
	_field.follower.call_back(true)


func climb_waterfall(way: int, slot: int = -1) -> void: ## `sub_0205E790`: up with the move, down by itself.
	var body: Gen4Object = _field.player.body
	if slot >= 0:
		await cut_in(slot)
	while not body.ready():
		await _field.ticked
	_field.sound(&"SEQ_SE_DP_FW463")
	var to: Vector3i = body.tile + Vector3i(0, 0, Gen4Object.STEPS[way].y * 2)
	while _field.ground.behaviour(to.x, to.z) == Gen4FieldTiles.WATERFALL:
		to.z += Gen4Object.STEPS[way].y
	var from: Vector3i = body.position
	var there := Vector3i(from.x, 0, Gen4FieldGround.centre(to.z))
	there.y = _field.ground.height(from.y + (0x20000 if way == Gen4Object.Way.NORTH else -0x20000), there.x, there.z)
	var up: bool = way == Gen4Object.Way.NORTH
	for step: int in range(1, 97):
		var rise: int = mini(step, 64) if up else maxi(step - 32, 0)
		var run: int = maxi(step - 32, 0) if up else mini(step, 64)
		body.position.y = from.y + (there.y - from.y) * rise / 64
		body.position.z = from.z + (there.z - from.z) * run / 64
		await _field.ticked
	body.position = there
	body.tile = Vector3i(to.x, there.y >> 15, to.z)
	body.stay()
	body.feel(_field.ground)


func whirl(way: int, slot: int) -> void: ## HeartGold's Whirlpool: straight across.
	var body: Gen4Object = _field.player.body
	await cut_in(slot)
	_field.put({"kind": "field_effect", "effect": "whirlpool", "object": body, "x": body.ahead(way).x, "z": body.ahead(way).z})
	while _field.player.tile_ahead(way) == Gen4FieldTiles.WHIRLPOOL:
		body.order(Gen4ObjectAction.WALK_SLOW + way)
		await _finished()
	body.order(Gen4ObjectAction.WALK_SLOW + way)
	await _finished()


func has_badge(move: int) -> bool: ## Or needs none.
	var badge: int = BADGES.get(move, [-1, -1])[1 if _field.is_heartgold() else 0]
	return badge < 0 or _field.state.badges >> badge & 1 != 0


func refusal(move: int) -> int: ## `FieldMoves_CheckError` of the move here and now.
	if not has_badge(move):
		return Refusal.BADGE
	var company: int = _company()
	var surfing: bool = _field.player.ride == Gen4FieldPlayer.Ride.SURF
	match move:
		Id.STRENGTH when _field.is_heartgold() and _field.map == BOULDERS_LIE:
			return Refusal.PLACE
		Id.CUT, Id.ROCK_SMASH, Id.STRENGTH:
			var sprite: int = {Id.CUT: TREE, Id.ROCK_SMASH: ROCK, Id.STRENGTH: BOULDER}[move]
			var who: Gen4Object = _field.input.facing_object()
			return Refusal.NONE if who != null and who.gfx == sprite and not (move == Id.ROCK_SMASH and surfing) else Refusal.PLACE
		Id.SURF:
			if surfing:
				return Refusal.STATE
			return _on_tile(_field.player.body.on_water(_field.ground, _field.input.tile_looked_at()), company)
		Id.ROCK_CLIMB:
			var sideways: bool = _field.player.body.facing >= Gen4Object.Way.WEST
			var wall: int = Gen4FieldTiles.ROCK_CLIMB_EAST_WEST if sideways else Gen4FieldTiles.ROCK_CLIMB_NORTH_SOUTH
			return _on_tile(_field.input.tile_looked_at() == wall, company)
		Id.WATERFALL:
			return _on_tile(_field.input.tile_looked_at() == Gen4FieldTiles.WATERFALL and surfing)
		Id.WHIRLPOOL:
			return _on_tile(_field.input.tile_looked_at() == Gen4FieldTiles.WHIRLPOOL and surfing)
		Id.HEADBUTT:
			return _on_tile(_field.input.at_tree())
	return _travel_refusal(move)


func _company() -> int: ## What keeps the player from going far: somebody with them, or the Rocket uniform.
	if _field.state.flag(Gen4FieldFlags.PARTNER):
		return Refusal.PARTNER
	return Refusal.COSTUME if _field.is_heartgold() and _field.state.flag(Gen4FieldFlags.COSTUME) else Refusal.NONE


static func _on_tile(right: bool, company: int = Refusal.NONE) -> int:
	return company if right else Refusal.PLACE


func _travel_refusal(move: int) -> int:
	var state: Gen4State = _field.state
	var kept: bool = state.flag(Gen4FieldFlags.SAFARI) or state.flag(Gen4FieldFlags.PARKS[_field.family])
	match move:
		Id.FLY, Id.TELEPORT:
			if not _field.header.fly or kept:
				return Refusal.PLACE
		Id.DIG:
			if not Gen4FieldWarps.is_cave(_field.header) or not _field.header.escape_rope:
				return Refusal.PLACE
		Id.DEFOG:
			return Refusal.NONE if _field.weather == Gen4FieldLoader.FOG[_field.family] else Refusal.PLACE
		Id.FLASH:
			return Refusal.NONE if _field.weather == Gen4FieldLoader.DARK[_field.family] or _field.features.waiting_chamber() == &"flash" else Refusal.PLACE
		Id.SWEET_SCENT:
			return Refusal.PLACE if state.flag(Gen4FieldFlags.PARKS[_field.family]) else Refusal.NONE
		Id.CHATTER:
			return Refusal.PLACE if Gen4FieldFeatures.is_distorted(_field.family, _field.map) else Refusal.NONE
		_:
			return Refusal.PLACE
	return _company()


func use(move: int, slot: int) -> void: ## From the party's menu, once [method refusal] agreed.
	if move == Id.FLASH and _field.features.waiting_chamber() == &"flash":
		_field.run_script(CHAMBER_SCRIPT)
	elif SCRIPTS.has(move):
		_field.run_script(SCRIPTS[move][1 if _field.is_heartgold() else 0], _field.input.facing_object())
		_field.scripts.give([slot])
		return
	match move:
		Id.TELEPORT:
			_field.run_task(_leave_by.bind(slot, Gen4FieldWarps.Travel.TELEPORT, _field.places.blackout_outside()))
		Id.DIG:
			_field.journal.note(Gen4Journal.Place.DIG, _field.map)
			_field.run_task(_leave_by.bind(slot, Gen4FieldWarps.Travel.DIG, _field.places.recall("exit")))
		Id.SWEET_SCENT:
			_field.journal.note(Gen4Journal.Place.SWEET_SCENT, _field.map)
			_field.run_task(_scent.bind(slot))


func fly(slot: int, spawn: int) -> void:
	_field.journal.note(Gen4Journal.Place.FLY, _field.places.spawn(spawn).fly.map)
	_field.run_task(_leave_by.bind(slot, Gen4FieldWarps.Travel.FLY, _field.places.spawn(spawn).fly))


func _leave_by(slot: int, how: int, to: Dictionary) -> void:
	var follower: Gen4FieldFollower = _field.follower
	var together: bool = how != Gen4FieldWarps.Travel.FLY and follower.serves(slot) and follower.beside()
	if how == Gen4FieldWarps.Travel.FLY:
		await _call_bird(slot)
	elif together:
		await follower.cheer(TYPE_GROUND if how == Gen4FieldWarps.Travel.DIG else TYPE_PSYCHIC)
		if how == Gen4FieldWarps.Travel.TELEPORT:
			await follower.glow(2, 1)
	else:
		await cut_in(slot)
		await follower.go_in(false)
	await _field.warps.travel(to, how, together)
	if how == Gen4FieldWarps.Travel.TELEPORT:
		_field.journal.note(Gen4Journal.Place.TELEPORT, _field.map)


func _scent(slot: int) -> void: ## `sub_020711C8`
	await cut_in(slot)
	await spread_scent()


func spread_scent() -> void: ## `ov5_021F0438`: nothing of it is left in the rain, the snow or a storm.
	var washed: bool = _field.weather in SCENTLESS
	if washed:
		await _field.wait(SCENT_LOST)
	else:
		await _field.ask({"kind": "sweet_scent"})
	if washed or not _field.encounters.lure():
		_field.run_script(NO_SCENT[_field.family] + int(washed))
