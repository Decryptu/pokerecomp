class_name Gen4PartyItems
extends RefCounted

## What an item, a machine or a Rare Candy does on [Gen4PartyPage] (`party_menu/callbacks.c`), and a
## held item given or taken there.

enum Entry {
	SEND_MAIL = 43, MAIL_SENT = 46, MAIL_LOST, MAILBOX_FULL = 50, MAIL_TAKEN, WANTS_MOVE, STOP = 55, NOT_LEARNED = 58, WHICH_FORGOTTEN, FORGOT, LEARNED, NOT_COMPATIBLE, KNOWS,
	HP_RESTORED, POISON, PARALYSIS, BURN, FREEZE, PP_RESTORED, REGAINED, HEALTHY, PP_RAISED, CONFUSION, INFATUATION, STAT_ROSE, REMOVE_MAIL = 77, SWITCH_ITEMS, HOLDS_NOTHING = 81,
	RECEIVED, BAG_FULL, REPLACED, WOKE = 91, NO_EFFECT = 105, FRIENDLY = 110, GIVEN = 118, FROM_MAILBOX = 127, HOLDS_SOMETHING, ABLE = 175, UNABLE, HAS_LEARNED, EVOLVES, NO_EVOLUTION, STAT = 185, INCREASE = 191, NEW_VALUE,
	LEVEL_UP, LEARNED_BY_LEVEL, CHANGED_FORM = 202, CANNOT_HOLD,
}
const CURES: Dictionary = {
	&"heal_sleep": Entry.WOKE, &"heal_poison": Entry.POISON, &"heal_burn": Entry.BURN, &"heal_freeze": Entry.FREEZE, &"heal_paralysis": Entry.PARALYSIS,
	&"heal_confusion": Entry.CONFUSION,
}
const FIRST_MACHINE: int = 328
const FIRST_HIDDEN_MACHINE: int = 420
const GRACIDEA: int = 466
const STATS := Rect2i(1, 1, 14, 12)
const STATS_RIGHT: int = 104
const NUMBERS := Rect2i(80, 0, 32, 96)
const STAT_ORDER: Array[int] = [0, 1, 2, 4, 5, 3] ## Of [constant Gen4Mon.STAT_KEYS], as the window lists them.
const HOLDER: int = 0 ## Slots of the texts.
const THING: int = 1
const OTHER: int = 2

var _page: Gen4PartyPage
var _item: int
var _does: Dictionary
var _move: int
var _stats: Gen4Window
var _before: Array = []
var _offered: Array = [] ## Moves the new level has still to teach.
var _changing: Gen4PartyFormChange
var _taught := Callable() ## What follows a move learned or given up.


func _init(page: Gen4PartyPage) -> void:
	_page = page
	_item = int(page.how.get("item", 0))
	_move = int(page.how.get("move", 0))
	_does = Gen4MonItems.params(page.data, _item)


func _say(entry: int, then: Callable, thing: String = "", other: String = "") -> void:
	_page.say(_filled(entry, thing, other), then)


func _filled(entry: int, thing: String = "", other: String = "") -> String:
	return _page.text(entry, {HOLDER: _page.mon()["nickname"], THING: thing, OTHER: other})


func _item_name(item: int, article: bool = false) -> String:
	return Gen4Records.item_text(_page.data, item, &"item_names_with_articles" if article else &"item_names")


func _move_name(move: int) -> String:
	return _page.data.move(move)["name"]


func _done(action: StringName = &"used", at: int = _page.panels.at) -> void: ## [param at] is where the next use from the bag begins, -1 for the first.
	_page.leave({"action": action, "slot": at, "item": _item})


func _show() -> void:
	_page.panels.draw(_page.panels.at)


func comment(mon: Dictionary) -> String: ## What a panel says in place of its HP while a machine or a stone is used.
	if _page.mode == Gen4PartyPage.Mode.TEACH:
		return _page.texts[Entry.HAS_LEARNED if _knows(mon) else Entry.ABLE if _can_learn(mon) else Entry.UNABLE]
	if _page.mode == Gen4PartyPage.Mode.USE and bool(_does.get(&"evolve", false)):
		return _page.texts[Entry.NO_EVOLUTION if bool(mon["egg"]) or Gen4Mon.item_evolution(_page.data, mon, _item) == 0 else Entry.EVOLVES]
	return ""


