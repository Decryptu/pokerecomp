class_name Gen3PartyView
extends RefCounted # `party_menu.c`'s slots, icons and buttons: what the party page draws under its windows.

const CONFIRM: int = 6 # Slots past the party, as the cartridges number them.
const CANCEL: int = 7
const FULL: int = 4 # `GetHPBarLevel`.
const GREEN: int = 3
const YELLOW: int = 2
const RED: int = 1
const BAR: int = 48
const NORMAL: StringName = &"normal"
const SOURCE: StringName = &"source" # The slot a switch or a Softboiled started from.
const MOVING: StringName = &"moving"
const NIDORAN_F: int = 29
const NIDORAN_M: int = 32
const ICON_WAITS: Array[int] = [29, 22, 14, 8, 6] # `sMonIconAnims` by [method level]; a fainted Pokémon's icon repeats its first frame.
const STATUS_ORDER: Dictionary = {"poison": 0, "paralysis": 1, "sleep": 2, "freeze": 3, "burn": 4, "pokerus": 5, "faint": 6}
const SLOTS: Dictionary = { # Every slot's corner in cells: alone, two at once, two with a partner's, and the page that shows that partner.
	&"single": {&"ruby": [Vector2i(0, 3), Vector2i(11, 1), Vector2i(11, 4), Vector2i(11, 7), Vector2i(11, 10), Vector2i(11, 13)],
		&"other": [Vector2i(1, 3), Vector2i(12, 1), Vector2i(12, 4), Vector2i(12, 7), Vector2i(12, 10), Vector2i(12, 13)]},
	&"double": {&"ruby": [Vector2i(0, 1), Vector2i(0, 8), Vector2i(11, 1), Vector2i(11, 5), Vector2i(11, 9), Vector2i(11, 13)],
		&"other": [Vector2i(1, 1), Vector2i(1, 8), Vector2i(12, 1), Vector2i(12, 5), Vector2i(12, 9), Vector2i(12, 13)]},
	&"multi": {&"other": [Vector2i(1, 1), Vector2i(1, 8), Vector2i(12, 2), Vector2i(12, 5), Vector2i(12, 9), Vector2i(12, 12)]},
	&"showcase": {&"other": [Vector2i(1, 2), Vector2i(12, 3), Vector2i(12, 6), Vector2i(1, 11), Vector2i(12, 12), Vector2i(12, 15)]},
}
const MAINS: Dictionary = {&"single": [0], &"double": [0, 1], &"multi": [0, 1], &"showcase": [0, 3]}
const ALLIES: Dictionary = {&"multi": [1, 4, 5], &"showcase": [3, 4, 5]} # The slots of a partner's Pokémon.
const PLACES: Dictionary = { # Corners of the text and centres of the sprites inside a wide or a main slot. `hp` and `max` are right edges in Ruby.
	&"emerald": {
		true: {"name": Vector2i(24, 11), "level": Vector2i(32, 20), "gender": Vector2i(64, 20), "hp": Vector2i(38, 37), "max": Vector2i(53, 37), "bar": Vector2i(24, 35), "note": Vector2i(12, 34),
			"icon": Vector2i(8, 16), "held": Vector2i(12, 26), "status": Vector2i(42, 28), "ball": Vector2i(8, 10)},
		false: {"name": Vector2i(22, 3), "level": Vector2i(30, 12), "gender": Vector2i(62, 12), "hp": Vector2i(102, 12), "max": Vector2i(117, 12), "bar": Vector2i(88, 10), "note": Vector2i(77, 4),
			"icon": Vector2i(8, 10), "held": Vector2i(12, 20), "status": Vector2i(40, 19), "ball": Vector2i(6, 17)}},
	&"firered": {
		true: {"name": Vector2i(24, 11), "level": Vector2i(32, 20), "gender": Vector2i(64, 20), "hp": Vector2i(38, 36), "max": Vector2i(53, 36), "bar": Vector2i(24, 35), "note": Vector2i(12, 34),
			"icon": Vector2i(8, 16), "held": Vector2i(12, 26), "status": Vector2i(48, 28), "ball": Vector2i(8, 10)},
		false: {"name": Vector2i(22, 3), "level": Vector2i(32, 12), "gender": Vector2i(64, 12), "hp": Vector2i(102, 12), "max": Vector2i(117, 12), "bar": Vector2i(88, 10), "note": Vector2i(77, 4),
			"icon": Vector2i(8, 10), "held": Vector2i(12, 20), "status": Vector2i(48, 19), "ball": Vector2i(6, 17)}},
	&"ruby": {
		true: {"name": Vector2i(32, 8), "level": Vector2i(40, 24), "gender": Vector2i(72, 24), "hp": Vector2i(60, 32), "max": Vector2i(80, 32), "bar": Vector2i(16, 32), "note": Vector2i(24, 32),
			"icon": Vector2i(16, 16), "held": Vector2i(20, 26), "status": Vector2i(56, 28)},
		false: {"name": Vector2i(32, 0), "level": Vector2i(40, 16), "gender": Vector2i(72, 16), "hp": Vector2i(124, 8), "max": Vector2i(144, 8), "bar": Vector2i(80, 8), "note": Vector2i(88, 0),
			"icon": Vector2i(16, 10), "held": Vector2i(20, 20), "status": Vector2i(56, 20)}},
}
const INK: Array[int] = [3, 2]
const GENDER_COLORS: Dictionary = {Gen3Mon.GENDER_MALE: [59, 60], Gen3Mon.GENDER_FEMALE: [75, 76]}
const GENDER_INDICES: Array[int] = [11, 12]
const BAR_COLORS: Dictionary = {FULL: [57, 58], GREEN: [57, 58], YELLOW: [73, 74], RED: [89, 90], 0: [89, 90]} # Into indices 9 and 10.
const EDGE: Array[int] = [4, 5, 6] # `sPartyBoxPalOffsets1` and `2`, and the runs `LoadPartyBoxPalette` copies there.
const FACE: Array[int] = [1, 7, 8]
const BOX_COLORS: Dictionary = {NORMAL: [[52, 53, 54], [49, 55, 56]], &"faint": [[84, 85, 86], [81, 87, 88]], &"ally": [[68, 69, 70], [65, 71, 72]]}
const BOX_CHOSEN: Dictionary = {NORMAL: [[116, 117, 118], [97, 103, 104]], &"faint": [[148, 149, 150], [97, 103, 104]], &"ally": [[132, 133, 134], [97, 103, 104]]}
const NO_BUTTON: Array[int] = [14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14] # Bare ground where CANCEL would be.
const BOX_SOURCE: Array = [[100, 101, 102], [161, 167, 168]]
const EMPTY_INDICES: Array[int] = [1, 11, 12]
const EMPTY_COLORS: Array[int] = [17, 27, 28]
const RUBY_MAIN: int = 0x24 # Ruby's two boxes are rows of tiles whose middle column repeats.
const RUBY_MAIN_ROWS: Array[int] = [0x24, 0x34, 0x34, 0x34, 0x44, 0x44, 0x54]
const RUBY_WIDE_ROWS: Array[int] = [0x50, 0x60, 0x70]
const RUBY_EMPTY_ROWS: Array[int] = [0x20, 0x30, 0x40]
const RUBY_CANCEL: Array[int] = [0x2A, 0x0B, 0x0C, 0x0D, 0x0E, 0x2F, 0x1A, 0x1B, 0x1C, 0x1D, 0x1E, 0x1F]
const RUBY_CONFIRM: Array[int] = [0x2A, 0x2B, 0x2C, 0x2D, 0x2E, 0x2F, 0x3A, 0x3B, 0x3C, 0x3D, 0x3E, 0x3F]
const RUBY_BANKS: Dictionary = {NORMAL: 3, &"faint": 5, SOURCE: 6}
const RUBY_CHOSEN: int = 4
const RUBY_BAR_BANKS: Dictionary = {FULL: 4, GREEN: 4, YELLOW: 5, RED: 6, 0: 6}
const RUBY_NOTES: Dictionary = {"no_use": 0, "first": 4, "second": 6, "third": 8, "enter": 16, "no_entry": 18, "able": 20, "not_able": 22, "learned": 24} # `DrawMonDescriptorStatus`' rows.
const RUBY_WORD_TILES: int = 0x40 # The level's and genders' tiles in the same sheet.

