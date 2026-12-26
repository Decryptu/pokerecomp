class_name Gen4CastleSelfPage
extends Gen4CastlePage
## `applications/frontier/battle_castle/self_app.c`: the player's own three, to be healed and lent something to hold.

enum Say { WHICH = 24, SHORT = 32, HEAL_LOW, HEALED, NO_NEED = 37, RAISE, NO_RAISE = 41, HEAL_RISEN, RENT_LOW = 54, COST, LENT = 59, HOLDING, SWITCH, RENT_RISEN = 68 }
enum Option { HEAL, RENT, STATS, MOVES }

const TEXTS: Dictionary[StringName, int] = {&"platinum": 199, &"heartgold": 31}
const LOOK: Dictionary = {
	"texts": TEXTS, "colours": {&"platinum": 137, &"heartgold": 156}, "tiles": 34, "map": 35, "pages": [38, 39], "name_x": 28,
	"page": Rect2i(5, 10, 24, 14), "page_x": 0, "choose": 5, "yes": 30, "stats": 70, "genders": 86, "pp": 92,
	"options": {"rows": [9, 10, 11, 12, 13], "area": Rect2i(23, 13, 8, 10), "helps": 14},
}
const JOHTO: Dictionary = {"name_x": 36, "none": 102, "pp_x": 228} ## What HeartGold has otherwise.
const HEALING: Dictionary = {
	"rows": [19, 20, 21, 22, 23], "area": Rect2i(20, 7, 11, 10), "needs": [1, 2, 3], "helps": [Say.WHICH, Say.WHICH, Say.WHICH, 0, 28], "raise": [25, 26, 27], "loop": true,
	"ask": Say.RAISE, "short": Say.NO_RAISE, "risen": [Say.HEAL_RISEN, Say.HEAL_RISEN + 1], "spot": Vector2i(204, 100),
}
const RENTALS: Dictionary = {
	"rows": [44, 45, 46, 47], "area": Rect2i(22, 9, 9, 8), "needs": [1, 2], "helps": [48, 49, 0, 53], "raise": [50, 51, 52],
	"ask": Say.RAISE, "short": Say.NO_RAISE, "risen": [Say.RENT_RISEN, Say.RENT_RISEN + 1], "spot": Vector2i(211, 106),
}
const HELD := Vector2i(8, 4) ## From the icon.
const SPARKLES := Vector2i(64, 62)
const SHELF: int = 37 ## The map of what is for rent.
const SHOWN: int = 6
const LIST := Rect2i(12, 2, 19, 12)
const ABOUT := Rect2i(5, 16, 27, 7)
const PURSE := Rect2i(1, 1, 8, 4)
const LEVEL := Rect2i(1, 7, 10, 2)
const HP_THERE := Rect2i(1, 13, 11, 2)
const ICON_THERE := Vector2i(40, 80)
const PICTURE := Vector2i(24, 162)
const PRICE_X: int = 128
const ROW_AT := Vector2i(158, 24)
const ARROWS: Array[Vector2i] = [Vector2i(160, 10), Vector2i(160, 124)]

var _held: Array[Gen4Sprite] = []
var _shopping: bool = false
var _wares: Array[Vector2i] = []
var _list: Gen4List
var _shelf: Array[Node] = [] ## All that closes with the shop.
var _arrows: Array[Gen4Sprite] = []
var _hand: Gen4Sprite
var _about: Gen4Window
var _picture: Gen4Sprite


func _init(game_data: GameData, game_state: Gen4State, rules: Gen4FrontierCastle) -> void:
	super(game_data, game_state, rules, rules.run["party"], LOOK.merged(JOHTO, true) if Gen4Layout.family(game_data.id) == &"heartgold" else LOOK)


func _put_sprites() -> void:
	super()
	var held: Gen4Cells = Gen4Cells.open(files, &"plist_gra", Gen4PartyPanels.Member.HELD + 2, Gen4PartyPanels.Member.HELD + 1, Gen4PartyPanels.Member.HELD)
	board.sprite_colours.load(files, &"plist_gra", Gen4PartyPanels.Member.HELD_COLOURS, Row.HELD, 1)
	for slot: int in mons.size():
		_held.append(board.sprite(held, Gen4PartyPanels.Held.ITEM, Vector2i(_icon_spot(slot)) + HELD, 2, 1))
		_held[slot].row = Row.HELD
		_held[slot].visible = int(mons[slot]["item"]) != 0


