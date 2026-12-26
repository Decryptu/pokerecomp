class_name Gen4HeartGoldStartMenuFlow
extends Gen4FieldMenus

## HeartGold's START menu and the pages it opens (`start_menu.c`). What was opened with the pen goes
## back to the field, what was opened with the buttons to the menu.

const PC: int = 2010 ## `std_pokecenter_pc`
const RETIRE: Dictionary = {Gen4HeartGoldStartMenuRules.Kind.SAFARI: 8806, Gen4HeartGoldStartMenuRules.Kind.CONTEST: 10404, Gen4HeartGoldStartMenuRules.Kind.PARK: 4}
const RINGS_ON: Array[StringName] = [Gen4StartMenu.CLOSE, &"save", &"pokegear"] ## The phone does not stop for these.

var _by_pen: bool = false
var _saves: bool = false ## The save screen is up, under the menu's band.


func show() -> void:
	if _page().lower.turns_back(show):
		return
	var wish: StringName = _page().lower.chosen
	_page().lower.chosen = &""
	_menu = Gen4HeartGoldStartMenu.new(_page(), _from if wish == &"" else wish, _more())
	if wish != &"":
		(_menu as Gen4HeartGoldStartMenu).touched = true
		_page().sound(&"SEQ_SE_DP_SELECT")
		_from = wish
		_act(wish)


func _more() -> Array: ## HOME first: only four rows are seen at once.
	return [{"action": Gen4StartMenu.LAUNCHER, "label": Gen4StartMenu.LAUNCHER_LABEL, "icon": &"retire"}] + Gen4Mods.start_rows(_page().field)


func _act(wish: StringName) -> void:
	_by_pen = (_menu as Gen4HeartGoldStartMenu).touched
	if wish not in RINGS_ON:
		_page().field.rings.stop()
	super(wish)


func step(pad: Gen4Pad) -> void:
	if not _saves:
		super(pad)
	elif not _page().lower.saving():
		_saves = false
		_drop()
		if _by_pen:
			_end()
		else:
			show()


func _save() -> void: ## `Task_StartMenu_HandleSelection_Save`
	_saves = true
	_page().lower.save()


func _script(what: StringName) -> int:
	return PC if what == &"pc" else RETIRE[Gen4HeartGoldStartMenuRules.kind(_page().state, _page().field.map)]


func _back(answer: Dictionary) -> void:
	if not _by_pen:
		super(answer)
		return
	_page().field.loader.come_back()
	_page().fade(Gen4Page.DARK, 0, 6, 1, _page().answer)