var party: Array = []
var layout: StringName = &"single" # A row of [constant SLOTS].
var many: bool = false # A CONFIRM button above CANCEL.
var chosen: int = 0
var source: int = -1
var moving: bool = false
var notes: Dictionary = {} # What a slot shows in its HP's place, by index: a [constant RUBY_NOTES] name or "".
var shown_hp: Dictionary = {} # An HP still counting up.
var slides: Dictionary = {} # Slots on their way off the screen, in pixels.
var _data: GameData
var _engine: StringName
var _font: Gen3Font
var _assets: Gen3Assets
var _palette := PackedInt32Array()
var _words: Dictionary = {}
var _back: Dictionary = {}
var _slots: Dictionary = {}
var _boxes: Dictionary = {}
var _sheets: Dictionary = {}


func _init(data: GameData, engine: StringName, font: Gen3Font, words: Dictionary) -> void: # [param words]: the buttons' and notes' texts by name.
	_data = data
	_engine = engine
	_font = font
	_words = words
	_assets = data.gen3_assets(&"party_ui")
	_palette = Gen3Canvas.colors(_assets.bytes("bg_palette"))
	for name: String in ["ball", "ball_small", "status", "held"]:
		if _assets.has(name):
			var sheet_palette: String = {"ball_small": "ball_palette"}.get(name, name + "_palette")
			_sheets[name] = Gen3Canvas.tiles(_assets.bytes(name), Gen3Canvas.colors(_assets.bytes(sheet_palette)), {"ball": 4, "ball_small": 2, "status": 4, "held": 1}[name])


