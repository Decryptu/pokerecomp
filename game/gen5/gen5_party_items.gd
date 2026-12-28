class_name Gen5PartyItems
extends Gen4PartyItems

## What an item does on Unova's party screen: as in Sinnoh, but for machines that never wear out and
## the forms of this generation.

const REVEAL_GLASS: int = 638
enum Splicers { FUSE = 628, PART = 629 }
const PARTNER: String = "kyurem_partner" ## In [member Gen4State.extra].
const LATE_MACHINES: int = 618 ## TM93 to TM95, which the list of machines has after the hidden ones.
const FIRST_LATE: int = 98
const PLUS_X: Array[int] = [80, 72] ## With a gain of ten or more.
const TAUGHT_AS_ONE: Array[Array] = [[307, 308, 338], [518, 519, 520]] ## A Pokémon has only one of each from its tutor.


func _machine() -> int:
	return _item - LATE_MACHINES + FIRST_LATE if _item >= LATE_MACHINES else super()


func _spends() -> bool:
	return false


func _befriend(event: Gen4Mon.Friendship) -> void:
	Gen5Mon.adjust_friendship(_page.data, _page.mon(), event, int(_page.how.get("location", 0)), _page.state.random, int(_page.how.get("friendship_power", 0)))


func _use_on(mon: Dictionary, slot: int = 0) -> void:
	var power: int = int(_page.how.get("friendship_power", 0))
	Gen4MonItems.use(_page.data, mon, _item, slot, int(_page.how.get("location", 0)), Gen5Mon.change_friendship.bind(power))


func _update_form(mon: Dictionary) -> void:
	Gen5Mon.update_held_form(_page.data, mon)


func _changes_form(mon: Dictionary) -> bool:
	if _item == GRACIDEA and Gen5Mon.can_take_sky_form(mon, int(_page.how.get("hour", 12)), int(_page.how.get("season", 0))):
		Gen5Mon.set_form(_page.data, mon, 1)
		return true
	return _item == REVEAL_GLASS and Gen5Mon.toggle_therian(_page.data, mon)


func _change_form(then: Callable) -> void:
	_page.close_box()
	_changing = Gen5PartyFormChange.new(_page, _say.bind(Entry.CHANGED_FORM, then))
	_page.run(_changing.step)


func use() -> void:
	if _item == Splicers.FUSE:
		_choose_partner()
	elif _item == Splicers.PART:
		_part()
	else:
		super()


func comment(mon: Dictionary) -> String: ## A tutor's `lessons` are the move for each slot, 0 for nothing.
	if not _page.how.has("lessons"):
		return super(mon)
	var lessons: Array = _page.how["lessons"]
	var move: int = int(lessons[_page.party.find(mon)])
	var alike: int = TAUGHT_AS_ONE.find_custom(func(moves: Array) -> bool: return moves.any(func(one: int) -> bool: return one in lessons))
	var known: Array = TAUGHT_AS_ONE[alike] if alike >= 0 else lessons
	if (mon["moves"] as Array).any(func(one: int) -> bool: return one != 0 and one in known):
		return _page.texts[Entry.HAS_LEARNED]
	return _page.texts[Entry.ABLE if move != 0 else Entry.UNABLE]


# --- The DNA Splicers ---------------------------------------------------------------------------------------

func _refuse(entry: int) -> void:
	_page.say(_page.texts[entry], _page.prompt)


func _choose_partner() -> void:
	var mon: Dictionary = _page.mon()
	if int(mon["species"]) != Gen5Mon.KYUREM or int(mon["form"]) != 0:
		_say(Entry.NO_EFFECT, _done.bind(&"none", -1))
	elif int(mon["hp"]) == 0:
		_refuse(Gen5PartyPage.More.NOT_FAINTED)
	else:
		(_page as Gen5PartyPage).pick_partner(_fuse)


func _fuse() -> void:
	var kyurem: Dictionary = _page.party[_page.panels.switching]
	var partner: Dictionary = _page.mon()
	var refusal: int = 0
	if bool(partner["egg"]):
		refusal = Gen5PartyPage.More.NO_EGG
	elif not Gen5Mon.can_fuse(kyurem, partner):
		refusal = Gen5PartyPage.More.NOT_THAT
	elif int(partner["hp"]) == 0:
		refusal = Gen5PartyPage.More.NOT_THAT_FAINTED
	if refusal != 0:
		_page.panels.start_switch(-1)
		_refuse(refusal)
		return
	var white: bool = int(partner["species"]) == Gen5Mon.RESHIRAM
	var change: Gen5PartyFormChange.Change = Gen5PartyFormChange.Change.WITH_RESHIRAM if white else Gen5PartyFormChange.Change.WITH_ZEKROM
	_page.close_box()
	_changing = Gen5PartyFormChange.new(_page, _say.bind(Entry.CHANGED_FORM, _done), _page.panels.at, change, _join.bind(kyurem, partner))
	_page.run(_changing.step)


