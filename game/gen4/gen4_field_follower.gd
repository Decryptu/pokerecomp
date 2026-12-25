class_name Gen4FieldFollower
extends RefCounted
## HeartGold's Pokémon behind the player (`follow_mon.c`): the first of the party able to fight, wherever the map
## lets it. It comes out once the player has left its square, and stays in its ball on a bicycle or the water.

enum Mode { NEVER, SMALL, ANY } ## `MAP_FOLLOWMODE_*`

const SCRIPT: int = 9700
const FIRST_PICTURE: int = 0x1AC ## `SPRITE_FOLLOWER_MON_BULBASAUR`
const DIGGERS: Array[int] = [50, 51]
const TOWER: Array[int] = [0x6F, 0x14C, 0x14D, 0x14E, 0x14F, 0x150, 0x151, 0x152, 0x153, 0x154, 0x155] ## Whose wooden floors nobody digs through.
const GUEST: int = 0xFA ## `obj_daycare_poke_1`
const GUEST_MOVEMENT: int = 11
const YARD: Vector2i = Vector2i(8, 5)

var _field: Gen4Field
var _stays_in: bool = false ## Put away by a script, until one lets it out.


func _init(field: Gen4Field) -> void:
	_field = field


func body() -> Gen4Object:
	return _field.crowd.find(Gen4Object.MATE)


func who_leads() -> Dictionary:
	return leader(_field.state.party)


static func leader(party: Array) -> Dictionary: ## `GetFirstAliveMonInParty_CrashIfNone`, else the first that is no egg.
	var hatched: Array = party.filter(func(mon: Dictionary) -> bool: return not mon.egg)
	for mon: Dictionary in hatched:
		if int(mon.hp) > 0:
			return mon
	return {} if hatched.is_empty() else hatched[0]


func allowed(species: int) -> bool: ## `FollowMon_GetPermissionBySpeciesAndMap`
	if species in DIGGERS and _field.map in TOWER:
		return false
	match int(_field.header.follow):
		Mode.NEVER:
			return false
		Mode.SMALL:
			return _field.files.member(&"tp_param", _model(species))[1] == 0
	return true


func refresh() -> void: ## `FollowMon_InitMapObject`, `FollowMon_ChangeMon`: after a warp, a full screen or a change of map.
	if not _field.is_heartgold():
		return
	var mon: Dictionary = who_leads()
	var here: Gen4Object = body()
	if mon.is_empty() or not allowed(int(mon.species)):
		if here != null:
			_field.crowd.remove(here)
		return
	if here == null:
		here = Gen4Object.new()
		here.id = Gen4Object.MATE
		here.map = _field.map
		here.movement = Gen4ObjectMind.FOLLOW_PLAYER
		here.script_id = SCRIPT
		here.persistent = true
		here.solid = false
		here.put(_field.player.body.tile, _field.player.body.facing)
		_field.crowd.adopt(here)
		call_back(true)
	_dress(here, mon)


func _dress(here: Gen4Object, mon: Dictionary) -> void: ## `FollowMon_SetObjectParams`
	var species: int = int(mon.species)
	var size: PackedByteArray = _field.files.member(&"tp_param", _model(species) + _form(_field.files, mon))
	here.gfx = FIRST_PICTURE + picture(_field.data, mon)
	here.data = PackedInt32Array([species, size[1] << 8 | size[2], int(Gen4Mon.is_shiny(mon))])


static func _form(files: Gen4Files, mon: Dictionary) -> int:
	return int(mon.form) if int(mon.form) <= files.member(&"table/follower_forms").decode_u16((int(mon.species) - 1) * 2) else 0


static func picture(data: GameData, mon: Dictionary) -> int: ## Which of the followers' looks is this Pokémon's.
	var files: Gen4Files = data.gen4_files()
	var species: int = int(mon.species)
	var out: int = files.member(&"table/follower_models").decode_u16(species * 2)
	if files.member(&"table/follower_females").decode_u16((species - 1) * 2) != 0:
		return out + int(Gen4Mon.gender(data, mon) == 1)
	return out + _form(files, mon)


func show_guests() -> void: ## `CreateDaycareMonSpriteInternal`: whoever is left at the Day Care, in its yard.
	var guests: Array[Dictionary] = _field.daycare.guests()
	for index: int in guests.size():
		var old: Gen4Object = _field.crowd.find(GUEST + index)
		if old != null:
			_field.crowd.remove(old)
		if guests[index].is_empty():
			continue
		var guest := Gen4Object.new()
		guest.id = GUEST + index
		guest.map = _field.map
		guest.movement = GUEST_MOVEMENT
		guest.put(Vector3i(YARD.x + 2 * index, 0, YARD.y + 4 * index), Gen4Object.Way.SOUTH)
		_field.crowd.adopt(guest)
		_field.settle(guest)
		_dress(guest, guests[index])


func _model(species: int) -> int:
	return _field.files.member(&"table/follower_models").decode_u16(species * 2)


func step() -> void:
	var here: Gen4Object = body()
	if here == null:
		return
	var player: Gen4FieldPlayer = _field.player
	if _field.memory.get("follower_kept_in", false) or not player.ride in [Gen4FieldPlayer.Ride.WALK, Gen4FieldPlayer.Ride.COSTUME]:
		here.hidden = true
	elif here.hidden and not _stays_in and not here.held and here.tile != player.body.tile:
		here.hidden = false


func call_back(until_a_step: bool) -> void: ## Into its ball, on the player's square; it comes out behind the next step, or when a script says so.
	var here: Gen4Object = body()
	_stays_in = not until_a_step
	here.hidden = true
	stand(_field.player.body.tile, Gen4Object.Way.SOUTH)


func let_out() -> void:
	_stays_in = false
	body().hidden = false


func stand(square: Vector3i, way: int) -> void:
	var here: Gen4Object = body()
	here.drop_action()
	here.put(square, way)
	_field.settle(here)