static func level(hp: int, most: int) -> int: # `GetHPBarLevel`.
	if hp >= most:
		return FULL
	var pixels: int = bar_pixels(hp, most)
	return GREEN if pixels >= 25 else (YELLOW if pixels >= 10 else (RED if pixels > 0 else 0))


static func bar_pixels(hp: int, most: int) -> int: # `GetScaledHPFraction`.
	return maxi(hp * BAR / maxi(most, 1), 1) if hp > 0 else 0


static func ailment(mon: Dictionary) -> String: # `GetMonAilment`; "" with nothing to show.
	var status: int = int(mon["status"])
	if int(mon["hp"]) == 0:
		return "faint"
	for row: Array in [[Gen3Mon.POISON | Gen3Mon.TOXIC, "poison"], [Gen3Mon.PARALYSIS, "paralysis"], [Gen3Mon.SLEEP_MASK, "sleep"], [Gen3Mon.FREEZE, "freeze"], [Gen3Mon.BURN, "burn"]]:
		if status & int(row[0]) != 0:
			return row[1]
	return "pokerus" if int(mon.get("pokerus", 0)) & 0xF != 0 else ""


func is_main(slot: int) -> bool:
	return slot in MAINS[layout]


func is_ally(slot: int) -> bool:
	return slot in ALLIES.get(layout, [])


func has_mon(slot: int) -> bool: # Two trainers' teams leave slots empty between them.
	return slot < party.size() and not (party[slot] as Dictionary).is_empty()


func corner(slot: int) -> Vector2i:
	return (SLOTS[layout][&"ruby" if _engine == &"ruby" else &"other"][slot] as Vector2i) * 8 + Vector2i(int(slides.get(slot, 0)), 0)


func draw(canvas: Gen3Canvas, clock: int) -> void:
	canvas.draw(_background(), Vector2i.ZERO)
	for slot: int in Gen3Mon.PARTY_SIZE:
		canvas.draw(_slot(slot), corner(slot) + (Vector2i(0, 1) if _engine == &"ruby" else Vector2i.ZERO))
		if _engine == &"ruby" and has_mon(slot):
			canvas.draw(_ruby_text(slot), corner(slot))
	if _engine != &"ruby" and layout != &"showcase":
		_draw_buttons(canvas)
	for slot: int in range(party.size() - 1, -1, -1).filter(has_mon):
		_draw_sprites(canvas, slot, clock)


