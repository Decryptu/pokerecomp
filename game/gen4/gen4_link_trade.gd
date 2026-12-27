class_name Gen4LinkTrade
extends RefCounted ## Two consoles give each other a Pokémon (`TradeRoom_ExecuteTrade`, HeartGold's `ov65_0221F5A0`). Both games are saved before anything is shown, so that nobody is lost or doubled, and the other player lets theirs evolve.

const FRIENDSHIP: int = 70
const EGG_PLACE: int = 2002 ## `SpecialMetLoc_GetId(1, 2)`
const HALL_OF_ORIGIN: int = 86
const RECORD: Dictionary[StringName, int] = {&"diamond": 0x13, &"platinum": 0x13, &"heartgold": 0x14} ## `RECORD_LOCAL_LINK_TRADES`
const SCORE: int = 16 ## `SCORE_EVENT_LINK_TRADE`
const UNKNOWN: String = "???"
const LATER_FORMS: Array[int] = [Gen4Mon.ROTOM, Gen4Mon.GIRATINA, Gen4Mon.SHAYMIN]


static func arrive(data: GameData, state: Gen4State) -> void: ## What the door does to a party, and the room to Shaymin.
	Gen4ScriptParty.give_back_orbs(data, state, state.party)


static func stuck(party: Array, slot: int) -> bool: ## `TradeRoom_HasUsablePartyAfterTrade`: nobody else is left but eggs.
	return range(party.size()).all(func(other: int) -> bool: return other == slot or bool(party[other]["egg"]))


static func stays(mon: Dictionary, to: GameData) -> bool: ## It is, or holds, what the other game knows nothing of.
	var form: int = int(mon.get("form", 0))
	if form != 0 and (int(mon["species"]) == Gen4PokedexRecords.PICHU or int(mon["species"]) in LATER_FORMS and Gen4Layout.family(to.id) == &"diamond"):
		return true
	if to.species(int(mon["species"])).has("unknown"):
		return true
	var item: int = int(mon.get("item", 0))
	var names: PackedStringArray = to.gen4_names(&"item_names")
	return item != 0 and (item == Gen4Mon.GRISEOUS_ORB or item >= names.size() or names[item] == UNKNOWN)


static func move(data: GameData, state: Gen4State, peer: Gen4Peer, store: Callable, slot: int, other: int) -> bool: ## False when a save could not be written: then nothing happened.
	return peer.settle(state, store, func() -> void:
		var given: Dictionary = state.party[slot]
		state.party[slot] = received(data, state, peer.state.party[other], peer.state)
		peer.state.party[other] = received(peer.data, peer.state, given, state)
		evolve_unseen(peer.data, peer.state, peer.state.party[other]))


static func handed(data: GameData, mon: Dictionary) -> Dictionary: ## [param mon] as it is once it has changed hands.
	var out: Dictionary = mon.duplicate(true)
	var family: StringName = Gen4Layout.family(data.id)
	out.merge({"capsule": 0, "seals": []}, true)
	out.erase("aprijuice")
	if family != &"heartgold" and int(out["ball"]) > Gen4Mon.LAST_BALL_ITEM:
		Gen4Mon.put_in_ball(out, int(out["ball"]), true)
	if bool(out["egg"]):
		out.merge({"met_location": EGG_PLACE, "met_date": Gen4Journal.today().slice(0, 3)}, true)
	else:
		out["friendship"] = FRIENDSHIP
		if family == &"heartgold":
			out["mood"] = 0
	return out


static func received(data: GameData, state: Gen4State, mon: Dictionary, from: Gen4State) -> Dictionary: ## The same in [param state], which remembers it.
	var out: Dictionary = handed(data, mon)
	var family: StringName = Gen4Layout.family(data.id)
	if int(out["species"]) == Gen4Mon.ARCEUS and family != &"diamond" and (bool(out["fateful"]) or int(out["met_location"]) == HALL_OF_ORIGIN):
		state.set_variable(Gen4ScriptGifts.VAR_ARCEUS[family], maxi(state.variable(Gen4ScriptGifts.VAR_ARCEUS[family]), 1))
	Gen4PokedexRecords.own(data, state, out)
	Gen4Journal.join(state, Gen4Journal.Meeting.TRADED, [from.player_name, String(out["nickname"])], from.gender << 2 | Gen4Mon.gender_of(data, int(out["species"]), int(out["personality"])))
	Gen4FieldRecords.add(state, RECORD[family])
	Gen4FieldRecords.score(state, family, SCORE)
	return out


static func evolve_unseen(data: GameData, state: Gen4State, mon: Dictionary) -> void: ## As if watched and never stopped; a new move needs a free place.
	var into: int = Gen4Mon.trade_evolution(data, mon)
	if into == 0:
		return
	Gen4Mon.spend_evolution_item(data, mon, into)
	Gen4Mon.evolve(data, mon, into)
	Gen4EvolutionPage.register(data, state, mon)
	for learned: Variant in Gen4Mon.moves_at_level(data, into, int(mon["level"]), int(mon.get("form", 0))):
		if not (mon["moves"] as Array).any(func(known: Variant) -> bool: return int(known) == int(learned)):
			Gen4Mon.add_move(data, mon, int(learned))