# --- Using an item ------------------------------------------------------------------------------------------

func use() -> void: ## `ApplyItemEffectOnPokemon`.
	var mon: Dictionary = _page.mon()
	_page.panels.rest(true)
	if _changes_form(mon):
		_change_form(_done)
	elif bool(_does.get(&"pp_up", false)) or bool(_does.get(&"pp_max", false)):
		_choose_move(41)
	elif bool(_does.get(&"pp_restore", false)) and not _does[&"pp_restore_all"]:
		_choose_move(40)
	elif not Gen4MonItems.can_use(_page.data, mon, _item):
		_say(Entry.NO_EFFECT, _done.bind(&"none", -1))
	else:
		Gen4Bag.remove(_page.data, _page.state, _item)
		_apply()


func _changes_form(mon: Dictionary) -> bool:
	if _item != GRACIDEA or not Gen4Mon.can_take_sky_form(mon, int(_page.how.get("hour", 12))):
		return false
	Gen4Mon.set_form(_page.data, mon, 1)
	return true


func _apply() -> void:
	var mon: Dictionary = _page.mon()
	if _does[&"evolve"]:
		_page.leave({"action": &"evolve", "slot": _page.panels.at, "item": _item, "species": Gen4Mon.item_evolution(_page.data, mon, _item)})
		return
	Gen4TelevisionNews.cured(_page.state, _page.data, mon, _item)
	_before = [int(mon["hp"]), (mon["stats"] as Array).duplicate(), (mon["evs"] as Array).duplicate(), int(mon["friendship"])]
	Gen4MonItems.use(_page.data, mon, _item, 0, int(_page.how.get("location", 0)))
	if _does[&"level_up"]:
		_level_up()
		return
	if _heals():
		_heal()
		return
	_show()
	if not _lowers():
		_page.sound(Gen4PartyPage.HEALED)
	_page.say(_used_text(mon), _done)


func _cures() -> Array:
	return CURES.keys().filter(func(cure: StringName) -> bool: return _does[cure])


func _heals() -> bool:
	return bool(_does[&"hp_restore"]) and _cures().size() in [0, CURES.size()]


func _lowers() -> bool:
	return Gen4MonItems.EVS.any(func(stat: StringName) -> bool: return int(_does[StringName("%s_evs" % stat)]) < 0)


func _used_text(mon: Dictionary) -> String: ## `BufferUsedItemMessage`, by the effects' own order.
	var cures: Array = _cures()
	if cures.size() == 1:
		return _filled(CURES[cures[0]])
	if cures.size() == CURES.size():
		return _filled(Entry.HEALTHY)
	if _does[&"heal_attract"]:
		return _filled(Entry.INFATUATION)
	for stat: int in Gen4MonItems.EVS.size():
		var change: int = _does[StringName("%s_evs" % Gen4MonItems.EVS[stat])]
		var name: String = _page.data.gen4_names(&"stat_names")[stat]
		if change > 0:
			return _filled(Entry.STAT_ROSE, name)
		if change < 0:
			var trained: bool = mon["evs"] != _before[2]
			return _filled(Entry.FRIENDLY + (0 if trained and int(mon["friendship"]) != int(_before[3]) else 1 if trained else 2), name)
	return _page.texts[Entry.PP_RESTORED if _does[&"pp_restore_all"] else Entry.NO_EFFECT]


func _heal() -> void:
	var mon: Dictionary = _page.mon()
	var gained: int = int(mon["hp"]) - int(_before[0])
	var entry: int = Entry.REGAINED if int(_before[0]) == 0 else Entry.HEALTHY if gained == 0 else Entry.HP_RESTORED
	var slot: int = _page.panels.at
	_page.panels.write(slot)
	_page.panels.recolour(slot)
	_page.sound(Gen4PartyPage.HEALED)
	_page.move_hp(slot, _say.bind(entry, _done, str(gained)))


