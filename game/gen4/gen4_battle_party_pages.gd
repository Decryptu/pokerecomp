class_name Gen4BattlePartyPages
extends RefCounted

## What [Gen4BattlePartyScreen] writes and draws on each of its screens (`battle_party_text.c`, `battle_party_sprites.c`).

const Text := Gen4BattlePartyLayout.Text
enum Row { CURSOR, ICONS, TYPES = 4, STATUS = 7, HELD, HEARTS } ## Of the sprites' colours.
const NAME_ROW: int = 9 ## The background colours names on buttons take.
const MALE_INKS: Array[Vector3i] = [Vector3i(10, 11, 0), Vector3i(7, 8, 0)] ## On a button, and beside the types.
const FEMALE_INKS: Array[Vector3i] = [Vector3i(12, 13, 0), Vector3i(3, 4, 0)]
const SLOTS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(128, 8), Vector2i(0, 48), Vector2i(128, 56), Vector2i(0, 96), Vector2i(128, 104)]
const SLOT_TILES := Vector2i(15, 5)
const SLOT_HP := Vector2i(56, 32)
const SLOT_BAR := Vector2i(64, 24)
const BAR_INKS: Dictionary = {Gen4PartyPanels.Icon.YELLOW: 3, Gen4PartyPanels.Icon.RED: 5}
const BAR_INK_ELSE: int = 1
const HEAD := Vector2i(24, 12) ## The icon beside the name.
const HEAD_NAME := Rect2i(5, 1, 9, 2)
const HEAD_STATUS := Vector2i(198, 20)
const HEAD_TYPES: Array[Vector2i] = [Vector2i(130, 16), Vector2i(164, 16)]
const MOVE_TYPES: Array[Vector2i] = [Vector2i(24, 80), Vector2i(152, 80), Vector2i(24, 128), Vector2i(152, 128), Vector2i(88, 176)]
const MOVE_BOXES: Array[Rect2i] = [Rect2i(1, 6, 14, 5), Rect2i(17, 6, 14, 5), Rect2i(1, 12, 14, 5), Rect2i(17, 12, 14, 5), Rect2i(9, 18, 14, 5)]
const PP_MIDDLE: int = 80
const PAGE_LABEL := Rect2i(13, 20, 11, 3)
const SUMMARY_LABELS: Array = [
	[Text.LEVEL, Rect2i(1, 4, 4, 2)], [Text.NEXT_LEVEL, Rect2i(1, 6, 11, 2)], [Text.HP, Rect2i(21, 4, 2, 2)], [Text.ATTACK, Rect2i(21, 7, 6, 2)], [Text.DEFENSE, Rect2i(21, 9, 6, 2)],
	[Text.SP_ATTACK, Rect2i(21, 11, 6, 2)], [Text.SP_DEFENSE, Rect2i(21, 13, 6, 2)], [Text.SPEED, Rect2i(21, 15, 6, 2)],
]
const STATS: Array[int] = [1, 2, 4, 5, 3] ## Of [constant Gen4Mon.STAT_KEYS], down the page.
const STAT := Rect2i(28, 7, 3, 2)
const ABILITY := Rect2i(1, 11, 18, 4)
const EXP_BAR := Vector2i(10, 8)
const EXP_TILES: int = 8
const EXP_TILE: int = 22 ## The first of nine, empty to full.
const CONTEST_TYPES: int = 18 ## The first of them, after the types.
const HEARTS_AT := Vector2i(2, 14)
const EMPTY_HEART: int = 293
const FULL_HEART: int = 320
const SHEET_WIDTH: int = 32
const HEARTS: int = 6
const ABOUT: Dictionary = { ## Where the page about a move has what: the icons, then the texts, in tiles.
	&"type": Vector2i(136, 48), &"class": Vector2i(24, 88), &"name": Rect2i(4, 5, 11, 2), &"pp": Rect2i(20, 5, 2, 2), &"left": Rect2i(23, 5, 5, 2),
	&"category": Rect2i(1, 8, 12, 2), &"side": 0, &"kind": Rect2i(6, 10, 7, 2), &"power": Rect2i(1, 13, 8, 2), &"strength": Rect2i(10, 13, 3, 2),
	&"accuracy": Rect2i(1, 16, 8, 2), &"precision": Rect2i(10, 16, 3, 2), &"text": Rect2i(16, 8, 15, 10),
}

