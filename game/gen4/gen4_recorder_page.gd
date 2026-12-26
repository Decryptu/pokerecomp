class_name Gen4RecorderPage
extends Gen4Page

## The Vs. Recorder of Platinum and HeartGold, as far as it goes without a connection (`overlay62`): its opening and its
## menu, whose choices are [Gen4RecorderVideo]'s and [Gen4RecorderPrints]'. The first screen is under the pen in the menu
## and over it on the pages.

enum Part { FIRST, FIRST_SPRITES, SECOND, SECOND_SPRITES } ## Of the colours.
const BACKS: Array[int] = [112, 113, 114, 115, 116, 131, 136] ## Archive members, by colour.
const PAPERS: Array[int] = [102, 103, 104, 105, 106, 129, 134]
const POINTS: Array[int] = [97, 98, 99, 100, 101, 128, 133]
const BUTTONS: Array[int] = [117, 118, 119, 120, 121, 132, 137]
const LIGHTS: Array[int] = [0x73FA, 0x771F, 0x6F7B, 0x6FFF, 0x4EBF, 0x575E, 0x5B9F]
const DEEPS: Array[int] = [0x1642, 0x357F, 0x3DEF, 0x31F, 0xBC, 0x131, 0x23F]
const BACK_ROWS: int = 9
const PAPER_ROW: int = 14
const BUTTON_ROWS := Vector2i(1, 3)
const ALL: int = 0xFFFF
const ALL_BUT_POINTS: int = 0xFFFE
const TITLE_ROWS: int = 0x2 ## Of the second screen's backgrounds, a bit each,
const BUTTONS_LIT: int = 0xC ## and of the first one's sprites.
const FLASHING: int = 0xF000
const WHOLE: int = 16

const TILES: int = 67
const PLAIN_MAP: int = 70
const TITLE_MAP: int = 69
const BAND: Array[int] = [45, 2] ## Tiles and map of the messages.
const BAND_TEXT := Rect2i(1, 19, 30, 4)
const BAND_INKS := Vector3i(15, 13, 12)
const PRIORITIES: Array[int] = [1, 3, 2, 1]
const TOUCH_HERE := Rect2i(8, 16, 16, 2)
const THROUGH := Vector2i(7, 8) ## `G2_SetBlendAlpha` of the third background.

const CHOICES: int = 5
const LEFT: int = 42
const FIRST_ROW: int = 25
const ROW_HIGH: int = 36
const ROW_LOWER: int = 16 ## For each choice less than five.
const LAST_ROW: int = FIRST_ROW + ROW_HIGH * (CHOICES - 1)
const OFF: int = LAST_ROW + ROW_HIGH
const UNDER: int = 233
const ABOVE: int = 8 ## The buttons of the other screen are that much more to the right,
const STEP_ASIDE: int = 4 ## and each a little less once another is chosen.
const EDGES: Array[Rect2i] = [Rect2i(0, 0, 8, 192), Rect2i(248, 0, 8, 192)] ## Held, they change the colour.
const ACCEPT: StringName = &"SEQ_SE_PL_BREC57"
const REFUSE: StringName = &"SEQ_SE_PL_BREC58"
const NOTHING: int = 269
const WRITING: int = 1 ## Steps that the cartridge takes longer for as many buttons as a list has.
const MIDDLE := Vector2i(128, 96)
const RING_STEPS: int = 7
const VOLUME: int = Gen4Audio.VOLUME_MAX / 3 ## The map's song goes on that much lower.

var state: Gen4State
var recorder: Gen4Recorder
var clock := Gen4StorageClock.new()
var pad := Gen4Pad.new() ## This step's.
var first: Gen4Surface = top
var second: Gen4Surface = bottom
var dots: Array[Gen4RecorderDots] = [] ## The first screen's and the second's.
var light: Color
var deep: Color
var _texts: PackedStringArray
var _bars: Gen4RecorderBars
var _choices: Array[Gen4RecorderButton] = []
var _chosen: Array[Gen4RecorderButton] = [] ## On the other screen, the earliest first.
var _path: Array[Array] = [] ## `[menu, the row chosen in it]`
var _menu: String
var _colour: int
var _plain: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray()]
var _message: Gen4Window
var _ring: int = 0 ## Steps gone since a touch was answered with a ring of dots, none being 0.
var _ringed: Gen4RecorderDots
var _song: Variant ## The map's.
var _ticks: int = 0
var _began: bool = false


