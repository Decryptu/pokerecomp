class_name Gen2ModProgress
extends RefCounted

## What a run has achieved, as one flat read-only dictionary. A mod is
## deliberately given no world and no save: [method Gen2ModHost.progress] hands it
## this instead, the way [method Gen2ModHost.inventory] hands it the bag. Every
## field is a state the run has REACHED rather than a moment it passed, so a mod
## installed onto a save already played reads what that save has. Cartridge
## differences are resolved here, `badges` being a Crystal-ordered mask whichever
## profile is open. A field this cannot answer is LEFT OUT rather than zeroed.

const FRONTIER_SYMBOLS := Vector2i(0x8C4, 14) # Emerald's `FLAG_SYS_TOWER_SILVER` and the thirteen after it.
const GEN4_RED: int = 260 # HeartGold's `TRAINER_PKMN_TRAINER_RED_RED`.

## The live run: [param world] for everything the world owns and [param save] for
## the party, the boxes and the play timer, which are the save's.
##
## Either may be null and the fields that one answers are then absent rather than
## zero. A reading with neither is `{}`.
static func of(world: Gen2WorldAPI, save: Gen2SaveData) -> Dictionary:
	var out: Dictionary = {}
	if world != null and world.state != null:
		_read_state(out, world.state, Gen2WorldState.is_crystal_profile(world.data))
		_read_story(out, world.state, world.data.id)
		out[&"beat_red"] = _beat_red(world.state, world.spawn_after_champion, world.data.id)
	_read_save(out, save)
	return out


## The same off a save with no world open, which is what a `save_activated`
## callback has: the slot has been chosen and the world has not been built yet.
static func of_save(save: Gen2SaveData, data: GameData = null) -> Dictionary:
	var out: Dictionary = {}
	if save != null and not save.gen3.is_empty():
		var events := Gen3EventData.new(save.game_id)
		events.from_row(data, save.gen3.get("events", {}))
		return of_events(events, Gen3Dex.regional(data) if data != null else {})
	if save != null and not save.gen4.is_empty():
		return of_gen4(Gen4State.from_dict(save.gen4), data)
	if save != null and save.world != null and save.world.world_state != null:
		## The save's own cartridge picks the badge table: a Gold or Silver slot
		## read with no `data` (a `save_activated` mod has none) would go through
		## Crystal's flags, one apart, and every badge would be the wrong one.
		var game: StringName = data.id if data != null else save.game_id
		_read_state(out, save.world.world_state, Gen2WorldState.is_crystal_game_id(game))
		_read_story(out, save.world.world_state, game)
		out[&"beat_red"] = _beat_red(save.world.world_state, save.world.spawn_after_champion, game)
	_read_save(out, save)
	return out


static func of_events(events: Gen3EventData, regional: Dictionary = {}) -> Dictionary: # A Generation 3 run, live or off its save; [param regional] is [method Gen3Dex.regional]'s.
	var engine: StringName = Gen3FieldInput.ENGINES[events.game]
	var badges: Array = range(8).filter(func(index: int) -> bool: return events.flag_get(Gen3MapSpecials.FIRST_BADGE[engine] + index))
	var caught: Array = events.dex_caught.keys()
	caught.sort()
	var symbols: int = 0
	for index: int in FRONTIER_SYMBOLS.y if engine == &"emerald" else 0:
		symbols += int(events.flag_get(FRONTIER_SYMBOLS.x + index))
	var out: Dictionary = {
		&"badges": badges.reduce(func(mask: int, index: int) -> int: return mask | 1 << index, 0), &"badge_count": badges.size(), &"hall_of_fame": events.flag_get(Gen3PartySpecials.GAME_CLEAR_FLAG[engine]),
		&"seen_count": events.seen_count(), &"caught_count": events.caught_count(), &"caught_species": caught, &"starter_species": _gen3_starter(events, engine),
		&"national_dex": events.flag_get(Gen3ScriptServices.NATIONAL_DEX[engine][0]), &"frontier_symbols": symbols,
		&"money": events.bag.money if events.bag != null else 0, &"coins": events.bag.coins if events.bag != null else 0,
		&"step_count": int(events.stats.get(Gen3FieldInput.GAME_STAT_STEPS, 0)),
		&"play_hours": int(events.play_time["hours"]), &"play_minutes": int(events.play_time["minutes"]),
	}
	if not regional.is_empty():
		out[&"regional_caught_count"] = events.caught_count(regional)
	_read_kept(out, events)
	return out


