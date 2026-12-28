class_name Gen5DressingRoomPage
extends Gen5StoryPage

## The Musical's dressing room (`dup_fitting.c`): the pen dresses a Pokémon up in [Gen5Wardrobe]. Answers `worn`, rows of `[place, prop, turn]`.

signal ticked

enum Text { DRESS_UP, SURE, WAITING, SUITS, SORTED, UNSORTED, HINT }
enum Member { FLASH_COLOURS, SPARK_COLOURS, COLOURS, TOP_COLOURS, BOTTOM_COLOURS, FLASH_TILES, SPARK_TILES, BOTTOM_TILES, TILES, HALL_TILES, TOP_TILES,
	QUESTION_MAP, WALL_MAP, HALL_MAP, RIGHT_MAP, LEFT_MAP, FRAME_MAP, FLASH_CELLS, SPARK_CELLS = 19, CELLS, FLASH_ANIMS, SPARK_ANIMS = 23, ANIMS, BADGE }
enum Lower { SCENE = 1, QUESTION, WALL } ## Backgrounds and priorities.
enum Upper { FRAME, LEFT, RIGHT, WORDS }
enum Act { YES, NO, HAND }
enum Flash { YES = 0, TOUCH = 2 }

const ARCHIVE: StringName = &"musical_shot"
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 33, Gen5Layout.SECOND: 35}
const SONG: StringName = &"SEQ_BGM_MSL_DRESSUP"
const FRAMES: int = 2 ## A step.
const WIPE: int = 9 ## Steps.
const NAMES_FROM: int = 3 ## In the props' names.
const PART_WORDS: int = 16 ## In the Musical's words, by category,
const PART_NAMES: Dictionary[Gen5Wardrobe.Part, int] = { ## and by part.
	Gen5Wardrobe.Part.EAR: 16, Gen5Wardrobe.Part.OTHER_EAR: 16, Gen5Wardrobe.Part.HEAD: 17, Gen5Wardrobe.Part.FACE: 23, Gen5Wardrobe.Part.BODY: 20,
	Gen5Wardrobe.Part.WAIST: 21, Gen5Wardrobe.Part.ARM: 22,
}
const WORDS := Rect2i(1, 19, 30, 4)
const INKS := Vector2i(1, 2)
const PAPER: int = 15
const CURTAIN := Vector2i(128, 8) ## How far the sides of the upper screen's frame slide, and by how much a frame.
const SLIDE := Vector2i(192, 6)
const BUTTONS: Array[Vector2i] = [Vector2i(32, 160), Vector2i(224, 160)]
const BUTTONS_BELOW: int = 64
const YES := Rect2i(0, 136, 49, 57)
const NO := Rect2i(216, 136, 40, 57)
const LAMP := Rect2i(10, 44, 12, 12) ## In the question's map, with rows of colours to light up in.
const LAMP_ROWS := Vector3i(4, 10, 3) ## From, to and at rest.
const ENDING: int = 60
const BLINK := Vector2i(45, 90)
const SPARKS: int = 8
const SPARK_SIDE: int = 56
const SPARK_LOW: int = 90
const ORDERS := Vector3i(14, 13, 12) ## What lies behind the Pokémon, itself and what lies before it.
const HINT_REST: int = 30
const HINT_PULL: Array[Vector2i] = [Vector2i(162, 120), Vector2i(192, 160)]
const HINT_PULL_FRAMES: int = 60
const HINT_PROP: int = 5
const HINT_TURN: int = 15 ## Frames a prop.

var mon: Dictionary
var room: Gen5DressingRoom
var _texts: PackedStringArray
var _hinting: bool
var _touch := Gen4Pad.NO_TOUCH
var _began: bool = false
var _canvases: Array[Gen5CostumeCanvas] = []
var _buttons: Array[Gen4Sprite] = []
var _hand: Gen4Sprite
var _ok: Gen4Sprite
var _flash: Gen4Sprite
var _sparks: Array[Gen4Sprite] = []
var _spark_times: Array[int] = []
var _box: Gen5Window
var _open: int = 0 ## Of [constant CURTAIN].
var _closing: bool = false
var _frame: int = 0
var _said: int = -1


