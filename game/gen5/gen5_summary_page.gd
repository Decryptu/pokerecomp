class_name Gen5SummaryPage
extends Gen4Page

## Unova's summary of a Pokémon (`pokemon_status.c`): who it is, its stats and moves, and its ribbons.
##
## [param how] has the `list` in place of the party, `at`, the `page` to open, `locked` when nothing may be changed, `menu`
## under the field menu, which X leaves, and `move`, a new move that wants a place, 0 when one is only to be deleted. It
## answers `{"at"}`, with `"slot"`, -1 for none, when a move was asked, and `"action": &"closed"` for X.

enum Page { INFO, SKILLS, RIBBONS }
const SHORTCUTS: Array[Gen5Shortcuts.Kind] = [Gen5Shortcuts.Kind.SUMMARY, Gen5Shortcuts.Kind.SKILLS, Gen5Shortcuts.Kind.RIBBONS]
const REPEAT: int = 3
const NEXT_SOUND: StringName = &"SEQ_SE_SYS_37"
const PAGE_SOUND: StringName = &"SEQ_SE_SYS_38"
const ALONE: Array[Gen5TouchBar.Round] = [Gen5TouchBar.Round.UP, Gen5TouchBar.Round.DOWN, Gen5TouchBar.Round.RETURN]

var state: Gen4State
var how: Dictionary
var list: Array
var at: int
var page: int
var view: Gen5SummaryView
var info: Gen5SummaryInfo
var skill: Gen5SummarySkill
var ribbons: Gen5SummaryRibbons
var _shown: Vector2i = -Vector2i.ONE ## The page and the Pokémon.
var _backs: Dictionary = {} ## The Pokémon left with their back to the player, by place; the save has those of the party.
var _buttons_off: bool = false
var _waits: Dictionary = {} ## What it answers when the button's motion ends.


