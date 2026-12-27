class_name Gen4BattlePanel
extends RefCounted

## The touch panel of a battle: what the player answers the engine's questions with. It opens a [Gen4BattlePanelMenu] for
## each, or the party or the bag in its place, and meanwhile the top screen says and shows whose turn it is to choose.

signal stepped

enum Text {
	WHAT_NOW = 921, WHAT_TO_THROW, FIGHT = 924, BAG, POKEMON, RUN, CANCEL_PARTNER, CANCEL_MOVES, CANCEL_TARGETS, BALL, BAIT, MUD, COUNT = 937, PP, YES = 940, NO,
	MALE = 962, FEMALE, GENDERLESS, FORGET = 1181, KEEP, GIVE_UP = 1186, DO_NOT_GIVE_UP, SWITCH = 1215, STAY, NEXT = 1217, FLEE, WHAT_IN_PARK = 1222, PARK_BALL, PARK_RUN,
	LESSON_BALL = 1226, CONTEST_BALL = 1270, CONTEST_LEFT, CONTEST_MALE, CONTEST_FEMALE, CONTEST_LEVEL,
} ## Of `battle_strings`, the same in the three families but for the contest's, which only HeartGold has.
const LABELS: Dictionary = { ## By the kind of battle: the action buttons, and what the engine calls them.
	&"battle": [[Text.FIGHT, Text.BAG, Text.POKEMON, Text.RUN], ["fight", "bag", "pokemon", "run"]],
	&"contest": [[Text.FIGHT, Text.CONTEST_BALL, Text.POKEMON, Text.RUN], ["fight", "bag", "pokemon", "run"]],
	&"safari": [[Text.BALL, Text.BAIT, Text.MUD, Text.RUN], ["ball", "bait", "rock", "run"]],
	&"park": [[Text.PARK_BALL, Text.PARK_RUN], ["ball", "run"]],
}
const ANSWERS: Array = [ ## `YES_NO_*`.
	[Text.YES, Text.NO], [Text.FORGET, Text.KEEP], [Text.GIVE_UP, Text.DO_NOT_GIVE_UP], [Text.NEXT, Text.FLEE], [Text.SWITCH, Text.STAY], [Text.YES, Text.NO],
]
const ANSWERS_AFTER: Dictionary[int, int] = {1180: 1, 1185: 2} ## The kind of answers by the entry asked with, where it is not plain yes and no.
const RUN: int = 3 ## The action button that cancels the partner's choice.
const CANCEL: int = 4 ## The last button of the moves and the targets.
const MOVES: int = 4
const PLAIN := Vector3i(1, 2, 0) ## Inks of the PP, down to none left.
const HALF := Vector3i(3, 4, 0)
const QUARTER := Vector3i(5, 6, 0)
const SPENT := Vector3i(7, 8, 0)
const MOVE_MARKS: Array = [ ## By slot: the type's plate, `PP` and its count.
	[Vector2i(32, 62), Vector2i(59, 62), Vector2i(76, 62)], [Vector2i(160, 62), Vector2i(187, 62), Vector2i(204, 62)],
	[Vector2i(32, 126), Vector2i(59, 126), Vector2i(76, 126)], [Vector2i(160, 126), Vector2i(187, 126), Vector2i(204, 126)],
]
const MOVE_MARKS_RISE: Array[int] = [1, 2, 2, 3] ## How much higher HeartGold has them.
const NO_MOVE: Array = [[0x22F, Rect2i(0, 3, 16, 7)], [0x22C, Rect2i(16, 3, 16, 7)], [0x229, Rect2i(0, 11, 16, 7)], [0x226, Rect2i(16, 11, 16, 7)]]
const MOVE_ROW: int = 8 ## The first slot's colours.
const NO_MOVE_ROW: int = 14
const CONTEST_MEMBERS: Array[int] = [343, 344, 345]
const CONTEST_INKS := Vector3i(9, 8, 0)
const ACTION_ICON: int = 16 ## Pixels between it and the text beside it.
const ACTION_ICON_Y: int = 76
const DIM: int = 7 ## Sixteenths of black the message box takes while the party or the bag is open.
const FADE: int = 10
const BOXED: int = 1174 ## Where the new Pokémon went.
const LESSON: Dictionary[StringName, Array] = {&"action": [Vector2i(128, 60), 0], &"move": [Vector2i(64, 22), 0], &"bag": [Vector2i(40, 146), 1]} ## Where the finger comes down in the catching lesson, and on which button; HeartGold has it a pixel higher.
const LESSON_REST: int = 61 ## Steps before it asks for the bag.
const BOB_FROM: int = 180
const BOB_STEP: int = 20
const BOB_REACH: float = 1.5

