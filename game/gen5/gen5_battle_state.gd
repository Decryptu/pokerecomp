class_name Gen5BattleState
extends Gen5BattleIds

## Who fights in a battle and where, and what weighs on its places, sides and field (`BattleMain`,
## `BattlePokemonCon`, `BattlePositionPokemon`, `BattleField`). [Gen5BattleHooks] gives it its rules.

enum { SELF, NEAR_FOES, NEAR_OTHERS, NEAR_SIDE, NEAR_ALLIES, NEAR_ALL, ALL_FOES, ALL_SIDE, EVERYONE } ## [method expand].

const PLACES: int = 6
const FRONT: Array[int] = [1, 2, 3, 1] ## Places each side fights from, by style.
const HELD: Array[int] = [1, 2, 3, 3] ## And that its party's first ones hold.
const ROTATION_IN: Array[int] = [0, 0, 1, 2] ## The slot that comes to the front when it turns, and where the front one goes.
const ROTATION_OUT: Array[int] = [0, 0, 2, 1]
const FOR_GOOD: int = 0xFF ## The turns of a weather that stays.
const KEPT_TURNS: int = 4 ## Of who fainted.


class Client: ## Someone who gives orders: the player 0, their partner 2, their foes 1 and 3.
	var id: int = 0
	var party: Array[Gen5Battler] = [] ## In its order for now.
	var cover: int = 1 ## How many of its Pokémon fight at once.
	var trainer: Dictionary = {}
	var human: bool = false
	var items: Array[int] = [] ## Four, 0 for none, which its trainer may use.
	var dice := Gen5Random.new() ## Its own, which begins as the battle's does.


class Effect: ## Of a side or of the field.
	var layers: int = 1
	var value: int = 0
	var turns: int = 0
	var mons: Array[int] = [] ## It lasts as long as one of them stays.
	var hook: Gen5BattleHook


class MonSet: ## The targets of a move, and what each has taken of it (`BattleMonSet`).
	var mons: Array[Gen5Battler] = []
	var most: int = 0
	var aimed: int = 0
	var lost: Dictionary = {} ## A number to the points it or its substitute took.
	var hurt: Dictionary = {} ## The same, its substitute's aside.

	func add(mon: Gen5Battler) -> void:
		if mon not in mons:
			mons.append(mon)
			most = maxi(most, mons.size())

	func add_damage(mon: Gen5Battler, points: int, on_substitute: bool) -> void:
		add(mon)
		lost[mon.id] = int(lost.get(mon.id, 0)) + points
		if not on_substitute:
			hurt[mon.id] = int(hurt.get(mon.id, 0)) + points

	func clear() -> void:
		mons = []
		most = 0
		aimed = 0
		lost = {}
		hurt = {}

	func is_spent() -> bool: ## It had targets, and none is left.
		return mons.is_empty() and (most != 0 or aimed != 0)

	func drop_fainted() -> void:
		mons = mons.filter(func(mon: Gen5Battler) -> bool: return not mon.is_fainted())


var data: GameData
var setup: Dictionary = {}
var random := Gen5Random.new()
var script_random := Gen5Random.new() ## What the AI's scripts draw from: the console's own there, not the battle's.
var lists: Gen5BattleLists
var style: int = SINGLE
var type: int = WILD
var clients: Array[Client] = [null, null, null, null]
var mons: Array[Gen5Battler] = []
var place_clients: Array[int] = []
var places: Array[int] = [] ## Who stands on each, [constant NOBODY] once fainted.
var last_places: Array[int] = []
var turn: int = 0
var terrain: int = 0 ## Of the place it is fought in, as `battle_bg_data` numbers them.
var weather: int = NO_WEATHER
var weather_turns: int = 0
var field: Array[Effect] = []
var sides: Array = [[], []]
var fainted: Array = [] ## Those of this turn and of the ones before.
var moves_used: Array[Dictionary] = [] ## `{move, turn, mon, worked}`, the oldest first.
var results: Dictionary = { ## What the battle leaves behind, beside the Pokémon's own records.
	"outcome": "", "money": 0, "money_lost": 0, "leveled": [], "caught": {}, "caught_slot": -1, "items_used": [], "seen": [], "met": [], "appeared": [], "evolutions": [], "turns": 0,
}

