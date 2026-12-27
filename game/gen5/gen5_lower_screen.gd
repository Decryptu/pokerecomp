class_name Gen5LowerScreen
extends RefCounted

## What the lower screen shows while one walks through Unova: nothing yet, the C-Gear, the menu of the X
## button with the pages it opens, or the report. [method take] hears the field's rows about it, and
## [member answer] is what the last of them answers once [method busy] is over.

enum View { NONE, BLANK, MENU, REPORT }
const BLANK_ARCHIVE: StringName = &"c_gear"
const BLANK_LAYER: int = 2
const BLANK: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [7, 3, 13, 6], Gen5Layout.SECOND: [2, 3, 0, 1]} ## Tiles, map, and the colours of a boy and a girl.
const DARK_STEPS: int = 6 ## Around a page.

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
var _next := Callable() ## Draws the view that comes, once this one is dark.
var _open: bool = false ## The menu, or what it leads to.
var _mart: Gen5Mart ## On the upper screen.
var _team: Gen5TeamChoice


func _init(over: Gen4Page, from: Gen5Field) -> void:
	page = over
	field = from
	_menus = Gen5FieldMenus.new(self)
	_rest()


func busy() -> bool:
	return _open or _question != null or _mart != null or _team != null or _next.is_valid()


func closed() -> bool:
	return not _open


func take(row: Dictionary) -> bool: ## Whether [param row] is about this screen.
	match String(row["kind"]):
		"menu" when row["screen"] == &"menu":
			open_menu()
		"lower_screen":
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


func open_menu() -> void:
	asked = {}
	answer = null
	_open = true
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
	_report = null
	_menu = null
	page.bottom.clear()


func _rest() -> void:
	_clear()
	view = View.BLANK
	draw_plate(page, field.state.gender)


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
			page.fade(0, Gen4Page.DARK, DARK_STEPS, 1, _leave_for.bind(wish))


func _leave_for(action: StringName) -> void:
	_menu = null
	_menus.open(action)


func come_back(to_menu: bool) -> void: ## From a page, in the dark.
	if to_menu:
		_show_menu(false)
	else:
		_finish()
		_rest()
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
	page = null
	field = null