var page: Gen4BattlePage
var battle: Gen4Battle
var view: Gen4BattleView
var menu: Gen4BattlePanelMenu
var balls: Gen4BattlePanelBalls
var _kind: StringName = &"battle"
var _heart_gold: bool
var _asked: Dictionary = {}
var _given: Dictionary = {}
var _pad := Gen4Pad.new()
var _places: Dictionary = {} ## Where the cursor was, by battler.
var _entered: Array[int] = [] ## The battlers whose action buttons have come in.
var _idle: int = 0
var _pointed: int = -1 ## The battler choosing.
var _degrees: int = 0
var _open: Gen4BattleSubScreen ## The party or the bag, in place of the menu.
var _finger: Gen4BattleFinger ## Who chooses in the catching lesson.
var _hit: bool = false ## The lesson's one move was chosen: the ball is next.


func _init(over: Gen4BattlePage, engine: Gen4Battle, shown: Gen4BattleView) -> void:
	page = over
	battle = engine
	view = shown
	_heart_gold = Gen4Layout.family(page.data.id) == &"heartgold"
	for row: Array in [[Gen4BattleIds.BATTLE_TYPE_PAL_PARK, &"park"], [Gen4BattleIds.BATTLE_TYPE_SAFARI, &"safari"], [Gen4BattleIds.BATTLE_TYPE_BUG_CONTEST if _heart_gold else 0, &"contest"]]:
		if battle.battle_type & int(row[0]) != 0:
			_kind = row[1]
	menu = Gen4BattlePanelMenu.new(page, battle.battle_type & (Gen4BattleIds.BATTLE_TYPE_FRONTIER | Gen4BattleIds.BATTLE_TYPE_TRAINER_HOUSE) == Gen4BattleIds.BATTLE_TYPE_FRONTIER, int(battle.setup.get("background", 0)))
	balls = Gen4BattlePanelBalls.new(page)
	_call_finger()


func _call_finger() -> void:
	if battle.battle_type & Gen4BattleIds.BATTLE_TYPE_CATCH_TUTORIAL != 0:
		_finger = Gen4BattleFinger.new(page)


func idle_step(pad: Gen4Pad) -> void: ## While nothing is asked.
	_idle += 1
	if _idle == 2: ## A question right after an answer finds the buttons as they were.
		_blank()
	_animate(pad)


func ask(request: Dictionary) -> void:
	_asked = request
	_given = {}
	_idle = 0
	call(StringName("_ask_" + String(request["kind"])))


func step(pad: Gen4Pad) -> Dictionary: ## The answer, once there is one.
	_pad = pad
	stepped.emit()
	_animate(pad)
	return _given


func waits() -> bool: ## For a button of the menu that is seen.
	return not _asked.is_empty() and _given.is_empty() and _open == null


func close() -> void:
	if _open != null:
		_open.close()
	_open = null


func _animate(pad: Gen4Pad) -> void:
	if _pointed >= 0 and _bobbing():
		_degrees = (_degrees + BOB_STEP) % 360
		view.mons[_pointed].offset.y = int(sin(deg_to_rad(_degrees)) * BOB_REACH)
	if _open != null:
		_open.step(pad)
		return
	menu.animate(view.talk.busy() and pad.touch != Gen4Pad.NO_TOUCH)
	balls.step()
	if _finger != null:
		_finger.step()