var bonus_money: int = 0 ## Scattered by Pay Day.
var money_doubled: bool = false

var _moves: Dictionary = {}
var _items: Dictionary = {}


func _init(source: GameData, given: Dictionary) -> void:
	data = source
	setup = given
	lists = Gen5BattleLists.new(source.gen4_files())
	random = given.get("random", random)
	script_random.value = ~random.value
	style = int(given.get("style", SINGLE))
	type = int(given.get("type", WILD))
	terrain = int(given.get("terrain", 0))
	mons.resize(CLIENTS * PARTY_SIZE)
	field.resize(FIELD_EFFECTS)
	for side: Array in sides:
		side.resize(SIDE_EFFECTS)
	for turns_ago: int in KEPT_TURNS:
		fainted.append([])
	_seat()
	_count_sleep()
	places.resize(PLACES)
	places.fill(NOBODY)
	last_places.resize(mons.size())
	last_places.fill(NOWHERE)
	for place: int in place_clients.size():
		var mon: Gen5Battler = holder(place)
		if mon != null and not mon.is_fainted():
			places[place] = mon.id
			last_places[mon.id] = place


func _seat() -> void: ## Gives every client its party and its places.
	var partner: Dictionary = given_client("partner", "")
	var parties: Array = [setup["player"], setup["enemy"], partner.get("party", []), setup.get("enemy_b", [])]
	for place: int in HELD[style] * 2:
		var client: int = place & 1
		if place >= 2 and not (parties[client + 2] as Array).is_empty():
			client += 2
		place_clients.append(client)
	for id: int in CLIENTS:
		if id in place_clients:
			clients[id] = _client(id, parties[id])


## The console makes every party twice, for the clients then for the rules, and draws each time; then
## its dice start over.
func _count_sleep() -> void:
	var before: int = random.value
	var seated: Array = clients.filter(func(client: Client) -> bool: return client != null)
	var together: Array = [seated] if seated.size() == 2 else seated.map(func(client: Client) -> Array: return [client])
	for party: Array in together:
		for _copy: int in 2:
			for client: Client in party:
				for mon: Gen5Battler in client.party:
					if mon.has(Gen5BattleIds.SLEEP):
						mon.conditions[Gen5BattleIds.SLEEP] = Gen5Condition.turns(2 + random.below(3))
	random.value = before


func has_launcher() -> bool: ## The Wonder Launcher instead of the bag.
	return bool(setup.get("launcher", false))


func given_client(key: String, name: String) -> Dictionary:
	var out: Dictionary = setup.get(key, {})
	return out if name.is_empty() else out.get(name, {})


func _client(id: int, party: Array) -> Client:
	var out := Client.new()
	out.id = id
	out.dice.value = random.value
	out.human = id == 0 and not setup.get("demo", false)
	out.cover = 1 if style == ROTATION else mini(place_clients.count(id), party.size())
	out.trainer = [{}, setup.get("trainer_a", {}), given_client("partner", "trainer"), setup.get("trainer_b", {})][id]
	out.items.assign(out.trainer.get("items", []))
	for slot: int in mini(party.size(), PARTY_SIZE):
		var mon: Gen5Battler = Gen5Battler.made(data, id * PARTY_SIZE + slot, party[slot])
		mon.room = has_field.bind(WONDER_ROOM)
		mons[mon.id] = mon
		out.party.append(mon)
	var able: Array[Gen5Battler] = out.party.filter(func(mon: Gen5Battler) -> bool: return mon.can_battle())
	out.party = able + out.party.filter(func(mon: Gen5Battler) -> bool: return not mon.can_battle())
	return out


func move(number: int) -> Gen5MoveSpec:
	if not _moves.has(number):
		_moves[number] = Gen5MoveSpec.of(data.move(number) if number != 0 else {})
	return _moves[number]


func has_move_flag(number: int, flag: int) -> bool:
	return move(number).has(flag)


func item(number: int) -> Dictionary:
	if not _items.has(number):
		_items[number] = data.item(number) if number != 0 else {}
	return _items[number]


static func is_berry(number: int) -> bool:
	return number >= Item.CHERI_BERRY and number <= Item.ROWAP_BERRY


func client_of(mon: int) -> Client:
	return clients[mon / PARTY_SIZE]


func side_of(mon: int) -> int:
	return mon / PARTY_SIZE & 1