var screen: Gen4BattlePartyScreen
var data: GameData
var skin: Gen4BattleSkin
var about: Dictionary = ABOUT
var types_at: Array[Vector2i] = MOVE_TYPES
var ability_at := ABILITY
var told: Vector3i ## The inks of what is said of a move.
var _figures: Array = [] ## What goes when a hidden machine's move cannot be forgotten: the category, the power and the accuracy.
var _slots: Array[Gen4Window] = []
var _statuses: Array = []
var _moves: Array[Gen4Window] = []


func _init(over: Gen4BattlePartyScreen) -> void:
	screen = over
	data = over.data
	skin = over.skin
	told = skin.plain
	_load_colours(over.surface.sprite_colours)


func _load_colours(colours: Gen4Palette) -> void:
	colours.put(Gen4Pics.icon_colours(data), Row.ICONS * Gen4Palette.ROW)
	Gen4TypeIcons.load_colours(colours, data, Row.TYPES)
	colours.load(screen.files, Gen4PartyPanels.STATUS_ARCHIVE, Gen4PartyPanels.STATUS_COLOURS, Row.STATUS, 1)
	colours.load(screen.files, Gen4PartyPanels.ARCHIVE, Gen4PartyPanels.Member.HELD_COLOURS, Row.HELD, 1)


func draw(which: StringName) -> void:
	_figures.clear()
	_slots.clear()
	_statuses.clear()
	_moves.clear()
	call(StringName("_draw_" + String(which)))


func _sprite(button: int, archive: StringName, member: int, sequence: int, at: Vector2i, row: int) -> Gen4Sprite: ## [param member] is its animations'; its cells and its tiles follow.
	return screen.sprite(button, Gen4Cells.open(screen.files, archive, member + 2, member + 1, member), sequence, at, row, 0)


func _put_icon(button: int, mon: Dictionary, at: Vector2i) -> void: ## With what it holds.
	var status: int = Gen4PartyPanels.status_icon(mon)
	var bounce: int = Gen4PartyPanels.Icon.SICK if status < Gen4PartyPanels.Status.FAINTED else Gen4PartyPanels.health(int(mon["hp"]), Gen4Mon.max_hp(mon))
	var icon: Array = _icon_of(mon)
	screen.bounce(screen.sprite(button, icon[0], bounce, at, Row.ICONS + int(icon[1]), 1))
	if int(mon["item"]) != 0:
		_put_mark(button, int(mon["item"]), at + Vector2i(8, 8))
	if int(mon.get("capsule", 0)) != 0:
		_sprite(button, Gen4PartyPanels.ARCHIVE, Gen4PartyPanels.Member.HELD, Gen4PartyPanels.Held.SEAL, at + Vector2i(16, 8), Row.HELD)


func _icon_of(mon: Dictionary) -> Array: ## Its cells and their row.
	var form: int = int(mon.get("form", 0))
	return [Gen4Pics.icon(data, mon["species"], form, mon["egg"]), Gen4Pics.icon_row(data, mon["species"], form, mon["egg"])]


func _put_mark(button: int, item: int, at: Vector2i) -> void:
	var mail: bool = Gen4Bag.pocket_of(data, item) == Gen4Bag.Pocket.MAIL
	_sprite(button, Gen4PartyPanels.ARCHIVE, Gen4PartyPanels.Member.HELD, Gen4PartyPanels.Held.MAIL if mail else Gen4PartyPanels.Held.ITEM, at, Row.HELD)


func _put_status(button: int, mon: Dictionary, at: Vector2i) -> Gen4Sprite:
	var status: int = Gen4PartyPanels.status_icon(mon)
	return null if status == Gen4PartyPanels.Status.NONE else _sprite(button, Gen4PartyPanels.STATUS_ARCHIVE, Gen4PartyPanels.STATUS_MEMBER, status, at, Row.STATUS)