func _init(game_data: GameData, dressed: Dictionary, row: Dictionary, first_visit: bool) -> void: ## [param row] is the script's.
	super(game_data)
	mon = dressed
	_hinting = first_visit
	_texts = data.gen4_text(TEXTS[Gen5Layout.family(data.id)])
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = WHITE
	_paint_upper()
	_paint_lower()
	var puppet := Gen5Puppet.new(Gen5Pics.costumed(data, mon))
	room = Gen5DressingRoom.new(Gen5Wardrobe.new(files), row["props"], row["fresh"], puppet.marks())
	room.heard.connect(sound)
	for worn: Array in row["worn"]:
		room.lay(int(worn[1]))
	_place_mon(puppet)


func _paint_upper() -> void:
	top.colours.load(files, ARCHIVE, Member.TOP_COLOURS)
	for number: Upper in [Upper.LEFT, Upper.RIGHT] as Array[Upper]:
		top.layer(number).resize(64, 32)
		paint(top, number, ARCHIVE, Member.TOP_TILES, Member.RIGHT_MAP if number == Upper.LEFT else Member.LEFT_MAP, 0)
	paint(top, Upper.FRAME, ARCHIVE, Member.TOP_TILES, Member.FRAME_MAP, 0)
	paint(top, Upper.WORDS, ARCHIVE, Member.HALL_TILES, Member.HALL_MAP, 0)
	_part_curtain()
	top.sprite_colours.load(files, ARCHIVE, Member.SPARK_COLOURS)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.SPARK_TILES, Member.SPARK_CELLS, Member.SPARK_ANIMS)
	for index: int in SPARKS:
		_sparks.append(_moving(top.sprite(cells, 0, Vector2i.ZERO)))
		_spark_times.append(0)


func _paint_lower() -> void:
	bottom.colours.load(files, ARCHIVE, Member.BOTTOM_COLOURS)
	paint(bottom, Lower.WALL, ARCHIVE, Member.BOTTOM_TILES, Member.WALL_MAP)
	bottom.layer(Lower.QUESTION).resize(32, 64)
	paint(bottom, Lower.QUESTION, ARCHIVE, Member.BOTTOM_TILES, Member.QUESTION_MAP)
	bottom.sprite_colours.load(files, ARCHIVE, Member.COLOURS)
	bottom.sprite_colours.load(files, ARCHIVE, Member.FLASH_COLOURS, 2)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.TILES, Member.CELLS, Member.ANIMS)
	for act: Act in [Act.YES, Act.NO] as Array[Act]:
		_buttons.append(_moving(bottom.sprite(cells, act, BUTTONS[act] + Vector2i(0, BUTTONS_BELOW), Lower.QUESTION)))
	_hand = _moving(bottom.sprite(cells, Act.HAND, Gen4Surface.SIZE / 2))
	var lights: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.FLASH_TILES, Member.FLASH_CELLS, Member.FLASH_ANIMS)
	_ok = _moving(bottom.sprite(lights, Flash.YES, Gen4Surface.SIZE / 2))
	_flash = _moving(bottom.sprite(lights, Flash.TOUCH, Vector2i.ZERO))
	for sprite: Gen4Sprite in [_hand, _ok, _flash]:
		sprite.visible = false
	for sprite: Gen4Sprite in [_ok, _flash]:
		sprite.row = 2


static func _moving(sprite: Gen4Sprite) -> Gen4Sprite:
	sprite.speed = Gen4Sprite.SPEED
	return sprite


func _place_mon(puppet: Gen5Puppet) -> void:
	for order: int in [ORDERS.x, ORDERS.z]:
		var canvas := Gen5CostumeCanvas.new(room.props)
		canvas.badge = ImageTexture.create_from_image(NdsTexture.open(files.unpacked(ARCHIVE, Member.BADGE)).image(0, 0))
		canvas.z_index = Gen4Surface.depth(Lower.SCENE, order)
		bottom.add_child(canvas)
		_canvases.append(canvas)
	Gen5Sprite.on(bottom, puppet.rig, Vector2i(room.stands), Lower.SCENE, ORDERS.y).speed = 0.0


func step(now: Gen4Pad) -> void:
	super(now)
	for frame: int in FRAMES:
		_read_pen(frame)
		ticked.emit()
		_go_on()
	_show_props()


func _read_pen(frame: int) -> void: ## The console reads it every frame.
	_began = pad.touched and frame == 0
	_touch = pad.touch if pad.touched or pad.touch == Gen4Pad.NO_TOUCH or _touch == Gen4Pad.NO_TOUCH or frame > 0 else (_touch + pad.touch) / 2


