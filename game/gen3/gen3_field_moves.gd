class_name Gen3FieldMoves
extends RefCounted # Who or what can do an HM's field move: the party first, then an item a mod lets stand for one.

const HMS: Array[int] = [15, 19, 57, 70, 148, 249, 127, 291] # HM01 to HM08.
const HM01: int = 339


static func knower(events: Gen3EventData, move: int) -> int: # The first hatched party place that knows [param move], or -1.
	return _first(events, func(mon: Dictionary) -> bool: return move in mon["moves"])


static func _first(events: Gen3EventData, fits: Callable) -> int:
	for slot: int in events.party.size():
		if not bool(events.party[slot]["egg"]) and fits.call(events.party[slot]):
			return slot
	return -1


static func doer(data: GameData, events: Gen3EventData, move: int) -> int: # [method knower], or whoever leads the party where an item stands for the move.
	var slot: int = knower(events, move)
	return slot if slot >= 0 or item_for(data, events, move) == 0 else _first(events, func(_mon: Dictionary) -> bool: return true)


static func item_for(data: GameData, events: Gen3EventData, move: int) -> int: # The bag's item that names [param move] as its `field_move`, or its HM while a mod allows that; or 0.
	if move not in HMS or events.bag == null:
		return 0
	var held: Dictionary = events.bag.counts()
	var machine: int = HM01 + HMS.find(move)
	if held.has(machine) and Gen2ModHost.allows_item_field_move(move):
		return machine
	for item: int in held:
		if int(data.item(item).get("field_move", 0)) == move:
			return item
	return 0


static func has_badge(events: Gen3EventData, move: int) -> bool:
	var engine: StringName = Gen3FieldInput.ENGINES[events.game]
	var row: int = (Gen3PartyScreen.FIELD_MOVES[engine] as Array).find(move)
	return row >= 0 and (row >= int(Gen3PartyScreen.BADGE_MOVES[engine]) or events.flag_get(int(Gen3PartyScreen.BADGE_FLAGS[engine]) + row))


static func offers(data: GameData, events: Gen3EventData) -> Array: # What only an item can do now, as `{move, item}`.
	var out: Array = []
	for move: int in HMS:
		var item: int = item_for(data, events, move) if knower(events, move) < 0 and has_badge(events, move) else 0
		if item != 0:
			out.append({"move": move, "item": item})
	return out