func _put_type(button: int, type: int, at: Vector2i) -> void:
	screen.sprite(button, Gen4TypeIcons.type(data, type), 0, at, Row.TYPES + Gen4TypeIcons.row_of(data, type), 0)


func _put_class(kind: int, at: Vector2i) -> Gen4Sprite: ## Of a move.
	return screen.sprite(screen.loose(), Gen4TypeIcons.class_of_move(data, kind), 0, at, Row.TYPES + Gen4TypeIcons.CLASS_ROWS[kind], 0)


func _name_of(mon: Dictionary) -> String:
	return data.gen4_names(&"species_names")[Gen4PartyPanels.EGG_NAME] if bool(mon["egg"]) else String(mon["nickname"])


func _gender_of(mon: Dictionary, place: int) -> Array: ## The mark and its inks, or nothing; a Nidoran named for its species has it in its name.
	var gender: int = Gen4Mon.gender(data, mon)
	if bool(mon["egg"]) or gender == Gen4Mon.GENDERLESS or int(mon["species"]) in Gen4PartyPanels.NIDORAN and not Gen4Mon.has_nickname(data, mon):
		return []
	var male: bool = gender == Gen4Mon.GENDER_MALE
	return [screen.text(Text.MALE if male else Text.FEMALE), (MALE_INKS if male else FEMALE_INKS)[place]]


func _caption(button: int, text: String, area: Rect2i, y: int = 6) -> Gen4Window: ## What a button says.
	return screen.line(button, text, area, skin.names, 0, Vector2i(0, y - skin.rise), Gen4Font.BUTTONS, NAME_ROW)


# --- The party and one of it ----------------------------------------------------------------------------------

func _draw_party() -> void:
	for place: int in SLOTS.size():
		_slots.append(null)
		_statuses.append(null)
		var mon: Dictionary = screen.mon_at(place)
		if mon.is_empty():
			continue
		_put_icon(place, mon, SLOTS[place] + Vector2i(16, 16))
		if not bool(mon["egg"]):
			_statuses[place] = _put_status(place, mon, SLOTS[place] + Vector2i(28, 40))
		_slots[place] = screen.box(place, Rect2i(SLOTS[place] / Nds2d.TILE, SLOT_TILES), NAME_ROW)
		write_slot(place, mon)
	screen.option(Text.USE_ON if screen.item != 0 else Text.CHOOSE)


func write_slot(place: int, mon: Dictionary) -> void: ## `RenderPartyPokemonStats` and the rest of its button.
	var window: Gen4Window = _slots[place]
	window.fill(0)
	screen.print_in(window, _name_of(mon), skin.names, -1, Vector2i(32, 8 - skin.rise), Gen4Font.BUTTONS)
	if bool(mon["egg"]):
		return
	var gender: Array = _gender_of(mon, 0)
	if not gender.is_empty():
		screen.print_in(window, gender[0], gender[1], 1, Vector2i(0, 8 - skin.rise))
	window.colours(skin.white.x, skin.white.y, 0)
	_draw_bar(window, mon, SLOT_BAR)
	_write_figures(window, mon, Gen4PartyPanels.status_icon(mon) == Gen4PartyPanels.Status.NONE)


func _write_figures(window: Gen4Window, mon: Dictionary, well: bool) -> void: ## The HP and, of one that is [param well], the level.
	Gen4Digits.number(window, data, int(mon["hp"]), SLOT_HP, 3)
	Gen4Digits.mark(window, data, Gen4Digits.Mark.SLASH, SLOT_HP + Vector2i(24, 0))
	Gen4Digits.number(window, data, Gen4Mon.max_hp(mon), SLOT_HP + Vector2i(32, 0))
	if well:
		Gen4Digits.level(window, data, int(mon["level"]), Vector2i(8, 32))


func heal_slot(place: int) -> void: ## What ailed it no longer shows.
	if _statuses[place] != null:
		(_statuses[place] as Gen4Sprite).visible = false


