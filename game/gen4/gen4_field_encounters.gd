class_name Gen4FieldEncounters
extends RefCounted
## When a wild Pokémon shows up (`wild_encounters.c`, HeartGold's `encounter_check.c`): on a step, on a line, by a
## scent, under a rock or out of a tree. [Gen4FieldWild] says which one.

const GRACE: int = 8 ## Steps after a battle that are nearly safe.
const DATES: Dictionary[int, int] = { ## Days that change the odds, month and day, by how much (`special_dates.c`).
	101: -10, 111: 5, 112: 10, 129: 5, 203: 5, 211: 5, 227: 10, 303: 5, 318: 5, 321: -10, 401: 5, 425: 5, 426: -5, 429: 5, 503: 5, 505: 5, 621: 5, 707: 10, 718: 5,
	724: 5, 813: -5, 814: -5, 815: 5, 816: -5, 907: 5, 912: 5, 915: 5, 920: 5, 923: -10, 928: 5, 1005: 5, 1015: 5, 1030: 5, 1103: -5, 1112: 5, 1121: 5, 1214: 5,
	1223: 5, 1231: -5,
}
const SANDSTORM: int = 10
const SNOW: Array[int] = [5, 6, 7]
const CLEANSING: Array[int] = [224, 320] ## Cleanse Tag and Pure Incense.
const BLACK: int = 1 ## The flutes, in the field's `flute`.
const WHITE: int = 2
const TURN_HELP: Array[int] = [0, 0, 30, 40, 60] ## HeartGold: for turning back again and again.
const HONEY_STATUS: int = 2
const WATCHED: int = 34 ## Frames until the line lies still.
const HOOKED: Array[int] = [45, 30, 15] ## Frames to pull in time, by rod.
const PULL: int = 15
const FISHING_LINES: Dictionary[StringName, Array] = {&"diamond": [199, 54], &"platinum": [213, 54], &"heartgold": [40, 49]} ## Bank and first entry: nothing, got away, too quick, landed.
const SAFARI: Dictionary[StringName, Array] = {&"platinum": [8802, 8809, 8822], &"heartgold": [8803, 8805, 8804]} ## Out of balls with a catch and without, and no room.

var attempts: int = 0 ## Steps since the last battle.
var wild: Gen4FieldWild
var radar: Gen4FieldRadar
var in_sight: Callable ## Mods' own Pokémon on the map: whom a square holds, instead of whom its table gives.
var _field: Gen4Field
var _last_way: int = Gen4Object.NO_WAY
var _turns: int = 0


func _init(field: Gen4Field) -> void:
	_field = field
	wild = Gen4FieldGoldWild.new(field) if field.is_heartgold() else Gen4FieldWild.new(field)
	radar = Gen4FieldRadar.new(field)


func settle() -> void: ## On another map nobody has been met, nor drawn out.
	attempts = 0
	_turns = 0


func break_chain() -> void:
	radar.clear()


func kind_here() -> int: ## `GetTileEncounterRateAndType`: -1 where nobody lives.
	var tile: int = _field.player.body.under
	if not _field.ground.tiles.wild(tile):
		return -1
	return Gen4FieldWild.Kind.WATER if _field.ground.tiles.surfable(tile) else Gen4FieldWild.Kind.GRASS


func on_step() -> bool: ## `WildEncounters_TryWildEncounter`
	_field.berries.look_around()
	if _field.park.on():
		return _field.park.on_step()
	_count_turns()
	var tile: Vector3i = _field.player.body.tile
	if _field.state.party.is_empty():
		return false
	if radar.enter(tile.x, tile.z):
		var found: Dictionary = radar.meet(wild)
		_field.run_task(_meet_in_patch.bind(found))
		return true
	if in_sight.is_valid():
		var there: Dictionary = in_sight.call(Vector2i(tile.x, tile.z))
		if not there.is_empty():
			_begin(_field.battles.meet.bind(there["mon"], &"wild", {"visible_encounter": there["visible_encounter"]}))
			return true
		if not _field.state.flag(Gen4FieldFlags.SAFARI) and not _field.state.flag(Gen4FieldFlags.PARTNER) and not _field.contest.on():
			return false
	var kind: int = kind_here()
	if kind < 0:
		return false
	var rate: int = wild.rate(kind)
	return rate > 0 and _due(_modified(rate)) and _meet(kind, true)


func in_mud() -> bool: ## `WildEncounters_TryMudEncounter`
	var rate: int = wild.rate(Gen4FieldWild.Kind.GRASS)
	return rate > 0 and not _field.state.party.is_empty() and _due(_modified(rate)) and _meet(Gen4FieldWild.Kind.GRASS, true)