func _init(game_data: GameData, game_state: Gen4State, song: Variant = Gen4AudioEngine.NONE) -> void:
	super(game_data)
	state = game_state
	_song = song
	recorder = Gen4Recorder.new(state)
	_texts = data.gen4_text(Gen4Recorder.BANKS[Gen4Layout.family(data.id)])
	swapped = true
	for surface: Gen4Surface in [first, second]:
		surface.layer(1).load_tiles(files, Gen4Recorder.ARCHIVE, TILES)
		surface.layer(1).load_map(files, Gen4Recorder.ARCHIVE, PLAIN_MAP)
		for number: int in PRIORITIES.size():
			surface.set_priority(number, PRIORITIES[number])
			surface.layer(number).visible = number == 1
		dots.append(Gen4RecorderDots.new(surface, files))
		surface.brightness = DARK
	_colour = recorder.colour()
	load_colours()


func step(now: Gen4Pad) -> void:
	pad = now
	if _began:
		clock.step()
	else:
		_began = true
		_run()
	for button: Gen4RecorderButton in _choices + _chosen:
		button.step()
	if _ring > 0:
		_step_ring()
	if _bars != null:
		_bars.step()
	_blank(Gen4StorageClock.TICKS)
	for surface: Gen4Surface in [first, second]:
		surface.step_sprites()


func halfway() -> bool:
	_blank(1)
	return true


func _blank(ticks: int) -> void: ## The dots move [param ticks] times a step, some of which [method halfway] may have seen to.
	while _ticks < ticks:
		_ticks += 1
		for some: Gen4RecorderDots in dots:
			some.tick()
	if ticks == Gen4StorageClock.TICKS:
		_ticks = 0


func close() -> void:
	clock.stop()
	super()