func _draw_bar(window: Gen4Window, mon: Dictionary, at: Vector2i) -> void: ## `DrawHealthBar`
	var most: int = Gen4Mon.max_hp(mon)
	var ink: int = BAR_INKS.get(Gen4PartyPanels.health(int(mon["hp"]), most), BAR_INK_ELSE)
	var width: int = Gen4PartyPanels.filled(int(mon["hp"]), most)
	window.fill_rect(Rect2i(at + Vector2i(0, 1), Vector2i(width, 4)), ink + 1)
	window.fill_rect(Rect2i(at + Vector2i(0, 2), Vector2i(width, 2)), ink)


func _draw_select() -> void:
	var mon: Dictionary = screen.mon()
	_put_icon(0, mon, Vector2i(128, 72))
	var window: Gen4Window = screen.box(0, Rect2i(10, 4, 12, 3), NAME_ROW)
	var gender: Array = _gender_of(mon, 0)
	var letters: Gen4Font = skin.letters(Gen4Font.BUTTONS)
	var wide: int = letters.text_width(_name_of(mon))
	var from: int = (window.tiles.x * Nds2d.TILE - wide - (0 if gender.is_empty() else 8 + skin.letters(Gen4Font.SYSTEM).text_width(gender[0]))) / 2
	screen.print_in(window, _name_of(mon), skin.names, -1, Vector2i(from, 8 - skin.rise), Gen4Font.BUTTONS)
	if not gender.is_empty():
		screen.print_in(window, gender[0], gender[1], -1, Vector2i(from + wide + 8, 8))
	_caption(0, _shift_label(), Rect2i(11, 12, 10, 3))
	if not bool(mon["egg"]):
		_caption(1, screen.text(Text.SUMMARY), Rect2i(1, 20, 11, 3))
		_caption(2, screen.text(Text.CHECK_MOVES), Rect2i(14, 20, 11, 3))


func _shift_label() -> String:
	return screen.text(Text.SHIFT)


# --- The pages about it ---------------------------------------------------------------------------------------

func _draw_head(status: bool, types: bool = true) -> void: ## The Pokémon a page is about, at its top.
	var mon: Dictionary = screen.mon()
	var loose: int = screen.loose()
	_put_icon(loose, mon, HEAD)
	if status:
		_put_status(loose, mon, HEAD_STATUS)
	if types:
		var its: Array = Gen4Mon.types(data, mon)
		for place: int in 1 if its[0] == its[-1] else 2:
			_put_type(loose, its[place], HEAD_TYPES[place])
	var window: Gen4Window = screen.line(loose, _name_of(mon), HEAD_NAME, skin.white)
	var gender: Array = _gender_of(mon, 1)
	if not gender.is_empty():
		screen.print_in(window, gender[0], gender[1], 1)


func _draw_summary() -> void:
	var mon: Dictionary = screen.mon()
	var loose: int = screen.loose()
	_draw_head(true)
	for row: Array in SUMMARY_LABELS:
		screen.line(loose, screen.text(row[0]), row[1], skin.white)
	screen.line(loose, str(mon["level"]), Rect2i(5, 4, 3, 2), skin.white)
	_draw_experience(mon)
	_fraction(screen.box(loose, Rect2i(24, 4, 7, 2)), int(mon["hp"]), Gen4Mon.max_hp(mon), 28, skin.plain)
	_draw_bar(screen.box(loose, Rect2i(25, 6, 6, 1), NAME_ROW), mon, Vector2i.ZERO)
	for place: int in STATS.size():
		screen.line(loose, str(mon["stats"][STATS[place]]), Rect2i(STAT.position + Vector2i(0, 2 * place), STAT.size), skin.plain, 1)
	var ability: int = Gen4Mon.ability(data, mon)
	screen.line(loose, data.gen4_names(&"ability_names")[ability], Rect2i(1, 9, 11, 2), skin.white)
	screen.line(loose, data.gen4_names(&"ability_descriptions")[ability], ability_at, skin.plain)
	var item: int = int(mon["item"])
	screen.line(loose, screen.text(Text.NO_ITEM) if item == 0 else Gen4Records.item_text(data, item), Rect2i(4, 16, 12, 2), skin.white)
	if item != 0:
		_put_mark(loose, item, Vector2i(20, 132))
	_caption(2, screen.text(Text.CHECK_MOVES), PAGE_LABEL)


