class_name Gen4FieldFollower
extends RefCounted
## HeartGold's Pokémon behind the player (`follow_mon.c`): the first of the party able to fight, wherever the map
## lets it. It comes out once the player has left its square, and stays in its ball on a bicycle or the water.
## Most often it is simply there: only when [member pops] is the ball seen that it comes out of.

enum Mode { NEVER, SMALL, ANY } ## `MAP_FOLLOWMODE_*`

const SCRIPT: int = 9700
const FIRST_PICTURE: int = 0x1AC ## `SPRITE_FOLLOWER_MON_BULBASAUR`
const DIGGERS: Array[int] = [50, 51]
const TOWER: Array[int] = [0x6F, 0x14C, 0x14D, 0x14E, 0x14F, 0x150, 0x151, 0x152, 0x153, 0x154, 0x155] ## Whose wooden floors nobody digs through.
const GUEST: int = 0xFA ## `obj_daycare_poke_1`
const GUEST_MOVEMENT: int = 11
const YARD: Vector2i = Vector2i(8, 5)
const OPENS: int = 2 ## Frames from the ball being seen to the Pokémon.
const SHRINKS: int = 3 ## Frames until the ball is seen instead.
const LEFT: int = 4 ## That it stays.
const PUT_AWAY: int = 20 ## All of it when a script waits.
const WHITE: int = 16
const SHAYMIN: int = 492
const CHANGES_AFTER: int = 4 ## Frames of the whirl,
const CHANGES: int = 45 ## which lasts so many.
const UNIT: int = 4096
const HOP: Array[Vector2i] = [Vector2i(1, 4), Vector2i(2, 4), Vector2i(2, 4), Vector2i(3, 2), Vector2i(3, 2), Vector2i(2, 2), Vector2i(2, 0), Vector2i(0, 0)] ## Up and to the north, a frame.
const HOP_ASIDE: int = 2
const LEAP_REST: int = 11 ## Frames.
const MOOD: int = 127
const HOP_REST: int = 4 ## Frames, and `MOVEMENT_ACTION_062`.
const SWELLS: int = 10 ## Frames, a twentieth larger in each; it stays so as long, and shrinks again.
const FEELINGS: int = 2 ## The first of its emotes, a heart.
const FEELING: int = 36 ## Frames.

var _field: Gen4Field
var pops: bool = false ## `sub_02069E84`
var _stays_in: bool = false ## Put away by a script, until one lets it out.
var _out_at: int = 0 ## The frame its ball will have opened, 0 for none thrown.
var _refused: bool = false ## The last map did not let it out.
var _known := Vector2i.ZERO ## Species and personality of the last to follow (`FieldSystem_UnkSub108_Set`).


func _init(field: Gen4Field) -> void:
	_field = field


func body() -> Gen4Object: ## In Platinum the punching bags of Veilstone's Gym have the same number.
	return _field.crowd.find(Gen4Object.MATE) if _field.is_heartgold() else null


func who_leads() -> Dictionary:
	return leader(_field.state.party)


static func leader(party: Array) -> Dictionary: ## `GetFirstAliveMonInParty_CrashIfNone`, else the first that is no egg.
	var hatched: Array = party.filter(func(mon: Dictionary) -> bool: return not mon.egg)
	for mon: Dictionary in hatched:
		if int(mon.hp) > 0:
			return mon
	return {} if hatched.is_empty() else hatched[0]


func allowed(species: int, map: int = _field.map) -> bool: ## `FollowMon_GetPermissionBySpeciesAndMap`
	if species in DIGGERS and map in TOWER or _field.data.species(species).has("unknown"):
		return false
	match int(_field.header_of(map).follow):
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
	var refused: bool = _refused
	_refused = not mon.is_empty() and not allowed(int(mon.species))
	if not mon.is_empty() and _known != Vector2i(int(mon.species), int(mon.personality)):
		_known = Vector2i(int(mon.species), int(mon.personality))
		mon["mood"] = 0
	if mon.is_empty() or _refused:
		if here != null:
			_field.crowd.remove(here)
		return
	if here == null:
		pops = refused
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
	here.on_plates = true
	_dress(here, mon)


func out_of_form() -> bool: ## `ov02_02252334`: a Shaymin still in the air whose flowers closed for the night.
	var here: Gen4Object = body()
	if here == null or not _field.is_heartgold() or here.data[0] != SHAYMIN:
		return false
	var mon: Dictionary = who_leads()
	return int(mon.species) == SHAYMIN and int(mon.form) == 0 and here.gfx != FIRST_PICTURE + picture(_field.data, mon)


func change_form() -> void: ## `ov02_022523D0`
	var here: Gen4Object = body()
	if here == null:
		return
	if not here.hidden:
		_field.sound(&"SEQ_SE_GS_TUREARUKI")
		_field.put({"kind": "field_effect", "effect": "change", "object": here})
		await _field.wait(CHANGES_AFTER)
	_dress(here, who_leads())
	if not here.hidden:
		await _field.wait(CHANGES - CHANGES_AFTER)


