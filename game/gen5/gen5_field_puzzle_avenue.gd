class_name Gen5FieldPuzzleAvenue
extends Gen5FieldPuzzle
## Join Avenue and its office (`resort_field.c`) as [Gen5Avenue] has them: the shops, their keepers and the people in the street.

enum Hide { CUSTOMERS, EVERY_CUSTOMER, NOBODY, SHOPS_TOO, WHOLE_VIEW }

const Who = Gen5Avenue.Who
const Table = Gen5Avenue.Table
const Way = Gen4Object.Way
const STREET: int = 490
const IDS: Dictionary[Who, int] = {Who.KEEPER: 80, Who.CUSTOMER: 88, Who.ASSISTANT: 100} ## Those of the first of each.
const LAST_ID: int = 104
const FIRST_LOCAL: int = 148
const LOCAL_SCRIPTS: Array[int] = [10694, 10695]
const SHOP_SIZE := Vector2i(6, 7)
const LANES: Array[int] = [12, 13, 14, 16, 17, 18] ## Squares from the west; by turns to the north and to the south.
const FIRST_LANE: int = 4
const FIRST_TURN: int = 2
const APART: int = 8
const MOST_WAIT: int = 239
const MIDDLE: int = 15
const SIDES: Array[int] = [11, 19] ## Where one stands before a shop.

var avenue: Gen5Avenue
var visits: Gen5AvenueVisits
var talk: Gen5AvenueTalk
var words: Gen5AvenueWords ## Null in the office.
var _walkers: Array[Gen5AvenueWalker] = []
var _waits: Array[int] = []
var _turns: Array[int] = []


func enter() -> void:
	avenue = Gen5Avenue.new(field)
	visits = Gen5AvenueVisits.new(avenue)
	talk = Gen5AvenueTalk.new(avenue, visits)
	for lane: int in LANES.size():
		_waits.append(1 + field.below(MOST_WAIT))
		_turns.append(0)
	if outside():
		avenue.welcome()
		words = Gen5AvenueWords.new(avenue)
		_build()
		field.ground.enter(field.ground.matrix, field.header.type)
	refresh()
	for walker: Gen5AvenueWalker in _walkers:
		var ahead: int = walker.turn if _way_of(walker.lane) == Way.NORTH else FIRST_LANE - walker.turn
		walker.start(LANES[walker.lane], _way_of(walker.lane), (APART + field.below(APART)) * ahead)


func leave() -> void:
	if words != null:
		words.hush()


func outside() -> bool:
	return field.zone == STREET


func rebuild() -> void: ## A shop came, went or changed its looks.
	if outside():
		_build()
		field.reload_matrix()
		refresh()


func _slot(index: int) -> Vector2i:
	return Vector2i(avenue.cell(Table.SLOTS, index, 1), avenue.cell(Table.SLOTS, index, 2))


func _look(keeper: Dictionary, index: int) -> int: ## The shops on either side are not the same.
	return avenue.store(keeper, 6 + int(index % 2 == 0))


func _build() -> void:
	var spots: Array[Dictionary] = []
	for index: int in Gen5Avenue.KEEPERS:
		var keeper: Dictionary = avenue.person(Who.KEEPER, index)
		var sign_at := Vector2i.ZERO
		if not keeper.is_empty():
			var look: int = _look(keeper, index)
			spots.append({"patch": look, "at": _slot(index), "size": SHOP_SIZE, "from": Vector2i.ZERO, "props": true})
			var signs: PackedByteArray = table(&"avenue_signs")
			sign_at = _slot(index) + Vector2i(signs.decode_u16(look * 4), signs.decode_u16(look * 4 + 2))
		field.events.place_sign(avenue.cell(Table.SLOTS, index, 3), Vector3i(sign_at.x, 0, sign_at.y))
	Gen5LandPatches.lay(field.files, field.ground.matrix, spots)


func refresh() -> void: ## Everybody whom the avenue has now is there, and nobody else.
	for who: Who in IDS:
		for index: int in avenue.people(who).size():
			put_person(who, index)
	for row: int in avenue.rows(Table.LOCALS):
		var here: bool = avenue.cell(Table.LOCALS, row, 1) == (1 if outside() else 2)
		if here and avenue.cell(Table.LOCALS, row, 4) <= int(avenue.record.rank) and field.actor(FIRST_LOCAL + row) == null:
			_add_local(row)