func _draw_experience(mon: Dictionary) -> void: ## `DrawXPBar`
	var level: int = int(mon["level"])
	var from: int = Gen4Mon.exp_for_level(data, mon["species"], level)
	var to: int = Gen4Mon.exp_for_level(data, mon["species"], mini(level + 1, Gen4Mon.MAX_LEVEL))
	screen.line(screen.loose(), str(maxi(to - int(mon["exp"]), 0)), Rect2i(13, 6, 6, 2), skin.plain, 1)
	var pixels: int = Gen4PartyPanels.filled(int(mon["exp"]) - from, to - from, EXP_TILES * Nds2d.TILE) if to > from else 0
	for tile: int in EXP_TILES:
		screen.set_tile(EXP_BAR + Vector2i(tile, 0), EXP_TILE + clampi(pixels - tile * Nds2d.TILE, 0, Nds2d.TILE))


func _fraction(window: Gen4Window, now: int, most: int, middle: int, inks: Vector3i, y: int = 0) -> void: ## About a slash whose middle is at [param middle].
	var letters: Gen4Font = skin.letters(Gen4Font.SYSTEM)
	var slash: int = letters.text_width("/")
	window.colours(inks.x, inks.y, inks.z)
	window.write(letters, "/", middle - slash / 2, y)
	window.write_right(letters, str(now), middle - slash / 2, y)
	window.write(letters, str(most), middle + slash / 2 + slash % 2, y)


func _draw_moves() -> void:
	_draw_head(true)
	_draw_known()
	_caption(6, screen.text(Text.SUMMARY), PAGE_LABEL)


func _draw_restore() -> void:
	_draw_head(false)
	_draw_known()
	if not screen.fills_all():
		screen.option(Text.WHICH_MOVE)


func _draw_learn() -> void:
	_draw_head(false, not screen.contest)
	_draw_known()
	_draw_move(Gen4Mon.MOVES, screen.taught, Gen4Mon.max_pp(data, screen.taught, 0), Gen4Mon.max_pp(data, screen.taught, 0))


func _draw_known() -> void:
	var mon: Dictionary = screen.mon()
	for slot: int in Gen4Mon.MOVES:
		if screen.move_at(slot) == 0:
			_moves.append(null)
		else:
			_draw_move(slot, screen.move_at(slot), int(mon["pp"][slot]), Gen4Mon.slot_max_pp(data, mon, slot))


func _draw_move(slot: int, move: int, now: int, most: int) -> void:
	_moves.append(screen.box(slot, MOVE_BOXES[slot], NAME_ROW))
	_put_type(slot, _type_of(move), types_at[slot])
	write_move(slot, move, now, most)


func write_move(slot: int, move: int, now: int, most: int) -> void:
	var window: Gen4Window = _moves[slot]
	window.fill(0)
	screen.print_in(window, Gen4Records.move_name(data, move), skin.names, 0, Vector2i(0, 8 - skin.rise), Gen4Font.BUTTONS)
	screen.print_in(window, screen.text(Text.PP_LABEL), skin.white, -1, Vector2i(40, 24))
	_fraction(window, now, most, PP_MIDDLE + skin.letters(Gen4Font.SYSTEM).text_width("/") / 2, skin.white, 24)


func _type_of(move: int) -> int: ## A contest's kind of move stands after the types.
	var row: Dictionary = data.move(move)
	return CONTEST_TYPES + int(row["contest_type"]) if screen.contest else int(row["type"])


# --- One move -------------------------------------------------------------------------------------------------

func _draw_about() -> void:
	_draw_head(true)
	_describe(screen.move_at(screen.move), int(screen.mon()["pp"][screen.move]), Gen4Mon.slot_max_pp(data, screen.mon(), screen.move))