func _icon_spot(slot: int) -> Vector2:
	return ICON_THERE if _shopping and slot == at else super(slot)


func _veil(share: float) -> void:
	super(share)
	for item: Gen4Sprite in _held:
		item.modulate.a = share


func _offers(which: int) -> bool:
	return which != Option.STATS and which != Option.MOVES


func _open_option(which: int) -> bool:
	match which:
		Option.HEAL:
			return await _heal()
		Option.RENT:
			return await _rent()
	await _read(which == Option.MOVES)
	return false


func _heal() -> bool:
	while true:
		var picked: int = await _serve(Gen4FrontierCastle.Stat.HEALING, HEALING)
		if picked == HEALING["needs"].size():
			await _raise(Gen4FrontierCastle.Stat.HEALING, HEALING)
		elif picked > HEALING["needs"].size():
			return false
		elif castle.at(Gen4FrontierCastle.Stat.HEALING) < int(HEALING["needs"][picked]):
			await _tell(Say.HEAL_LOW)
		else:
			_say(Say.COST, {0: Gen4FrontierCastle.HEAL_COSTS[picked]})
			if await _agree() and await _mend(picked as Gen4FrontierCastle.Heal):
				return true
	return false


func _mend(what: Gen4FrontierCastle.Heal) -> bool:
	if castle.at(Gen4FrontierCastle.Stat.POINTS) < Gen4FrontierCastle.HEAL_COSTS[what]:
		await _tell(Say.SHORT)
		return false
	if not castle.needs(at, what):
		await _tell(Say.NO_NEED)
		return false
	castle.pay_for(Gen4FrontierCastle.HEAL_COSTS[what])
	castle.mend(at, what)
	_show_points()
	_say(Say.HEALED + what, {0: _species(at)})
	sound(&"SEQ_SE_DP_KAIFUKU")
	await _play_over(Anim.HEALED, SPARKLES)
	_show_hp()
	_bars[at].play(_bar(at))
	_icons[at].play(_health(at))
	_show_card()
	await _press()
	sound(&"SEQ_SE_DP_SELECT")
	return true


func _rent() -> bool:
	while true:
		var picked: int = await _serve(Gen4FrontierCastle.Stat.RENTALS, RENTALS)
		if picked == RENTALS["needs"].size():
			await _raise(Gen4FrontierCastle.Stat.RENTALS, RENTALS)
		elif picked > RENTALS["needs"].size():
			return false
		elif castle.at(Gen4FrontierCastle.Stat.RENTALS) < int(RENTALS["needs"][picked]):
			await _tell(Say.RENT_LOW)
		elif await _shop(picked == 1):
			return true
	return false


# --- What is for rent ------------------------------------------------------------------------------------------

func _shop(items: bool) -> bool: ## True once something is lent.
	if card != null:
		return await _shop_by_touch(items)
	_open_shelf(castle.offered(items))
	while true:
		await stepped
		var picked: int = _list.step(_pad)
		if picked != Gen4List.NOTHING or _list.moved:
			sound(&"SEQ_SE_DP_SELECT")
		if _list.moved:
			_show_ware()
		if picked == Gen4List.CANCEL:
			break
		if picked != Gen4List.NOTHING:
			_about.fill(0)
			_picture.visible = false
			if await _buy(_wares[picked]):
				_close_shelf()
				await _lend(_wares[picked])
				return true
			_hush()
			_show_ware()
	_close_shelf()
	return false


func _shop_by_touch(items: bool) -> bool:
	_hush()
	var shelf := Gen4HeartGoldCastleShelf.new(self, castle.offered(items), items)
	var out: bool = false
	while not out:
		await stepped
		var picked: int = shelf.step(_pad)
		if shelf.heard != &"":
			sound(shelf.heard)
		if picked == Gen4List.CANCEL:
			break
		if picked != Gen4List.NOTHING:
			shelf.ask(picked)
			out = await _buy(shelf.wares[picked])
			_hush()
			if out:
				shelf.close()
				await _lend(shelf.wares[picked])
			else:
				shelf.again()
	shelf.close()
	return out