func _choose_move(question: int) -> void:
	_page.choose_move(question, _boost)


func _boost(slot: int) -> void: ## The move whose PP the item is for; negative for none.
	if slot < 0:
		_page.prompt()
	elif Gen4MonItems.can_use(_page.data, _page.mon(), _item, slot):
		Gen4MonItems.use(_page.data, _page.mon(), _item, slot, int(_page.how.get("location", 0)))
		Gen4Bag.remove(_page.data, _page.state, _item)
		_page.sound(Gen4PartyPage.HEALED)
		_page.say(_page.texts[Entry.PP_RESTORED] if _does[&"pp_restore"] else _page.text(Entry.PP_RAISED, {HOLDER: _move_name(int(_page.mon()["moves"][slot]))}), _done)
	else:
		_say(Entry.NO_EFFECT, _done.bind(&"none"))


func revives_all() -> bool:
	return bool(_does.get(&"revive_all", false))


func revive_next(from: int) -> void: ## `PartyMenuCB_HandleSacredAsh`: each fainted one in turn.
	for slot: int in range(from, _page.party.size()):
		var mon: Dictionary = _page.party[slot]
		if int(mon["hp"]) == 0 and not bool(mon["egg"]):
			Gen4MonItems.use(_page.data, mon, _item)
			_page.move_cursor(slot)
			_page.panels.rest(true)
			_page.panels.write(slot)
			_page.panels.recolour(slot)
			_page.sound(Gen4PartyPage.HEALED)
			_page.move_hp(slot, _say.bind(Entry.REGAINED, revive_next.bind(slot + 1)))
			return
	if from == 0:
		_say(Entry.NO_EFFECT, _done.bind(&"none", -1))
	else:
		Gen4Bag.remove(_page.data, _page.state, _item)
		_done(&"used", -1)


# --- A new level --------------------------------------------------------------------------------------------

func _level_up() -> void:
	_show()
	_offered = Gen4Mon.moves_at_level(_page.data, int(_page.mon()["species"]), int(_page.mon()["level"]), int(_page.mon()["form"]))
	_say(Entry.LEVEL_UP, _show_gains, str(int(_page.mon()["level"])))


func _show_gains() -> void:
	_open_stats()
	for line: int in STAT_ORDER.size():
		var stat: int = STAT_ORDER[line]
		_stats.write(_page.letters(), _page.texts[Entry.STAT + line], 0, line * Gen4Font.HEIGHT)
		_stats.write_right(_page.letters(), _page.text(Entry.INCREASE, {0: str(int(_page.mon()["stats"][stat]) - int(_before[1][stat]))}), STATS_RIGHT, line * Gen4Font.HEIGHT)
	_page.wait_press(_show_new_stats)


func _open_stats() -> void:
	_stats = _page.framed(STATS, Gen4Window.Frame.SYSTEM)
	_stats.palette.put(_page.stage.colours.bytes, 0, Gen4Palette.ROW)


func _show_new_stats() -> void:
	_stats.fill_rect(NUMBERS, Gen4Font.PAPER)
	for line: int in STAT_ORDER.size():
		_stats.write_right(_page.letters(), _page.text(Entry.NEW_VALUE, {0: str(int(_page.mon()["stats"][STAT_ORDER[line]]))}), STATS_RIGHT, line * Gen4Font.HEIGHT)
	_page.wait_press(_close_stats)


func _close_stats() -> void:
	_stats.get_parent().remove_child(_stats)
	_stats.free()
	_learn_next()


func _learn_next() -> void:
	_offered = _offered.filter(func(move: Variant) -> bool: return int(move) not in _page.mon()["moves"])
	if _offered.is_empty():
		_evolve()
		return
	_move = int(_offered.pop_front())
	_taught = _learn_next
	if Gen4Mon.add_move(_page.data, _page.mon(), _move):
		_say(Entry.LEARNED_BY_LEVEL, _learn_next, _move_name(_move))
	else:
		_offer()


