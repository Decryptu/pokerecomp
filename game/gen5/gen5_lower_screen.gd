class_name Gen5LowerScreen
extends RefCounted
## What the lower screen shows on the field: the C-Gear, the menu of the X button and its pages, or the report.

enum View { NONE, BLANK, GEAR, MENU, SHORTCUTS, REPORT, QUESTION, DOWSING, MISSION, LOG }
const NO_GEAR: Array[int] = [52, 75, 76] ## Zones where it is not seen: far above the ground, and the Battle Subway's trains;
const NO_SECOND_GEAR := Vector2i(279, 288) ## in the sequels also the Entralink and its forest, first and last.
const BLANK_ARCHIVE: StringName = &"c_gear"
const BLANK_LAYER: int = 2
const BLANK: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [7, 3, 13, 6], Gen5Layout.SECOND: [2, 3, 0, 1]} ## Tiles, map, a boy's colours, a girl's.
const DARK_STEPS: int = 6 ## Around a page.
const WARNING_LAYER: int = 1

var page: Gen4Page
var field: Gen5Field
var keep := Callable() ## Writes the journey to the disk: `() -> bool`.
var head := Callable() ## Where the player's head is on the upper screen, for the book of the saving: `() -> Vector2`.
var taken: bool = false ## Another journey is on the disk, which is not written over.
var asked: Dictionary = {} ## What the menu wants of the field: `{use, slot, item}` or `{script}`; empty if it was only closed.
var answer: Variant = null
var view: View = View.NONE
var _menu: Gen5FieldMenu
var _menus: Gen5FieldMenus
var _from: StringName = Gen5FieldMenu.NONE
var by_pen: bool = true ## The menu was last used with it.
var _report: Gen5SaveReport
var _question: Gen5SaveQuestion
var _gear: Gen5GearView
var _log: Gen5LogView ## In the C-Gear's place: of a mission,
var _logs: bool = false ## or the Tag Log, till the player leaves it.
var _dowsing: Gen5Dowsing
var _power: Gen5GearQuestion
var _warning: Gen5Window ## On the upper screen.
var _awaited: bool = false ## The C-Gear is, by a script, as it starts.
var _next := Callable() ## Draws the view that comes, once this one is dark.
var _open: bool = false ## The menu, or what it leads to.
var _shortcuts: Gen5ShortcutMenu ## On the upper screen.
var _shortcut_place := Vector2i.ZERO
var _home: View = View.NONE ## Where a page goes back to: the menu, the shortcuts or, with neither, the field.
var _mart: Gen5Mart ## On the upper screen.
var _team: Gen5TeamChoice


func _init(over: Gen4Page, from: Gen5Field) -> void:
	page = over
	field = from
	_menus = Gen5FieldMenus.new(self)
	_rest()


func busy() -> bool:
	return _open or _awaited or _question != null or _mart != null or _team != null or _next.is_valid()


func closed() -> bool:
	return not _open


func take(row: Dictionary) -> bool: ## Whether [param row] is about this screen.
	match String(row["kind"]):
		"menu" when row["screen"] == &"menu":
			open_menu()
		"menu" when row["screen"] == &"gear":
			_begin()
		"menu" when row["screen"] == &"shortcuts":
			_open_shortcuts()
		"c_gear":
			answer = 1
			_awaited = true
			field.dowses = false
			_change(_rest)
		"c_gear_warning":
			_warn(row["shown"])
		"lower_screen":
			if not row.get("on", true):
				Gen5Gear.new(field.state).on = false
			field.dowses = false
			_change(_show_report if row.get("shows", "") == "report" else _rest)
		"save":
			_save_for_script()
		"shop":
			_mart = Gen5Mart.new(page, row["goods"], field)
			answer = null
		"team_select":
			_team = Gen5TeamChoice.new(page, field.state, row["able"])
		_:
			return false
	return true


func _open_shortcuts() -> void: ## With only one, what it stands for.
	_begin()
	var listed: Array[int] = Gen5Shortcuts.listed(field.state)
	if listed.size() == 1:
		_menus.pick(listed[0] as Gen5Shortcuts.Kind)
	else:
		_home = View.SHORTCUTS
		_shortcuts = Gen5ShortcutMenu.new(page, field.state, _shortcut_place, true)
		page.sound(Gen5ShortcutMenu.HEARD_CHOICE)


