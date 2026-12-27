class_name Gen5BattleThink
extends Gen5BattleChoice

## What those the player does not lead order (`client.c`, `ai_trainer_ai.c`).


func think(client: Client) -> Array[Action]:
	var out: Array[Action] = []
	for slot: int in client.cover:
		out.append_array(_think_for(client.party[slot]))
	return out


func _think_for(mon: Gen5Battler) -> Array[Action]:
	var forced: Action = forced_act(mon)
	if forced != null:
		return [forced]
	var slots: Array[int] = selectable_slots(mon)
	if slots.is_empty():
		return [struggle(mon)]
	var number: int = mon.slots[slots[client_random.below(slots.size())]].id
	return [fight(mon, number, usual_place(mon, number, client_random))]


func think_replacements(client: Client) -> Array[Action]:
	var out: Array[Action] = []
	var places_left: Array[int] = asked_places.filter(func(place: int) -> bool: return place_clients[place] == client.id)
	var next: int = bench_start(client.id)
	for place: int in places_left:
		while next < client.party.size() and not client.party[next].can_battle():
			next += 1
		if next < client.party.size():
			out.append(change_for(client.party[slot_at(place)], client.id, slot_at(place), next))
			next += 1
	if out.is_empty() and style == ROTATION and client.party[0].is_fainted():
		_turn_to_the_living(client, out)
	return out