func _draw_confirm() -> void:
	var known: bool = screen.move < Gen4Mon.MOVES
	var move: int = screen.wanted()
	var most: int = Gen4Mon.slot_max_pp(data, screen.mon(), screen.move) if known else Gen4Mon.max_pp(data, move, 0)
	_draw_head(false, not screen.contest)
	if screen.contest:
		_describe_for_contests(move, int(screen.mon()["pp"][screen.move]) if known else most, most)
	else:
		_describe(move, int(screen.mon()["pp"][screen.move]) if known else most, most)
	_caption(0, screen.text(Text.FORGET if known else Text.GIVE_UP), Rect2i(7, 20, 12, 3))


func _describe(move: int, now: int, most: int) -> void:
	var row: Dictionary = data.move(move)
	var loose: int = screen.loose()
	_put_type(loose, int(row["type"]), about[&"type"])
	var kind: int = int(row["class"])
	screen.line(loose, row["name"], about[&"name"], skin.white)
	screen.line(loose, screen.text(Text.PP_LABEL), about[&"pp"], skin.white)
	_fraction(screen.box(loose, about[&"left"]), now, most, 20, skin.white)
	screen.line(loose, screen.text(Text.CATEGORY), about[&"category"], skin.white, about[&"side"])
	screen.line(loose, screen.text(Text.POWER), about[&"power"], skin.white)
	screen.line(loose, screen.text(Text.ACCURACY), about[&"accuracy"], skin.white)
	_figures = [
		_put_class(kind, about[&"class"]), screen.line(loose, _class_name(kind), about[&"kind"], told, -1 if skin.rise > 0 else 0),
		screen.line(loose, _figure(int(row["power"]), 2), about[&"strength"], skin.plain, 1),
		screen.line(loose, _figure(_accuracy(row), 1), about[&"precision"], skin.plain, 1), screen.line(loose, row["description"], about[&"text"], told),
	]


func _class_name(kind: int) -> String:
	return screen.text([Text.PHYSICAL, Text.SPECIAL, Text.STATUS][kind])


func _accuracy(row: Dictionary) -> int: ## 0 for a move that never misses.
	return int(row["accuracy"])


func _figure(value: int, least: int) -> String:
	return str(value) if value >= least else screen.text(Text.DASHES)


func _describe_for_contests(move: int, now: int, most: int) -> void:
	var row: Dictionary = data.move(move)
	var loose: int = screen.loose()
	var effects: PackedStringArray = data.gen4_names(&"contest_effects")
	_put_type(loose, _type_of(move), Vector2i(136, 72))
	screen.line(loose, row["name"], Rect2i(4, 8, 11, 2), skin.white)
	screen.line(loose, screen.text(Text.PP_LABEL), Rect2i(20, 8, 2, 2), skin.white)
	_fraction(screen.box(loose, Rect2i(23, 8, 5, 2)), now, most, 20, skin.white)
	screen.line(loose, screen.text(Text.APPEAL), Rect2i(2, 11, 12, 2), skin.white, 0)
	_figures = [screen.line(loose, effects[mini(Gen4SummaryRules.FIRST_EFFECT_TEXT + int(row["contest_effect"]), effects.size() - 1)], Rect2i(16, 11, 15, 6), skin.plain)]
	_show_hearts(Gen4SummaryRules.hearts(screen.files, int(row["contest_effect"])))


func _show_hearts(full: int) -> void:
	for heart: int in HEARTS:
		for part: int in 4:
			var spot := Vector2i(part % 2, part / 2)
			screen.set_tile(HEARTS_AT + Vector2i(heart * 2, 0) + spot, (FULL_HEART if heart < full else EMPTY_HEART) + spot.y * SHEET_WIDTH + spot.x)


func refuse_hidden() -> void: ## `PrintHMMovesCantBeForgottenText`: in the description's place.
	for part: CanvasItem in _figures:
		part.visible = false
	screen.line(screen.loose(), screen.text(Text.HIDDEN_MOVE), Rect2i(16, 11, 15, 6) if screen.contest else Rect2i(16, 8, 15, 10), skin.plain)
	if screen.contest:
		_show_hearts(0)