func _open_shelf(wares: Array[Vector2i]) -> void: ## `OpenItemSelectScreen`
	_hush()
	_cover(SHELF)
	_shopping = true
	_wares = wares
	_stand(0)
	var purse: Gen4Window = _framed(PURSE)
	_write_name(purse, 1, 1)
	purse.write(Gen4Font.of(data), Gen4Text.filled(texts[Entry.POINTS], {0: Gen4SummaryText.padded(castle.at(Gen4FrontierCastle.Stat.POINTS), PADDED)}), 16, 16)
	var level: Gen4Window = _bare(LEVEL)
	_write_level(level, at, Vector2i(4, 0), 44)
	var hp: Gen4Window = _bare(HP_THERE)
	_write_hp(hp, at, Vector2i(4, 0))
	var shelf: Gen4Window = _bare(LIST)
	var rows: Array = range(wares.size()).map(func(index: int) -> Array: return [Gen4Records.item_text(data, wares[index].x), index])
	_list = Gen4List.new(shelf, Gen4Font.of(data), rows + [[texts[13], Gen4List.CANCEL]], SHOWN)
	_list.cursor = ""
	_list.text_x = 0
	_list.drawn = func(index: int, y: int) -> void:
		if index != Gen4List.CANCEL:
			shelf.write_right(Gen4Font.of(data), Gen4Text.filled(texts[Entry.POINTS], {0: Gen4SummaryText.padded(wares[index].y, PADDED)}), PRICE_X, y)
	_list.draw()
	_about = _bare(ABOUT)
	_about.palette.put(Gen4Font.battle_colours(data))
	_arrows.assign([_sprite(Anim.UP, ARROWS[0], 0), _sprite(Anim.DOWN, ARROWS[1], 0)])
	_hand = _sprite(Anim.ROW, ROW_AT, 1)
	_shelf.assign([purse, level, hp, shelf, _about, _hand] + _arrows)
	_show_ware()


func _stand(priority: int) -> void: ## `UpdateMonSpriteForItemSelectScreen`
	_icons[at].position = _icon_spot(at)
	_held[at].position = _icon_spot(at) + Vector2(HELD)
	_icons[at].z_index = Gen4Surface.depth(priority, 2)
	_held[at].z_index = Gen4Surface.depth(priority, 1)


func _show_ware() -> void: ## `UpdateItemSelectMenuDisplay`
	_arrows[0].visible = _list.top > 0
	_arrows[1].visible = _list.top < _list.rows.size() - _list.shown
	_hand.position = Vector2(ROW_AT + Vector2i(0, _list.at * _list.line))
	_drop(_picture)
	_about.fill(0)
	var item: int = _wares[_list.index()].x if _list.index() < _wares.size() else 0
	_picture = Gen4BagView.picture_of(top, data, item, Row.ITEM, PICTURE)
	if item != 0:
		_about.write(Gen4Font.of(data), Gen4Records.item_text(data, item, &"item_descriptions"), 0, 6)


func _close_shelf() -> void:
	for part: Node in _shelf:
		_drop(part)
	_drop(_picture)
	_shelf.clear()
	_shopping = false
	_stand(2)
	top.layer(Sheet.OVER).visible = false


func _buy(ware: Vector2i) -> bool: ## Whether it is agreed on.
	_say(Say.COST, {0: ware.y})
	if not await _agree():
		return false
	if castle.at(Gen4FrontierCastle.Stat.POINTS) < ware.y:
		await _tell(Say.SHORT)
		return false
	var holding: int = int(mons[at]["item"])
	if holding == 0:
		return true
	await _tell(Say.HOLDING, {0: _species(at), 1: Gen4Records.item_text(data, holding, &"item_names_with_articles")})
	_say(Say.SWITCH)
	return await _agree()


func _lend(ware: Vector2i) -> void: ## `RentItem`
	castle.pay_for(ware.y)
	castle.rent(at, ware.x)
	_show_points()
	_held[at].visible = true
	_show_card()
	_say(Say.LENT, {0: _species(at), 1: Gen4Records.item_text(data, ware.x)})
	sound(&"SEQ_SE_DP_UG_020")
	await _play_over(Anim.RENTED, SPARKLES)
	await _press()
	sound(&"SEQ_SE_DP_SELECT")