func _background() -> Image:
	var key: Array = [many, chosen if chosen >= CONFIRM else -1]
	if not _back.has(key):
		var canvas := Gen3Canvas.new(_palette[0] if _engine != &"ruby" else Gen3FieldVram.rgba(0x7FFF))
		canvas.draw(Gen3Canvas.tilemap(_assets.bytes("bg_tiles"), _assets.bytes("bg_map"), _palette, Vector2i(30, 20), {"stride": 32}), Vector2i.ZERO)
		if _engine == &"ruby":
			if many:
				canvas.draw(_ruby_button(RUBY_CONFIRM, chosen == CONFIRM), Vector2i(24, 16) * 8 + Vector2i(0, 1))
			canvas.draw(_ruby_button(RUBY_CANCEL, chosen == CANCEL), Vector2i(24, 18) * 8 + Vector2i(0, 1))
		elif many:
			canvas.draw(_button("confirm", chosen == CONFIRM), Vector2i(23, 16) * 8)
			canvas.draw(_button("cancel", chosen == CANCEL), Vector2i(23, 18) * 8)
		elif layout == &"showcase":
			canvas.draw(_tile_block(NO_BUTTON, 7, _bank(1)), Vector2i(23, 17) * 8)
		else:
			canvas.draw(_button("cancel", chosen == CANCEL), Vector2i(23, 17) * 8)
		_back[key] = canvas.image
	return _back[key]


func _button(name: String, lit: bool) -> Image:
	var map: PackedByteArray = _assets.bytes(name).duplicate()
	for at: int in map.size() >> 1:
		map.encode_u16(at * 2, map.decode_u16(at * 2) & 0xFFF | (0x2000 if lit else 0x1000))
	return Gen3Canvas.tilemap(_assets.bytes("bg_tiles"), map, _palette, Vector2i(7, 2))


func _ruby_button(tiles: Array[int], lit: bool) -> Image:
	return _tile_block(tiles, 6, _bank(2 if lit else 1))


func _bank(bank: int) -> PackedInt32Array:
	return _palette.slice(bank * 16, bank * 16 + 16)


func _tile_block(tiles: Array[int], columns: int, colors: PackedInt32Array) -> Image: # Tiles of the background's sheet by number.
	var map := PackedByteArray()
	map.resize(tiles.size() * 2)
	for at: int in tiles.size():
		map.encode_u16(at * 2, tiles[at])
	return Gen3Canvas.tilemap(_assets.bytes("bg_tiles"), map, colors, Vector2i(columns, tiles.size() / columns))


func _draw_buttons(canvas: Gen3Canvas) -> void: # CreateCancelConfirmWindows' text and the balls beside it.
	var ink := PackedInt32Array([_palette[48 + INK[0]], _palette[48 + INK[1]]])
	if many:
		_font.draw_centered(canvas.image, Rect2i(192, 129, 48, 16), _words["confirm"], ink, Gen3Font.SMALL)
		_font.draw_centered(canvas.image, Rect2i(192, 145, 48, 16), _words["cancel"], ink, Gen3Font.SMALL)
		_sprite(canvas, "ball_small", Vector2i(191, 136), Vector2i(16, 16), int(chosen == CONFIRM))
		_sprite(canvas, "ball_small", Vector2i(191, 152), Vector2i(16, 16), int(chosen == CANCEL))
	else:
		_font.draw_centered(canvas.image, Rect2i(195, 137, 48, 16), _words["cancel"], ink, Gen3Font.SMALL)
		_sprite(canvas, "ball", Vector2i(198, 148), Vector2i(32, 32), int(chosen == CANCEL))


func _sprite(canvas: Gen3Canvas, name: String, center: Vector2i, size: Vector2i, frame: int) -> void:
	canvas.draw(_sheets[name], center - size / 2, Rect2i(Vector2i(0, frame * size.y), size))