static func _gen3_starter(events: Gen3EventData, engine: StringName) -> int:
	if not events.flag_get(int(Gen3FieldInput.FLAGS[engine]["pokemon"])):
		return 0
	var index: int = events.var_get(Gen3PartySpecials.VAR_STARTER_MON[engine])
	return int(Gen3PartySpecials.STARTERS[engine][index]) if index < 3 else 0


static func of_gen4(state: Gen4State, data: GameData = null) -> Dictionary: # A Generation 4 run, live or off its save.
	var flags: GDScript = Gen4Code.of(&"gen4/gen4_field_flags")
	var caught: Array = state.dex_caught.keys()
	caught.sort()
	var out: Dictionary = {
		&"badges": state.badges, &"badge_count": state.badge_count(), &"hall_of_fame": state.flag(flags.CLEARED),
		&"seen_count": state.dex_seen.size(), &"caught_count": caught.size(), &"caught_species": caught, &"starter_species": state.variable(flags.VAR_STARTER),
		&"national_dex": bool(state.extra.get("dex", {}).get("national", false)), &"money": state.money, &"coins": state.coins,
		&"play_hours": state.play_seconds / 3600, &"play_minutes": state.play_seconds / 60 % 60,
	}
	if Gen4Layout.family(state.game) == &"heartgold":
		out[&"beat_red"] = Gen4Code.of(&"gen4/gen4_field_sight").beaten(state, GEN4_RED)
	if data != null:
		out[&"regional_caught_count"] = Gen4Code.of(&"gen4/gen4_field_records").count(data.gen4_files(), state.dex_caught, true)
	_read_mons(out, state.party, state.boxes, Gen4State.BOXES * Gen4State.BOX_SLOTS, Gen4Mon.is_shiny)
	return out


static func _read_kept(out: Dictionary, events: Gen3EventData) -> void:
	_read_mons(out, events.party, events.storage.boxes if events.storage != null else [], Gen3Storage.BOXES * Gen3Storage.SLOTS, Gen3Mon.is_shiny)


static func _read_mons(out: Dictionary, party: Array, boxes: Array, room: int, is_shiny: Callable) -> void: # Of mon records, an empty one being an empty place.
	var kept: Array = party.duplicate()
	for box: Array in boxes:
		kept.append_array(box.filter(func(mon: Dictionary) -> bool: return not mon.is_empty()))
	var highest: int = 0
	var shiny: int = 0
	for mon: Dictionary in kept:
		highest = maxi(highest, int(mon["level"]))
		shiny += int(is_shiny.call(mon))
	out.merge({&"party_count": party.size(), &"box_free_space": room - kept.size() + party.size(), &"kept_count": kept.size(), &"highest_level": highest, &"shiny_count": shiny})


static func party_of_events(events: Gen3EventData) -> Array: # [method party_of]'s rows.
	return party_of_mons(events.party)


static func party_of_mons(party: Array) -> Array: # The same of a list of mon records.
	return party.map(func(mon: Dictionary) -> Dictionary:
		var row: Dictionary = {&"species": int(mon["species"]), &"level": int(mon["level"]), &"is_egg": bool(mon["egg"])}
		if not bool(mon["egg"]):
			row[&"happiness"] = int(mon["friendship"])
		return row)


## The party in slot order; no `happiness` on an egg (`DoEggStep`'s counter) or Gen 1.
static func party_of(save: Gen2SaveData, generation: int) -> Array:
	var rows: Array = []
	if save == null:
		return rows
	for raw: Variant in save.party:
		var mon: Gen2SaveMon = raw as Gen2SaveMon
		if mon == null or mon.species <= 0:
			continue
		var row: Dictionary = {&"species": mon.species, &"level": mon.level, &"is_egg": mon.is_egg}
		if not mon.is_egg and generation != RomRegistry.GEN1:
			row[&"happiness"] = mon.happiness
		rows.append(row)
	return rows