func _init(game_data: GameData, game_state: Gen4State, options: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	how = options
	list = how.get("list", state.party)
	at = clampi(int(how.get("at", 0)), 0, maxi(list.size() - 1, 0))
	if is_same(list, state.party):
		_backs = state.extra.get_or_add("summary_backs", {})
	view = Gen5SummaryView.new(self)
	view.bar.apart = ALONE
	info = Gen5SummaryInfo.new(view, state)
	skill = Gen5SummarySkill.new(view, self)
	skill.locked = bool(how.get("locked", false))
	skill.forgets = how.has("move")
	skill.wanted = int(how.get("move", 0))
	ribbons = Gen5SummaryRibbons.new(view, self)
	page = Page.SKILLS if skill.forgets else int(how.get("page", Page.INFO))
	if page not in _pages(mon()):
		page = Page.INFO
	_redraw()
	fade(DARK, 0)


func mon() -> Dictionary:
	return list[at]


func _pages(whose: Dictionary) -> Array:
	if bool(whose["egg"]):
		return [Page.INFO]
	return [Page.INFO, Page.SKILLS] if Gen5SummaryRibbons.listed(files, whose).is_empty() else Page.values()


func _in_menu() -> bool:
	return bool(how.get("menu", false))


func _redraw() -> void:
	match _shown.x:
		Page.INFO:
			info.close()
		Page.SKILLS:
			skill.close()
		Page.RIBBONS:
			ribbons.close()
	var other: bool = _shown.y != at
	if other:
		_remember_side()
		view.show_mon(mon(), not bool(_backs.get(str(at), false)))
		if not bool(mon()["egg"]):
			sounds.append({"kind": "cry", "species": int(mon()["species"]), "form": int(mon()["form"])})
	match page:
		Page.INFO:
			info.open(mon())
		Page.SKILLS:
			skill.open(mon())
		Page.RIBBONS:
			ribbons.open(mon())
	_shown = Vector2i(page, at)
	view.bar.checked = Gen5Shortcuts.has(state, SHORTCUTS[page])
	_buttons_off = _looking()
	_show_buttons()


func _remember_side() -> void:
	if _shown.y >= 0:
		_backs[str(_shown.y)] = not view.picture.front


func _show_buttons() -> void:
	view.show_buttons(not _buttons_off, _in_menu())
	if not _buttons_off:
		view.show_pages(page, _pages(mon()))
	view.bar.enable(Gen5TouchBar.Round.UP, _next(-1) >= 0)
	view.bar.enable(Gen5TouchBar.Round.DOWN, _next(1) >= 0)


func _next(by: int) -> int:
	var to: int = at
	while true:
		to = Gen4SummaryRules.next_mon(list, to, by, page == Page.INFO)
		if to < 0 or page != Page.RIBBONS or Page.RIBBONS in _pages(list[to]):
			return to
	return -1


func finish(answer: Dictionary = {}) -> void:
	_remember_side()
	super(answer)


func _looking() -> bool: ## At a move or a ribbon, which leaves only the way back.
	return page == Page.SKILLS and skill.looking or page == Page.RIBBONS and ribbons.looking


# --- What the player does -------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	pad.repeat_every(REPEAT, REPEAT * 2)
	view.step(pad)
	top.step_sprites()
	bottom.step_sprites()
	if not _waits.is_empty():
		view.bar.step(pad, false)
		if not view.bar.flashing() and not fading():
			leave(_waits)
		return
	if view.changing():
		view.bar.step(pad, false)
		return
	_step_marks(pad)
	if _looking():
		_step_looking(pad)
	elif not _step_buttons(pad):
		_step_page(pad)


func _step_page(pad: Gen4Pad) -> void:
	match page:
		Page.SKILLS:
			skill.step(pad, false)
		Page.RIBBONS:
			ribbons.step(pad, false)
	if _looking() != _buttons_off:
		_buttons_off = _looking()
		_show_buttons()


func _step_looking(pad: Gen4Pad) -> void:
	view.bar.step(pad, false)
	var back: bool = view.bar.touched(pad, Gen5TouchBar.Round.RETURN)
	if back or pad.hit(PokeButton.B):
		view.bar.flash(Gen5TouchBar.Round.RETURN)
	if page == Page.SKILLS:
		skill.step(pad, back)
	else:
		ribbons.step(pad, back)
	if skill.chosen != Gen5SummarySkill.UNDECIDED:
		_waits = {"at": at, "slot": skill.chosen}
	elif not _looking():
		_buttons_off = false
		_show_buttons()


func _step_buttons(pad: Gen4Pad) -> bool: ## Whether one was heard.
	var bar: Gen5TouchBar = view.bar
	var turned: int = int(pad.again(PokeButton.RIGHT)) - int(pad.again(PokeButton.LEFT))
	var to: int = view.page_under(pad)
	if to < 0 and turned != 0:
		to = page + turned
	if pad.again(PokeButton.DOWN) or bar.touched(pad, Gen5TouchBar.Round.DOWN):
		return _turn_to(_next(1), Gen5TouchBar.Round.DOWN)
	if pad.again(PokeButton.UP) or bar.touched(pad, Gen5TouchBar.Round.UP):
		return _turn_to(_next(-1), Gen5TouchBar.Round.UP)
	if to >= 0 and to != page and to in _pages(mon()):
		page = to
		sound(PAGE_SOUND)
		view.change_page(_redraw)
		return true
	if turned != 0 and to not in _pages(mon()) and _turn_past(turned):
		return true
	if pad.hit(PokeButton.B) or bar.touched(pad, Gen5TouchBar.Round.RETURN):
		sound(&"SEQ_SE_CANCEL1")
		bar.flash(Gen5TouchBar.Round.RETURN)
		_waits = {"at": at}
		return true
	match bar.step(pad):
		Gen5TouchBar.Round.CLOSE:
			leave({"at": at, "action": &"closed"})
		Gen5TouchBar.Round.CHECK:
			Gen5Shortcuts.put(state, SHORTCUTS[page], bar.checked)
	if bar.heard != &"":
		sound(bar.heard)
	return bar.pushing() or bar.heard != &""


func _turn_past(by: int) -> bool: ## The mods' pages stand between the last and the first.
	return Gen4SummaryExtra.between(self, mon(), by, func() -> void:
		page = _pages(mon())[0 if by > 0 else -1] as Page
		_redraw(), Gen5SummaryExtra)


func _turn_to(to: int, button: Gen5TouchBar.Round) -> bool:
	if to < 0:
		return false
	at = to
	sound(NEXT_SOUND)
	_redraw()
	view.bar.flash(button)
	return true


func _step_marks(pad: Gen4Pad) -> void:
	var mark: int = -1 if skill.locked else view.mark_under(pad)
	if mark >= 0:
		mon()["markings"] = int(mon()["markings"]) ^ 1 << mark
		view.show_marks(mon())
