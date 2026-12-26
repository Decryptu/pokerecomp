class_name Gen4CastleOpponentPage
extends Gen4CastlePage
## `applications/frontier/battle_castle/opponent_app.c`: the next trainer's three, whose names, levels, stats and moves
## can be seen or changed for Castle Points.

enum Say { SURE = 16, KNOWN = 20, LEVEL, LEVELS, COST = 25, SHORT = 28, HIGHEST, LOWEST, RAISED, LOWERED, LOW = 42 }
enum Option { CHECK, LEVEL, PAGES }

const LOOK: Dictionary = {
	"texts": {&"platinum": 201, &"heartgold": 33}, "colours": {&"platinum": 138, &"heartgold": 157}, "tiles": 44, "map": 40, "pages": [42, 43], "name_x": 32,
	"page": Rect2i(4, 10, 26, 14), "page_x": 8, "choose": 4, "yes": 26, "stats": 48, "genders": 64, "pp": 75,
	"options": {"rows": [8, 9, 10, 11], "area": Rect2i(23, 15, 8, 8), "helps": 12}, "ask": [43, 66], "short": [46, 69], "bought": [47, 71],
}
const JOHTO: Dictionary = {"tiles": 48, "map": 44, "name_x": 36, "none": 90, "pp_x": 224, "ask": [43, 79], "short": [46, 82], "bought": [47, 83]} ## What HeartGold has otherwise.
const PAGES: Dictionary = {
	"rows": [33, 34, 35, 36], "area": Rect2i(22, 9, 9, 8), "needs": [1, 2], "helps": [37, 38, 0, 41], "raise": [39, 40],
	"ask": 76, "short": 69, "risen": [80], "spot": Vector2i(211, 105),
}
const JOHTO_PAGES: Dictionary = {"ask": 91, "short": 82, "risen": [95], "spot": Vector2i(200, 105)}
const CHECK_COST: int = 1
const SHIFT_COSTS: Array[int] = [0, 1, 15] ## By [enum Gen4FrontierCastle.Shift].
const PAGE_COSTS: Array[int] = [2, 5]
const LEVELS_AT := Vector2i(24, 11)
const BALL := Vector2i(60, 62)
const FLAG := Vector2i(96, 60)
const FLAG_STEP: int = 12
const ARROW := Vector2i(80, 50)

var _balls: Array[Gen4Sprite] = []
var _flags: Array = []
var _about: Dictionary = PAGES ## The menu of its pages.


func _init(game_data: GameData, game_state: Gen4State, rules: Gen4FrontierCastle) -> void:
	var johto: bool = Gen4Layout.family(game_data.id) == &"heartgold"
	if johto:
		_about = PAGES.merged(JOHTO_PAGES, true)
	super(game_data, game_state, rules, rules.foes[0]["party"], LOOK.merged(JOHTO, true) if johto else LOOK)


func _put_sprites() -> void:
	super()
	for slot: int in mons.size():
		var beside := Vector2i(STEP_X * slot, 0)
		_balls.append(_sprite(Anim.SHAKING, BALL + beside))
		_flags.append([_sprite(Anim.FLAG, FLAG + beside), _sprite(Anim.FLAG, FLAG + beside + Vector2i(0, FLAG_STEP))])
	_show_known()


func _show_known() -> void:
	for slot: int in mons.size():
		_balls[slot].visible = not _told(slot)
		_icons[slot].visible = _told(slot)
		_bars[slot].visible = _told(slot)
		for moves: int in 2:
			_flags[slot][moves].visible = _open_to(slot, moves == 1)


func _told(slot: int) -> bool:
	return bool(castle.known[slot]["seen"])


func _open_to(slot: int, moves: bool) -> bool:
	return bool(castle.known[slot]["moves" if moves else "stats"])


func _veil(share: float) -> void:
	super(share)
	for ball: Gen4Sprite in _balls:
		ball.modulate.a = share