func _join(kyurem: Dictionary, partner: Dictionary) -> void:
	_page.state.extra[PARTNER] = partner.duplicate(true)
	Gen5Mon.set_kyurem_form(_page.data, kyurem, 1 if int(partner["species"]) == Gen5Mon.RESHIRAM else 2)
	_page.met(kyurem)
	_page.party.remove_at(_page.panels.at)
	_swap_splicers(Splicers.FUSE, Splicers.PART)
	_page.panels.start_switch(-1)
	_redraw(_page.party.find(kyurem))


func _part() -> void:
	var mon: Dictionary = _page.mon()
	if int(mon["species"]) != Gen5Mon.KYUREM or int(mon["form"]) == 0 or not _page.state.extra.has(PARTNER):
		_say(Entry.NO_EFFECT, _done.bind(&"none", -1))
	elif _page.party.size() == Gen4State.MOST_PARTY:
		_refuse(Gen5PartyPage.More.NO_ROOM)
	else:
		var zekrom: bool = int(_page.state.extra[PARTNER]["species"]) == Gen5Mon.ZEKROM
		var change: Gen5PartyFormChange.Change = Gen5PartyFormChange.Change.WITHOUT_ZEKROM if zekrom else Gen5PartyFormChange.Change.WITHOUT_RESHIRAM
		_page.close_box()
		_changing = Gen5PartyFormChange.new(_page, _say.bind(Entry.CHANGED_FORM, _done), -1, change, _separate)
		_page.run(_changing.step)


func _separate() -> void:
	Gen5Mon.set_kyurem_form(_page.data, _page.mon(), 0)
	_page.party.append(_page.state.extra[PARTNER])
	_page.state.extra.erase(PARTNER)
	_swap_splicers(Splicers.PART, Splicers.FUSE)
	_redraw(_page.panels.at)


func _swap_splicers(from: int, to: int) -> void:
	Gen4Bag.remove(_page.data, _page.state, from)
	Gen4Bag.add(_page.data, _page.state, to)
	Gen5Shortcuts.swap_splicers(_page.state)


func _redraw(at: int) -> void:
	for slot: int in Gen4State.MOST_PARTY:
		_page.panels.draw(slot)
	_page.move_cursor(at)


# --- Moving a held item -------------------------------------------------------------------------------------

func move_held() -> void: ## From the Pokémon being switched to the one under the cursor.
	var from: Dictionary = _page.party[_page.panels.switching]
	var to: Dictionary = _page.mon()
	var gone: int = int(from["item"])
	var got: int = int(to["item"])
	var refusal: int = _cannot_move(from, to)
	if refusal != 0:
		_page.sound(Gen4PartyPage.REFUSED)
		_page.panels.start_switch(-1)
		_refuse(refusal)
		return
	var letter: Variant = from.get("mail", "")
	from.merge({"item": got, "mail": to.get("mail", "")}, true)
	to.merge({"item": gone, "mail": letter}, true)
	for each: Dictionary in [from, to]:
		_update_form(each)
	_page.panels.draw(_page.panels.switching)
	_page.panels.draw(_page.panels.at)
	_page.panels.start_switch(-1)
	if got == 0:
		_say(Entry.GIVEN, _page.prompt, _item_name(gone))
	else:
		var names: Dictionary = {HOLDER: from["nickname"], THING: _item_name(gone), OTHER: to["nickname"], 3: _item_name(got)}
		_page.say(_page.text(Gen5PartyPage.More.SWAPPED, names), _page.prompt)


func _cannot_move(from: Dictionary, to: Dictionary) -> int: ## The text that refuses it, or 0.
	if int(to["species"]) == Gen4Mon.GIRATINA and int(from["item"]) == Gen4Mon.GRISEOUS_ORB:
		return Gen5PartyPage.More.ORB_NOT_TO
	if int(from["species"]) == Gen4Mon.GIRATINA and int(to["item"]) == Gen4Mon.GRISEOUS_ORB:
		return Gen5PartyPage.More.ORB_NOT_TO
	if int(to["species"]) == Gen4Mon.GIRATINA and int(to["item"]) == Gen4Mon.GRISEOUS_ORB:
		return Gen5PartyPage.More.ORB_NOT_FROM
	return Gen5PartyPage.More.EGG_HOLDS_NOTHING if bool(to["egg"]) else 0


# --- Forms and stats ----------------------------------------------------------------------------------------


func _open_stats() -> void:
	_stats = _page.framed(STATS, Gen4Window.Frame.SYSTEM)
	var gains: Array = STAT_ORDER.map(func(stat: int) -> int: return int(_page.mon()["stats"][stat]) - int(_before[1][stat]))
	for line: int in STAT_ORDER.size():
		_stats.write(_page.letters(), "+", PLUS_X[int(gains.max() >= 10)], line * Gen4Font.HEIGHT)