func _dress(here: Gen4Object, mon: Dictionary) -> void:
	wear(here, _field.files, {"species": mon.species, "form": mon.form, "gender": Gen4Mon.gender(_field.data, mon), "shiny": Gen4Mon.is_shiny(mon)})


static func wear(who: Gen4Object, files: Gen4Files, seen: Dictionary) -> void: ## `FollowMon_SetObjectParams`, [param seen] as in a photo of [Gen4Photos].
	var species: int = _drawn(files, int(seen["species"]))
	var size: PackedByteArray = files.member(&"tp_param", files.member(&"table/follower_models").decode_u16(species * 2) + _form(files, {"species": species, "form": seen["form"]}))
	who.gfx = FIRST_PICTURE + look(files, species, int(seen["form"]), int(seen["gender"]))
	who.data = PackedInt32Array([species, size[1] << 8 | size[2], int(seen["shiny"])])


static func _drawn(files: Gen4Files, species: int) -> int: # A mod's that is gone looks like a Ditto.
	return species if species * 2 < files.member(&"table/follower_models").size() else Gen2ContentOverlay.GEN4_DITTO


static func _form(files: Gen4Files, mon: Dictionary) -> int:
	return int(mon.form) if int(mon.form) <= files.member(&"table/follower_forms").decode_u16((int(mon.species) - 1) * 2) else 0


static func picture(data: GameData, mon: Dictionary) -> int: ## Which of the followers' looks is this Pokémon's.
	return look(data.gen4_files(), int(mon.species), int(mon.form), Gen4Mon.gender(data, mon))


static func look(files: Gen4Files, species: int, form: int, gender: int) -> int: ## `FollowMon_GetSpriteID`
	species = _drawn(files, species)
	var out: int = files.member(&"table/follower_models").decode_u16(species * 2)
	if files.member(&"table/follower_females").decode_u16((species - 1) * 2) != 0:
		return out + int(gender == 1)
	return out + _form(files, {"species": species, "form": form})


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
	if _out_at > 0:
		here.hidden = _field.frame < _out_at
		_out_at = _out_at if here.hidden else 0
		return
	var player: Gen4FieldPlayer = _field.player
	if _field.memory.get("follower_kept_in", false) or not player.ride in [Gen4FieldPlayer.Ride.WALK, Gen4FieldPlayer.Ride.COSTUME]:
		here.hidden = true
	elif here.hidden and not _stays_in and not here.held and here.mind[Gen4ObjectMind.LEFT_BEHIND] != 0 and here.tile != player.body.tile:
		if pops:
			let_out()
		else:
			here.hidden = false


func call_back(until_a_step: bool) -> void: ## Into its ball, on the player's square; it comes out behind the next step, or when a script says so.
	var here: Gen4Object = body()
	if here == null:
		return
	_stays_in = not until_a_step
	_out_at = 0
	tuck_in()
	stand(_field.player.body.tile, Gen4Object.Way.SOUTH)


func tuck_in() -> void: ## `sub_02069DC8`: out of sight where it stands, until the player takes a step.
	var here: Gen4Object = body()
	if here != null:
		here.hidden = true
		here.mind[Gen4ObjectMind.LEFT_BEHIND] = 0


func let_out() -> void: ## `ov01_02205784`
	_stays_in = false
	pops = false
	_out_at = _field.frame + OPENS
	_show_ball("let_out")


func serves(slot: int) -> bool: ## Whether the Pokémon of the party that knows a move is the one that is out.
	var here: Gen4Object = body()
	var on_foot: bool = _field.player.ride in [Gen4FieldPlayer.Ride.WALK, Gen4FieldPlayer.Ride.COSTUME]
	return on_foot and here != null and not here.hidden and is_same(_field.state.party[slot], who_leads())


func beside() -> bool: ## `ov01_02206268`
	var apart: Vector3i = (body().tile - _field.player.body.tile).abs()
	return apart.x + apart.z == 1


func cheer(type: int) -> void: ## Before a move of its own; with more heart when it is of [param type].
	var mon: Dictionary = who_leads()
	var likes: bool = type in Gen4Mon.types(_field.data, mon)
	if likes:
		please(1)
	await hop(2 if likes else 1)
	_field.put({"kind": "cry", "species": int(mon.species)})
	await _field.ticked
	while _field.sounds(&"cry"):
		await _field.ticked


func please(by: int) -> void: ## `FieldSystem_UnkSub108_AddMonMood`
	var mon: Dictionary = who_leads()
	mon["mood"] = clampi(int(mon.get("mood", 0)) + by, -MOOD, MOOD)


func calm() -> void: ## `FieldSystem_UnkSub108_MoveMoodTowardsNeutral`, at each step it is seen to take.
	if body() != null and not body().hidden:
		please(-signi(int(who_leads().get("mood", 0))))