## Whether two readings differ in any field either of them carries. What decides
## whether [signal Gen2ModHost.progress_changed] is emitted, so a field appearing
## or disappearing counts as a move exactly as a field changing value does.
static func differs(left: Dictionary, right: Dictionary) -> bool:
	if left.size() != right.size():
		return true
	for key: Variant in left:
		if not right.has(key) or right[key] != left[key]:
			return true
	return false


static func _beat_red(state: Gen2WorldState, spawn_after_champion: int, game: StringName) -> bool:
	if RomRegistry.generation_for(game) == RomRegistry.GEN1:
		return false
	return state.has_beaten_red() or spawn_after_champion == Gen2WorldSnapshot.SPAWN_AFTER_RED


static func _read_state(out: Dictionary, state: Gen2WorldState, crystal: bool) -> void:
	out[&"badges"] = state.badge_mask(crystal)
	out[&"badge_count"] = state.badge_count(crystal)
	out[&"hall_of_fame"] = state.hall_of_fame()
	out[&"seen_count"] = state.seen_count()
	out[&"caught_count"] = state.caught_count()
	out[&"unown_caught"] = state.unown_caught_count()
	out[&"money"] = state.money()
	out[&"coins"] = state.coins()
	out[&"step_count"] = state.step_count()
	out[&"phone_contacts"] = state.phone_contact_count()


## Story flags, each on the cartridges that number it.
static func _read_story(out: Dictionary, state: Gen2WorldState, game: StringName) -> void:
	var caught: Array = []
	for species: Variant in state.caught_species():
		caught.append(int(species))
	caught.sort()
	out[&"caught_species"] = caught
	out[&"starter_species"] = state.starter_species
	if RomRegistry.generation_for(game) != RomRegistry.GEN2:
		return
	for index: int in 3:
		if state.starter_species == 0 and state.is_event_flag_active(27 + index):
			out[&"starter_species"] = [155, 158, 152][index]
			break
	out[&"beasts_released"] = state.is_event_flag_active(Gen2WorldState.EVENT_RELEASED_THE_BEASTS)
	out[&"gs_ball_offered"] = state.gs_ball_stage != Gen2WorldState.GS_BALL_DISABLED
	out[&"gs_ball_stage"] = state.gs_ball_stage
	if Gen2WorldState.is_crystal_game_id(game):
		out[&"fought_suicune"] = \
			state.is_event_flag_active(Gen2WorldState.EVENT_FOUGHT_SUICUNE_CRYSTAL)
		out[&"gs_ball_offered"] = \
			state.battle_tower().gs_ball_flag == Gen2BattleTower.GS_BALL_AVAILABLE


static func _read_save(out: Dictionary, save: Gen2SaveData) -> void:
	if save == null:
		return
	if save.game_time != null:
		out[&"play_hours"] = save.game_time.hours
		out[&"play_minutes"] = save.game_time.minutes
	var party: Array = []
	party.append_array(save.party)
	## `ContestDropOffMons` moves the masked members off the party rather than
	## leaving them behind `wPartyCount`, so a contest must not read as a run
	## that released five Pokemon.
	party.append_array(save.contest_stashed_party)
	var highest: int = 0
	var shiny: int = 0
	var kept: int = 0
	for row: Variant in party:
		var mon: Gen2SaveMon = row as Gen2SaveMon
		if mon == null or mon.species <= 0:
			continue
		kept += 1
		highest = maxi(highest, mon.level)
		if Gen2Stats.is_shiny(mon.dvs):
			shiny += 1
	out[&"party_count"] = kept
	out[&"box_free_space"] = save.box_free_space()
	for raw: Variant in save.boxes:
		var box: Gen2SaveBox = raw as Gen2SaveBox
		if box == null:
			continue
		for slot: Variant in box.slots:
			var mon: Gen2SaveMon = slot as Gen2SaveMon
			if mon == null or mon.species <= 0:
				continue
			kept += 1
			highest = maxi(highest, mon.level)
			if Gen2Stats.is_shiny(mon.dvs):
				shiny += 1
	out[&"kept_count"] = kept
	out[&"highest_level"] = highest
	out[&"shiny_count"] = shiny