func _go_on() -> void:
	room.ring.step()
	room.fly()
	_frame += 1
	if _frame % 2 == 0:
		bottom.layer(Lower.WALL).scroll += Vector2i(1, -1)
	if _flash.visible and _flash.finished():
		_flash.visible = false
	_sparkle()
	if _closing and _box != null:
		_close_box()
	elif _closing:
		_open = maxi(_open - CURTAIN.y, 0)
	elif _open < CURTAIN.x:
		_open += CURTAIN.y
	elif _box == null:
		_open_box()
	_part_curtain()


func _part_curtain() -> void:
	top.layer(Upper.RIGHT).scroll.x = CURTAIN.x - _open
	top.layer(Upper.LEFT).scroll.x = _open - CURTAIN.x


func _sparkle() -> void:
	for index: int in SPARKS:
		if _spark_times[index] > 0:
			_spark_times[index] -= 1
			continue
		var across: int = randi() % SPARK_SIDE
		var at := Vector2i(across if randi() % 2 == 0 else Gen4Surface.SIZE.x - across, randi() % Gen4Surface.SIZE.y)
		_sparks[index].position = at
		_sparks[index].play(randi() % 2 + (0 if at.y > SPARK_LOW else 2))
		_spark_times[index] = randi() % 200 + 400 & 0xFF


func _show_props() -> void:
	var lists: Array[Array] = [[], []]
	for prop: Gen5CostumePiece in room.all():
		lists[int(prop.depth > Gen5DressingRoom.POKEMON)].append(prop)
	for index: int in _canvases.size():
		_canvases[index].badged.clear()
		if _frame % BLINK.y < BLINK.x:
			for seat: Gen5CostumePiece in room.ring.seats:
				if seat.number in room.ring.fresh:
					_canvases[index].badged[seat] = true
		_canvases[index].show_props(Array(lists[index], TYPE_OBJECT, &"RefCounted", Gen5CostumePiece))


# The words on the upper screen.


func _open_box() -> void:
	top.drop(Upper.WORDS)
	_box = Gen5Window.open(top, data, Upper.WORDS, WORDS)
	_box.dress_up(data, Gen5Window.Edge.SYSTEM)
	for number: Upper in [Upper.FRAME, Upper.LEFT, Upper.RIGHT] as Array[Upper]:
		top.set_priority(number, number + 1)
	top.set_priority(Upper.WORDS, 0)
	_lay_sparks(1)
	_say(_texts[Text.HINT] if _hinting else _greeting())


func _close_box() -> void:
	_box = null
	top.drop(Upper.WORDS)
	paint(top, Upper.WORDS, ARCHIVE, Member.HALL_TILES, Member.HALL_MAP)
	for number: Upper in [Upper.FRAME, Upper.LEFT, Upper.RIGHT] as Array[Upper]:
		top.set_priority(number, number)
	_lay_sparks(0)


func _lay_sparks(priority: int) -> void:
	for spark: Gen4Sprite in _sparks:
		spark.z_index = Gen4Surface.depth(priority, 0)


func _say(text: String) -> void:
	_box.fill(PAPER)
	_box.colours(INKS.x, INKS.y, 0)
	_box.write(Gen5Font.of(data), text, 2, 2)


func _greeting() -> String:
	return Gen4Text.filled(_texts[Text.DRESS_UP], {0: String(mon["nickname"])})


func _describe(part: Gen5Wardrobe.Part) -> String:
	if part == Gen5Wardrobe.Part.ANY:
		return _texts[Text.UNSORTED]
	return Gen4Text.filled(_texts[Text.SORTED], {0: data.gen4_names(&"musical_words")[PART_NAMES[part]]})


func _tell_of_held() -> void:
	var number: int = room.held.number if room.held != null else -1
	if number == _said:
		return
	_said = number
	_say(_greeting() if number < 0 else Gen4Text.filled(_texts[Text.SUITS], {0: data.gen4_names(&"prop_names")[number + NAMES_FROM],
			1: data.gen4_names(&"musical_words")[PART_WORDS + room.props.category(number)]}))


# The visit.