func text(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(_texts[entry], slots)


func song_volume(volume: int) -> void:
	sounds.append({"kind": "player_volume", "player": Gen4AudioEngine.Player.FIELD, "volume": volume})


func field_song() -> void: ## After a battle was played.
	sounds.append({"kind": "scene", "scene": Gen4AudioEngine.Scene.NONE})
	sounds.append({"kind": "scene", "scene": Gen4AudioEngine.Scene.FIELD, "id": _song})
	song_volume(VOLUME)


func _run() -> void:
	song_volume(VOLUME)
	await _open()
	var chosen: Array = await _choose()
	while int(chosen[2]) != Gen4Recorder.Act.LEAVE:
		await _go(chosen)
		chosen = await _choose()
	await clock.steps(1)
	await _leave()


# --- Colours --------------------------------------------------------------------------------------------------------

func load_colours() -> void:
	light = Gen4Palette.colour_of(LIGHTS[_colour])
	deep = Gen4Palette.colour_of(DEEPS[_colour])
	for part: int in [Part.FIRST, Part.SECOND]:
		load_rows(part, BACKS[_colour], 0, BACK_ROWS)
		load_rows(part, PAPERS[_colour], PAPER_ROW, 1)
		load_rows(part + 1, POINTS[_colour], 0, 1)
		load_rows(part + 1, BUTTONS[_colour], BUTTON_ROWS.x, BUTTON_ROWS.y)


func load_rows(part: Part, member: int, row: int, rows: int) -> void:
	colours_of(part).load(files, Gen4Recorder.ARCHIVE, member, row, rows)
	keep_rows(part, row, rows)


func keep_rows(part: Part, row: int, rows: int) -> void: ## These are the colours that [method shade] starts from.
	var now: PackedByteArray = colours_of(part).bytes
	if _plain[part].is_empty():
		_plain[part] = now.duplicate()
	for at: int in range(row * Gen4Palette.ROW * 4, (row + rows) * Gen4Palette.ROW * 4):
		_plain[part][at] = now[at]


func colours_of(part: Part) -> Gen4Palette:
	var surface: Gen4Surface = first if part < Part.SECOND else second
	return surface.sprite_colours if part % 2 == 1 else surface.colours


func shade(part: Part, rows: int, sixteenths: int, towards: Color) -> void: ## `PaletteData_BlendMulti`, a bit of [param rows] for each.
	for row: int in Gen4Palette.ROW:
		if rows >> row & 1 == 1:
			colours_of(part).blend(row * Gen4Palette.ROW, Gen4Palette.ROW, towards, sixteenths, _plain[part])


func shade_all(sixteenths: int, towards: Color, points: bool = false) -> void: ## All but the dots, unless [param points].
	for part: Part in Part.values():
		shade(part, ALL if points or part % 2 == 0 else ALL_BUT_POINTS, sixteenths, towards)


# --- The opening and the end ----------------------------------------------------------------------------------------

func _open() -> void:
	shade_all(WHOLE, deep)
	for some: Gen4RecorderDots in dots:
		some.look(Gen4RecorderDots.Look.LIGHT)
	fade(DARK, 0)
	await clock.until(func() -> bool: return not fading())
	_send(dots[1], Vector2i(MIDDLE.x, 16), Vector2i(MIDDLE.x, 216))
	sound(&"SEQ_SE_PL_BREC11_2")
	await clock.steps(25)
	_send(dots[0], Vector2i(MIDDLE.x, -16), MIDDLE)
	await clock.steps(18)
	var words: Gen4Window = _touch_here()
	dots[1].show(false)
	for sixteenths: int in [4, 8, 12, 16, 16, 12, 8, 4, 0, 0]:
		await clock.steps(1)
		_glow(words, sixteenths)
	await clock.until(func() -> bool: return pad.touched)
	first.drop(2)
	first.set_priority(2, PRIORITIES[2])
	first.layer(2).visible = false
	dots[0].show(false)
	for some: Gen4RecorderDots in dots:
		some.look(Gen4RecorderDots.Look.DARK)
	await clock.steps(2)
	await _uncover()
	await clock.steps(1)
	_set_menu(recorder.menu())
	await _rise(true)


static func _send(some: Gen4RecorderDots, from: Vector2i, to: Vector2i) -> void:
	some.put(from)
	some.aim(to)
	some.show(true)
	some.going = true


func _touch_here() -> Gen4Window:
	var out: Gen4Window = first.window(2, TOUCH_HERE)
	out.colours(1, 14, 0)
	out.write_centred(Gen4Font.of(data), text(192))
	first.layer(2).visible = true
	_glow(out, 0)
	return out


func _glow(words: Gen4Window, sixteenths: int) -> void: ## Seen through to the one colour that is behind.
	shade(Part.FIRST, FLASHING, sixteenths, Color.WHITE)
	for index: int in Gen4Palette.ROW:
		var own: Color = first.colours.colour(PAPER_ROW * Gen4Palette.ROW + index)
		var out := Color()
		for part: int in 3:
			out[part] = mini(roundi(own[part] * 31) * THROUGH.x + roundi(deep[part] * 31) * THROUGH.y >> 4, 31) / 31.0
		words.palette.set_colour(index, out)


func _uncover() -> void:
	_bars = Gen4RecorderBars.new([first, second], files)
	_add_buttons()
	dots[0].put(Vector2i(MIDDLE.x, 224))
	dots[0].going = true
	sound(&"SEQ_SE_PL_BREC03")
	for sixteenths: int in range(WHOLE - 2, -1, -2):
		await clock.steps(1)
		shade_all(sixteenths, deep)
	await clock.steps(1)
	shade(Part.SECOND, TITLE_ROWS, WHOLE, light)
	shade(Part.FIRST_SPRITES, BUTTONS_LIT, WHOLE, light)
	await clock.steps(1)
	second.layer(1).load_map(files, Gen4Recorder.ARCHIVE, TITLE_MAP)
	await clock.until(_bars.settled)
	for sixteenths: int in [15, 14]:
		await clock.steps(1)
		_send(dots[0], MIDDLE, MIDDLE)
		shade(Part.SECOND, TITLE_ROWS, sixteenths, light)
	for sixteenths: int in range(15, -1, -1):
		await clock.steps(1)
		shade(Part.SECOND, TITLE_ROWS, sixteenths, light)
	await clock.steps(1)


func _leave() -> void:
	recorder.set_colour(_colour)
	for some: Gen4RecorderDots in dots:
		some.show(false)
	for sixteenths: int in range(2, WHOLE + 1, 2):
		await clock.steps(1)
		shade_all(sixteenths, deep)
	await clock.steps(6)
	song_volume(Gen4Audio.VOLUME_MAX)
	leave()


# --- The menu -------------------------------------------------------------------------------------------------------

func _add_buttons() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, Gen4Recorder.ARCHIVE, Gen4RecorderButton.CELLS[0], Gen4RecorderButton.CELLS[1], Gen4RecorderButton.CELLS[2])
	for index: int in CHOICES:
		_choices.append(Gen4RecorderButton.new(first, cells, (index + 1) * CHOICES, Gen4Font.of(data)))
		_chosen.append(Gen4RecorderButton.new(second, cells, (CHOICES - index) * CHOICES, Gen4Font.of(data)))
		_choices[index].place(Vector2i(LEFT, UNDER))
		_chosen[index].place(Vector2i(LEFT + ABOVE, UNDER))


