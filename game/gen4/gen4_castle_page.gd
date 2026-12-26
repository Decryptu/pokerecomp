class_name Gen4CastlePage
extends Gen4Page
## What the two screens of `applications/frontier/battle_castle` share: three Pokémon with their levels and HP, the
## Castle Points left, menus that rise in rank, and a page over it all for one's stats or moves. HeartGold has them on
## the touch screen (`overlay_83.s`), with a [Gen4HeartGoldCastleCard] of the one pointed at above.

signal stepped

enum Entry { POINTS = 2 } ## Of either screen's texts.
enum Anim { EXIT, MON, PARTNER, ROW, UP, DOWN, BALL, SHAKING, HEALED, RAISED, LOWERED, SPARKLES, FLAG, RED, YELLOW, GREEN, RENTED }
enum Sheet { MENUS, TEXTS, OVER, BACK }
enum Row { CASTLE = 0, ITEM = 4, HELD, ICONS, WARES = 9 } ## Of the sprites' palettes.

const PICTURES: StringName = &"frontier_bg"
const CELLS := Vector3i(15, 17, 16)
const SPRITE_COLOURS: Dictionary[StringName, int] = {&"platinum": 39, &"heartgold": 55}
const BACK_ROWS: int = 7
const STEP_X: int = 64 ## From one Pokémon to the next.
const ICON := Vector2i(64, 58)
const BAR := Vector2i(64, 78)
const CURSOR := Vector2i(72, 88)
const EXIT := Vector2i(224, 160)
const LIFT := Vector2i(-3, 1) ## The chosen Pokémon's, on its first frame and on the other.
const HEADER := Rect2i(2, 1, 29, 2)
const LEAVE := Rect2i(26, 19, 4, 3)
const LEVELS := Rect2i(0, 4, 32, 2)
const HP := Rect2i(0, 9, 32, 2)
const MESSAGE := Rect2i(2, 19, 27, 4)
const INVITATION := Rect2i(2, 19, 20, 4)
const HELP := Rect2i(2, 19, 17, 4)
const ANSWERS := Vector2i(24, 13)
const ANSWERS_WIDE: int = 7
const CHOICE_X: int = 8
const INKS: Array[Vector2i] = [Vector2i(7, 8), Vector2i(3, 4)] ## Of a boy and a girl.
const DULL: int = 2 ## The ink of what the rank does not allow.
const STATS: Array[int] = [1, 2, 4, 5, 3] ## A Pokémon's, as the page has them two to a line.
const PADDED: int = 4
const TOUCH := Rect2i(32, 32, 64, 48) ## The first Pokémon's,
const TOUCH_EXIT := Rect2i(200, 152, 48, 24)
const TOUCH_LIST := Vector3i(17, 17, 13) ## Where HeartGold's menus begin, where they end and how wide they are, in tiles.
const TOUCH_ROW: int = 11 ## Of their colours and of the answers'.
const TOUCH_ANSWERS := Vector2i(25, 10)
const TOUCH_POINTS: int = 104
const FAINT: float = 6.0 / 16.0 ## Of the Pokémon behind such a menu.

var state: Gen4State
var castle: Gen4FrontierCastle
var texts: PackedStringArray
var mons: Array
var look: Dictionary ## What differs between the two: `texts`, `tiles`, `map`, `pages` for stats and moves, `colours`, `name_x`, `page`, `page_x`, and the first of the texts for `choose`, `yes`, `stats`, `genders` and `moves`.
var at: int = 0
var board: Gen4Surface ## The screen all this is on.
var cells: Gen4Cells
var card: Gen4HeartGoldCastleCard ## Only HeartGold's.
var _pad: Gen4Pad
var _back_to: int = Gen4FrontierCastle.TEAM - 1 ## The Pokémon above the exit.
var _option: int = 0
var _icons: Array[Gen4Sprite] = []
var _bars: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite
var _sparkles: Gen4Sprite
var _header: Gen4Window
var _levels: Gen4Window
var _hp: Gen4Window
var _box: Gen4Window