func _draw_sprites(canvas: Gen3Canvas, slot: int, clock: int) -> void:
	var mon: Dictionary = party[slot]
	var places: Dictionary = PLACES[_engine][is_main(slot)]
	var at: Vector2i = corner(slot)
	var lit: bool = slot == chosen
	if places.has("ball"):
		_sprite(canvas, "ball", at + places["ball"], Vector2i(32, 32), int(lit))
	var speed: int = level(int(shown_hp.get(slot, mon["hp"])), Gen3Mon.max_hp(mon))
	var wait: int = ICON_WAITS[speed] + 1
	var second: bool = clock % (wait * 2 + 1) >= wait
	var shift := Vector2i(0, 1 if second else -3) if lit else Vector2i.ZERO
	if not lit and _engine != &"ruby":
		shift = Vector2i(0, -4) if is_main(slot) else Vector2i(-4, 0)
	canvas.draw(Gen3Pictures.icon(_data, mon, int(second and speed > 0)), at + places["icon"] + shift - Vector2i(16, 16))
	var item: int = int(mon.get("item", 0))
	if item != 0:
		_sprite(canvas, "held", at + places["held"] + (shift if _engine == &"ruby" else Vector2i.ZERO), Vector2i(8, 8), int(is_mail(item)))
	var ill: String = ailment(mon)
	if ill != "" and ill != "pokerus" and not bool(mon.get("egg", false)):
		_sprite(canvas, "status", at + places["status"], Vector2i(32, 8), STATUS_ORDER[ill])


static func is_mail(item: int) -> bool: # `ItemIsMail`: ORANGE to RETRO MAIL.
	return item >= 121 and item <= 132


func _state(slot: int) -> StringName:
	if moving and slides.has(slot):
		return MOVING
	if slot == source:
		return SOURCE
	return &"faint" if int(party[slot]["hp"]) == 0 else (&"ally" if is_ally(slot) else NORMAL)


func _slot(slot: int) -> Image:
	if not has_mon(slot):
		return _empty_slot()
	var mon: Dictionary = party[slot]
	var hp: int = int(shown_hp.get(slot, mon["hp"]))
	var key: Array = [is_main(slot), _state(slot), slot == chosen, notes.get(slot), hp, mon["stats"][0], mon["level"], mon["nickname"], ailment(mon), mon.get("egg", false), mon["personality"], mon["species"], source >= 0]
	if not _slots.has(key):
		if _slots.size() > 64:
			_slots.clear()
		_slots[key] = _ruby_box(slot) if _engine == &"ruby" else _render(slot, hp)
	return _slots[key]


func _empty_slot() -> Image:
	if not _boxes.has("empty"):
		if _engine == &"ruby":
			_boxes["empty"] = _ruby_rows(RUBY_EMPTY_ROWS, 19, _bank(RUBY_BANKS[NORMAL]))
		else:
			var colors: PackedInt32Array = _bank(3)
			_swap(colors, EMPTY_INDICES, EMPTY_COLORS)
			_boxes["empty"] = _tile_block(Array(Array(_assets.bytes("slot_wide_empty")), TYPE_INT, &"", null), 18, colors)
	return _boxes["empty"]


func _swap(colors: PackedInt32Array, indices: Array, from: Array) -> void:
	for at: int in indices.size():
		colors[indices[at]] = _palette[from[at]]


func _slot_colors(slot: int, hp: int) -> PackedInt32Array: # `LoadPartyBoxPalette` over the slots' shared bank.
	var mon: Dictionary = party[slot]
	var colors: PackedInt32Array = _bank(3)
	var lit: bool = slot == chosen
	var state: StringName = _state(slot)
	var target: bool = lit and source >= 0 and not moving
	var box: Array = BOX_SOURCE if state in [SOURCE, MOVING] else (BOX_CHOSEN if lit else BOX_COLORS)[state]
	_swap(colors, EDGE, BOX_SOURCE[0] if target else box[0])
	_swap(colors, FACE, BOX_CHOSEN[NORMAL][1] if target else box[1])
	_swap(colors, GENDER_INDICES, GENDER_COLORS.get(Gen3Mon.gender(_data, mon), GENDER_COLORS[Gen3Mon.GENDER_MALE]))
	_swap(colors, [9, 10], BAR_COLORS[level(hp, Gen3Mon.max_hp(mon))])
	return colors