func _evolve() -> void:
	var row: Dictionary = Gen4Mon.level_evolution_row(_page.data, _page.mon(), bool(_page.how.get("day", true)), _page.party, int(_page.how.get("evolution_place", 0)))
	if row.is_empty():
		_done()
	else:
		_page.leave({"action": &"evolve", "slot": _page.panels.at, "item": _item, "species": int(row["target"]), "method": int(row["method"])})


# --- Teaching a move ----------------------------------------------------------------------------------------

func _knows(mon: Dictionary) -> bool:
	return not bool(mon["egg"]) and (mon["moves"] as Array).any(func(move: Variant) -> bool: return int(move) == _move)


func _can_learn(mon: Dictionary) -> bool:
	return not bool(mon["egg"]) and Gen4Mon.can_learn_machine(_page.data, int(mon["species"]), _machine(), int(mon["form"]))


func _machine() -> int:
	return _item - FIRST_MACHINE


func teach() -> void: ## `PartyMenuCB_TeachMove`.
	var mon: Dictionary = _page.mon()
	_taught = _done
	if _knows(mon):
		_say(Entry.KNOWS, _done.bind(&"none"), _move_name(_move))
	elif not _can_learn(mon):
		_say(Entry.NOT_COMPATIBLE, _done.bind(&"none"), _move_name(_move))
	elif Gen4Mon.add_move(_page.data, mon, _move):
		_spend_machine()
		_say(Entry.LEARNED, _done, _move_name(_move))
	else:
		_offer()


func _spend_machine() -> void:
	if _page.mode == Gen4PartyPage.Mode.TEACH:
		if _spends():
			Gen4Bag.remove(_page.data, _page.state, _item)
		_befriend(Gen4Mon.Friendship.LEARN_TMHM)


func _spends() -> bool: ## A machine is gone once it has taught.
	return _item < FIRST_HIDDEN_MACHINE


func _befriend(event: Gen4Mon.Friendship) -> void:
	Gen4Mon.adjust_friendship(_page.data, _page.mon(), event, int(_page.how.get("location", 0)), _page.state.random)


func _offer() -> void: ## It knows four moves: whether one makes way, and which.
	_page.ask(_filled(Entry.WANTS_MOVE, _move_name(_move)), _ask_forgotten, _ask_stop)


func _ask_stop() -> void:
	_page.ask(_filled(Entry.STOP, _move_name(_move)), _say.bind(Entry.NOT_LEARNED, _taught, _move_name(_move)), _offer)


func _ask_forgotten() -> void:
	_say(Entry.WHICH_FORGOTTEN, _page.leave_to.bind(Gen4SummaryPage.open_for.bind(_page.data, _page.state, {"list": _page.party, "at": _page.panels.at, "move": _move}), _forget), _move_name(_move))


func _forget(answer: Dictionary) -> void:
	var slot: int = int(answer.get("slot", -1))
	if slot < 0:
		_ask_stop()
	else:
		_say(Entry.FORGOT, _replace.bind(slot), _move_name(int(_page.mon()["moves"][slot])))


func _replace(slot: int) -> void:
	Gen4Mon.replace_move(_page.data, _page.mon(), slot, _move)
	_spend_machine()
	_say(Entry.LEARNED, _taught, _move_name(_move))


# --- Held items ---------------------------------------------------------------------------------------------

func _after_holding() -> void:
	if _page.mode == Gen4PartyPage.Mode.GIVE:
		_done(&"given")
	else:
		_page.prompt()


func _hold(item: int, entry: int, then: Callable, thing: String = "", other: String = "") -> void: ## With what is said of it.
	var mon: Dictionary = _page.mon()
	var giratina: bool = int(mon["species"]) == Gen4Mon.GIRATINA
	var form: int = int(mon.get("form", 0))
	mon["item"] = item
	_show() # Still in its old form.
	if not giratina or not bool(_page.how.get("distortion_world", false)):
		_update_form(mon)
	_say(entry, _change_form.bind(then) if giratina and int(mon.get("form", 0)) != form else then, thing, other)


func _update_form(mon: Dictionary) -> void:
	Gen4Mon.update_held_form(_page.data, mon)