func _bobbing() -> bool:
	return _kind != &"safari" and _kind != &"park" and view.mons[_pointed] != null


func _point(battler: int) -> void: ## `Healthbox_Activate` with `BattlerData_StartIdleBounceAnim`; -1 for nobody.
	if battler == _pointed:
		return
	if _pointed >= 0:
		if view.boxes[_pointed] != null:
			view.boxes[_pointed].point(false)
		if view.mons[_pointed] != null:
			view.mons[_pointed].offset.y = 0
	_pointed = battler
	_degrees = BOB_FROM
	if battler >= 0 and view.boxes[battler] != null:
		view.boxes[battler].point(true)


func _blank() -> void:
	menu.open(&"blank", [])
	balls.hide()
	_point(-1)


func text(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(page.data.gen4_names(&"battle_strings")[entry], slots)


func _pressed() -> int: ## Waits for a button of the menu.
	if _finger != null:
		return await _shown_how()
	while true:
		await stepped
		if menu.name in [&"action", &"park"] and _pad.hit(PokeButton.START):
			for box: Gen4HealthBox in view.boxes:
				if box != null:
					box.turn_over()
		var button: int = menu.step(_pad)
		if button != Gen4BattlePanelMenu.NOTHING:
			return button
	return Gen4BattlePanelMenu.NOTHING


func _shown_how() -> int: ## `GetCatchTutorialInput`
	var nobody := Gen4Pad.new()
	while menu.sliding():
		await stepped
		menu.step(nobody)
	for count: int in LESSON_REST if _hit else 0:
		await stepped
	var press: Array = LESSON[&"bag" if _hit else menu.name]
	_finger.show(press[0] - Vector2i(0, int(_heart_gold)))
	while not _finger.pressed:
		await stepped
	menu.press(press[1])
	var button: int = Gen4BattlePanelMenu.NOTHING
	while button == Gen4BattlePanelMenu.NOTHING:
		await stepped
		button = menu.step(nobody)
	return button


func _place(kind: StringName) -> Vector2i: ## The cursor's, as this battler left it.
	return (_places.get(_asked["battler"], {}) as Dictionary).get(kind, Vector2i.ZERO)


func _keep_place(kind: StringName, place: Variant) -> void:
	(_places.get_or_add(int(_asked["battler"]), {}) as Dictionary)[kind] = place


func _say_whose() -> void: ## What will it do?
	var player: String = String(battle.setup.get("player_name", ""))
	match _kind:
		&"safari": view.talk.say(text(Text.WHAT_TO_THROW, {0: player}), {"instant": true})
		&"park": view.talk.say(text(Text.WHAT_IN_PARK, {0: player}), {"instant": true})
		_: view.talk.say(text(Text.WHAT_NOW, {0: battle.mons[_asked["battler"]].nickname}), {"instant": true})


func _ask_action() -> void: ## `Task_PlayerSetCommandSelection`.
	var battler: int = _asked["battler"]
	if _hit:
		view.talk.say(text(Text.LESSON_BALL + int(battle.setup.get("player_gender", 0))), {"auto": true})
		while view.talk.printing():
			await stepped
	else:
		_say_whose()
	_point(battler)
	var texts: Array = (LABELS[_kind][0] as Array).map(func(entry: int) -> String: return text(entry))
	if _asked["can_cancel_partner"]:
		texts[RUN] = text(Text.CANCEL_PARTNER)
	_open_actions(texts)
	if not battler in _entered:
		_entered.append(battler)
		menu.slide_in(view.type_of(battler) == Gen4BattleIds.BATTLER_TYPE_PLAYER_SIDE_SLOT_2)
	_show_balls(battler)
	var button: int = await _pressed()
	var cancels: bool = button == RUN and bool(_asked["can_cancel_partner"])
	if not cancels:
		_keep_place(&"action", menu.spot_of(button))
	var action: String = LABELS[_kind][1][button]
	if action == "fight":
		balls.hide()
	else:
		_blank()
	_given = {"action": "cancel_partner" if cancels else action}


func _open_actions(texts: Array) -> void:
	var only_fight: bool = battle.battle_status & Gen4BattleIds.BATTLE_STATUS_FIRST_BATTLE != 0 and _kind == &"battle"
	if only_fight:
		texts = texts.slice(0, 1)
	menu.open(&"park" if _kind == &"park" else &"action", texts, _place(&"action"))
	if only_fight:
		menu.absent.assign([1, 2, 3])
		menu.hide_tiles(Rect2i(0, 16, 32, 8))
	elif _kind == &"park":
		menu.hide_tiles(Rect2i(0, 16, 10, 8))
		menu.hide_tiles(Rect2i(22, 16, 10, 8))
	elif _kind == &"contest":
		_show_contest()
	if _asked["can_cancel_partner"]:
		menu.back = RUN
	if _kind == &"battle" or _kind == &"contest":
		var right: bool = view.type_of(_asked["battler"]) == Gen4BattleIds.BATTLER_TYPE_PLAYER_SIDE_SLOT_2
		var aside: int = Gen4Font.of(page.data, Gen4Font.BUTTONS).text_width(texts[0]) / 2 + ACTION_ICON
		var middle: Vector2i = menu.place_of(0)
		_put_icon(0, _asked["battler"], Vector2i(middle.x + (aside if right else -aside), middle.y if _heart_gold else ACTION_ICON_Y))


func _show_contest() -> void: ## `CreateBugContestGraphics`: the balls left, and what `setup.contest_mon` says was caught.
	var cells: Gen4Cells = Gen4Cells.open(page.files, Gen4BattlePanelMenu.SPRITES, CONTEST_MEMBERS[0], CONTEST_MEMBERS[1], CONTEST_MEMBERS[2])
	var mon: Dictionary = battle.setup.get("contest_mon", {})
	menu.sprite(menu.loose(), cells, 0, Vector2i(208, 16), 5, 10, 1)
	menu.write(menu.loose(), text(Text.CONTEST_LEFT, {0: str(_asked["balls"])}), Vector2i(224, 16), CONTEST_INKS, 3, Gen4Font.SYSTEM, false)
	if mon.is_empty():
		return
	menu.sprite(menu.loose(), cells, 1, Vector2i(88, 8), 4, 10, 1)
	_put_mon_icon(menu.loose(), mon, Vector2i(120, 8))
	var gender: int = Gen4Mon.gender(page.data, mon)
	if gender < 2:
		menu.write(menu.loose(), text(Text.CONTEST_MALE + gender), Vector2i(136, 16), Vector3i(12 + gender * 2, 13 + gender * 2, 0), 3, Gen4Font.SYSTEM, false)
	menu.write(menu.loose(), text(Text.CONTEST_LEVEL, {1: str(mon["level"])}), Vector2i(144, 16), CONTEST_INKS, 3, Gen4Font.SYSTEM, false)


func _put_icon(button: int, battler: int, where: Vector2i) -> void:
	_put_mon_icon(button, battle.party_of(battler)[battle.mons[battler].party_slot], where)


func _put_mon_icon(button: int, mon: Dictionary, where: Vector2i) -> void: ## `BattleSubscreen_NewPokeIconSprite`: it hops by its health.
	var form: int = mon.get("form", 0)
	var row: int = Gen4BattlePanelMenu.Row.ICONS + Gen4Pics.icon_row(page.data, mon["species"], form)
	menu.sprite(button, Gen4Pics.icon(page.data, mon["species"], form), icon_sequence(mon), where, row).speed = 1.0


static func icon_sequence(mon: Dictionary) -> int: ## Still when it ails, which the cartridge has a hop for and does not play.
	return Gen4PartyPanels.Icon.STILL if int(mon["status"]) != 0 else Gen4PartyPanels.health(int(mon["hp"]), Gen4Mon.max_hp(mon))


func _show_balls(battler: int) -> void:
	var ours: Array[int] = []
	var percents: Array[int] = []
	for mon: Dictionary in battle.party_in_order(battler):
		ours.append(_ball_of(mon))
		percents.append(_percent(mon))
	var theirs: Array[int] = []
	if battle.battle_type & Gen4BattleIds.BATTLE_TYPE_TRAINER != 0:
		var foes: Array = battle.party_in_order(1)
		var others: Array = battle.party_in_order(3) if view.pairs else foes
		if others != foes:
			foes = foes.slice(0, 3)
			foes.resize(3)
			foes = foes.map(func(mon: Variant) -> Dictionary: return mon if mon != null else {}) + others.slice(0, 3)
		theirs.assign(foes.map(_ball_of))
	balls.show(ours, theirs, percents, 1 if _kind == &"contest" else Gen4BattlePanelBalls.SLOTS)


static func _ball_of(mon: Dictionary) -> int:
	if mon.is_empty():
		return Gen4PartyGauge.Ball.NONE
	if int(mon["hp"]) == 0:
		return Gen4PartyGauge.Ball.FAINTED
	return Gen4PartyGauge.Ball.AILING if int(mon["status"]) != 0 else Gen4PartyGauge.Ball.WELL


func _percent(mon: Dictionary) -> int: ## `Pokemon_GetPercentToNextLevel`; 0 where no experience is won.
	if battle.battle_type & (Gen4BattleIds.BATTLE_TYPE_LINK | Gen4BattleIds.BATTLE_TYPE_SAFARI | Gen4BattleIds.BATTLE_TYPE_FRONTIER | Gen4BattleIds.BATTLE_TYPE_PAL_PARK) != 0:
		return 0
	var from: int = Gen4Mon.exp_for_level(page.data, mon["species"], mon["level"])
	return 100 * (int(mon["exp"]) - from) / maxi(Gen4Mon.exp_for_level(page.data, mon["species"], mini(int(mon["level"]) + 1, 100)) - from, 1)


func _ask_move() -> void: ## `Task_PlayerShowMoveSelectMenu`.
	_say_whose()
	_point(_asked["battler"])
	if _heart_gold:
		_show_balls(_asked["battler"])
	_open_moves()
	var button: int = await _pressed()
	if button != CANCEL:
		_keep_place(&"move", menu.spot_of(button))
		balls.hide()
		if not view.pairs:
			_point(-1)
	_hit = _finger != null
	_given = {"slot": button if button != CANCEL else -1}


func _open_moves() -> void:
	var moves: Array = _asked["moves"]
	var names: Array = range(MOVES).map(func(slot: int) -> String: return Gen4Records.move_name(page.data, moves[slot]["move"]) if slot < moves.size() else "")
	menu.open(&"move", names + [text(Text.CANCEL_MOVES)], _place(&"move"))
	var kinds: PackedByteArray = page.files.member(&"table/move_type_colours")
	for slot: int in MOVES:
		if slot >= moves.size():
			menu.swap_tiles(NO_MOVE[slot][0], NO_MOVE[slot][1])
			menu.colour_row(MOVE_ROW + slot, menu.own_row(NO_MOVE_ROW))
			menu.mute.append(slot)
			continue
		var type: int = moves[slot]["type"]
		var rise := Vector2i(0, MOVE_MARKS_RISE[slot] if _heart_gold else 0)
		var inks: Vector3i = pp_inks(moves[slot]["pp"], moves[slot]["max_pp"])
		menu.colour_row(MOVE_ROW + slot, type_colours(kinds, page.data.type_like(type)))
		menu.sprite(slot, Gen4TypeIcons.type(page.data, type), 0, MOVE_MARKS[slot][0] - rise, Gen4BattlePanelMenu.Row.TYPES + Gen4TypeIcons.row_of(page.data, type))
		menu.write(slot, text(Text.PP), MOVE_MARKS[slot][1] - rise, inks, 4, Gen4Font.SYSTEM, false)
		menu.write(slot, text(Text.COUNT, {0: _wide(moves[slot]["pp"]), 1: _wide(moves[slot]["max_pp"])}), MOVE_MARKS[slot][2] - rise, inks, 4, Gen4Font.SYSTEM, false)


static func _wide(count: int) -> String: ## In two places and the digits of the Japanese characters, which are the taller ones.
	var out: String = str(count).lpad(2, "　")
	for digit: int in 10:
		out = out.replace(str(digit), String.chr("０".unicode_at(0) + digit))
	return out


static func type_colours(kinds: PackedByteArray, type: int) -> PackedByteArray: ## `GetMoveTypePalette`: the buttons' sixteen colours for a type.
	return Nds2d.colours(kinds, (19 - type if type > 0 else 0) * Gen4Palette.ROW * 2, Gen4Palette.ROW)


static func pp_inks(now: int, most: int) -> Vector3i: ## `GetPPTextColor`.
	if now == 0:
		return SPENT
	if now == most:
		return PLAIN
	if most <= 2:
		return QUARTER if now <= 1 else PLAIN
	if most <= 7:
		return QUARTER if now <= 1 else HALF if now <= 2 else PLAIN
	return QUARTER if now <= most / 4 else HALF if now <= most / 2 else PLAIN


func _ask_target() -> void: ## `Task_PlayerShowTargetSelectMenu`.
	var layout: int = Gen4BattlePanelTargets.layout_of(_asked["range"], _asked["battler"])
	var present: Array = (Gen4BattlePanelTargets.PLACES[layout] as Array).filter(func(battler: int) -> bool: return battle.switching_mask & 1 << battler == 0)
	_point(_asked["battler"])
	_open_targets(layout, present)
	var button: int = await _pressed()
	if button == CANCEL:
		_given = {"target": -1}
		return
	_keep_place(&"target", menu.spot_of(button))
	_keep_place(&"layout", layout)
	_point(-1)
	var choices: Array = _asked["choices"]
	_given = {"target": button if button in choices or choices.is_empty() else choices[0]}


func _open_targets(layout: int, present: Array) -> void:
	var places: Array = Gen4BattlePanelTargets.PLACES[layout]
	var texts: Array = range(MOVES).map(func(place: int) -> String: return _target_name(place) if place in present else "")
	var kept: Dictionary = _places.get(_asked["battler"], {})
	var from: Vector2i = kept.get(&"target", Vector2i.ZERO)
	menu.open(&"target", texts + [text(Text.CANCEL_TARGETS)], from)
	if int(kept.get(&"layout", -1)) != layout:
		menu.go_to(Gen4BattlePanelTargets.FIRST.filter(func(place: int) -> bool: return place in present or place == Gen4BattlePanelTargets.FIRST[-1])[0])
	for place: int in MOVES:
		if not place in places:
			var row: Array = Gen4BattlePanelTargets.CLEARED[place]
			menu.swap_tiles(row[0], row[1])
			menu.hide_shades(row[1])
			menu.colour_row(row[2], menu.own_row(Gen4BattlePanelTargets.CLEARED_ROW))
			menu.absent.append(place)
		elif not place in present:
			menu.mute.append(place)
		elif Gen4BattlePanelTargets.ICONS.has(place):
			_put_icon(place, place, Gen4BattlePanelTargets.ICONS[place])
	if not _heart_gold:
		for area: Rect2i in Gen4BattlePanelTargets.joined(layout):
			menu.join(area, Gen4BattlePanelTargets.LINE)
	if layout in Gen4BattlePanelTargets.TOGETHER and not present.is_empty():
		menu.gather(present, places)


func _target_name(battler: int) -> String:
	var who: Gen4Battler = battle.mons[battler]
	return text([Text.MALE, Text.FEMALE, Text.GENDERLESS][clampi(who.gender, 0, 2)], {0: who.nickname})


func _ask_yes_no() -> void: ## `Task_PlayerShowYesNoMenu`.
	if String(_asked["text"]) != "":
		view.talk.say(_asked["text"])
		while view.talk.printing():
			await stepped
	var kind: int = _asked.get("type", ANSWERS_AFTER.get(int(_asked.get("entry", -1)), 0))
	var move: String = Gen4Records.move_name(page.data, battle.learn_queue[0]) if kind == 2 else ""
	balls.hide()
	menu.open(&"yes_no", (ANSWERS[kind] as Array).map(func(entry: int) -> String: return text(entry, {6: move, 0: move})))
	var button: int = await _pressed()
	_blank()
	_given = {"yes": button == 0}


# --- The party and the bag ------------------------------------------------------------------------------------

func _cover(all: bool) -> bool: ## The panel goes dark and, [param all] but for a move to forget, the message box dims. Answers whether the buttons are what is played with.
	menu.open(&"blank", [])
	balls.hide()
	_point(-1)
	for part: int in [FADE, -Gen4Page.DARK]:
		page.bottom.brightness = -part
		view.talk.dim(mini(part, DIM) if all else 0)
		await stepped
	return menu.cursor.shown


func _uncover(keys: bool) -> void:
	_open = null
	menu.enter(keys)
	balls = Gen4BattlePanelBalls.new(page)
	_call_finger()
	for part: int in [-Gen4Page.DARK, -Gen4Page.DARK - FADE, 0]:
		page.bottom.brightness = -part
		view.talk.dim(clampi(DIM - FADE + part, 0, DIM) if part > 0 else 0)
		if part > 0:
			await stepped


func _open_party(keys: bool) -> Gen4BattlePartyScreen:
	var out := Gen4BattlePartyScreen.new(page, battle, _asked["battler"], _asked.get("order", range(battle.party_of(_asked["battler"]).size())), keys)
	_open = out
	return out


func _ask_switch() -> void: ## `Task_PlayerShowPartyMenu`
	view.talk.open_box()
	var party: Gen4BattlePartyScreen = _open_party(await _cover(true))
	var chosen: int = await party.pick(_asked)
	await _uncover(party.cursor.shown)
	_given = {"party": chosen}


func _ask_item() -> void: ## `Task_PlayerShowBagMenu`: an item for a Pokémon opens the party, and Cancel there the bag again.
	var keys: bool = await _cover(true)
	var item: int = 0
	var aim := Vector2i(battle.mons[_asked["battler"]].party_slot, 0)
	while true:
		var bag := Gen4BattleBagScreen.new(page, battle, _asked["battler"], keys)
		_open = bag
		item = await bag.pick()
		keys = bag.cursor.shown
		if item == 0 or not bag.for_pokemon():
			break
		var party: Gen4BattlePartyScreen = _open_party(keys)
		aim = await party.use(item)
		keys = party.cursor.shown
		if aim != Gen4BattlePartyScreen.CANCELLED:
			break
	await _uncover(keys)
	_given = {"item": item, "party": aim.x, "slot": aim.y}


func _ask_forget_move() -> void: ## `Task_ForgetMove`
	await _cover(false)
	var party: Gen4BattlePartyScreen = _open_party(false)
	var slot: int = await party.forget(_asked["slot"], _asked["move"])
	await _uncover(party.cursor.shown)
	_given = {"slot": slot} if slot != Gen4BattlePartyScreen.GIVE_UP else {"cancel": true}


func _ask_nickname() -> void: ## Both screens stay dark after it, for the battle ends there.
	var typed: Array[String] = []
	var named: Dictionary = {"mon": _asked["mon"], "text": ""}
	if _asked["to_box"]:
		named["message"] = _boxed
	page.fade(0, Gen4Page.DARK, 8, 2, func() -> void:
		page.open(Gen4NamingPage.new(page.data, page.state, Gen4NamingPage.Kind.MON, named), func(result: Dictionary) -> void: typed.append(String(result.get("name", "")))))
	while typed.is_empty():
		await stepped
	_given = {"nickname": typed[0]}


func _boxed(name: String) -> String: ## In which box of whose PC.
	var open: int = battle.setup.get("box", 0)
	var free: int = battle.setup.get("free_box", open)
	var names: Array = battle.setup.get("box_names", [])
	var of_box: Callable = func(box: int) -> String: return String(names[box]) if box < names.size() else ""
	return text(BOXED + int(bool(battle.setup.get("met_bebe", true))) + (0 if open == free else 2), {0: name, 1: of_box.call(open), 2: of_box.call(free)})