func _render(slot: int, hp: int) -> Image: # `RenderPartyMenuBox` onto one window.
	var mon: Dictionary = party[slot]
	var egg: bool = bool(mon.get("egg", false))
	var note: Variant = notes.get(slot)
	var main: bool = is_main(slot)
	var places: Dictionary = PLACES[_engine][main]
	var colors: PackedInt32Array = _slot_colors(slot, hp)
	var most: int = Gen3Mon.max_hp(mon)
	var sheet: String = ("slot_main" if main else "slot_wide") + ("_no_hp" if egg or note != null else "")
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(80, 56) if main else Vector2i(144, 24))
	canvas.draw(_tile_block(Array(Array(_assets.bytes(sheet)), TYPE_INT, &"", null), 10 if main else 18, colors), Vector2i.ZERO)
	var ink := PackedInt32Array([colors[INK[0]], colors[INK[1]]])
	_font.draw(canvas.image, places["name"], mon["nickname"], ink, Gen3Font.SMALL)
	if not egg:
		if ailment(mon) in ["", "pokerus"]:
			_font.draw(canvas.image, places["level"], "<LV>%d" % mon["level"], ink, Gen3Font.SMALL)
		var mark: String = _gender(mon)
		if mark != "":
			_font.draw(canvas.image, places["gender"], mark, PackedInt32Array([colors[GENDER_INDICES[0]], colors[GENDER_INDICES[1]]]), Gen3Font.SMALL)
	if note != null:
		_font.draw(canvas.image, places["note"], _words.get(note, ""), ink, Gen3Font.NARROW if _engine == &"firered" else Gen3Font.NORMAL)
	elif not egg:
		_font.draw(canvas.image, places["hp"], _digits(hp) + "/", ink, Gen3Font.SMALL)
		_font.draw(canvas.image, places["max"], "/" + _digits(most), ink, Gen3Font.SMALL)
		_draw_bar(canvas, places["bar"], colors, bar_pixels(hp, most))
	return canvas.image


static func _digits(value: int) -> String: # STR_CONV_MODE_RIGHT_ALIGN in three.
	return str(value).lpad(3, " ").replace(" ", "<UNK_SPACER>")


func _draw_bar(canvas: Gen3Canvas, at: Vector2i, colors: PackedInt32Array, pixels: int) -> void:
	for row: Array in [[0, 1, 10, 13], [1, 2, 9, 2]]:
		if pixels > 0:
			canvas.fill(Rect2i(at.x, at.y + row[0], pixels, row[1]), colors[row[2]])
		if pixels < BAR:
			canvas.fill(Rect2i(at.x + pixels, at.y + row[0], BAR - pixels, row[1]), colors[row[3]])


func _gender(mon: Dictionary) -> String: # `ShouldHideGenderIcon`: a Nidoran's own name already says.
	var species: int = int(mon["species"])
	if species in [NIDORAN_F, NIDORAN_M] and String(mon["nickname"]) == String(_data.species(species)["name"]):
		return ""
	return {Gen3Mon.GENDER_MALE: "♂", Gen3Mon.GENDER_FEMALE: "♀"}.get(Gen3Mon.gender(_data, mon), "")


func _ruby_rows(rows: Array[int], width: int, colors: PackedInt32Array) -> Image:
	var tiles: Array[int] = []
	for row: int in rows:
		for x: int in width:
			tiles.append(row + (0 if x == 0 else (3 if x == width - 1 else 1)))
	return _tile_block(tiles, width, colors)


func _ruby_box(slot: int) -> Image:
	var state: StringName = _state(slot)
	var bank: int = RUBY_BANKS[SOURCE] + RUBY_CHOSEN if state == MOVING else int(RUBY_BANKS[state])
	if slot == chosen and state != MOVING:
		bank += RUBY_CHOSEN
	var main: bool = is_main(slot)
	if source >= 0 and slot == chosen and state != MOVING:
		bank = RUBY_BANKS[SOURCE] + RUBY_CHOSEN
	return _ruby_rows(RUBY_MAIN_ROWS if main else RUBY_WIDE_ROWS, 11 if main else 19, _bank(bank))


