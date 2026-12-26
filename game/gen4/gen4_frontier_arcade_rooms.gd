class_name Gen4FrontierArcadeRooms
extends Gen4FrontierHallRooms
## The Battle Arcade's own commands in its rooms (`frscrcmd_battle_arcade.c`).

const Ask = Gen4FrontierArcade.Ask
const Event = Gen4FrontierArcade.Event
const NOTHING: int = -1
const SPOTS: int = 16 ## In [code]arcade_prizes[/code]: where four icons of each side stand on the screen's edges,
const SCREENS: int = 178 ## and the tiles, map and colours of each event.
const HELD := Vector2i(8, 4) ## From the icon.
const ICONS: int = 0x100 ## Their numbers among the room's objects, those of the items they hold next.
const ITEMS: int = 0x110
const SIDE: int = 8
const ICON_ORDER := Vector2i(2, 200) ## The priority and the place in it of an icon and of an item.
const ITEM_ORDER := Vector2i(1, 99)
const DIMMED: Array[int] = [15 * Gen4Palette.ROW, 9 * Gen4Palette.ROW] ## Colours of the corridor and of the battle room.

var arcade: Gen4FrontierArcade
var _icon_colours := Gen4Palette.new()
var _item_colours := Gen4Palette.new()
var _table: PackedByteArray


func _init(over: Gen4FrontierPage) -> void:
	super(over)
	arcade = Gen4FrontierArcade.new(page.data, page.state)
	hall = arcade
	_table = Gen4Tables.of(page.files, &"arcade_prizes")
	_icon_colours.put(Gen4Pics.icon_colours(page.data))
	_item_colours.load(page.files, Gen4PartyPanels.ARCHIVE, Gen4PartyPanels.Member.HELD_COLOURS, 0, 1)


func _do_init_battle_arcade(values: Array[int]) -> void:
	if values[0] == 0:
		arcade.start(values[1] as Gen4FrontierArcade.Mode, [values[2], values[3], values[4]])


func _do_battle_arcade_load_trainers_for_round(values: Array[int]) -> void:
	arcade.load_round(values[0] != 0)


func _do_free_battle_arcade(_values: Array[int]) -> void:
	if not bool(arcade.run.get("kept", false)):
		arcade.memory.erase("arcade")


func _do_open_battle_arcade_app(_values: Array[int]) -> void:
	open(Gen4ArcadePage.new(page.data, arcade))


func _do_apply_arcade_effect(_values: Array[int]) -> void:
	arcade.apply()
	page.program.wait(func() -> bool: return true)


func _do_battle_arcade_setup_first_opponent(_values: Array[int]) -> void: ## Drawn with the round's trainers.
	pass


func _do_battle_arcade_setup_next_opponent(_values: Array[int]) -> void:
	arcade.draw_foes()


func _do_battle_arcade_start_battle(_values: Array[int]) -> void:
	fight(arcade.setup(own()))


func _do_battle_arcade_cleanup_battle(_values: Array[int]) -> void:
	arcade.settle(ended)
	page.room.lit = false # A battle's end builds the room anew, without the event's screen.


func _do_battle_arcade_check_won_battle(values: Array[int]) -> void:
	page.program.put(values[0], int(won))


func _do_battle_arcade_print_trainer_intro(values: Array[int]) -> void:
	say(arcade.line(arcade.trainer(values[0])))


func _do_set_item_draw_flag(values: Array[int]) -> void:
	if values[1] < Gen4FrontierArcade.TEAM:
		_show(ITEMS, values[0], values[1], values[2] == 1 and int(_side(values[0])[values[1]]["item"]) != 0)


func _side(foe: int) -> Array:
	return arcade.run["party"] if foe == 0 else arcade.foes[0]["party"]


func _show(from: int, foe: int, slot: int, seen: bool) -> void:
	if slot < Gen4FrontierArcade.TEAM:
		page.room.objects[from + foe * SIDE + slot].visible = seen


func _do_call_battle_arcade_function(values: Array[int]) -> void:
	var out: int = _answer(values[0] as Ask, values[1])
	if out == NOTHING:
		out = _act(values[0] as Ask, values[1], values[2])
	if out != NOTHING:
		page.program.put(values[3], out)


func _answer(what: Ask, about: int) -> int:
	match what:
		Ask.STREAK, Ask.ROUND, Ask.BATTLE, Ask.MODE:
			return int(arcade.run[{Ask.STREAK: "streak", Ask.ROUND: "round", Ask.BATTLE: "battle", Ask.MODE: "mode"}[what]])
		Ask.KEPT:
			return int(arcade.run.get("kept", false))
		Ask.FREE_POINTS:
			return arcade.free_points()
		Ask.HELD:
			return int(_side(about)[0]["item"])
		Ask.EVENT:
			return arcade.event
		Ask.LOOKS:
			return arcade.looks(about)
		Ask.POINTS:
			return arcade.points()
		Ask.SAFE:
			return int(arcade.safe)
		Ask.KIND:
			return arcade.next_kind()
		Ask.SQUARE, Ask.SECOND, Ask.SEVERAL:
			return 0
	return NOTHING