func leap_ahead() -> void: ## `ov01_02205F00`: onto the player's square, from there into what lies ahead, and out of sight.
	var here: Gen4Object = body()
	var player: Gen4Object = _field.player.body
	await _act({here: Gen4ObjectAction.WALK + Gen4Object.way_between(here.tile, player.tile)})
	here.face(player.facing)
	await _field.wait(LEAP_REST)
	await _act({here: Gen4ObjectAction.JUMP + player.facing})
	_show_ball("burst")
	stay_in()
	here.hidden = true
	await _field.ticked


func stay_in() -> void: ## Whatever hides it, no step brings it back before [method call_back].
	_stays_in = true


func go_in(until_a_step: bool, white: int = WHITE) -> void: ## `ov01_02205DB4`
	if body() == null:
		return
	if not body().hidden:
		await _shrink(white)
		await _field.wait(PUT_AWAY - SHRINKS)
	call_back(until_a_step)


func leave_for(map: int) -> void: ## `sub_02055DBC`: into its ball before a map that does not let it out.
	var here: Gen4Object = body()
	if here != null and not here.hidden and not allowed(here.data[0], map):
		await vanish()


func vanish() -> void: ## As long as the ball is seen, which is all that a way out of the map waits for.
	if body() != null and not body().hidden:
		await _shrink(WHITE)
		await _field.wait(LEFT)


func _shrink(white: int) -> void:
	_stays_in = true
	_show_ball("call_back", white)
	await _field.wait(SHRINKS)
	body().hidden = true


func _show_ball(effect: String, white: int = 0) -> void: ## `ov01_0220329C`
	_field.put({"kind": "field_effect", "effect": effect, "object": body(), "white": white})


func stand(square: Vector3i, way: int) -> void:
	var here: Gen4Object = body()
	here.drop_action()
	here.put(square, way)
	_field.settle(here)


func hop_in() -> void: ## `ov01_02205B14`: at a nurse's desk it hops up beside the player, and into its ball.
	var here: Gen4Object = body()
	if here == null or here.hidden:
		return
	if here.tile.x == _field.player.body.tile.x:
		await _act({here: Gen4ObjectAction.WALK + Gen4Object.Way.WEST})
		await _act({here: Gen4ObjectAction.WALK + Gen4Object.Way.NORTH})
	await _act({here: Gen4ObjectAction.FACE + Gen4Object.Way.NORTH})
	var aside: int = HOP_ASIDE * signi(_field.player.body.tile.x - here.tile.x)
	for by: Vector2i in HOP:
		here.position += Vector3i(aside, by.x, -by.y) * UNIT
		await _field.ticked
	await go_in(true, 0)
	pops = true


func swap() -> void: ## `ov02_0224E0EC`: it takes the player's place, and looks where the player did.
	var here: Gen4Object = body()
	var player: Gen4Object = _field.player.body
	if here == null or here.hidden:
		return
	var way: int = player.facing
	var to: int = Gen4Object.way_between(player.tile, here.tile)
	await _act({player: Gen4ObjectAction.WALK + to, here: Gen4ObjectAction.WALK + Gen4Object.opposite(to)})
	await _act({player: Gen4ObjectAction.FACE + Gen4Object.opposite(to), here: Gen4ObjectAction.FACE + way})


func _act(orders: Dictionary[Gen4Object, int]) -> void:
	for who: Gen4Object in orders:
		who.order(orders[who])
	await _field.ticked
	while not orders.keys().all(func(who: Gen4Object) -> bool: return who.finished()):
		await _field.ticked
	for who: Gen4Object in orders:
		who.release()


func glow(by: int, every: int) -> void: ## `ov01_0220610C`: white and back, so many sixteenths at a time.
	if body() == null or body().hidden:
		return
	for level: int in range(by, WHITE + by, by) + range(WHITE - by, -by, -by):
		_field.put({"kind": "field_effect", "effect": "whiten", "object": body(), "white": clampi(level, 0, WHITE)})
		await _field.wait(every + 1)


func swell() -> void: ## `ov02_022508D8`: before it pushes a boulder.
	for frame: int in range(1, SWELLS * 3 + 1):
		var larger: int = mini(mini(frame, SWELLS), SWELLS * 3 - frame)
		if body() != null:
			_field.put({"kind": "field_effect", "effect": "swell", "object": body(), "by": 1.0 + larger / 20.0})
		await _field.ticked


func hop(times: int) -> void: ## `ov02_022507E8`
	var here: Gen4Object = body()
	if here == null or here.data[0] in DIGGERS:
		return
	for time: int in times:
		await _act({here: Gen4ObjectAction.JUMP_ON_SPOT_FAST + here.facing})
		await _field.wait(HOP_REST)


func feel(what: int) -> void: ## `ov01_02203AD8`
	if body() != null:
		_field.put({"kind": "emote", "object": body(), "emote": FEELINGS + what})
		_field.sound(&"SEQ_SE_DP_DECIDE")
		await _field.wait(FEELING)