func _ruby_text(slot: int) -> Image: # The slot's BG0 tiles and OBJ text, which sit a line above its box.
	var mon: Dictionary = party[slot]
	var hp: int = int(shown_hp.get(slot, mon["hp"]))
	var key: Array = ["text", is_main(slot), notes.get(slot), hp, mon["stats"][0], mon["level"], mon["nickname"], ailment(mon), mon.get("egg", false), mon["personality"], mon["species"]]
	if not _slots.has(key):
		_slots[key] = _render_ruby_text(mon, PLACES[&"ruby"][is_main(slot)], notes.get(slot), hp)
	return _slots[key]


func _render_ruby_text(mon: Dictionary, places: Dictionary, note: Variant, hp: int) -> Image:
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(152, 56))
	var font_colors: PackedInt32Array = Gen3Canvas.colors(_data.gen3_assets(&"ui").bytes("text_palette"), true)
	var ink := PackedInt32Array([font_colors[15], font_colors[1]])
	_font.draw(canvas.image, places["name"], mon["nickname"], ink, Gen3Font.SMALL)
	var egg: bool = bool(mon.get("egg", false))
	if not egg:
		if ailment(mon) in ["", "pokerus"]:
			_ruby_word(canvas, places["level"], [RUBY_WORD_TILES], 1)
			_font.draw(canvas.image, places["level"] + Vector2i(8, -8), str(int(mon["level"])), ink, Gen3Font.SMALL)
		var mark: String = _gender(mon)
		if mark != "":
			_ruby_word(canvas, places["gender"], [RUBY_WORD_TILES + (2 if mark == "♂" else 4)], 1)
	if note != null:
		var map: PackedByteArray = _assets.bytes("order_map")
		var tiles: Array[int] = []
		for cell: int in 14:
			tiles.append(map.decode_u16((int(RUBY_NOTES.get(note, 0)) * 32 + cell / 7 * 32 + cell % 7) * 2))
		if note != "":
			_ruby_word(canvas, places["note"], tiles, 7)
	elif not egg:
		var most: int = Gen3Mon.max_hp(mon)
		_ruby_bar(canvas, places["bar"], hp, most)
		_font.draw_right(canvas.image, places["hp"], str(hp), ink, Gen3Font.SMALL)
		_font.draw(canvas.image, places["hp"], "/", ink, Gen3Font.SMALL)
		_font.draw_right(canvas.image, places["max"], str(most), ink, Gen3Font.SMALL)
	return canvas.image


func _ruby_word(canvas: Gen3Canvas, at: Vector2i, tiles: Array, columns: int) -> void:
	var sheet: Image = _ruby_sheet("order_text", 0)
	for cell: int in tiles.size():
		canvas.draw(sheet, at + Vector2i(cell % columns, cell / columns) * 8, Rect2i(int(tiles[cell]) * 8, 0, 8, 8))


func _ruby_sheet(name: String, bank: int) -> Image:
	var key: Array = [name, bank]
	if not _sheets.has(key):
		var bytes: PackedByteArray = _assets.bytes(name)
		_sheets[key] = Gen3Canvas.tiles(bytes, _bank(bank), bytes.size() / GbaTiles.TILE_BYTES)
	return _sheets[key]


func _ruby_bar(canvas: Gen3Canvas, at: Vector2i, hp: int, most: int) -> void: # PartyMenuDoDrawHPBar: two tiles before the six of the bar and one after.
	var caps: Image = _ruby_sheet("hp_bar", 3)
	for row: Array in [[0, 9], [1, 10], [8, 11]]:
		canvas.draw(caps, at + Vector2i(int(row[0]) * 8, 0), Rect2i(int(row[1]) * 8, 0, 8, 8))
	var fill: Image = _ruby_sheet("hp_bar", RUBY_BAR_BANKS[level(hp, most)])
	var pixels: int = bar_pixels(hp, most)
	for tile: int in 6:
		canvas.draw(fill, at + Vector2i(16 + tile * 8, 0), Rect2i(clampi(pixels - tile * 8, 0, 8) * 8, 0, 8, 8))
