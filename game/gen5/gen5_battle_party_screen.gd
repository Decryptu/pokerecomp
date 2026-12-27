class_name Gen5BattlePartyScreen
extends Gen4BattlePartyScreen

## The party on the lower screen of a battle in Generation 5 (`select_party_list_main.c`). What an item does is only told
## by the battle, once its turn has come.

const Member := Gen5BattlePartyLayout.Member
const Word := Gen5BattlePartyLayout.Word
const COLOURED_ROWS: int = 15
const FAINTED_ROW: int = 7 ## Of a plate, and the next one while it is pressed.

var _fight: Gen5Battle ## None once it is over.
var _asked: Dictionary = {}


func _dressed() -> Gen4BattleSkin:
	return Gen5BattleSkin.new(page, state)


func _join() -> void:
	_fight = (page as Gen5BattlePage).battle if page is Gen5BattlePage else null
	party = state.party
	if _fight != null:
		party = _fight.mons.slice(0, Gen5BattleIds.PARTY_SIZE).map(func(mon: Gen5Battler) -> Dictionary: return {} if mon == null else as_it_is(mon))
	kinds = Gen5BattlePartyLayout.kinds()
	screens = Gen5BattlePartyLayout.screens()
	_load([Member.FIRST_SHEET, Member.SECOND_SHEET] as Array[int], Member.TILES)
	var own: PackedByteArray = _own_colours(Member.COLOURS_BLACK2 if data.id == &"black2" else Member.COLOURS)
	surface.colours.put(own, 0, COLOURED_ROWS * Gen4Palette.ROW)
	surface.colours.put(own, TEXT_ROW * Gen4Palette.ROW, Gen4Palette.ROW, Gen4BattlePartyPages.NAME_ROW * Gen4Palette.ROW)
	_pages = Gen5BattlePartyPages.new(self)


static func as_it_is(mon: Gen5Battler) -> Dictionary: ## Its record, with what the battle has done to it by now.
	var out: Dictionary = mon.record.duplicate(true)
	out.merge({"hp": mon.hp, "item": mon.item, "level": mon.level, "exp": mon.experience, "status": Gen5MonCodec.STATUSES[mon.status()]}, true)
	for slot: int in (out["moves"] as Array).size():
		out["moves"][slot] = mon.known[slot].id
		out["pp"][slot] = mon.known[slot].pp
	return out


func text(entry: int, slots: Dictionary = {}) -> String:
	if entry == Text.CHOOSE and _asked.get("reason", "") == "fainted":
		return word(Word.NEXT_FIGHTER)
	return super(Gen5BattlePartyLayout.WORDS.get(entry, entry), slots)


func word(entry: Word) -> String:
	return _texts[entry]


func _colour(_which: StringName) -> void:
	pass


func _tells_of_contests() -> bool:
	return false


func row_of(button: int, look: Look) -> int:
	if _screen != &"party" or button >= NONE or button in off or bool(mon_at(button)["egg"]) or int(mon_at(button)["hp"]) > 0:
		return NOTHING
	return FAINTED_ROW + int(look == Look.DOWN)


func fights(place: int) -> bool:
	return _fight != null and place < _fight.clients[0].cover


func _is_out(place: int) -> bool:
	return fights(place)


func called(place: int) -> bool: ## By another one, to come in this turn.
	return order[place] in _asked.get("blocked", [])


func pick(request: Dictionary) -> int:
	_asked = request
	return await super(request)


func _held_back(request: Dictionary) -> String:
	return request.get("trapped", "")


func _picks_move() -> bool:
	return bool(Gen4MonItems.params(data, item)[&"pp_restore"]) and not fills_all() and not bool(mon()["egg"]) and not _embargoed()


func _embargoed() -> bool:
	return _fight.mons[order[at]].has(Gen5BattleIds.EMBARGO)


func _treat() -> bool:
	if _embargoed():
		await tell(text(Text.EMBARGO, {0: mon()["nickname"], 1: Gen4Records.move_name(data, EMBARGO)}), true)
	elif bool(mon()["egg"]):
		await tell(text(Text.NO_EFFECT), true)
	else:
		return true
	return false


func _stays_known(which: int) -> bool:
	return move != GIVE_UP and range(Gen5Bag.HIDDEN.x, Gen5Bag.HIDDEN.y + 1).any(func(machine: int) -> bool: return Gen5Bag.machine_move(data, machine) == which)


func look(place: int, known: int) -> void: ## At the moves of the one on [param place], without leaving the battle for more.
	at = place
	move = known
	_open(&"about", move)
	await fade(true)
	while true:
		var button: int = await choose()
		if button >= Gen4Mon.MOVES:
			break
		move = button
		_open(&"about", move)
	await shut()