func _add_local(row: int) -> void:
	var of := func(column: int) -> int: return avenue.cell(Table.LOCALS, row, column)
	var one: Dictionary = Gen5Actors.row_of(FIRST_LOCAL + row, of.call(0), LOCAL_SCRIPTS[mini(of.call(8), 1)], Vector2i(of.call(2), of.call(3)))
	field.crowd.add_row(one.merged({"movement": of.call(5), "range_x": of.call(6), "range_z": of.call(7), "facing": Way.SOUTH}, true))


func _present(who: Who, index: int) -> bool:
	if avenue.person(who, index).is_empty() or (who == Who.ASSISTANT) == outside():
		return false
	return who != Who.CUSTOMER or avenue.record.open or int(avenue.person(who, index).job) in [Gen5Avenue.Job.FIRST, Gen5Avenue.Job.SECOND]


func put_person(who: Who, index: int, anew: bool = false) -> void: ## Or takes away who is not there any more.
	var body: Gen5Actor = field.actor(IDS[who] + index)
	var there: bool = _present(who, index)
	if body != null and (anew or not there or who != Who.CUSTOMER or not _walkers.any(func(one: Gen5AvenueWalker) -> bool: return one.who == body)):
		take_away(who, index)
		body = null
	if there and body == null:
		add_person(who, index)


func add_person(who: Who, index: int) -> Gen5Actor:
	var one: Dictionary = avenue.person(who, index)
	var place: Array[int] = _home(who, index)
	var row: Dictionary = Gen5Actors.row_of(IDS[who] + index, int(one.look) & 0xFF, _script(who, one), Vector2i(place[0], place[1]))
	var body: Gen5Actor = field.crowd.add_row(row.merged({"facing": place[2]}, true))
	if who == Who.CUSTOMER:
		_send(body, one, index)
	return body


func take_away(who: Who, index: int) -> void:
	var body: Gen5Actor = field.actor(IDS[who] + index)
	if body != null:
		_walkers.assign(_walkers.filter(func(one: Gen5AvenueWalker) -> bool: return one.who != body))
		field.crowd.remove(body)


func _script(who: Who, one: Dictionary) -> int: ## By kind of person, what they do or came for, and whether man or woman.
	var what: int = int(one.job) if who == Who.CUSTOMER else int(one.role) if who == Who.ASSISTANT else 0
	for row: int in avenue.rows(Table.SCRIPTS):
		if [avenue.cell(Table.SCRIPTS, row, 0), avenue.cell(Table.SCRIPTS, row, 1), avenue.cell(Table.SCRIPTS, row, 2)] == [who, what, int(one.gender)]:
			return avenue.cell(Table.SCRIPTS, row, 3)
	return 0


func _home(who: Who, index: int) -> Array[int]: ## `[x, z, facing]`
	if who == Who.CUSTOMER:
		return [0, 0, Way.NORTH]
	var office: bool = who == Who.ASSISTANT
	var rows: PackedByteArray = table(&"avenue_office" if office else &"avenue_places")
	var row: int = int(avenue.person(who, index).role) if office else _look(avenue.person(who, index), index)
	var from: Vector2i = Vector2i.ZERO if office else _slot(index)
	return [from.x + rows.decode_u16(row * 8), from.y + rows.decode_u16(row * 8 + 2), rows.decode_u16(row * 8 + 4)]


func _way_of(lane: int) -> int:
	return Way.NORTH if lane % 2 == 0 else Way.SOUTH


func _send(body: Gen5Actor, one: Dictionary, index: int) -> void: ## Onto the lane that the place among the customers gives.
	var walker := Gen5AvenueWalker.new(body, field.state.random)
	walker.lane = (index + FIRST_LANE) % LANES.size()
	walker.turn = (index + FIRST_LANE) / LANES.size() + FIRST_TURN
	walker.hurries = int(one.job) in [Gen5Avenue.Job.FIRST, Gen5Avenue.Job.SECOND]
	var kind: int = avenue.of_shop(int(one.shop), 0)
	for shop: int in Gen5Avenue.KEEPERS:
		var keeper: Dictionary = avenue.person(Who.KEEPER, shop)
		if not keeper.is_empty() and avenue.store(keeper, 0) == kind:
			walker.stop_at(_slot(shop).y, Way.EAST if shop % 2 == 0 else Way.WEST)
	_walkers.append(walker)


