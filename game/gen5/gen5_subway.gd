class_name Gen5Subway
extends Gen5Hall
## The Battle Subway's rules (`bsubway_scr.c`). `state.extra.subway` holds, by line, `streaks`, `best` and `stages` (trains
## boarded in a row, from 1), then `flags` and `play`: the train being ridden, `{mode, round, slots, trainers, box, partner, kept}`.
## [member run] is what the cartridge forgets when it is switched off: `{mode, slots, trainers, wins, over, boss, partner, partners, box}`.

enum Line { SINGLE, DOUBLE, MULTI, LINK_MULTI, WIFI, SUPER_SINGLE, SUPER_DOUBLE, SUPER_MULTI, SUPER_LINK_MULTI }
enum Flag { WIFI_LOSSES, SINGLE, DOUBLE, MULTI, SUPER_SINGLE, SUPER_DOUBLE, SUPER_MULTI, PARTNER_MET = 10 }

const CARS: int = 7
const TEAM: Array[int] = [3, 4, 2] ## By [method kind].
const RULES: Array[int] = [20, 21, 22] ## Regulations.
const CLEARED: Array[int] = [Flag.SINGLE, Flag.DOUBLE, Flag.MULTI, Flag.MULTI, -1, Flag.SUPER_SINGLE, Flag.SUPER_DOUBLE, Flag.SUPER_MULTI, Flag.SUPER_MULTI]
const BOSSES: Array[Array] = [[306, 307], [308, 309], [311, 313]] ## Of the third normal train and of the seventh super one; the other of a pair comes before.
const BOSS_LEVELS: Array[int] = [2, 6]
const BOSS_POINTS: Array[int] = [10, 30]
const TOP: Vector2i = Vector2i(200, 299) ## The trainers from the fifth super train on.
const POOLS_AT: Array[Vector2i] = [Vector2i(2, 0), Vector2i(5, 9)] ## Rows of the table for the first cars and for the last.
const POOL_LEVELS: Array[Vector2i] = [Vector2i(3, 2), Vector2i(4, 4)]
const FIRST_PARTNER: int = 300
const PARTNERS: int = 3
const NO_SLOT: int = 0xFF
const PASSENGER: int = 16 ## Bytes of a row.
const WON: int = 0x21 ## Of [Gen5Counts].
const NO_GIFT: int = 4


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state, "subway")


static func kind(line_number: int) -> int: ## Alone, two at a time or with a partner.
	return [0, 1, 2, 2, 0, 0, 1, 2, 2][line_number]


static func is_super(line_number: int) -> bool:
	return line_number >= Line.SUPER_SINGLE


static func has_partner(line_number: int) -> bool: ## One the subway lends.
	return line_number in [Line.MULTI, Line.SUPER_MULTI]


func mode() -> Line:
	return int(run.get("mode", Line.SINGLE)) as Line


func size() -> int:
	return TEAM[kind(mode())]


func play() -> Dictionary:
	return memory.get_or_add("play", {})


func round_now() -> int:
	return int(play().get("round", 0))


func set_round(value: int) -> void:
	play()["round"] = value


func streak(of: int) -> int:
	return _cell("streaks", of)


func stage(of: int) -> int: ## Trains beaten in a row.
	return maxi(_cell("stages", of) - 1, 0)


func boarded(of: int) -> bool:
	return _cell("stages", of) != 0


func flag(number: int) -> bool:
	return int(memory.get("flags", 0)) >> number & 1 == 1


func set_flag(number: int) -> void:
	memory["flags"] = int(memory.get("flags", 0)) | 1 << number


func cleared(of: int) -> bool:
	return CLEARED[of] < 0 or flag(CLEARED[of])


func clear_line(of: int) -> void:
	if CLEARED[of] >= 0:
		set_flag(CLEARED[of])


func start(of: int) -> void:
	run = {"mode": of, "slots": [], "trainers": [], "wins": streak(of) if boarded(of) else 0, "over": false, "boss": false, "partner": 0, "partners": [], "box": false}
	memory["play"] = {"mode": of, "round": 0, "kept": false}


func resume() -> void: ## After a rest.
	var was: Dictionary = play()
	was["kept"] = false
	var of: int = int(was.get("mode", Line.SINGLE))
	run = {"mode": of, "slots": _whole(was.get("slots", [])), "trainers": _whole(was.get("trainers", [])), "over": false, "boss": false, "partner": 0, "partners": [],
		"box": bool(was.get("box", false)), "wins": stage(of) * CARS + round_now() if boarded(of) else 0}
	if has_partner(of) and was.has("partner"):
		var beside: Dictionary = again(who(int(was["partner"]["number"])).merged(was["partner"], true))
		run["partner"] = int(was["partner"]["index"])
		run["partners"] = range(PARTNERS).map(func(index: int) -> Dictionary: return beside if index == run["partner"] else {})


static func _whole(numbers: Array) -> Array:
	return numbers.map(func(number: Variant) -> int: return int(number))


func close() -> void:
	run = {}
	foes.clear()


func rest(with_trainers: bool) -> void: ## What the save takes along, before a train or in the middle of one.
	var out: Dictionary = {"mode": mode(), "round": round_now() if with_trainers else 0, "slots": run["slots"], "box": run["box"], "kept": true}
	out["trainers"] = run["trainers"] if with_trainers else play().get("trainers", [])
	if has_partner(mode()) and not partner().is_empty():
		out["partner"] = partner().duplicate()
		out["partner"].erase("party")
		out["partner"]["index"] = run["partner"]
	memory["play"] = out


