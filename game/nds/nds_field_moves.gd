class_name NdsFieldMoves
extends RefCounted
## Field moves that something in the bag stands for: an item that names one as its `field_move`, or its HM while a mod allows that.


func _around() -> NdsField:
	return null


func _offered() -> Array: ## The moves an item may stand for.
	return []


func _machine_move(_item: int) -> int: ## Of an HM, 0 for whatever else.
	return 0


func _fits(_move: int) -> bool: ## Here and now.
	return false


func item_for(move: int) -> int: ## The bag's, or 0.
	if move not in _offered():
		return 0
	var field: NdsField = _around()
	var by_machine: bool = Gen2ModHost.allows_item_field_move(move)
	for pocket: Array in field.state.bag:
		for row: Array in pocket:
			var item: int = int(row[0])
			if by_machine and _machine_move(item) == move or int(field.data.item(item).get("field_move", 0)) == move:
				return item
	return 0


func doer(move: int) -> int: ## Who uses it: [method NdsField.knower_of], or whoever leads the party where an item stands for the move.
	var slot: int = _around().knower_of(move)
	return slot if slot >= 0 or item_for(move) == 0 else _around().state.party.find_custom(func(mon: Dictionary) -> bool: return not mon.egg)


func offers() -> Array: ## What only an item can do here and now, as `{move, item, label, value}`.
	var out: Array = []
	var data: GameData = _around().data
	for move: int in _offered():
		var item: int = item_for(move) if _around().knower_of(move) < 0 and _fits(move) else 0
		if item != 0:
			out.append({"move": move, "item": item, "label": String(data.move(move)["name"]), "value": data.item_name(item)})
	return out
