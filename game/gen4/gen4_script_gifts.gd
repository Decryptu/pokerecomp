class_name Gen4ScriptGifts
extends Gen4ScriptCommands
## The delivery man of the marts, who hands over what [Gen4Gifts] has waiting (`scrcmd_mystery_gift.c`).

enum Act { LOAD, IS_ANY, KIND, FITS, GIVE, SAY_RECEIVED, SAY_REFUSED }
const Kind = Gen4Gifts.Kind
enum Look { SEAL = 1, ACCESSORY, BACKDROP }
const KEYS: Dictionary[int, Array] = { ## The thing in the bag, and which of [constant Gen4ScriptPlaces.EVENTS] it opens.
	Kind.MEMBER_CARD: [454, 0], Kind.OAKS_LETTER: [452, 1], Kind.AZURE_FLUTE: [455, 2], Kind.SECRET_KEY: [467, 3],
}
const ENIGMA_STONE: int = 536
const VAR_ARCEUS: Dictionary[StringName, int] = {&"diamond": 0x4056, &"platinum": 0x4056, &"heartgold": 0x404C}
const VAR_SHAYMIN: int = 0x4057
const ARCEUS: int = 493
const MANAPHY: int = 490
const GIFT_PLACES: int = 3000
const RIBBONS_AT: int = 4 + Gen4MonCodec.PARTY_SIZE
const RIBBONS: Array[Array] = [ ## Whose words a gift brings: the word they are in, their bit, and their place among the player's.
	["sinnoh", 21, 7], ["sinnoh", 22, 8], ["sinnoh", 23, 9], ["sinnoh", 24, 10], ["sinnoh", 25, 11], ["sinnoh", 26, 12], ["sinnoh", 27, 13],
	["hoenn", 25, 0], ["hoenn", 26, 1], ["hoenn", 27, 2],
]
const RECEIVED: Array[int] = [0, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 19, 17, 7] ## The line of each kind,
const REFUSED: Array[int] = [0, 4, 4, 5, 6, 6, 6, 4, 5, 5, 5, 20, 5, 4, 26, 25] ## and of what there is no room for.
const DIAMOND_APP: int = 18 ## It has no line for the Secret Key, which came with Platinum: the two about the Pokétch are one before.
const ONLY_SINNOH: int = 31

var _gifts: Gen4Gifts


func cmd_mystery_gift_give(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] == Act.LOAD or _gifts == null:
		_gifts = Gen4Gifts.new(field.data, state.extra)
	var slot: int = _gifts.first()
	var kind: Kind = _gifts.kind(slot)
	match values[0]:
		Act.IS_ANY:
			set_result(values[1], kind != Kind.NONE)
		Act.KIND:
			set_result(values[1], kind)
		Act.FITS:
			set_result(values[1], _fits(kind, _gifts.data(slot)))
		Act.GIVE:
			_give(kind, slot)
			_gifts.free_slot(slot)
			_gifts.keep(state.extra)
		Act.SAY_RECEIVED, Act.SAY_REFUSED:
			set_result(values[1], context.bank)
			set_result(values[2], _line(kind, slot, values[0] == Act.SAY_RECEIVED))
	return false


func _fits(kind: Kind, told: PackedByteArray) -> bool:
	if kind not in Gen4Gifts.HERE[field.family]:
		return false
	match kind:
		Kind.POKEMON, Kind.EGG, Kind.MANAPHY, Kind.MOVIE:
			return state.party.size() < Gen4State.MOST_PARTY
		Kind.ITEM:
			return Gen4Bag.can_add(field.data, state, told.decode_u16(0))
		Kind.GOOD:
			return Gen4Underground.new(state).has_room("goods")
		Kind.COSMETIC:
			return told.decode_u32(0) != Look.SEAL or Gen4Seals.fits(state, told.decode_u32(4), 1)
		Kind.POKETCH_APP:
			return state.extra.get("poketch", {}).get("on", false)
	return not KEYS.has(kind) or Gen4Bag.can_add(field.data, state, KEYS[kind][0])


func _give(kind: Kind, slot: int) -> void:
	var told: PackedByteArray = _gifts.data(slot)
	if KEYS.has(kind):
		Gen4Bag.add(field.data, state, KEYS[kind][0])
		_open(KEYS[kind][1], Gen4ScriptPlaces.EVENTS)
		if kind == Kind.OAKS_LETTER and state.variable(VAR_SHAYMIN) == 0:
			state.set_variable(VAR_SHAYMIN, 1)
	match kind:
		Kind.POKEMON, Kind.EGG, Kind.MOVIE:
			_join(_gifts.pokemon(slot), told.decode_u32(0) != 0)
			_tell_ribbons((state.party.back() as Dictionary)["ribbons"], told)
		Kind.MANAPHY:
			field.daycare.give_egg(MANAPHY, GIFT_PLACES + 1)
			(state.party.back() as Dictionary)["fateful"] = true
		Kind.ITEM:
			Gen4Bag.add(field.data, state, told.decode_u16(0))
			if field.is_heartgold() and told.decode_u16(0) == ENIGMA_STONE:
				_open(0, Gen4ScriptPlaces.JOHTO_EVENTS)
		Kind.GOOD:
			Gen4Underground.new(state).list("goods").append(told.decode_u32(0))
		Kind.COSMETIC:
			_dress(told.decode_u32(0), told.decode_u32(4))
		Kind.POKETCH_APP:
			(host.helper(Gen4ScriptScreens) as Gen4ScriptScreens).cmd_register_poketch_app(null, PackedInt32Array([told.decode_u32(0)]))