func _tell() -> void:
	sound(&"SEQ_SE_DECIDE3")
	music(SONG)
	fade(WHITE, 0, WIPE, 1, fade.bind(WHITE, 0, WIPE, 1, Callable(), [bottom] as Array[Gen4Surface]), [top] as Array[Gen4Surface])
	while fading() or _box == null:
		if room.ring.wheeling:
			room.ring.wheel_on()
		await ticked
	if _hinting:
		await _demonstrate()
	while true:
		await _dress()
		await _slide(1)
		_say(_texts[Text.SURE])
		if await _asked():
			break
		await _slide(-1)
	await _light_up()
	_closing = true
	sounds.append({"kind": "fade_music", "frames": ENDING})
	fade(0, WHITE, WIPE)
	for frame: int in ENDING:
		await ticked
	finish({"worn": room.costume()})


func _dress() -> void:
	while true:
		var part: Gen5Wardrobe.Part = room.part
		if room.step(_touch, _began):
			break
		if room.part != part:
			_say(_describe(room.part))
		else:
			_tell_of_held()
		await ticked
	sound(&"SEQ_SE_MSCL_01")
	_flash_at(room.pen)
	await ticked


func _flash_at(spot: Vector2i) -> void:
	_flash.position = spot
	_flash.visible = true
	_flash.play(Flash.TOUCH, true)


func _slide(way: int) -> void: ## The ring makes way for the question, or comes back.
	var by: int = 0 if way > 0 else SLIDE.x
	while by != (SLIDE.x if way > 0 else 0):
		by += way * SLIDE.y
		room.spread(by)
		bottom.layer(Lower.QUESTION).scroll.y = -by
		_drop_buttons(mini(SLIDE.x - by, BUTTONS_BELOW))
		await ticked


func _drop_buttons(by: int) -> void:
	for index: int in _buttons.size():
		_buttons[index].position = BUTTONS[index] + Vector2i(0, by)


func _asked() -> bool:
	while true:
		if _began and (YES.has_point(_touch) or NO.has_point(_touch)):
			break
		room.tilt(_touch, _began)
		await ticked
	_flash_at(_touch)
	room.held = null
	if YES.has_point(_touch):
		sound(&"SEQ_SE_DECIDE3")
		return true
	sound(&"SEQ_SE_MSCL_21")
	room.straighten()
	_say(_greeting())
	return false


func _light_up() -> void:
	_ok.visible = true
	_ok.play(Flash.YES, true)
	for frame: int in ENDING:
		await ticked
		_drop_buttons(mini(frame * 2, BUTTONS_BELOW))
		var row: int = 24 * frame / ENDING + LAMP_ROWS.x
		bottom.layer(Lower.QUESTION).repaint(LAMP, row if row <= LAMP_ROWS.y else LAMP_ROWS.z)


# What the hand shows on the first visit.


func _demonstrate() -> void:
	var prop: int = HINT_PROP
	while room.ring.is_used_at(prop):
		prop += 1
	await _show_turning((prop - 1) * Gen5CostumeRing.STEP, (prop - 1) * HINT_TURN)
	await _show_turning(-(prop - 1) * Gen5CostumeRing.STEP, (prop - 1) * HINT_TURN)
	await _show_pulling(HINT_PULL[0], HINT_PULL[1])
	await _show_pulling(HINT_PULL[1], HINT_PULL[0])
	_hinting = false
	_say(_greeting())


func _show_turning(way: int, frames: int) -> void:
	for frame: int in frames + 1:
		var angle: int = way - way / frames * frame
		room.ring.roll(way / frames)
		await _show_hand(Gen5CostumeRing.MIDDLE + Vector2i(Vector2(Gen5CostumeRing.RADIUS) * Vector2(NdsFixed.sine(angle), NdsFixed.cosine(angle)) / NdsFixed.ONE))
	await _rest_hand()


func _show_pulling(from: Vector2i, to: Vector2i) -> void:
	for frame: int in HINT_PULL_FRAMES + 1:
		var at: Vector2i = from + (to - from) * frame / HINT_PULL_FRAMES
		await _show_hand(at, at, frame == 0)
	await _rest_hand()


func _show_hand(at: Vector2i, touch: Vector2i = Gen4Pad.NO_TOUCH, began: bool = false) -> void:
	_hand.visible = true
	_hand.position = at
	room.step(touch, began)
	await ticked


func _rest_hand() -> void:
	_hand.visible = false
	for frame: int in HINT_REST + 1:
		room.step(Gen4Pad.NO_TOUCH, false)
		await ticked