func _act(what: Ask, about: int, more: int) -> int:
	match what:
		Ask.WON_ONE:
			arcade.won_one()
		Ask.NEXT:
			return arcade.beat_one()
		Ask.LOST, Ask.WON:
			arcade.finish(what == Ask.WON)
		Ask.KEEP:
			arcade.keep()
		Ask.RESET:
			page.finish({"reset": true})
		Ask.WHOSE:
			var foe: bool = Gen4FrontierArcade.befalls(arcade.event) == 0
			page.words[about] = arcade.who(arcade.trainer(more))["name"] if foe else page.state.player_name
		Ask.HEARD_DAHLIA:
			var before: int = int(arcade.heard)
			arcade.heard = true
			return before
		_:
			_picture(what, about, more)
	return NOTHING


func _picture(what: Ask, about: int, more: int) -> void:
	match what:
		Ask.ICONS:
			_add_icons(about)
		Ask.ITEMS:
			_add_items(about)
		Ask.NO_ICONS, Ask.NO_ITEMS:
			for slot: int in Gen4FrontierArcade.TEAM:
				page.room.remove_object((ICONS if what == Ask.NO_ICONS else ITEMS) + about * SIDE + slot)
		Ask.SHOW_OWN, Ask.SHOW_FOE:
			_show(ICONS, int(what == Ask.SHOW_FOE), more, about == 1)
		Ask.SWAP:
			_swap_icons()
		Ask.SCREEN:
			_show_event()
		Ask.NO_SCREEN:
			page.room.lit = false
		Ask.DIM_ROOM:
			page.room.dim(about, DIMMED[more])
		Ask.DIM_PERSON:
			for id: int in page.room.people if about == 0 else [more]:
				if page.room.people.has(id):
					page.room.dim_person(id, about)


func _spot(foe: int, slot: int) -> Vector2i:
	var at: int = SPOTS + (foe * 4 + slot) * 4
	return Vector2i(_table.decode_u16(at), _table.decode_u16(at + 2))


func _add_icons(foe: int) -> void: ## `BattleArcade_CreateMonSprites`
	for slot: int in Gen4FrontierArcade.TEAM:
		var mon: Dictionary = _side(foe)[slot]
		var form: int = int(mon.get("form", 0))
		var icon: Gen4Sprite = page.top.sprite(Gen4Pics.icon(page.data, int(mon["species"]), form), 0, _spot(foe, slot), ICON_ORDER.x, ICON_ORDER.y)
		icon.palette = _icon_colours
		icon.row = Gen4Pics.icon_row(page.data, int(mon["species"]), form)
		page.room.place(ICONS + foe * SIDE + slot, icon, _spot(foe, slot))


func _add_items(foe: int) -> void: ## `BattleArcade_CreateItemSprites`
	var held: int = Gen4PartyPanels.Member.HELD
	for slot: int in Gen4FrontierArcade.TEAM:
		var item: Gen4Sprite = page.top.sprite(Gen4Cells.open(page.files, Gen4PartyPanels.ARCHIVE, held + 2, held + 1, held), Gen4PartyPanels.Held.ITEM, _spot(foe, slot) + HELD, ITEM_ORDER.x, ITEM_ORDER.y)
		item.palette = _item_colours
		item.visible = int(_side(foe)[slot]["item"]) != 0
		page.room.place(ITEMS + foe * SIDE + slot, item, _spot(foe, slot) + HELD)


func _swap_icons() -> void:
	if arcade.event != Event.SWAP:
		return
	for id: int in [ICONS, ITEMS]:
		for slot: int in Gen4FrontierArcade.TEAM:
			var own_icon: Gen4Sprite = page.room.objects[id + slot]
			var theirs: Gen4Sprite = page.room.objects[id + SIDE + slot]
			var at: Variant = own_icon.get_meta(&"at")
			own_icon.set_meta(&"at", theirs.get_meta(&"at"))
			theirs.set_meta(&"at", at)


func _show_event() -> void: ## `BattleArcade_UpdateBackgroundForEffect`
	page.room.lit = arcade.event != Event.NONE
	if page.room.lit:
		var at: int = SCREENS + arcade.event * 6
		page.room.paint_front(_table.decode_u16(at), _table.decode_u16(at + 2), _table.decode_u16(at + 4))