func _open(event: int, marks: Array[int]) -> void:
	state.set_variable(Gen4ScriptPlaces.VAR_EVENTS + event, marks[event])


func _dress(look: int, which: int) -> void:
	var goods := host.helper(Gen4ScriptGoods) as Gen4ScriptGoods
	match look:
		Look.SEAL:
			Gen4Seals.give(state, which)
		Look.ACCESSORY:
			goods.cmd_add_accessory(null, PackedInt32Array([which, 1]))
		Look.BACKDROP:
			goods.cmd_add_contest_backdrop(null, PackedInt32Array([which]))


func _join(mon: Dictionary, has_owner: bool) -> void: ## `GivePokemon`
	if int(mon["personality"]) in [0, 1]:
		var plain: bool = int(mon["personality"]) == 1
		mon["personality"] = _word()
		while plain and Gen4Mon.is_shiny(mon):
			mon["personality"] = _word()
	if (mon["ivs"] as Array).all(func(iv: Variant) -> bool: return int(iv) == 0):
		var rolls: Array[int] = [state.random.next(), state.random.next()]
		mon["ivs"] = range(6).map(func(stat: int) -> int: return rolls[stat / 3] >> stat % 3 * 5 & 31)
	if not has_owner:
		mon.merge({"ot_name": state.player_name, "ot_id": state.trainer_id, "ot_gender": state.gender}, true)
	var is_mine: bool = int(mon["ot_id"]) == state.trainer_id and String(mon["ot_name"]) == state.player_name
	var place: int = GIFT_PLACES + int(mon.get("egg_location", 0))
	var ends: Array = ["egg", "met"] if mon["egg"] and is_mine else ["met", "egg"]
	mon.merge({ends[0] + "_location": place, ends[0] + "_date": field.clock.date(), ends[1] + "_location": 0, ends[1] + "_date": [0, 0, 0], "fateful": true}, true)
	Gen4Mon.calculate_stats(field.data, mon)
	if not mon["egg"]:
		mon["met_level"] = int(mon["level"])
	if int(mon["species"]) == ARCEUS and state.variable(VAR_ARCEUS[field.family]) == 0:
		state.set_variable(VAR_ARCEUS[field.family], 1)
	state.party.append(mon)
	if not mon["egg"]:
		field.own(mon)


func _tell_ribbons(ribbons: Dictionary, told: PackedByteArray) -> void:
	var known: Array = state.extra.get_or_add("special_ribbons", [])
	for index: int in RIBBONS.size():
		var row: Array = RIBBONS[index]
		if int(ribbons.get(row[0], 0)) >> int(row[1]) & 1 != 0:
			while known.size() <= int(row[2]):
				known.append(0)
			known[row[2]] = told[RIBBONS_AT + index]


func _word() -> int:
	return state.random.next() | state.random.next() << 16


func _line(kind: Kind, slot: int, is_received: bool) -> int: ## Its number, with the names it has room for.
	var names := host.helper(Gen4ScriptNames) as Gen4ScriptNames
	var told: PackedByteArray = _gifts.data(slot)
	names.write(0, state.player_name)
	if kind not in Gen4Gifts.HERE[field.family]:
		return ONLY_SINNOH if kind < Kind.ROUTE else REFUSED[kind]
	var item: int = KEYS[kind][0] if KEYS.has(kind) else told.decode_u16(0)
	if not is_received:
		if REFUSED[kind] == REFUSED[Kind.ITEM]:
			names.write(0, names.of(&"item_names", item))
		return REFUSED[kind] - int(kind == Kind.POKETCH_APP and field.family == &"diamond")
	match kind:
		Kind.POKEMON, Kind.MOVIE:
			names.write(1, names.of(&"species_names_with_articles", int(_gifts.pokemon(slot)["species"])))
		Kind.EGG:
			names.write(1, names.species_name(int(_gifts.pokemon(slot)["species"])))
		Kind.GOOD:
			names.write(1, names.of(&"goods", told.decode_u32(0)))
		Kind.COSMETIC:
			var row := PackedInt32Array([1, told.decode_u32(4)])
			match told.decode_u32(0):
				Look.SEAL:
					names.cmd_buffer_ball_seal_name(null, row)
				Look.ACCESSORY:
					names.cmd_buffer_accessory_name(null, row)
				Look.BACKDROP:
					names.cmd_buffer_contest_backdrop_name(null, row)
		Kind.POKETCH_APP:
			names.write(1, names.of(&"poketch", told.decode_u32(0)))
		Kind.ITEM, Kind.MEMBER_CARD, Kind.OAKS_LETTER, Kind.AZURE_FLUTE, Kind.SECRET_KEY:
			names.write(1, names.of(&"item_names", item))
	return DIAMOND_APP if kind == Kind.POKETCH_APP and field.family == &"diamond" else RECEIVED[kind]
