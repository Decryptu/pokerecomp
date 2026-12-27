class_name Gen5TeamChoice
extends RefCounted

## Which team enters a facility, the party or the Battle Box (`party_select_list.c`): the question on the upper
## screen, a list of the two, and above it who is in the one that the cursor is on.

enum Choice { PARTY, BATTLE_BOX, CANCEL, NEITHER } ## The last for a team that may not enter.
enum Text { PARTY, BATTLE_BOX, CANCEL, ASK, LEVEL }
const BANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 84, Gen5Layout.SECOND: 104}
const LIST_AREA := Rect2i(18, 11, 13, 6)
const LIST_LINE: int = 16
const TEAM_AREA := Rect2i(1, 2, 30, 6)
const TEAM: StringName = &"team"
const APART: int = 40 ## Pixels between two of a team.
const ICON_AT := Vector2i(24, 32)
const HELD_AT := Vector2i(32, 40)
const SIGN_AT := Vector2i(31, 16)
const LEVEL_Y: int = 32
const LAYER: int = 0

var answer: int = Gen4List.NOTHING ## A [enum Choice], once made.
var _page: Gen4Page
var _teams: Array
var _able: Array
var _texts: PackedStringArray
var _talk: Gen5Talk
var _icons: Array[Gen4Sprite] = []
var _colours := Gen4Palette.new(Gen4Palette.ROW * 3)
var _held_colours := Gen4Palette.new(Gen4Palette.ROW)
var _asked: bool = false


func _init(page: Gen4Page, state: Gen5State, able: Array) -> void:
	_page = page
	_teams = [state.party, state.extra.get("battle_box", [])]
	_able = able
	_texts = page.data.gen4_text(BANKS[Gen5Layout.family(page.data.id)])
	_colours.put(Gen5Pics.icon_colours(page.data))
	Gen5Common.load_colours(page.data, _held_colours, Gen5Common.Icons.HELD, 0)
	_talk = Gen5Talk.new(page, state.options)
	_talk.inform(_texts[Text.ASK], Gen5Talk.Place.BOTTOM)


func step(pad: Gen4Pad) -> void:
	_talk.step(pad)
	if _talk.busy():
		return
	if not _asked:
		_asked = true
		var rows: Array = [Choice.PARTY, Choice.BATTLE_BOX, Choice.CANCEL].map(func(choice: Choice) -> Array: return [_texts[choice], choice])
		_talk.choose(rows, {"area": LIST_AREA, "line": LIST_LINE, "pointed": _show_team})
	elif _talk.answer != Gen4List.NOTHING:
		answer = Choice.CANCEL if _talk.answer == Gen4List.CANCEL else _talk.answer as Choice
		if answer != Choice.CANCEL and not _able[answer]:
			answer = Choice.NEITHER
		close()


func _show_team(choice: int) -> void:
	_drop_icons()
	if choice >= _teams.size():
		_talk.close_window(TEAM)
		return
	var window: Gen5Window = _talk.panel(TEAM, TEAM_AREA, "")
	var team: Array = _teams[choice]
	for slot: int in team.size():
		_show_icons(team[slot], slot * APART)
		if not team[slot]["egg"]:
			_write(window, team[slot], slot * APART)


func _show_icons(mon: Dictionary, x: int) -> void:
	var data: GameData = _page.data
	var gender: int = Gen4Mon.gender(data, mon)
	var egg: bool = mon["egg"]
	var icon: Gen4Sprite = _icon(_colours, ICON_AT + Vector2i(x, 0), 1)
	icon.row = Gen5Pics.icon_row(data, int(mon["species"]), gender, int(mon["form"]), egg)
	icon.show_cells(Gen5Pics.icon(data, int(mon["species"]), gender, int(mon["form"]), egg), 0)
	var item: int = int(mon["item"])
	if item != 0:
		_icon(_held_colours, HELD_AT + Vector2i(x, 0), 0).show_cells(Gen5Common.cells(data, Gen5Common.Icons.HELD), int(Gen4Bag.is_mail(data, item)))


func _write(window: Gen5Window, mon: Dictionary, x: int) -> void:
	var data: GameData = _page.data
	window.write(Gen5Font.of(data, Gen5Font.MEDIUM), Gen4Text.filled(_texts[Text.LEVEL], {0: str(mon["level"])}), x, LEVEL_Y)
	if not Gen4PartyPanels.shows_gender(data, mon):
		return
	var gender: int = Gen4Mon.gender(data, mon)
	var usual := Vector2i(window.ink, window.shadow)
	window.colours(Gen5PartyPanels.INKS[gender].x, Gen5PartyPanels.INKS[gender].y, window.paper)
	window.write(Gen5Font.of(data), Gen5PartyPanels.SIGNS[gender], x + SIGN_AT.x, SIGN_AT.y)
	window.colours(usual.x, usual.y, window.paper)


func _icon(colours: Gen4Palette, at: Vector2i, order: int) -> Gen4Sprite:
	var out := Gen4Sprite.new()
	out.palette = colours
	out.position = at
	out.z_index = Gen4Surface.depth(LAYER, order)
	_page.top.add_child(out)
	_icons.append(out)
	return out


func _drop_icons() -> void:
	for icon: Gen4Sprite in _icons:
		Gen4Talk.drop(icon)
	_icons.clear()


func close() -> void:
	_drop_icons()
	_talk.close()