func are_allies(mon: int, other: int) -> bool:
	return side_of(mon) == side_of(other)


func active_places() -> int:
	return FRONT[style] * 2


func holder(place: int) -> Gen5Battler: ## Whoever its client's party has for it, fainted or not.
	if place >= place_clients.size():
		return null
	var client: Client = clients[place_clients[place]]
	var slot: int = place_clients.slice(0, place).count(client.id)
	return client.party[slot] if slot < client.party.size() else null


func holder_id(place: int) -> int:
	var mon: Gen5Battler = holder(place)
	return mon.id if mon != null else NOBODY


func place_held(mon: int) -> int: ## By its slot in the party.
	var client: Client = client_of(mon)
	return client_place(client.id, client.party.find(mons[mon]))


func client_place(client: int, slot: int) -> int:
	for place: int in place_clients.size():
		if place_clients[place] == client:
			if slot == 0:
				return place
			slot -= 1
	return NOWHERE


func slot_at(place: int) -> int: ## In its client's party.
	return place_clients.slice(0, place).count(place_clients[place])


func place_of(mon: int) -> int: ## Where it stands.
	var place: int = places.find(mon) if mon != NOBODY else -1
	return place if place >= 0 else NOWHERE


func is_out(mon: int) -> bool:
	return place_of(mon) != NOWHERE


func is_active(mon: int) -> bool:
	return place_of(mon) < active_places()


func put_at(place: int, mon: int) -> void:
	places[place] = mon
	last_places[mon] = place
	for other: int in places:
		if other != NOBODY and not are_allies(other, mon):
			mons[other].face(mon)
			mons[mon].face(other)


func take_away(mon: int) -> void:
	if is_out(mon):
		places[place_of(mon)] = NOBODY


func empty_places(client: int) -> Array[int]:
	var out: Array[int] = []
	for place: int in place_clients.size():
		if place_clients[place] == client and places[place] == NOBODY:
			out.append(place)
	return out


func facing(place: int) -> int: ## The place right across.
	return (FRONT[style] - 1 - (place >> 1)) * 2 + 1 - (place & 1) if style in [DOUBLES, TRIPLE] else 1 - (place & 1)


func is_centre(place: int) -> bool:
	return place >> 1 == 1


## The places seen from [param place]: one of [constant NEAR_FOES] and the others.
func expand(kind: int, place: int) -> Array[int]:
	if kind == SELF or place == NOWHERE:
		return [place] if place != NOWHERE else []
	var foe: int = 1 - (place & 1)
	var own: int = place & 1
	match style:
		DOUBLES:
			return _expand_double(kind, place, foe)
		TRIPLE:
			return _expand_triple(kind, place, foe, own)
	match kind:
		NEAR_FOES, NEAR_OTHERS, ALL_FOES:
			return [foe]
		NEAR_SIDE:
			return [place]
		NEAR_ALL, EVERYONE:
			return [0, 1]
	return []


func _expand_double(kind: int, place: int, foe: int) -> Array[int]:
	var ally: int = place + 2 & 3
	match kind:
		NEAR_FOES, ALL_FOES:
			return [foe, foe + 2]
		NEAR_OTHERS:
			return [foe, foe + 2, ally]
		NEAR_SIDE:
			return [mini(place, ally), maxi(place, ally)]
		ALL_SIDE:
			return [place, ally]
		NEAR_ALL, EVERYONE:
			return [0, 1, 2, 3]
	return [ally]


func _expand_triple(kind: int, place: int, foe: int, own: int) -> Array[int]:
	var foes: Array[int] = [foe, foe + 2, foe + 4]
	var near: Array[int] = foes
	var allies: Array[int] = [own, own + 4]
	if not is_centre(place):
		near = [foe + 2, facing(place)]
		allies = [own + 2]
	match kind:
		NEAR_FOES:
			return near
		ALL_FOES:
			return foes
		ALL_SIDE:
			return [own, own + 2, own + 4]
		EVERYONE:
			return foes + ([own, own + 2, own + 4] as Array[int])
		NEAR_OTHERS:
			return near + allies
		NEAR_SIDE:
			return ([place] as Array[int]) + allies
		NEAR_ALL:
			return near + allies + ([place] as Array[int])
	return allies


