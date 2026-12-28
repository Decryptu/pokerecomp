class_name Gen5BattlePartyPages
extends Gen4BattlePartyPages

## What [Gen5BattlePartyScreen] writes and draws (`select_party_list_bmp.c`, `select_party_list_obj.c`).

const Word := Gen5BattlePartyLayout.Word
const HP_MARK := Vector2i(87, 28) ## In a plate,
const HP_MARK_SUMMARY := Vector2i(223, 52) ## and on the summary.
const HP_ROW: int = Row.HEARTS
const TROUGH_PRIORITY: int = 2
const SLASH := Vector2i(92, 32)
const LEVEL_AT := Vector2i(8, 32)
const MOVE_TYPES_HERE: Array[Vector2i] = [Vector2i(30, 80), Vector2i(158, 80), Vector2i(30, 128), Vector2i(158, 128), Vector2i(94, 176)]
const ABOUT_HERE: Dictionary = {
	&"type": Vector2i(136, 40), &"class": Vector2i(24, 80), &"name": Rect2i(4, 4, 11, 2), &"pp": Rect2i(20, 4, 2, 2), &"left": Rect2i(23, 4, 5, 2),
	&"category": Rect2i(4, 7, 9, 2), &"side": -1, &"kind": Rect2i(6, 9, 8, 2), &"power": Rect2i(16, 7, 8, 2), &"strength": Rect2i(25, 7, 3, 2),
	&"accuracy": Rect2i(16, 9, 8, 2), &"precision": Rect2i(25, 9, 3, 2), &"text": Rect2i(1, 12, 30, 6),
}
const SURE: int = 100 ## A move of a higher accuracy never misses.

var _asks: Gen5BattlePartyScreen


func _init(over: Gen5BattlePartyScreen) -> void:
	super(over)
	_asks = over
	about = ABOUT_HERE
	types_at = MOVE_TYPES_HERE
	ability_at = Rect2i(2, 11, 18, 4)
	told = skin.white


func _load_colours(colours: Gen4Palette) -> void:
	colours.put(Gen5Pics.icon_colours(data), Row.ICONS * Gen4Palette.ROW)
	for row: Array in [[Gen5Common.Icons.TYPE, Row.TYPES], [Gen5Common.Icons.STATUS, Row.STATUS], [Gen5Common.Icons.HELD, Row.HELD],
		[Gen5Common.Icons.HP, HP_ROW]]:
		Gen5Common.load_colours(data, colours, row[0], row[1])


func _put(button: int, icon: Gen5Common.Icons, sequence: int, at: Vector2i, row: int, number: int = 0) -> Gen4Sprite:
	return screen.sprite(button, Gen5Common.cells(data, icon, number), sequence, at, row, 0)


func _put_trough(button: int, at: Vector2i) -> void: ## That the bar is drawn over.
	var out: Gen4Sprite = screen.surface.sprite(Gen5Common.cells(data, Gen5Common.Icons.HP), 0, at, TROUGH_PRIORITY)
	out.row = HP_ROW
	screen.keep(button, out)


func _icon_of(mon: Dictionary) -> Array:
	var gender: int = Gen5Mon.gender(data, mon)
	return [Gen5Pics.icon(data, mon["species"], gender, mon["form"], mon["egg"]), Gen5Pics.icon_row(data, mon["species"], gender, mon["form"], mon["egg"])]


func _put_mark(button: int, item: int, at: Vector2i) -> void:
	_put(button, Gen5Common.Icons.HELD, int(Gen4Bag.is_mail(data, item)), at, Row.HELD)


func _put_status(button: int, mon: Dictionary, at: Vector2i) -> Gen4Sprite:
	var status: int = Gen5Common.status_of(mon)
	return null if status == Gen5Common.Status.NONE else _put(button, Gen5Common.Icons.STATUS, status, at, Row.STATUS)


func _put_type(button: int, type: int, at: Vector2i) -> void:
	_put(button, Gen5Common.Icons.TYPE, 0, at, Row.TYPES + Gen5Common.type_row(data, type), type)


func _put_class(kind: int, at: Vector2i) -> Gen4Sprite:
	return _put(screen.loose(), Gen5Common.Icons.TYPE, 0, at, Row.TYPES + Gen5Common.CLASS_ROWS[kind], Gen5Common.FIRST_CLASS + kind)


func _name_of(mon: Dictionary) -> String:
	return data.gen4_names(&"species_names")[Gen5PartyPanels.EGG_NAME_HERE] if bool(mon["egg"]) else String(mon["nickname"])


func _gender_of(mon: Dictionary, _place: int) -> Array:
	return super(mon, 0)


func _draw_party() -> void:
	super()
	for place: int in SLOTS.size():
		if not screen.mon_at(place).is_empty() and not bool(screen.mon_at(place)["egg"]):
			_put_trough(place, SLOTS[place] + HP_MARK)


func _write_figures(window: Gen4Window, mon: Dictionary, well: bool) -> void:
	var numbers: Gen4Font = Gen5Font.of(data, Gen5Font.NUMBERS)
	var slash: int = SLASH.x - numbers.text_width("/") / 2
	window.write(numbers, "/", slash, SLASH.y)
	window.write_right(numbers, str(mon["hp"]), slash, SLASH.y)
	window.write(numbers, str(Gen5Mon.max_hp(mon)), slash + numbers.text_width("/"), SLASH.y)
	if well:
		window.write(numbers, "L%d" % int(mon["level"]), LEVEL_AT.x, LEVEL_AT.y)


func _draw_bar(window: Gen4Window, mon: Dictionary, at: Vector2i) -> void:
	var most: int = Gen5Mon.max_hp(mon)
	var ink: int = BAR_INKS.get(Gen4PartyPanels.health(int(mon["hp"]), most), BAR_INK_ELSE)
	var width: int = Gen4PartyPanels.filled(int(mon["hp"]), most)
	for line: int in 2:
		window.fill_rect(Rect2i(at + Vector2i(0, 3 + line), Vector2i(width, 1)), ink + line)


func _shift_label() -> String: ## Or why it cannot be.
	if int(screen.mon()["hp"]) == 0:
		return _asks.word(Word.FAINTED)
	return _asks.word(Word.FIGHTS) if _asks.fights(_asks.at) else _asks.word(Word.CHOSEN) if _asks.called(_asks.at) else super()


func _draw_head(_status: bool, types: bool = true) -> void:
	super(true, types)


func _draw_summary() -> void:
	super()
	_put_trough(screen.loose(), HP_MARK_SUMMARY)


func _class_name(kind: int) -> String:
	return screen.text([Text.STATUS, Text.PHYSICAL, Text.SPECIAL][kind])


func _accuracy(row: Dictionary) -> int:
	return int(row["accuracy"]) if int(row["accuracy"]) <= SURE else 0


func refuse_hidden() -> void:
	await screen.tell(screen.text(Text.HIDDEN_MOVE))