func step() -> void:
	super()
	if not outside():
		return
	words.step()
	if field.idle():
		for lane: int in LANES.size():
			_let_go(lane)
	for walker: Gen5AvenueWalker in _walkers:
		if not walker.resting():
			var other: Gen4Object = field.crowd.at(walker.who.ahead(_way_of(walker.lane)), walker.who)
			walker.step(field.player.body.tile.z, other != null and other.solid)


func _let_go(lane: int) -> void: ## One walks there at a time, and not out of the player's square.
	var body: Gen5Actor = field.player.body
	var end: int = Gen5AvenueWalker.SOUTH_END if _way_of(lane) == Way.NORTH else Gen5AvenueWalker.NORTH_END
	if body.tile.x == LANES[lane] and body.tile.z in [end, end + 1]:
		return
	var here: Array[Gen5AvenueWalker] = _walkers.filter(func(one: Gen5AvenueWalker) -> bool: return one.lane == lane)
	if here.is_empty() or here.any(func(one: Gen5AvenueWalker) -> bool: return not one.resting()):
		return
	var next: Gen5AvenueWalker = here[_turns[lane] % here.size()]
	_waits[lane] = 0 if next.hurries else _waits[lane] - 1
	if _waits[lane] <= 0:
		next.start(LANES[lane], _way_of(lane))
		_waits[lane] = 1 + field.below(MOST_WAIT)
		_turns[lane] += 1


func person_of(body: Gen4Object) -> Array[int]: ## `[who, index]` of somebody in the street or the office, or nothing.
	if body != null and body.id >= IDS[Who.KEEPER] and body.id < LAST_ID:
		for who: Who in [Who.ASSISTANT, Who.CUSTOMER, Who.KEEPER]:
			if body.id >= IDS[who]:
				return [who, body.id - IDS[who]]
	return []


func line_up() -> void: ## `JoinAvenueField_EnterEventMode`: everybody stands before the shops, looking at the middle of the street.
	words.feast = true
	for index: int in Gen5Avenue.KEEPERS:
		var body: Gen5Actor = field.actor(IDS[Who.KEEPER] + index)
		if body != null:
			var west: bool = body.tile.x < MIDDLE
			body.put_on_grid(Vector3i(SIDES[int(not west)], 0, body.tile.z), Way.EAST if west else Way.WEST)
	for row: int in avenue.rows(Table.LOCALS):
		var local: Gen5Actor = field.actor(FIRST_LOCAL + row)
		if local != null:
			field.crowd.set_movement(local, 0)
			local.face(Way.EAST if local.tile.x < MIDDLE else Way.WEST)


func bring_player_to(index: int) -> void: ## In front of a shop, facing its keeper.
	var place: Array[int] = _home(Who.KEEPER, index)
	var west: bool = place[0] + (-1 if place[2] == Way.WEST else 1) <= SIDES[0]
	field.player.body.put_on_grid(Vector3i(SIDES[int(not west)], field.player.body.tile.y, place[1]), Way.EAST if place[2] == Way.WEST else Way.WEST)


func hide(how: Hide, but: Gen4Object) -> void: ## For a closer look at something: those in the way.
	for walker: Gen5AvenueWalker in _walkers:
		walker.who.hidden = walker.resting() or how != Hide.NOBODY and not (how == Hide.CUSTOMERS and walker.who == but)
	for index: int in Gen5Avenue.KEEPERS:
		_hide(IDS[Who.KEEPER] + index, how in [Hide.SHOPS_TOO, Hide.WHOLE_VIEW])
	for row: int in avenue.rows(Table.LOCALS):
		_hide(FIRST_LOCAL + row, how != Hide.NOBODY)
	if how == Hide.WHOLE_VIEW:
		field.player.body.hidden = true


func _hide(id: int, on: bool) -> void:
	if field.actor(id) != null:
		field.actor(id).hidden = on