func standing(kind: int, place: int) -> Array[int]: ## Who is there, of [method expand].
	var out: Array[int] = []
	for at: int in expand(kind, place):
		var mon: Gen5Battler = holder(at)
		if mon != null and not mon.is_fainted():
			out.append(mon.id)
	return out


func fighters(with_sides: bool = false) -> Array[Gen5Battler]: ## Everyone fighting, by client; [param with_sides] adds those a rotation keeps aside.
	var out: Array[Gen5Battler] = []
	for client: Client in clients:
		if client == null:
			continue
		for mon: Gen5Battler in client.party.slice(0, 3 if with_sides and style == ROTATION else client.cover):
			if not mon.is_fainted():
				out.append(mon)
	return out


func able_count(client: int, from: int = 0) -> int:
	var out: int = 0
	for mon: Gen5Battler in clients[client].party.slice(from):
		out += int(mon.can_battle())
	return out


func bench_start(client: int) -> int: ## The first slot of those who wait.
	return clients[client].cover + (2 if style == ROTATION else 0)


func has_reserve(mon: int) -> bool:
	return able_count(mon / PARTY_SIZE, 3 if style == ROTATION else client_of(mon).cover) != 0


func ally_client(client: int) -> int: ## -1 for none.
	return client ^ 2 if clients[client ^ 2] != null else -1


func is_over() -> bool: ## `ServerControl_CheckMatchup`: a side has nobody left.
	var able: Array[int] = [0, 0]
	for client: Client in clients:
		if client != null:
			able[client.id & 1] += able_count(client.id)
	return able[0] == 0 or able[1] == 0


func is_wild_foe(mon: int) -> bool:
	return type == WILD and mon / PARTY_SIZE == 1


static func can_attract(mon: Gen5Battler, target: Gen5Battler) -> bool:
	return mon.gender != Gen5Battler.GENDERLESS and target.gender != Gen5Battler.GENDERLESS and mon.gender != target.gender


func must_keep(mon: Gen5Battler, number: int) -> bool: ## An item its form comes from.
	match mon.species:
		Gen5Mon.GIRATINA:
			return number == Item.GRISEOUS_ORB
		Gen5Mon.ARCEUS:
			return lists.has(&"plates", number)
		Gen5Mon.GENESECT:
			return lists.has(&"drives", number)
	return false


func cannot_trade(mon: int, other: int) -> bool: ## Whether [param mon] may not take what [param other] holds.
	return is_wild_foe(mon) or must_keep(mons[other], mons[other].item) or must_keep(mons[mon], mons[other].item)


func has_field(effect: int) -> bool:
	return field[effect] != null


func has_side(side: int, effect: int) -> bool:
	return sides[side][effect] != null


func side_layers(side: int, effect: int) -> int:
	return (sides[side][effect] as Effect).layers if has_side(side, effect) else 0


func is_imprisoned(mon: Gen5Battler, number: int) -> bool:
	if has_field(IMPRISON):
		for other: int in field[IMPRISON].mons:
			if not are_allies(mon.id, other) and mons[other].knows(number):
				return true
	return false


func record_move(mon: int, number: int) -> void:
	moves_used.append({"move": number, "turn": turn, "mon": mon, "worked": false})
	if moves_used.size() > 120:
		moves_used.pop_front()


func uses_of(number: int, on_turn: int) -> int:
	return moves_used.filter(func(used: Dictionary) -> bool: return used["move"] == number and used["turn"] == on_turn).size()


func last_that_worked() -> int: ## The last move of this turn that did something.
	for index: int in range(moves_used.size() - 1, -1, -1):
		if moves_used[index]["turn"] == turn and moves_used[index]["worked"]:
			return moves_used[index]["move"]
	return 0


func can_use_item(mon: Gen5Battler) -> bool: ## What it holds, whatever that is.
	return mon.active_ability() != Gen5Names.Ability.KLUTZ and not mon.has(EMBARGO) and not has_field(MAGIC_ROOM)


func roll(limit: int) -> int:
	return random.below(limit)


func roll_percent(chance: int) -> bool:
	return random.below(100) < chance


static func fixed_round(value: int, ratio: int) -> int: ## `FixedRound`: half a point goes down.
	var out: int = value * ratio
	return (out >> 12) + int(out & 0xFFF > 0x800)