func _rows() -> Array:
	return Gen4Recorder.MENUS[_menu]


func _down() -> int: ## How much lower the present list is than one of five.
	return ROW_LOWER * (CHOICES - _rows().size())


func _set_menu(name: String) -> void:
	_menu = name
	for index: int in CHOICES:
		_choices[index].show(index < _rows().size())
		if index < _rows().size():
			_say(_choices[index], _rows()[index])


func _say(button: Gen4RecorderButton, row: Array) -> void:
	var entry: int = row[0]
	var words: String = text(entry)
	if entry in Gen4Recorder.EMPTY and not recorder.video(row[3]).is_empty():
		words = text(Gen4Recorder.OWNER, {0: recorder.video(row[3])["name"]})
	button.say(words, row[1])


func _rise(led: bool = false) -> void: ## `ov62_02235008`; [param led] by the dots, the first time.
	var count: int = _rows().size()
	var angles: Array[int] = []
	shade(Part.FIRST_SPRITES, BUTTONS_LIT, WHOLE, light)
	for index: int in count:
		angles.append(90)
		_choices[index].place(Vector2i(LEFT, LAST_ROW + _down()))
	var time: int = 0
	var there: int = 0
	while there < count:
		if led:
			dots[0].aim(_choices[0].middle())
		await clock.steps(1)
		time += 1
		if time <= WHOLE:
			shade(Part.FIRST_SPRITES, BUTTONS_LIT, WHOLE - time, light)
		there = 0
		for index: int in count:
			var goal: int = FIRST_ROW + ROW_HIGH * index + _down()
			if time <= STEP_ASIDE * index:
				continue
			if _choices[index].at.y == goal:
				there += 1
				continue
			_choices[index].place(Vector2i(LEFT + (Gen4Recorder.swing(angles[index]) * ROW_LOWER >> NdsFixed.SHIFT), maxi(_choices[index].at.y - 8, goal)))
			angles[index] -= 4
	await clock.steps(1)
	dots[0].put(_choices[0].middle())
	dots[0].show(false)