func _change_form(then: Callable) -> void:
	_page.close_box()
	_changing = Gen4PartyFormChange.new(_page, _say.bind(Entry.CHANGED_FORM, then))
	_page.run(_changing.step)


func give(item: int) -> void: ## `ProcessItemApplication`.
	var held: int = int(_page.mon()["item"])
	_item = item
	if _page.how.has("from_box"):
		_from_mailbox(int(_page.how["from_box"]))
	elif item == Gen4Mon.GRISEOUS_ORB and int(_page.mon()["species"]) != Gen4Mon.GIRATINA:
		_say(Entry.CANNOT_HOLD, _after_holding, _item_name(item, true))
	elif Gen4Bag.is_mail(_page.data, held):
		_say(Entry.REMOVE_MAIL, _after_holding)
	elif held != 0:
		_page.ask(_filled(Entry.SWITCH_ITEMS, _item_name(held, true)), _swap.bind(held), _after_holding)
	elif Gen4Bag.is_mail(_page.data, item):
		_done(&"write_mail")
	else:
		Gen4Bag.remove(_page.data, _page.state, item)
		_hold(item, Entry.GIVEN, _after_holding, _item_name(item))


func _from_mailbox(slot: int) -> void: ## `PartyMenu_GiveMail`
	if int(_page.mon()["item"]) != 0:
		_say(Entry.HOLDS_SOMETHING, _done.bind(&"none"))
		_page.panels.rest(false)
		return
	Gen4Mail.from_box(_page.state, slot, _page.mon())
	_hold(int(_page.mon()["item"]), Entry.FROM_MAILBOX, _done.bind(&"given"))
	_page.panels.rest(false)


func hold_letter() -> void: ## The one just written, `letter` of [member Gen4PartyPage.how], on the item it was opened with.
	var held: int = int(_page.mon()["item"])
	Gen4Bag.remove(_page.data, _page.state, _item)
	if held != 0:
		Gen4Bag.add(_page.data, _page.state, held)
	_page.mon()["mail"] = String(_page.how["letter"])
	_hold(_item, Entry.REPLACED if held != 0 else Entry.GIVEN, _after_holding, _item_name(held if held != 0 else _item), _item_name(_item))


func _swap(held: int) -> void: ## The one given leaves the bag first, which can make the room the other needs.
	Gen4Bag.remove(_page.data, _page.state, _item)
	if not Gen4Bag.add(_page.data, _page.state, held):
		Gen4Bag.add(_page.data, _page.state, _item)
		_say(Entry.BAG_FULL, _after_holding)
	elif Gen4Bag.is_mail(_page.data, _item):
		Gen4Bag.add(_page.data, _page.state, _item)
		Gen4Bag.remove(_page.data, _page.state, held)
		_done(&"write_mail")
	else:
		_hold(_item, Entry.REPLACED, _after_holding, _item_name(held), _item_name(_item))


func take() -> void:
	var held: int = int(_page.mon()["item"])
	if held == 0:
		_say(Entry.HOLDS_NOTHING, _page.prompt)
	elif Gen4Bag.add(_page.data, _page.state, held):
		_hold(0, Entry.RECEIVED, _page.prompt, _item_name(held))
	else:
		_say(Entry.BAG_FULL, _page.prompt)


func take_mail() -> void:
	_page.ask(_page.texts[Entry.SEND_MAIL], _send_mail, _page.ask.bind(_page.texts[Entry.MAIL_LOST], _lose_mail, _page.prompt))


func _send_mail() -> void:
	if Gen4Mail.to_box(_page.state, _page.mon()):
		_hold(0, Entry.MAIL_SENT, _page.prompt)
	else:
		_say(Entry.MAILBOX_FULL, _page.prompt)


func _lose_mail() -> void:
	if Gen4Bag.add(_page.data, _page.state, int(_page.mon()["item"])):
		Gen4Mail.take(_page.mon())
		_hold(0, Entry.MAIL_TAKEN, _page.prompt)
	else:
		_say(Entry.BAG_FULL, _page.prompt)