func _meet_in_patch(mon: Dictionary) -> void:
	attempts = 0
	await _field.battles.meet(mon)
	if _field.battles.won():
		var caught: bool = _field.battles.outcome() == Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON
		await radar.after(caught, _field.battles.outcome() == Gen4BattleIds.BATTLE_RESULT_WIN)


func _count_turns() -> void: ## HeartGold: going back and forth on the spot draws them out.
	var way: int = _field.player.body.facing
	if _last_way != Gen4Object.NO_WAY and way != _last_way:
		_turns = _turns + 1 if way == Gen4Object.opposite(_last_way) else 0
	_last_way = way


func _modified(rate: int) -> int: ## `ModifyEncounterRateWithFieldParams`, with the flute and what the leader holds.
	var out: int = mini(_by_ability(rate), 100)
	var flute: int = int(_field.memory.get("flute", 0))
	if flute == BLACK:
		out /= 2
	elif flute == WHITE:
		out += out / 2
	if int(wild.lead().get("item", 0)) in CLEANSING:
		out = out * 2 / 3
	return mini(out, 100)


func _by_ability(rate: int) -> int:
	match wild.ability():
		Gen4FieldWild.Ability.ARENA_TRAP, Gen4FieldWild.Ability.NO_GUARD, Gen4FieldWild.Ability.ILLUMINATE:
			return rate * 2
		Gen4FieldWild.Ability.WHITE_SMOKE, Gen4FieldWild.Ability.QUICK_FEET, Gen4FieldWild.Ability.STENCH:
			return rate / 2
		Gen4FieldWild.Ability.SAND_VEIL:
			return rate / 2 if _field.weather == SANDSTORM and not _field.is_heartgold() else rate
		Gen4FieldWild.Ability.SNOW_CLOAK:
			return rate / 2 if _field.weather in SNOW else rate
	return rate


func _due(rate: int) -> bool: ## `ShouldGetRandomEncounter`
	if _field.is_heartgold():
		return _gold_due(rate)
	if attempts < GRACE - mini(rate / 10, GRACE):
		attempts += 1
		if _field.below(100) >= 5:
			return false
	var flat: int = 40
	if _field.player.body.under == Gen4FieldTiles.VERY_TALL_GRASS or _field.player.ride == Gen4FieldPlayer.Ride.BIKE:
		flat += 30
	var today: Array = _field.clock.date()
	flat = clampi(flat + int(DATES.get(int(today[1]) * 100 + int(today[2]), 0)), 0, 100)
	return _field.below(100) < flat and _field.below(100) < rate


func _gold_due(rate: int) -> bool: ## `FieldSystem_EncounterRateRoll`
	attempts += 1
	if attempts <= 3:
		return false
	var ride: int = _field.player.ride
	var flat: int = 40
	if ride != Gen4FieldPlayer.Ride.BIKE and ride != Gen4FieldPlayer.Ride.SURF and not _field.player.runs():
		flat -= 20
	if _field.player.body.under == Gen4FieldTiles.VERY_TALL_GRASS:
		flat += 40
	elif ride == Gen4FieldPlayer.Ride.BIKE:
		flat += 30
	flat += TURN_HELP[mini(_turns, TURN_HELP.size() - 1)] + int({"march": 25, "lullaby": -25}.get(_field.memory.get("radio", ""), 0))
	return _field.below(100) < mini(flat, 100) and _field.below(100) < rate


func _meet(kind: int, held_back: bool) -> bool:
	var partner: bool = _field.state.flag(Gen4FieldFlags.PARTNER)
	if not partner:
		var slot: int = _field.roamers.met()
		if slot >= 0:
			var roamer: Dictionary = _field.roamers.mon(slot)
			if held_back and wild.repelled(int(roamer.level)):
				return false
			_begin(_field.battles.meet.bind(roamer, &"roamer"))
			return true
	var contest: bool = _field.contest.on()
	var mon: Dictionary = (wild as Gen4FieldGoldWild).from_contest(held_back) if contest and kind == Gen4FieldWild.Kind.GRASS else wild.draw(kind, held_back)
	if mon.is_empty():
		return false
	if contest:
		_begin(_field.contest.meet.bind(mon))
	elif partner:
		var other: Dictionary = wild.draw(kind, false)
		_begin(_field.battles.meet_two.bind([mon, other], _field.state.variable(Gen4FieldFlags.VAR_PARTNER)))
	elif _field.state.flag(Gen4FieldFlags.SAFARI):
		_begin(meet_in_safari.bind(mon))
	else:
		_begin(_field.battles.meet.bind(mon))
	return true


func _begin(task: Callable) -> void:
	attempts = 0
	radar.clear()
	_field.run_task(task)