func give_up() -> int: ## The console was switched off on board.
	var of: int = int(play().get("mode", Line.SINGLE))
	set_round(0)
	_set_cell("stages", of, 0)
	return of


func team() -> Array:
	return _state.extra.get("battle_box", []) if run.get("box", false) else _state.party


func choose(slots: Array) -> bool:
	if slots.size() < size():
		return false
	run["slots"] = slots.slice(0, size()).map(func(slot: Variant) -> int: return int(slot))
	return true


func chosen() -> Array:
	return (run["slots"] as Array).filter(func(slot: int) -> bool: return slot < team().size()).map(func(slot: int) -> Dictionary: return team()[slot])


func draw_trainers() -> void:
	var beside: int = 2 if kind(mode()) == 2 else 1
	var out: Array = []
	while out.size() < CARS * beside:
		var number: int = _trainer(out.size() / beside, out.size() % beside)
		if number not in out:
			out.append(number)
	run["trainers"] = out


func _trainer(car: int, second: int) -> int:
	var train: int = int(run["wins"]) / CARS
	var high: int = int(is_super(mode()))
	if car == CARS - 1 and train == BOSS_LEVELS[high]:
		return int(BOSSES[kind(mode())][high]) - second
	var last: int = int(car == CARS - 1)
	if high == 1 and train >= POOL_LEVELS[1][last]:
		return TOP.x + _draw() % (TOP.y - TOP.x + 1)
	var pools: PackedByteArray = Gen5Tables.of(_files, &"subway_pools")
	var at: int = (POOLS_AT[high][last] + mini(train, POOL_LEVELS[high][last] - 1)) * 4
	var first: int = pools.decode_u16(at)
	return first + _draw() % (pools.decode_u16(at + 2) - first + 1)


func trainer(second: int = 0) -> int: ## Of the car the player is in.
	var at: int = round_now() * 2 + second if kind(mode()) == 2 else round_now()
	return int(run["trainers"][at]) if at < run["trainers"].size() else 0


func draw_foes() -> void:
	foes = [foe(trainer(), size())]
	if kind(mode()) == 2:
		foes.append(foe(trainer(1), size(), foes[0]["party"]))


func draw_partners(boy: bool) -> void:
	run["partners"] = range(PARTNERS).map(func(index: int) -> Dictionary: return foe(first_partner(boy) + index, size(), chosen()))


static func first_partner(boy: bool) -> int:
	return FIRST_PARTNER + (PARTNERS if boy else 0)


func partner() -> Dictionary:
	return run["partners"][int(run["partner"])] if not (run["partners"] as Array).is_empty() else {}


func setup() -> Dictionary:
	return battle(ready(chosen(), RULES[kind(mode())]), foes, int(kind(mode()) != 0), partner() if has_partner(mode()) else {})


func advance() -> int: ## The next car.
	set_round(round_now() + 1)
	run["wins"] = mini(int(run["wins"]) + 1, 0xFFFF)
	return run["wins"]


func is_over() -> bool: ## Seven in a row; it stays so until [method forget_win].
	run["over"] = bool(run["over"]) or round_now() >= CARS
	return run["over"]


func forget_win() -> void:
	run["over"] = false
	run["boss"] = false


func finish(won: bool) -> void:
	_set_cell("streaks", mode(), run["wins"])
	_set_cell("best", mode(), maxi(_cell("best", mode()), int(run["wins"])))
	_set_cell("stages", mode(), _cell("stages", mode()) + 1 if won else 0)
	set_round(0)


func board() -> void: ## The first train of a row.
	if boarded(mode()):
		return
	_set_cell("stages", mode(), 1)
	set_round(0)
	run["wins"] = 0


func get_off() -> void:
	set_round(0)
	_set_cell("stages", mode(), 0)


func give_points() -> int:
	var high: int = int(is_super(mode()))
	var rows: PackedByteArray = Gen5Tables.of(_files, &"subway_points")
	var points: int = BOSS_POINTS[high] if run["boss"] else rows[(kind(mode()) * 2 + high) * 10 + clampi(stage(mode()) - 1, 0, 9)]
	Gen5Counts.add(family, _state, WON, maxi(points, 1))
	return pay(maxi(points, 1))


## Who waits on the platform of a rest: `[{row, look, x, z, message}]`.
func passengers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: PackedByteArray = Gen5Tables.of(_files, &"subway_passengers")
	var stages: PackedByteArray = Gen5Tables.of(_files, &"subway_stages")
	var now: int = stage(mode()) + (3 if is_super(mode()) else 0)
	for index: int in rows.size() / PASSENGER:
		var at: int = index * PASSENGER
		if stages.decode_u32((rows.decode_u16(at + 2) - 1) * 4) == now:
			out.append({"row": index, "look": rows.decode_u16(at), "x": rows.decode_s16(at + 4), "z": rows.decode_s16(at + 8), "message": rows.decode_u16(at + 10)})
	return out


func gift(row: int) -> Dictionary: ## `{item, before, after}` of a passenger's messages, or nothing.
	var bytes: PackedByteArray = Gen5Tables.of(_files, &"subway_passengers").slice(row * PASSENGER, (row + 1) * PASSENGER)
	if bytes.is_empty() or bytes.decode_u16(14) == 0:
		return {}
	return {"item": bytes.decode_u16(14), "before": bytes.decode_u16(10), "after": bytes.decode_u16(12)}