func _choose() -> Array: ## The row that is chosen.
	while true:
		await clock.steps(1)
		if pad.touched:
			_unsay()
		var side: int = EDGES.find_custom(func(edge: Rect2i) -> bool: return edge.has_point(pad.touch))
		if side >= 0:
			sound(ACCEPT)
			await _change_colour(posmod(_colour + (1 if side == 1 else -1), Gen4Recorder.COLOURS))
			continue
		var index: int = _choices.find_custom(func(button: Gen4RecorderButton) -> bool: return pad.touched_in(button.area()))
		if index < 0:
			continue
		var row: Array = _rows()[index]
		if int(row[2]) in [Gen4Recorder.Act.WATCH, Gen4Recorder.Act.DELETE] and recorder.video(row[3]).is_empty():
			sound(REFUSE)
			_say_below(text(NOTHING))
			continue
		sound(ACCEPT)
		dots[0].put(_choices[index].middle())
		dots[0].show(int(row[2]) != Gen4Recorder.Act.LEAVE)
		return row
	return []


func _go(row: Array) -> void:
	await clock.steps(1)
	match int(row[2]):
		Gen4Recorder.Act.BACK:
			await _back()
		Gen4Recorder.Act.LIST:
			await _forward(row)
			_set_menu(row[3])
			await clock.steps(WRITING)
		_:
			await _forward(row)
			await _visit(row)
	await clock.steps(1)
	await _rise()


func _visit(row: Array) -> void:
	match int(row[2]):
		Gen4Recorder.Act.WATCH:
			await Gen4RecorderVideo.new(self, row[3]).watch()
		Gen4Recorder.Act.DELETE:
			await Gen4RecorderVideo.new(self, row[3]).erase()
		Gen4Recorder.Act.RECORD:
			await Gen4RecorderPrints.new(self).show()


func pale_menu(sixteenths: int) -> void: ## On its way to a page, what is on the second screen goes into the background's colour.
	shade(Part.SECOND_SPRITES, BUTTONS_LIT, sixteenths, light)
	shade(Part.SECOND, TITLE_ROWS, sixteenths, light)


func restore_menu() -> void: ## `ov62_022307C0`: after a page the menu is made anew, its last choice undone.
	_set_menu(_path.pop_back()[0])
	show_buttons(true)
	for earlier: int in _path.size():
		var ago: int = _path.size() - earlier
		_chosen[earlier].row(Gen4RecorderButton.Row.NOW if ago == 1 else Gen4RecorderButton.Row.BEFORE)
		_chosen[earlier].place(_place_of(ago - 1, LEFT + ABOVE - (STEP_ASIDE * ago if ago > 1 else 0)))


func show_buttons(on: bool) -> void:
	for index: int in CHOICES:
		_choices[index].show(on and index < _rows().size())
		_choices[index].place(Vector2i(LEFT, UNDER))
		_chosen[index].show(on and index < _path.size())


func exit_button(cells: Array[int], at: Vector2i, entry: int) -> Gen4RecorderButton: ## Of a page, on the second screen.
	var out := Gen4RecorderButton.new(second, Gen4Cells.open(files, Gen4Recorder.ARCHIVE, cells[0], cells[1], cells[2]), 1, Gen4Font.of(data))
	out.say(text(entry), 0)
	out.place(at)
	out.show(true)
	return out