func meet_in_safari(mon: Dictionary, more: Dictionary = {}) -> void: ## `FieldTask_SafariEncounter`
	var battles: Gen4FieldBattles = _field.battles
	var place: Dictionary = more.merged({"safari_balls": int(_field.memory.get("safari_balls", 0))})
	await battles.fight(Gen4BattleSetup.wild(battles.own(place), mon, &"safari"))
	var scripts: Array = SAFARI.get(_field.family, SAFARI[&"platinum"])
	var caught: bool = battles.outcome() == Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON
	if int(_field.memory.safari_balls) == 0:
		if not caught:
			await _field.warps.jump(_field.places.recall("special"))
		_field.run_script(scripts[0 if caught else 1])
	elif caught and not _field.has_room():
		_field.run_script(scripts[2])


func lure() -> bool: ## `WildEncounters_TrySweetScentEncounter`; false when nobody lives here.
	var kind: int = kind_here()
	if kind < 0 or wild.rate(kind) == 0:
		return false
	return _meet(kind, false)


func smash() -> bool: ## `FieldSystem_PerformRockSmashEncounterCheck`, HeartGold's.
	var rate: int = wild.rate(Gen4FieldWild.Kind.ROCK)
	if rate == 0 or _field.below(100) >= _modified(rate):
		return false
	var mon: Dictionary = wild.draw(Gen4FieldWild.Kind.ROCK)
	if mon.is_empty():
		return false
	_begin(_field.battles.meet.bind(mon))
	return true


func shake_tree(x: int, z: int) -> bool: ## Headbutt.
	var mon: Dictionary = (wild as Gen4FieldGoldWild).from_tree(x, z)
	if mon.is_empty():
		return false
	_begin(_field.battles.meet.bind(mon))
	return true


func meet_at_tree() -> void: ## `CreateWildMon_HoneyTree`
	wild.method = &"honey"
	var mon: Dictionary = wild.create(_field.honey.species(), 5 + _field.state.random.next() % 11)
	_field.honey.empty()
	await _field.battles.fight(Gen4BattleSetup.wild(_field.battles.own({"terrain": 0, "background": 0, "status": HONEY_STATUS}), mon))


func _hook(rod: int) -> Dictionary: ## `WildEncounters_TryFishingEncounter`: who takes the bait.
	var kind: int = Gen4FieldWild.Kind.OLD_ROD + rod
	var rate: int = wild.rate(kind)
	if rate == 0 or _field.below(100) >= rate:
		return {}
	var to: Vector3i = _field.player.body.ahead(_field.player.body.facing)
	if not _field.is_heartgold() and wild.feebas(to.x, to.z):
		var species: int = _field.files.member(&"encdata_ex", 0).decode_u32(0)
		wild.method = Gen4FieldWild.METHODS[kind]
		return wild.made(wild.level_between(Vector3i(species, Gen4FieldWild.FEEBAS_LEVELS.x, Gen4FieldWild.FEEBAS_LEVELS.y)), false)
	return wild.draw(kind, false)


func fish(rod: int) -> void: ## `FieldTask_Fishing`
	var player: Gen4FieldPlayer = _field.player
	_field.crowd.set_paused(true)
	var mon: Dictionary = _hook(rod)
	player.put_on(Gen4FieldPlayer.Dress.FISH)
	_field.put({"kind": "fishing", "state": "cast", "rod": rod})
	await _field.wait(10)
	_field.sound(&"SEQ_SE_DP_FW104")
	await _field.wait(WATCHED - 10)
	var said: int = await _bite(rod, not mon.is_empty())
	_field.put({"kind": "fishing", "state": "landed" if said == 3 else "end", "rod": rod})
	var words: Array = FISHING_LINES[_field.family]
	await _field.ask({"kind": "notice", "text": _field.line(words[0], int(words[1]) + said)})
	player.dress()
	_field.crowd.set_paused(false)
	if said in [1, 3]:
		Gen4FieldDeeds.did(_field.state, _field.family, Gen4FieldDeeds.Deed.FISH if said == 3 else Gen4FieldDeeds.Deed.FISH_LOST)
		Gen4TelevisionNews.fished(_field.state, _field.data, rod, mon if said == 3 else {})
	if said != 3:
		return
	attempts = 0
	if _field.state.flag(Gen4FieldFlags.SAFARI):
		await meet_in_safari(mon, {"fishing": true})
	else:
		await _field.battles.meet(mon, &"wild", {"fishing": true})


func _bite(rod: int, somebody: bool) -> int: ## Which of the four lines ends it.
	var wait: int = (_field.state.random.next() % 4 + 1) * 30
	for left: int in wait:
		await _field.ticked
		if somebody and _field.pad.hit(PokeButton.A):
			return 2
	if not somebody:
		return 0
	_field.put({"kind": "emote", "object": _field.player.body, "emote": 0})
	_field.put({"kind": "fishing", "state": "bite", "rod": rod})
	for left: int in HOOKED[rod]:
		await _field.ticked
		if _field.pad.hit(PokeButton.A):
			await _field.wait(PULL)
			return 3
	return 1
