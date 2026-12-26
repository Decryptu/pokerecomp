class_name Gen4UndergroundShop
extends RefCounted
## Talking to one of the Underground's merchants (`UndergroundVendors_ShopMenuTask`): two take spheres for traps or
## decorations and the other way round, the third gives them for treasures. The rules are [Gen4UndergroundTrade]'s.

enum Line {
	HELLO = 0, WHICH_SPHERE, DONE, NO_ROOM, WRONG_SPHERE, TOO_SMALL, OBTAINED, OBTAINED_SPHERE, ANYTHING_ELSE, GOODBYE, SURE, AGREED,
	TRAP_OPTIONS = 13, GOODS_OPTIONS = 16, SPHERES_CARRIED = 19, TRAPS_CARRIED, GOODS_CARRIED, CANCEL, ASKED, OFFERED, SPHERE, NOT_WANTED, HELLO_TREASURES, GIVE_TREASURES, TREASURES_CARRIED,
}
enum Act { GET, GIVE }

const REFUSED: Dictionary[Gen4UndergroundTrade.Done, Line] = {
	Gen4UndergroundTrade.Done.WRONG_SPHERE: Line.WRONG_SPHERE, Gen4UndergroundTrade.Done.TOO_SMALL: Line.TOO_SMALL, Gen4UndergroundTrade.Done.NO_ROOM: Line.NO_ROOM,
}
const NAMES: Dictionary[Gen4UndergroundTrade.Kind, Gen4Underground.Text] = {
	Gen4UndergroundTrade.Kind.GOODS: Gen4Underground.Text.GOODS, Gen4UndergroundTrade.Kind.TRAPS: Gen4Underground.Text.TRAPS,
	Gen4UndergroundTrade.Kind.TREASURES: Gen4Underground.Text.THINGS,
}
const CARRIED: Dictionary[Gen4UndergroundTrade.Kind, Line] = {
	Gen4UndergroundTrade.Kind.GOODS: Line.GOODS_CARRIED, Gen4UndergroundTrade.Kind.TRAPS: Line.TRAPS_CARRIED, Gen4UndergroundTrade.Kind.TREASURES: Line.TREASURES_CARRIED,
}
const OPTIONS_AT := Vector2i(19, 3)
const OPTIONS_WIDE: int = 12
const TALKED: int = 112 ## `UndergroundCommon_Text_PlayerTalkedWithSomeone`
const CONFIRM: StringName = &"SEQ_SE_DP_SELECT"
const GAINED: StringName = &"SEQ_SE_DP_PIRORIRO2"

var _tunnels: Gen4FieldPuzzleUnderground
var _field: Gen4Field
var _own: Gen4Underground
var _trade: Gen4UndergroundTrade
var _pockets: Gen4UndergroundPockets


func _init(tunnels: Gen4FieldPuzzleUnderground, at: Vector2i) -> void: ## [param at] is where the merchant stands.
	_tunnels = tunnels
	_field = tunnels.field
	_own = tunnels.own
	_pockets = tunnels.pockets
	_trade = Gen4UndergroundTrade.open(_field.files, _own, at, _field.national_dex())