func _step_shortcuts(pad: Gen4Pad) -> void:
	var chosen: int = _shortcuts.step(pad)
	if _shortcuts.heard != &"":
		page.sound(_shortcuts.heard)
	if chosen == Gen5ShortcutMenu.CANCEL:
		settle({})
	elif chosen != Gen5ShortcutMenu.NOTHING:
		_menus.pick(chosen as Gen5Shortcuts.Kind)


func _close_shortcuts() -> void:
	if _shortcuts != null:
		_shortcut_place = _shortcuts.place
		_shortcuts.close()
		_shortcuts = null


func settle(wish: Dictionary) -> void: ## The field goes on without a page having been open, and does what is wished.
	_close_shortcuts()
	asked = wish
	_finish()


func open_dark(then: Callable) -> void: ## Goes dark for a page that [param then] opens.
	page.fade(0, Gen4Page.DARK, DARK_STEPS, 1, func() -> void:
		_close_shortcuts()
		_clear()
		then.call())


func _begin() -> void:
	_home = View.NONE
	asked = {}
	answer = null
	_open = true


func open_menu() -> void:
	_begin()
	_home = View.MENU
	_from = Gen5FieldMenu.NONE
	by_pen = true
	_change(_show_menu.bind(true))


func _change(draw: Callable) -> void: ## `FieldSubscreen_RequestChange`: a step in the dark between the two.
	_clear()
	_next = draw


func _clear() -> void:
	if _question != null:
		_question.close()
	_question = null
	if _power != null:
		_power.close()
	_power = null
	if _gear != null:
		_gear.close()
	_gear = null
	if _log != null:
		_log.close()
	_log = null
	_dowsing = null
	_report = null
	_menu = null
	page.bottom.clear()


func _rest() -> void:
	_clear()
	view = _at_rest()
	if view == View.DOWSING:
		_dowsing = Gen5Dowsing.new(page, field)
		return
	if view == View.BLANK:
		draw_plate(page, field.state.gender)
		return
	if view in [View.MISSION, View.LOG]:
		_logs = view == View.LOG
		_log = (Gen5TagLog if _logs else Gen5MissionView).new(page, field, not field.idle())
		return
	var kind: GDScript = Gen5GearTiles if field.family == Gen5Layout.FIRST else Gen5GearPanels
	_gear = kind.new(page, field.state, field.clock.now, Gen5Gear.new(field.state).comes_on(), not field.idle())


func _at_rest() -> View:
	if field.dowses:
		return View.DOWSING
	if not has_gear():
		return View.BLANK
	if field.funfest.running() and field.funfest.on.since >= 0:
		return View.MISSION
	return View.LOG if _logs else View.GEAR


func has_gear() -> bool:
	if field.zone in NO_GEAR or field.family == Gen5Layout.SECOND and field.zone >= NO_SECOND_GEAR.x and field.zone <= NO_SECOND_GEAR.y:
		return false
	return Gen5Gear.new(field.state).owned


static func draw_plate(on: Gen4Page, gender: int, number: int = BLANK_LAYER) -> void: ## The C-Gear's, with nothing on it.
	var members: Array = BLANK[Gen5Layout.family(on.data.id)]
	on.bottom.colours.load(on.files, BLANK_ARCHIVE, members[2 + gender])
	on.bottom.layer(number).load_tiles(on.files, BLANK_ARCHIVE, members[0])
	on.bottom.layer(number).load_map(on.files, BLANK_ARCHIVE, members[1])


func _show_menu(rolls: bool) -> void:
	_clear()
	view = View.MENU
	_menu = Gen5FieldMenu.new(page, field.state, Gen5FieldMenu.listed(field.state, field.zone in Gen5FieldUses.HALLS), _from, rolls)
	_menu.info.now = field.clock.now
	_menu.by_pen = by_pen


func _show_power() -> void:
	_clear()
	view = View.QUESTION
	draw_plate(page, field.state.gender)
	_power = Gen5GearQuestion.new(page, field.state)


func _warn(shown: bool) -> void:
	Gen4Talk.drop(_warning)
	_warning = null
	if shown:
		var text: String = Gen5GearQuestion.texts_of(page.data)[Gen5GearQuestion.Words.WARNING]
		_warning = Gen5GearQuestion.open_box(page.top, page.data, WARNING_LAYER, Gen5GearQuestion.BIG_BOX, text)


func _show_report() -> void:
	_clear()
	view = View.REPORT
	_report = Gen5SaveReport.new(page, field)


func _show_save() -> void:
	_show_report()
	_ask_to_save()


func _ask_to_save() -> void:
	_question = Gen5SaveQuestion.new(page, field, _report, keep, taken, head)