func _init(game_data: GameData, game_state: Gen4State, rules: Gen4FrontierCastle, shown: Array, how: Dictionary) -> void:
	super(game_data)
	state = game_state
	castle = rules
	mons = shown
	look = how
	var family: StringName = Gen4Layout.family(data.id)
	texts = data.gen4_text(look["texts"][family])
	board = bottom if family == &"heartgold" else top
	board.colours.load(files, PICTURES, look["colours"][family], 0, BACK_ROWS)
	board.sprite_colours.load(files, &"frontier_obj", SPRITE_COLOURS[family], Row.CASTLE, 4)
	board.sprite_colours.put(Gen4Pics.icon_colours(data), Row.ICONS * Gen4Palette.ROW)
	board.layer(Sheet.BACK).load_tiles(files, PICTURES, look["tiles"])
	board.layer(Sheet.BACK).load_map(files, PICTURES, look["map"])
	board.layer(Sheet.OVER).load_tiles(files, PICTURES, look["tiles"])
	board.layer(Sheet.OVER).visible = false
	board.set_priority(Sheet.OVER, 1)
	board.set_priority(Sheet.TEXTS, 2)
	if board == bottom:
		card = Gen4HeartGoldCastleCard.new(data, top, texts, look["stats"], look["none"], look["pp_x"])
	else:
		var lower: Vector3i = Gen4FrontierRoom.LOWER[family]
		bottom.colours.load(files, PICTURES, lower.z, 0, 1)
		bottom.layer(0).load_tiles(files, PICTURES, lower.x)
		bottom.layer(0).load_map(files, PICTURES, lower.y)
	cells = Gen4Cells.open(files, &"frontier_obj", CELLS.x, CELLS.y, CELLS.z)
	_put_sprites()
	_header = _bare(HEADER, Sheet.TEXTS)
	_levels = _bare(LEVELS, Sheet.TEXTS)
	_hp = _bare(HP, Sheet.TEXTS)
	_show_points()
	_show_levels()
	_show_hp()
	_invite()
	_show_card()
	fade(DARK, 0, 6, 3)
	_run()


func step(pad: Gen4Pad) -> void:
	_pad = pad
	stepped.emit()
	for slot: int in _icons.size(): # `BattleCastle_UpdateMonSpritePosition`
		if slot == at:
			_icons[slot].position.y = _icon_spot(slot).y + (LIFT.x if _icons[slot].frame == 0 else LIFT.y)
		else:
			_icons[slot].position.y = _icon_spot(slot).y
	board.step_sprites()


func _run() -> void:
	await stepped
	while fading():
		await stepped
	await _browse()
	leave()


# --- What is on show -------------------------------------------------------------------------------------------

func _bare(area: Rect2i, plane: Sheet = Sheet.MENUS) -> Gen4Window: ## Text over the picture.
	var out: Gen4Window = text_window(board, plane, area)
	out.colours(1, 2, 0)
	return out