func _line(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Underground.text(_field.data, Gen4Underground.Text.PEOPLE, entry, slots)


func _thing(id: int) -> String:
	return Gen4Underground.text(_field.data, NAMES[_trade.kind], id)


func _sphere(type: int) -> String:
	return Gen4Underground.text(_field.data, Gen4Underground.Text.THINGS, type)


func _priced(sphere: Vector2i) -> String:
	return _line(Line.SPHERE, {2: _sphere(sphere.x), 6: Gen4SummaryText.padded(sphere.y, 2)}) if sphere.x > 0 else _line(Line.NOT_WANTED)


func _key(menu: String) -> StringName: ## Each kind of merchant's menus are remembered apart.
	return StringName("%s_%d" % [menu, _trade.kind])


func _say(entry: int, slots: Dictionary = {}) -> void:
	await _field.ask({"kind": "say", "text": _line(entry, slots)})


func _tell(entry: int, slots: Dictionary = {}) -> void:
	await _field.ask({"kind": "notice", "text": _line(entry, slots), "keep": true})


func open() -> void:
	_field.sound(CONFIRM)
	_field.put({"kind": "underground_line", "text": _tunnels.line(TALKED, {0: _field.state.player_name})})
	await _say(Line.HELLO_TREASURES if _trade.kind == Gen4UndergroundTrade.Kind.TREASURES else Line.HELLO)
	while true:
		var act: int = await _tunnels.list(_options(), _key("options"))
		var goes_on: bool = false
		if act == Act.GET:
			goes_on = await _buy()
		elif act == Act.GIVE:
			goes_on = await _sell()
		if not goes_on:
			break
	await _field.ask({"kind": "notice", "text": _line(Line.GOODBYE)})


func _options() -> Dictionary:
	var rows: Array = [[_line(Line.GIVE_TREASURES), Act.GIVE], [_line(Line.CANCEL), Gen4List.CANCEL]]
	if _trade.kind != Gen4UndergroundTrade.Kind.TREASURES:
		var first: int = Line.TRAP_OPTIONS if _trade.kind == Gen4UndergroundTrade.Kind.TRAPS else Line.GOODS_OPTIONS
		rows = [[_line(first), Act.GET], [_line(first + 1), Act.GIVE], [_line(first + 2), Gen4List.CANCEL]]
	return {"kind": "underground_list", "rows": rows, "area": Rect2i(OPTIONS_AT, Vector2i(OPTIONS_WIDE, rows.size() * 2))}


func _wares() -> Dictionary:
	var row: Dictionary = Gen4UndergroundPockets.listed(_field.data, NAMES[_trade.kind], _trade.stock.map(func(ware: Vector3i) -> int: return ware.x))
	var prices: Array = _trade.stock.map(func(ware: Vector3i) -> String: return _priced(Vector2i(ware.y, ware.z)))
	return row.merged({"prices": prices + [""], "price_title": _line(Line.ASKED), "stays": true})


func _buy() -> bool: ## Whether the merchant still listens.
	while true:
		var ware: int = await _tunnels.list(_wares(), _key("wares"))
		if ware == Gen4List.CANCEL:
			return true
		await _tell(Line.WHICH_SPHERE, {2: _thing(_trade.stock[ware].x)})
		var sphere: int = await _tunnels.list(_payment(_trade.stock[ware]), _key("payment"))
		if sphere != Gen4List.CANCEL:
			await _pay(ware, sphere)
			return true
	return true


func _payment(ware: Vector3i) -> Dictionary: ## What the thing costs stays beside the spheres.
	var row: Dictionary = _pockets.listed_in(&"spheres")
	var price: Array = []
	price.resize(row["rows"].size())
	price.fill(_priced(Vector2i(ware.y, ware.z)))
	return row.merged({"title": _line(Line.SPHERES_CARRIED), "prices": price, "price_title": _line(Line.ASKED), "moves": _own.list("spheres")})


func _pay(ware: int, sphere: int) -> void:
	var done: Gen4UndergroundTrade.Done = _trade.buy(ware, sphere)
	if done != Gen4UndergroundTrade.Done.WELL:
		await _tell(REFUSED[done])
	else:
		var name: String = _thing(_trade.stock[ware].x)
		await _tell(Line.DONE, {2: name})
		_field.sound(GAINED)
		await _tell(Line.OBTAINED, {2: name})
	await _say(Line.ANYTHING_ELSE)


func _offers() -> Dictionary:
	var things: Array = _own.list(Gen4UndergroundTrade.POCKETS[_trade.kind])
	var prices: Array = things.map(func(thing: Variant) -> String: return _priced(_trade.offer(int(thing))))
	return Gen4UndergroundPockets.listed(_field.data, NAMES[_trade.kind], things).merged({
		"prices": prices + [""], "price_title": _line(Line.OFFERED), "title": _line(CARRIED[_trade.kind]),
	})


func _sell() -> bool: ## Whether the merchant still listens.
	var things: Array = _own.list(Gen4UndergroundTrade.POCKETS[_trade.kind])
	var slot: int = Gen4List.NOTHING
	while slot == Gen4List.NOTHING:
		slot = await _tunnels.list(_offers(), _key("offers"))
		if slot != Gen4List.CANCEL and _trade.offer(int(things[slot])).x == 0:
			slot = Gen4List.NOTHING
	if slot == Gen4List.CANCEL:
		return true
	var sphere: Vector2i = _trade.offer(int(things[slot]))
	await _say(Line.SURE, {2: _thing(int(things[slot])), 4: _sphere(sphere.x)})
	if await _field.ask({"kind": "yes_no"}) != 1:
		return false
	if _trade.sell(slot) != Gen4UndergroundTrade.Done.WELL:
		await _tell(Line.NO_ROOM)
	else:
		await _tell(Line.AGREED)
		_field.sound(GAINED)
		await _tell(Line.OBTAINED_SPHERE, {2: _sphere(sphere.x), 6: str(sphere.y)})
	await _say(Line.ANYTHING_ELSE)
	return true