static func discard(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()


func _forward(row: Array) -> void: ## `ov62_02235580`: what is chosen goes up to the other screen.
	var index: int = _rows().find(row)
	for other: int in _rows().size():
		var button: Gen4RecorderButton = _choices[other]
		if other == index:
			button.slide(Vector2i(button.at.x, -48), 8, dots[0])
		else:
			button.slide(Vector2i(button.at.x, _bottom()), 8)
	await _pale(range(2, 12, 2))
	await clock.steps(1)
	shade(Part.FIRST_SPRITES, BUTTONS_LIT, 12, light)
	var depth: int = _path.size()
	var newest: Gen4RecorderButton = _chosen[depth]
	newest.row(Gen4RecorderButton.Row.NOW)
	_say(newest, row)
	newest.show(true)
	for earlier: int in depth + 1:
		_chosen[earlier].slide(_place_of(depth - earlier, _chosen[earlier].at.x - (STEP_ASIDE if earlier < depth else 0)), 4)
		if earlier < depth:
			_chosen[earlier].row(Gen4RecorderButton.Row.BEFORE)
	await _pale([14, 16, 16, 16, 16, 16])
	_path.append([_menu, row])


func _back() -> void: ## `ov62_02235854`: the last choice comes down again.
	var depth: int = _path.size()
	for earlier: int in depth:
		var button: Gen4RecorderButton = _chosen[earlier]
		if earlier == depth - 1:
			button.slide(Vector2i(button.at.x, LAST_ROW + 48), 4, dots[0])
		else:
			button.slide(_place_of(depth - 1 - earlier, button.at.x + STEP_ASIDE) + Vector2i(0, ROW_LOWER + 4), 4)
	await clock.steps(2)
	for index: int in _rows().size():
		_choices[index].slide(Vector2i(_choices[index].at.x, _bottom()), 8)
	if depth > 1:
		_chosen[depth - 2].row(Gen4RecorderButton.Row.NOW)
	await _pale([2, 4, 6, 8, 10, 12, 14, 16, 16, 16])
	_chosen[depth - 1].show(false)
	_set_menu(_path.pop_back()[0])


func _pale(levels: Array) -> void: ## The choices go into their background's colour.
	for sixteenths: int in levels:
		await clock.steps(1)
		shade(Part.FIRST_SPRITES, BUTTONS_LIT, sixteenths, light)


func _bottom() -> int: ## Where the choices go away to.
	return mini(OFF + _down(), OFF + ROW_LOWER)


static func _place_of(ago: int, x: int) -> Vector2i: ## Of a button chosen [param ago] choices before the last.
	return Vector2i(x, LAST_ROW - (ROW_HIGH - ROW_LOWER) * ago)


func _change_colour(to: int) -> void:
	await clock.steps(1)
	_colour = to
	light = Gen4Palette.colour_of(LIGHTS[to])
	for sixteenths: int in range(2, WHOLE + 1, 2):
		await clock.steps(1)
		shade_all(sixteenths, light, true)
	await clock.steps(2)
	load_colours()
	shade_all(WHOLE, light, true)
	await clock.steps(1)
	for sixteenths: int in range(WHOLE - 2, -1, -2):
		await clock.steps(1)
		shade_all(sixteenths, light, true)
	await clock.steps(2)


# --- What is said ---------------------------------------------------------------------------------------------------

func _say_below(words: String) -> void: ## `ov62_0223197C`: over the menu's other screen.
	say(second, words)
	second.set_priority(2, 0)


func say(surface: Gen4Surface, words: String) -> void: ## In a band, until [method unsay].
	if _message == null:
		surface.layer(2).load_tiles(files, Gen4Recorder.ARCHIVE, BAND[0])
		surface.layer(2).load_map(files, Gen4Recorder.ARCHIVE, BAND[1])
		surface.layer(2).visible = true
		_message = surface.window(2, BAND_TEXT, PAPER_ROW)
	_message.colours(BAND_INKS.x, BAND_INKS.y, BAND_INKS.z)
	_message.fill(BAND_INKS.z)
	_message.write(Gen4Font.of(data), words)


func _unsay() -> void:
	if _message != null:
		unsay(second)


func unsay(surface: Gen4Surface) -> void:
	_message = null
	surface.drop(2)
	surface.set_priority(2, PRIORITIES[2])
	surface.layer(2).visible = false


func ring() -> void: ## `ov62_02234440`: a touch on a page is answered under the pen.
	_ringed = dots[0 if swapped else 1]
	_ringed.look(Gen4RecorderDots.Look.LIGHT)
	_ringed.put(pad.touch)
	_ringed.show(true)
	_ringed.going = true
	_ring = 1


func _step_ring() -> void: ## `ov62_022343D8`, which has gone one step already as it begins.
	_ring += 1
	if _ring < RING_STEPS:
		_ringed.radius = 6 + _ring * 2
		return
	_ring = 0
	_ringed.look(Gen4RecorderDots.Look.DARK)
	_ringed.radius = Gen4RecorderDots.RADIUS
	_ringed.going = false
	_ringed.show(false)
