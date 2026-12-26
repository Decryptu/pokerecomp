class_name Gen4ScriptFrontier
extends Gen4ScriptCommands
## The Battle Tower as its lobby and its lift ask for it (`scrcmd_battle_tower.c`); [Gen4FrontierTower] has the rules,
## [Gen4FrontierPage] the rooms Platinum, HeartGold and SoulSilver have outside the map.

const CANCELLED: int = 1 ## No server answers the Wi-Fi rooms.

var tower: Gen4FrontierTower
var _entered: Array = []


func _tower() -> Gen4FrontierTower:
	if tower == null:
		tower = Gen4FrontierTower.new(field.data, state)
	return tower


func cmd_init_battle_tower(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] == 0:
		_tower().start(values[1] as Gen4FrontierTower.Mode)
	else:
		_tower().resume()
	return false


func cmd_set_battle_tower_null(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return false


func cmd_free_battle_tower(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	_tower().clear()
	return false


func cmd_call_battle_tower_function(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] == Gen4FrontierTower.Ask.SELECT:
		return _choose(context)
	if values[0] == Gen4FrontierTower.Ask.FIGHT: # On Diamond's and Pearl's maps.
		field.run_task(field.battles.fight.bind(_tower().setup(field.battles.own()), true))
		return true
	set_result(values[2], _answer(values[0] as Gen4FrontierTower.Ask, values[1]))
	return false


func _choose(context: Gen4ScriptContext) -> bool:
	field.put({"kind": "screen", "screen": "entry", "count": _tower().size(), "allowed": Gen4FrontierTower.may_enter, "check": Gen4FrontierTower.refusal})
	field.asking = true
	return context.wait(func() -> bool:
		if field.asking:
			return false
		_entered = field.answered if field.answered is Array else []
		return true)


func _answer(what: Gen4FrontierTower.Ask, about: int) -> int:
	match what:
		Gen4FrontierTower.Ask.ENOUGH:
			return int(Gen4FrontierTower.eligible(state, _tower().size() if about == 0 else about))
		Gen4FrontierTower.Ask.RESET:
			field.put({"kind": "title"})
		Gen4FrontierTower.Ask.CLEAR:
			_tower().run["kept"] = false
		Gen4FrontierTower.Ask.RUNNING:
			return int(_tower().run.get("kept", false))
		Gen4FrontierTower.Ask.CLUB_OPEN:
			field.places.remember("special", Gen4FieldPlaces.place(field.map, -1, field.player.body.tile.x, field.player.body.tile.z, Gen4Object.Way.SOUTH))
			state.set_flag(Gen4FieldFlags.CLUB, true)
		Gen4FrontierTower.Ask.CLUB_SHUT:
			state.set_flag(Gen4FieldFlags.CLUB, false)
		Gen4FrontierTower.Ask.LATEST:
			return _tower().latest(about as Gen4FrontierTower.Mode)
		Gen4FrontierTower.Ask.ABANDON:
			return _tower().abandon()
		Gen4FrontierTower.Ask.WIFI_WAIT:
			return CANCELLED
		Gen4FrontierTower.Ask.NONE:
			return int(_tower().run.is_empty())
	return _of_challenge(what, about) if not _tower().run.is_empty() else 0


func _of_challenge(what: Gen4FrontierTower.Ask, about: int) -> int:
	match what:
		Gen4FrontierTower.Ask.STORE:
			_tower().choose(_entered)
			return int(not _entered.is_empty())
		Gen4FrontierTower.Ask.DUPLICATES:
			return _tower().duplicates()
		Gen4FrontierTower.Ask.SLOT:
			return int(_tower().run["slots"][about])
		Gen4FrontierTower.Ask.SEED:
			return _tower().set_seed()
		Gen4FrontierTower.Ask.DRAW:
			_tower().draw_trainers()
		Gen4FrontierTower.Ask.PARTNERS:
			_tower().draw_partners()
		Gen4FrontierTower.Ask.SET_PARTNER:
			_tower().run["partner"] = about
		Gen4FrontierTower.Ask.PARTNER:
			return int(_tower().run["partner"])
		Gen4FrontierTower.Ask.PEOPLE:
			return _looks(about)
		Gen4FrontierTower.Ask.MASTER:
			return int(_tower().latest(_tower().mode()) >= 50 and _tower().trophy(false) in [2, 3])
		Gen4FrontierTower.Ask.TYCOON_RIBBON:
			return int(_tower().give_ribbon(true))
		Gen4FrontierTower.Ask.STREAK_RIBBON:
			return int(_tower().give_ribbon(false))
	return _of_round(what, about)


func _of_round(what: Gen4FrontierTower.Ask, about: int) -> int: ## Diamond and Pearl play the round on their maps.
	match what:
		Gen4FrontierTower.Ask.MODE:
			return _tower().mode()
		Gen4FrontierTower.Ask.NEXT:
			return int(_tower().run["next"])
		Gen4FrontierTower.Ask.WON_ONE:
			return _tower().beat_one()
		Gen4FrontierTower.Ask.SEVEN:
			return int(_tower().round_won())
		Gen4FrontierTower.Ask.STREAK:
			return _tower().streak()
		Gen4FrontierTower.Ask.LOST:
			_tower().finish(false)
		Gen4FrontierTower.Ask.WON:
			_tower().finish(true)
		Gen4FrontierTower.Ask.KEEP:
			_tower().run["kept"] = true
		Gen4FrontierTower.Ask.TEAMS:
			_tower().draw_foes()
		Gen4FrontierTower.Ask.LOOKS:
			return _tower().looks(about)
		Gen4FrontierTower.Ask.TYCOON:
			return int(_tower().run["tycoon"])
		Gen4FrontierTower.Ask.POINTS:
			return _tower().pay(_tower().points())
	return 0


func _looks(who: int) -> int: ## `BattleTower_GetPartnerParam`
	match who:
		1:
			return _tower().looks_of(int(_tower().partner()["class"]))
		2:
			return int(_tower().run["partner"])
	return Gen4FrontierPage.LOOKS[clampi(state.gender, 0, 1)]


func cmd_get_battle_tower_partner_species_and_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var mon: Dictionary = _tower().run["partners"][values[0]]["party"][values[1]]
	set_result(values[2], int(mon["species"]))
	set_result(values[3], int(mon["moves"][0]))
	return false


func cmd_cmd_1df(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Teala's trophies.
	set_result(values[0], _tower().trophy(true, func(_goods: int) -> bool: return (state.extra.get_or_add("underground", {}).get_or_add("goods", []) as Array).size() < Gen4ScriptGoods.PC_GOODS))
	return false


func cmd_cmd_1e0(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _tower().trophy(false))
	return false


func cmd_print_battle_tower_intro_message(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return (host.helper(Gen4ScriptTalk) as Gen4ScriptTalk).say(context, _tower().line(int(_tower().foes[values[0]]["number"])))


func cmd_message_seen_banlist_species(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## One text for each number of them the player knows.
	var names: Gen4ScriptNames = host.helper(Gen4ScriptNames)
	names.write(0, str(values[1]))
	var seen: int = 0
	for species: int in Gen4FrontierTower.BANNED:
		if state.dex_seen.has(species):
			seen += 1
			names.write(seen, names.species_name(species))
	return (host.helper(Gen4ScriptTalk) as Gen4ScriptTalk).cmd_message(context, PackedInt32Array([values[0] + seen]))


func cmd_delete_active_battle_factory_streak(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	Gen4FrontierFactory.new(field.data, state).forget(values[0], values[1])
	return false


func cmd_launch_battle_frontier_scene(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "screen", "screen": "frontier", "room": values[0], "leaves": true})


func cmd_set_trainer_house_sprite(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var guest := Gen4TrainerHouse.new(field.data, state, values[0])
	set_result(values[1], guest.present())
	state.set_variable(Gen4Objects.GFX_VARS + 1 + values[0], guest.picture()) ## The room leaves the first to others.
	return false


func cmd_show_trainer_house_intro_message(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return (host.helper(Gen4ScriptTalk) as Gen4ScriptTalk).say(context, Gen4TrainerHouse.new(field.data, state, values[0]).says(Gen4TrainerHouse.Said.BEFORE))


func cmd_hg_328(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.battles.fight.bind(Gen4TrainerHouse.new(field.data, state, values[0]).setup(field.battles.own()), true))
	return true


func cmd_open_frontier_records_app(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "screen", "screen": "frontier_records", "mode": values[0], "hall": values[1], "species": values[2]})


func cmd_open_battle_tower_records_app(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## The list of leaders is never asked for: nothing was downloaded.
	return ask(context, {"kind": "screen", "screen": "tower_records", "of": values[1]})