func _knowledge() -> Dictionary:
	return castle.known[at].merged({"ranked": castle.at(Gen4FrontierCastle.Stat.KNOWLEDGE) > 1}) if at < mons.size() else {}


func _offers(which: int) -> bool:
	match which:
		Option.CHECK:
			return not _told(at)
		Option.PAGES:
			return not (_open_to(at, false) and _open_to(at, true)) or castle.at(Gen4FrontierCastle.Stat.KNOWLEDGE) < castle.most_rank(Gen4FrontierCastle.Stat.KNOWLEDGE)
	return true


func _spent(_menu: Dictionary, row: int) -> bool:
	return _open_to(at, row == 1)


func _open_option(which: int) -> bool:
	match which:
		Option.CHECK:
			return await _check()
		Option.LEVEL:
			return await _shift()
	return await _pages()


func _check() -> bool: ## `RevealPokemonInSlot`
	if not _told(at):
		_say(Say.SURE, {0: CHECK_COST})
		if not await _agree():
			return false
		if not castle.pay_for(CHECK_COST):
			await _tell(Say.SHORT)
			return true
		castle.known[at]["seen"] = true
		_show_points()
		_show_known()
		_show_hp()
		_show_card()
		sound(&"SEQ_SE_DP_UG_020")
	await _tell(Say.KNOWN, {0: _species(at)})
	return true


func _shift() -> bool: ## `UpdateLevelAdjustment`
	_say(Say.LEVEL)
	var to: int = await _choose([Say.LEVELS, Say.LEVELS + 1, Say.LEVELS + 2], LEVELS_AT, ANSWERS_WIDE) + 1
	if to != Gen4FrontierCastle.Shift.UP and to != Gen4FrontierCastle.Shift.DOWN:
		return false
	var up: bool = to == Gen4FrontierCastle.Shift.UP
	if castle.known[at]["shift"] == to:
		await _tell(Say.HIGHEST if up else Say.LOWEST)
		return true
	_say(Say.COST, {0: SHIFT_COSTS[to]})
	if not await _agree():
		return false
	if not castle.pay_for(SHIFT_COSTS[to]):
		await _tell(Say.SHORT)
		return true
	castle.shift(at, to as Gen4FrontierCastle.Shift)
	_show_points()
	_say(Say.RAISED if up else Say.LOWERED)
	sound(&"SEQ_SE_DP_OPEN7" if up else &"SEQ_SE_DP_CLOSE7")
	_show_hp()
	_show_levels()
	_show_card()
	await _play_over(Anim.RAISED if up else Anim.LOWERED, ARROW)
	await _press()
	sound(&"SEQ_SE_DP_SELECT")
	return true


func _pages() -> bool:
	while true:
		var picked: int = await _serve(Gen4FrontierCastle.Stat.KNOWLEDGE, _about)
		if picked == _about["needs"].size():
			await _raise(Gen4FrontierCastle.Stat.KNOWLEDGE, _about)
			_show_card()
			continue
		if picked > _about["needs"].size():
			return false
		var moves: bool = picked == 1
		if castle.at(Gen4FrontierCastle.Stat.KNOWLEDGE) < int(_about["needs"][picked]):
			await _tell(Say.LOW)
			continue
		if not _open_to(at, moves):
			_say(look["ask"][picked], {0: PAGE_COSTS[picked]})
			if not await _agree():
				continue
			if not castle.pay_for(PAGE_COSTS[picked]):
				await _tell(look["short"][picked])
				return true
			await _uncover(moves)
		if card == null:
			await _read(moves)
		return false
	return false


func _uncover(moves: bool) -> void: ## `BuyStatsDisplay` and `BuyMovesListDisplay`
	castle.known[at]["moves" if moves else "stats"] = true
	_show_points()
	_show_known()
	_show_card()
	sound(&"SEQ_SE_DP_UG_020")
	await _tell(look["bought"][int(moves)])
