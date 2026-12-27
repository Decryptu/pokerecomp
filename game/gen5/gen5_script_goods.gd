class_name Gen5ScriptGoods
extends Gen5ScriptCommands
## The commands about things, money and shops.

const MACHINES: int = 2


func get_item_add(values: PackedInt32Array) -> bool:
	return Gen4Bag.add(field.data, state, values[0], values[1])


func get_item_sub(values: PackedInt32Array) -> bool:
	return Gen4Bag.remove(field.data, state, values[0], values[1])


func get_item_check_space(values: PackedInt32Array) -> bool:
	return Gen4Bag.can_add(field.data, state, values[0], values[1])


func get_item_check_amount(values: PackedInt32Array) -> bool:
	return Gen4Bag.count(field.data, state, values[0]) >= values[1]


func get_item_get_count(values: PackedInt32Array) -> int:
	return Gen4Bag.count(field.data, state, values[0])


func get_item_is_machine(values: PackedInt32Array) -> bool:
	return Gen5Machines.place(values[0]) >= 0


func get_item_get_pocket(values: PackedInt32Array) -> int:
	return Gen4Bag.pocket_of(field.data, values[0])


func get_item_get_class(values: PackedInt32Array) -> int:
	return int(field.data.item(values[0]).get("kind", 0))


func get_item_get_tm_count(_values: PackedInt32Array) -> int:
	return Gen4Bag.contents(state, MACHINES).filter(func(row: Array) -> bool: return not Gen5Machines.hidden(int(row[0]))).size()


func do_money_add(values: PackedInt32Array) -> void:
	state.money = clampi(state.money + values[0], 0, Gen5State.MOST_MONEY)


func do_money_sub(values: PackedInt32Array) -> void:
	state.money = clampi(state.money - values[0], 0, Gen5State.MOST_MONEY)


func get_money_check(values: PackedInt32Array) -> bool:
	return state.money >= values[1]