func _framed(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = text_window(board, Sheet.MENUS, area)
	out.frame(data, Gen4Window.Frame.SYSTEM)
	out.fill(15)
	return out


static func _drop(node: Variant) -> void:
	if is_instance_valid(node):
		node.get_parent().remove_child(node)
		node.free()


func _sprite(anim: Anim, spot: Vector2i, priority: int = 2, order: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = board.sprite(cells, anim, spot, priority, order)
	out.speed = 1.0
	return out


func _put_sprites() -> void:
	for slot: int in mons.size():
		var species: int = int(mons[slot]["species"])
		var form: int = int(mons[slot].get("form", 0))
		var icon: Gen4Sprite = board.sprite(Gen4Pics.icon(data, species, form), _health(slot), Vector2i(_icon_spot(slot)), 2, 2)
		icon.row = Row.ICONS + Gen4Pics.icon_row(data, species, form)
		icon.speed = 1.0
		_icons.append(icon)
		_bars.append(_sprite(_bar(slot), BAR + Vector2i(STEP_X * slot, 0), 3))
	_cursor = _sprite(Anim.MON, CURSOR)
	_sparkles = _sprite(Anim.SPARKLES, Vector2i.ZERO, 0)
	_sparkles.visible = false


func _icon_spot(slot: int) -> Vector2:
	return ICON + Vector2i(STEP_X * slot, 0)


func _health(slot: int) -> Gen4PartyPanels.Icon:
	return Gen4PartyPanels.health(int(mons[slot]["hp"]), Gen4Mon.max_hp(mons[slot])) as Gen4PartyPanels.Icon


func _bar(slot: int) -> Anim: ## `GetHpBarAnimID`
	match _health(slot):
		Gen4PartyPanels.Icon.FULL, Gen4PartyPanels.Icon.GREEN:
			return Anim.GREEN
		Gen4PartyPanels.Icon.YELLOW:
			return Anim.YELLOW
	return Anim.RED


func _told(_slot: int) -> bool: ## Its HP is no secret.
	return true


func _show_points() -> void:
	var font: Gen4Font = Gen4Font.of(data)
	_header.fill(0)
	if card != null:
		_write_name(_header, look["name_x"], 1)
		_header.write(font, Gen4Text.filled(texts[Entry.POINTS], {0: str(castle.at(Gen4FrontierCastle.Stat.POINTS))}), TOUCH_POINTS, 1)
		return
	_write_name(_header, look["name_x"], 0)
	_header.write_right(font, Gen4Text.filled(texts[Entry.POINTS], {0: Gen4SummaryText.padded(castle.at(Gen4FrontierCastle.Stat.POINTS), PADDED)}), int(look["name_x"]) + 104)


func _write_name(window: Gen4Window, x: int, y: int) -> void:
	var ink: Vector2i = INKS[state.gender]
	window.colours(ink.x, ink.y, window.paper)
	window.write(Gen4Font.of(data), state.player_name, x, y)
	window.colours(1, 2, window.paper)


func _show_levels() -> void:
	_levels.fill(0)
	for slot: int in mons.size():
		_write_level(_levels, slot, Vector2i(40 + STEP_X * slot, 1), 40)


func _write_level(window: Gen4Window, slot: int, spot: Vector2i, gender_x: int) -> void:
	Gen4Digits.level(window, data, int(mons[slot]["level"]), spot)
	var gender: int = Gen4Mon.gender(data, mons[slot])
	if gender < INKS.size():
		window.colours(INKS[gender].x, INKS[gender].y, 0)
		window.write(Gen4Font.of(data), texts[int(look["genders"]) + gender], spot.x + gender_x, spot.y)
		window.colours(1, 2, 0)


func _show_hp() -> void:
	_hp.fill(0)
	for slot: int in mons.size():
		if _told(slot):
			_write_hp(_hp, slot, Vector2i(36 + STEP_X * slot, 1))


func _write_hp(window: Gen4Window, slot: int, spot: Vector2i) -> void:
	Gen4Digits.number(window, data, int(mons[slot]["hp"]), spot, 3)
	Gen4Digits.mark(window, data, Gen4Digits.Mark.SLASH, spot + Vector2i(24, 0))
	Gen4Digits.number(window, data, Gen4Mon.max_hp(mons[slot]), spot + Vector2i(32, 0))


# --- Messages and menus ----------------------------------------------------------------------------------------

func _say(entry: int, slots: Dictionary = {}, area: Rect2i = MESSAGE) -> void:
	if not is_instance_valid(_box) or _box.tiles != area.size:
		_hush()
		_box = text_window(board, Sheet.MENUS, area)
		_box.palette.put(Gen4Font.battle_colours(data))
		_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.fill(15)
	_box.write(Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(texts[entry], slots), 1, 1)


func _hush() -> void:
	_drop(_box)
	_box = null


func _press() -> void:
	await stepped
	while not (_pad.hit(PokeButton.A) or _pad.hit(PokeButton.B) or card != null and _pad.touched):
		await stepped


func _tell(entry: int, slots: Dictionary = {}) -> void: ## Until a button is pressed.
	_say(entry, slots)
	await _press()
	sound(&"SEQ_SE_DP_SELECT")


func _species(slot: int) -> String:
	return data.gen4_names(&"species_names")[int(mons[slot]["species"])]


func _choose(entries: Array, corner: Vector2i, wide: int) -> int: ## `Menu_ProcessInput`: a row from 0, or [constant Gen4List.CANCEL].
	if card != null:
		return await _pick_by_touch(entries, range(entries.size()))
	var rows: Array = range(entries.size()).map(func(index: int) -> Array: return [texts[entries[index]], index])
	var menu: Gen4Menu = Gen4Menu.open(board, data, Sheet.MENUS, rows, corner, wide)
	menu.loop = true
	menu.text_x = CHOICE_X
	menu.draw()
	var out: int = Gen4List.NOTHING
	while out == Gen4List.NOTHING:
		await stepped
		out = menu.step(_pad)
		if menu.heard:
			sound(&"SEQ_SE_DP_SELECT")
	menu.close()
	return out


func _agree() -> bool:
	if card != null:
		return await _agree_by_touch()
	return await _choose([look["yes"], int(look["yes"]) + 1], ANSWERS, ANSWERS_WIDE) == 0


func _pick(rows: Array, area: Rect2i, help: Callable, from: int = 0, dull: Callable = Callable(), loop: bool = false) -> int: ## `ListMenu_ProcessInput`: a row from 0; the last is given up with. [param help] is told where the cursor is; the last row but one refuses as long as it is [param dull].
	var window: Gen4Window = _framed(area)
	var list := Gen4List.new(window, Gen4Font.of(data), range(rows.size()).map(func(row: int) -> Array: return [texts[rows[row]], row]), rows.size(), Vector2i(0, from))
	list.text_x = CHOICE_X
	list.drawn = func(row: int, _y: int) -> void: window.colours(DULL if dull.is_valid() and dull.call(row) else 1, 2, 15)
	list.draw()
	help.call(from)
	var out: int = Gen4List.NOTHING
	while out == Gen4List.NOTHING:
		await stepped
		var before: int = list.at
		out = list.step(_pad)
		if loop and out == Gen4List.NOTHING and not list.moved and (_pad.hit(PokeButton.UP) or _pad.hit(PokeButton.DOWN)):
			list.move(rows.size() - 1 if before == 0 else 1 - rows.size())
		if out == rows.size() - 2 and dull.is_valid() and dull.call(out):
			sound(&"SEQ_SE_DP_BOX03")
			out = Gen4List.NOTHING
		elif out != Gen4List.NOTHING or list.moved:
			sound(&"SEQ_SE_DP_SELECT")
		if list.moved:
			help.call(list.at)
	_drop(window)
	return rows.size() - 1 if out == Gen4List.CANCEL else out


func _serve(which: Gen4FrontierCastle.Stat, menu: Dictionary) -> int: ## A service's own menu: `rows` end in the next rank and the way back, `needs` are the ranks of the others, `helps` what each says, `raise` what the next rank does.
	var raising: int = menu["needs"].size()
	var rank: int = castle.at(which)
	var help: Callable = func(row: int) -> void: _say(menu["raise"][rank - 1] if row == raising else menu["helps"][row])
	var dull: Callable = func(row: int) -> bool: return rank == castle.most_rank(which) if row == raising else row < raising and rank < int(menu["needs"][row])
	if card != null:
		return await _pick_by_touch(menu["rows"], range(raising + 2).filter(func(row: int) -> bool: return not dull.call(row) and not (row < raising and _spent(menu, row))), help)
	return await _pick(menu["rows"], menu["area"], help, 0, dull, bool(menu.get("loop", false)))


func _spent(_menu: Dictionary, _row: int) -> bool: ## Of no use any more: HeartGold leaves it out.
	return false


func _pick_by_touch(entries: Array, rows: Array, help: Callable = Callable()) -> int: ## `TouchscreenListMenu_HandleInput`: one of [param rows] of those texts; the last to give up.
	var shown := PackedStringArray(rows.map(func(row: int) -> String: return texts[entries[row]]))
	var list := Gen4HeartGoldTouchList.new(board, data, Sheet.MENUS, Vector2i(TOUCH_LIST.x, TOUCH_LIST.y - Gen4HeartGoldTouchList.APART * rows.size()), TOUCH_ROW, shown, TOUCH_LIST.z)
	_veil(FAINT)
	var told: int = -1
	var out: int = Gen4List.NOTHING
	while out == Gen4List.NOTHING:
		if list.heard != &"":
			sound(list.heard)
		if list.at != told and help.is_valid():
			help.call(rows[list.at])
		told = list.at
		await stepped
		out = list.step(_pad)
	if list.heard != &"":
		sound(list.heard)
	list.close()
	_veil(1.0)
	return rows[-1 if out == Gen4List.CANCEL else out]


func _agree_by_touch() -> bool:
	var prompt := Gen4YesNoPrompt.new(board, data, Sheet.MENUS, TOUCH_ANSWERS, Gen4MailTalk.PROMPT_TILE, TOUCH_ROW)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = prompt.step(_pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	return answer == Gen4YesNoPrompt.YES


func _veil(share: float) -> void: ## `Sprite_SetOamMode`
	for icon: Gen4Sprite in _icons:
		icon.modulate.a = share


func _raise(which: Gen4FrontierCastle.Stat, menu: Dictionary) -> void: ## `IncreaseRank`
	_say(menu["ask"], {0: castle.rank_cost(which)})
	if not await _agree():
		return
	if not castle.rank_up(which):
		await _tell(menu["short"])
		return
	_show_points()
	_say(menu["risen"][castle.at(which) - 2], {5: state.player_name})
	await _press()
	_sparkle(menu["spot"])


func _sparkle(spot: Vector2i) -> void: ## `BattleCastleAppSprite_PlaySparkleAnim`
	_sparkles.position = Vector2(spot)
	_sparkles.visible = true
	_sparkles.play(Anim.SPARKLES, true)
	sound(&"SEQ_SE_DP_PIRORIRO2")
	sound(&"SEQ_SE_DP_DANSA4")


func _play_over(anim: Anim, spot: Vector2i) -> void: ## Once, over a Pokémon.
	var shown: Gen4Sprite = _sprite(anim, spot + Vector2i(STEP_X * at, 0), 0)
	while not shown.finished():
		await stepped
	_drop(shown)


# --- Choosing a Pokémon ----------------------------------------------------------------------------------------

func _invite() -> void: ## `PrintMonSelectionStrings`
	var leaving: Gen4Window = _bare(LEAVE, Sheet.TEXTS)
	if card != null:
		leaving.write(Gen4Font.of(data), texts[int(look["choose"]) + 1], 0, 5)
	else:
		leaving.write_centred(Gen4Font.of(data), texts[int(look["choose"]) + 1], 5)
	_say(look["choose"], {}, INVITATION)


func _browse() -> void:
	while true:
		await stepped
		if _move():
			_place()
		if _pad.hit(PokeButton.A) or card != null and _touched():
			sound(&"SEQ_SE_DP_SELECT")
			if at == mons.size():
				return
			_hush()
			await _options()
			_hush()
			_invite()
		elif _pad.hit(PokeButton.B) and at != mons.size():
			if card != null:
				_back_to = at
			at = mons.size()
			_place()


func _touched() -> bool:
	for slot: int in mons.size() + 1:
		if _pad.touched_in(TOUCH_EXIT if slot == mons.size() else Rect2i(TOUCH.position + Vector2i(STEP_X * slot, 0), TOUCH.size)):
			at = slot
			_place()
			return true
	return false


func _move() -> bool: ## `UpdateSelectedMon`
	var from: int = at
	if at == mons.size():
		if _pad.hit(PokeButton.UP):
			at = _back_to
	elif _pad.hit(PokeButton.LEFT):
		at = posmod(at - 1, mons.size())
	elif _pad.hit(PokeButton.RIGHT):
		at = (at + 1) % mons.size()
	elif _pad.hit(PokeButton.DOWN):
		_back_to = at
		at = mons.size()
	return at != from


func _place() -> void:
	sound(&"SEQ_SE_DP_SELECT")
	_cursor.play(Anim.EXIT if at == mons.size() else Anim.MON, true)
	_cursor.position = Vector2(EXIT if at == mons.size() else CURSOR + Vector2i(STEP_X * at, 0))
	_show_card()


func _show_card() -> void:
	if card != null:
		card.write(mons[at] if at < mons.size() else {}, _knowledge())


func _knowledge() -> Dictionary: ## What the card may tell.
	return Gen4HeartGoldCastleCard.ALL


func _options() -> void: ## Until something is bought or the menu given up.
	var menu: Dictionary = look["options"]
	while true:
		_hush()
		var help: Callable = func(row: int) -> void: _say(int(menu["helps"]) + row, {}, MESSAGE if card != null else HELP)
		if card != null:
			_option = await _pick_by_touch(menu["rows"], range(menu["rows"].size()).filter(_offers), help)
		else:
			_option = await _pick(menu["rows"], menu["area"], help, _option)
		_hush()
		if _option == menu["rows"].size() - 1 or await _open_option(_option):
			return


func _offers(_which: int) -> bool: ## Of the options, in HeartGold.
	return true


func _open_option(_which: int) -> bool: ## True to go back to choosing a Pokémon.
	return true


# --- The page over them ----------------------------------------------------------------------------------------

func _open_to(_slot: int, _moves: bool) -> bool: ## Whether its page can be read.
	return true


func _read(moves: bool) -> void: ## `ShowMonSummary` and `ShowMovesList`
	_hush()
	_cover(look["pages"][int(moves)])
	var window: Gen4Window = _bare(look["page"])
	_write_page(window, moves)
	while true:
		await stepped
		if _pad.hit(PokeButton.LEFT) or _pad.hit(PokeButton.RIGHT):
			_turn(-1 if _pad.hit(PokeButton.LEFT) else 1, moves)
			_write_page(window, moves)
		elif _pad.hit(PokeButton.A) or _pad.hit(PokeButton.B):
			break
	sound(&"SEQ_SE_DP_SELECT")
	_drop(window)
	top.layer(Sheet.OVER).visible = false


func _cover(map: int) -> void:
	top.layer(Sheet.OVER).load_map(files, PICTURES, map)
	top.layer(Sheet.OVER).visible = true


func _turn(way: int, moves: bool) -> void:
	for far: int in range(1, mons.size()):
		var next: int = posmod(at + way * far, mons.size())
		if _open_to(next, moves):
			at = next
			_place()
			return


func _write_page(window: Gen4Window, moves: bool) -> void:
	window.fill(0)
	if moves:
		_write_moves(window, mons[at])
	else:
		_write_stats(window, mons[at])


func _write_stats(window: Gen4Window, mon: Dictionary) -> void: ## `PrintPokemonSummary`
	var font: Gen4Font = Gen4Font.of(data)
	var entry: int = look["stats"]
	var left: int = look["page_x"]
	for value: String in [Gen4Records.item_text(data, int(mon["item"])), data.gen4_names(&"nature_names")[Gen4Mon.nature(mon)], data.gen4_names(&"ability_names")[int(mon["ability"])]]:
		var y: int = 8 * (entry - int(look["stats"])) + 8
		window.write(font, texts[entry], left, y)
		window.write(font, Gen4Text.filled(texts[entry + 1], {0: value}), left + 64, y)
		entry += 2
	for index: int in STATS.size():
		var spot := Vector2i(left + 96 * (index % 2), 56 + 16 * (index / 2))
		window.write(font, texts[entry], spot.x, spot.y)
		window.write_right(font, Gen4Text.filled(texts[entry + 1], {0: Gen4SummaryText.padded(int(mon["stats"][STATS[index]]), 3)}), spot.x + 80, spot.y)
		entry += 2


func _write_moves(window: Gen4Window, mon: Dictionary) -> void: ## `PrintAllMoves`
	var font: Gen4Font = Gen4Font.of(data)
	for slot: int in mon["moves"].size():
		var y: int = 12 + 24 * slot
		window.write(font, data.gen4_names(&"move_names")[int(mon["moves"][slot])], int(look["page_x"]) + 24, y)
		var left: String = Gen4Text.filled(texts[look["pp"]], {4: str(mon["pp"][slot]), 5: str(Gen4Mon.slot_max_pp(data, mon, slot))})
		window.write(font, left, int(look["page_x"]) + 137 - (font.text_width(left) + 1) / 2, y)