func _save_for_script() -> void: ## The report is there already, and the script has asked.
	answer = null
	if _report == null:
		_clear()
		_show_report()
	_ask_to_save()
	_question.begin()


func step(pad: Gen4Pad) -> void:
	if _next.is_valid():
		var draw: Callable = _next
		_next = Callable()
		draw.call()
		return
	if _shortcuts != null:
		_step_shortcuts(pad)
	if _mart != null:
		_step_mart(pad)
	if _team != null:
		_step_team(pad)
	if _report != null:
		_report.step()
	if _question != null:
		_question.step(pad)
		if _question != null and _question.told != null:
			_after_save(_question.told)
	elif _menu != null:
		_step_menu(pad)
	elif _power != null:
		_power.step(pad)
		if _power.done:
			_end()
	elif view in [View.GEAR, View.BLANK, View.DOWSING, View.MISSION, View.LOG]:
		_step_gear(pad)


func _step_gear(pad: Gen4Pad) -> void:
	if _at_rest() != view:
		_change(_rest)
		return
	if _dowsing != null:
		field.dowses = not _dowsing.step(pad, field.idle()) and field.dowses
		return
	if _log != null:
		_step_log(pad)
		return
	_awaited = _awaited and _gear != null and not _gear.comes
	if _gear == null:
		return
	if _gear.starts and not _awaited and field.idle() and pad.touched:
		_rest()
	_gear.step(pad, field.idle())
	if _gear.touched != &"" and field.idle():
		field.uses.open(&"gear")
	elif _open and _gear.wish != &"":
		_open_gear(_gear.wish)


func _step_log(pad: Gen4Pad) -> void:
	_log.step(pad, field.idle())
	if _log.touched != &"" and field.idle():
		field.uses.open(&"gear")
	elif _open and _log.wish != &"":
		var wish: StringName = _log.wish
		_log.wish = &""
		if wish == &"powers":
			open_dark(_menus.open.bind(wish))
		else:
			_logs = false
			settle({"retires": true} if wish == &"quit" else {})


func _open_gear(wish: StringName) -> void:
	_gear.wish = &""
	match wish:
		Gen5GearView.POWER:
			_change(_show_power)
		&"log" when field.family == Gen5Layout.SECOND:
			_logs = true
			settle({})
		_:
			open_dark(_menus.open.bind(wish))


func _step_mart(pad: Gen4Pad) -> void:
	_mart.step(pad)
	if _mart.done:
		_mart.close()
		_mart = null
		answer = 0


func _step_team(pad: Gen4Pad) -> void:
	_team.step(pad)
	if _team.answer != Gen4List.NOTHING:
		answer = _team.answer
		_team = null


func _step_menu(pad: Gen4Pad) -> void:
	var wish: StringName = _menu.step(pad)
	if wish == Gen5FieldMenu.NONE:
		return
	_from = wish
	by_pen = _menu.by_pen
	match wish:
		Gen5FieldMenu.CLOSE:
			_end()
		&"save":
			_change(_show_save)
		&"retire":
			asked = {"script": Gen5FieldMenus.RETIRE_SCRIPT}
			_end()
		_:
			open_dark(_menus.open.bind(wish))


func come_back(home: bool) -> void: ## From a page, in the dark: to where it was opened, or to the field.
	if home and _home == View.MENU:
		_show_menu(false)
	else:
		_rest()
		if home and _home == View.SHORTCUTS and not Gen5Shortcuts.listed(field.state).is_empty():
			_shortcuts = Gen5ShortcutMenu.new(page, field.state, _shortcut_place, false)
		else:
			_finish()
	page.fade(Gen4Page.DARK, 0, DARK_STEPS)


func _end() -> void:
	_finish()
	_change(_rest)


func _finish() -> void:
	Gen5FieldMenu.uncover(page)
	_open = false
	answer = null if asked.is_empty() else asked


func _after_save(told: Gen5SaveQuestion.Told) -> void:
	_question.close()
	_question = null
	if not _open:
		answer = int(told == Gen5SaveQuestion.Told.SAVED)
	elif told == Gen5SaveQuestion.Told.BACK:
		_change(_show_menu.bind(false))
	else:
		_end()


func leave() -> void: ## Before another page takes both screens; [method _rest] is drawn again by [method come_back].
	_clear()
	view = View.NONE


func close() -> void:
	if _mart != null:
		_mart.close()
	_mart = null
	if _team != null:
		_team.close()
	_team = null
	leave()
	_warn(false)
	page = null
	field = null
