class_name Gen4SpinTradePage
extends Gen4RoutinePage ## The spin trade of eggs for its two players (`ov109_021D0D80.c`, HeartGold's `overlay_85.s` with the same tables): they gather, the player picks an egg, and where the table stops each has the other's. Both games are written while the page says so, or neither.

enum Entry { STANDS_BY, RECEIVED = 2, WON, REFUSED, CLOSING = 10, SAVING }
enum Layer { WORDS, GLASS = 2, ROOM }
enum Member { TILES = 16, COLOURS, ROOM, GLASS, BUTTON_COLOURS, TABLE_TILES, BUTTON_TILES, TABLE, BUTTON, HALF_PRESSED, PRESSED }
const BANKS: Dictionary[StringName, Vector2i] = {&"platinum": Vector2i(376, 377), &"heartgold": Vector2i(206, 207)} ## Its texts, and those of the players' gathering.
const GATHERINGS: Dictionary[StringName, StringName] = {&"platinum": &"record", &"heartgold": &"a/2/1/5"} ## Johto still has Sinnoh's machine there, and the countdown.
const COUNTDOWNS: Dictionary[StringName, Array] = {&"platinum": [&"nutmixer", 8, 14, 13, 12], &"heartgold": [&"a/2/1/5", 15, 16, 17, 18]} ## Archive, colours, characters, cells and animations.
const SONGS: Dictionary[StringName, Array] = {&"platinum": [&"SEQ_PL_GURUGURU", &"SEQ_FANFA4"], &"heartgold": [&"SEQ_GS_GURUGURU", &"SEQ_ME_ITEM"]} ## The music and the fanfare.
const SCENE: int = 15
const RECORDS: Dictionary[StringName, Vector2i] = {&"platinum": Vector2i(119, 45), &"heartgold": Vector2i(120, 34)} ## `RECORD_UNK_119` and its score, HeartGold's `GAME_STAT_EGGS_SPUN`.
const BERRIES := Vector2i(159, 163)
const TALK := Rect2i(2, 19, 26, 4)
const NAMES: Array[Rect2i] = [Rect2i(12, 18, 8, 2), Rect2i(12, 6, 8, 2)] ## Before the player, and across from them.
const INKS: Array[Vector2i] = [Vector2i(3, 4), Vector2i(1, 2)] ## The player's own name and another's.
const GLASS := Vector2i(11, 10)
const BUTTON := Rect2i(64, 32, 128, 128)
const PRESSES: Array[Vector2i] = [Vector2i(Member.PRESSED, 1), Vector2i(Member.HALF_PRESSED, 4), Vector2i(Member.PRESSED, 2), Vector2i(Member.BUTTON, 0)] ## What it shows, and for how many steps.
const PRESSED: StringName = &"SEQ_SE_DP_BUTTON9"
const COUNT_AT := Vector2i(128, 100)
const COUNT_PACE: float = 1.5
const COUNTS: Array[StringName] = [&"SEQ_SE_DP_DECIDE", &"SEQ_SE_DP_DECIDE", &"SEQ_SE_DP_DECIDE", &"SEQ_SE_DP_CON_016"]
const SECOND: int = 30
const COUNTING: int = 95
const STOPS: StringName = &"SEQ_SE_DP_PINPON"
const DIM: int = 8
const FADE: int = 8
const BETWEEN_EGGS: int = 15
const SPIN: int = 600 ## Steps it goes on, the first half of them faster and faster.
const FASTER: int = 14 * NdsFixed.ONE / (SPIN / 2)
const FASTEST: int = 14 * NdsFixed.ONE
const SLOWEST: int = 4 * NdsFixed.ONE
const READ: int = 120
const SAVING: int = 60

var state: Gen4State
var peer: Gen4Peer
var store: Callable
var _family: StringName
var _texts: PackedStringArray
var _table: Gen4SpinTable
var _box: Gen4Window
var _names: Array[Gen4Window] = []
var _count: Gen4Sprite
var _lit: PackedByteArray ## The lower screen's colours as they are when it can be touched.
var _dim: int = DIM
var _button_moves: bool = false


func _init(game_data: GameData, game_state: Gen4State, other: Gen4Peer, writer: Callable) -> void:
	super(game_data)
	state = game_state
	peer = other
	store = writer
	_family = Gen4Layout.family(data.id)
	_texts = data.gen4_text(BANKS[_family].x)
	_paint()
	_table = Gen4SpinTable.new(self)
	top.brightness = DARK
	bottom.brightness = DARK


static func egg_of(party: Array) -> int: ## The first one's place, -1 without any.
	return party.find_custom(func(mon: Dictionary) -> bool: return bool(mon["egg"]))


func step(pad: Gen4Pad) -> void:
	_go_on(pad)
	top.step_sprites()
	_table.pose()


func _run() -> void:
	var spun: bool = false
	var theirs: int = egg_of(peer.state.party)
	if theirs >= 0 and egg_of(state.party) >= 0:
		var met: Dictionary = await visit(Gen4LinkGroupPage.new(data, state, peer, BANKS[_family].y, GATHERINGS[_family]))
		if bool(met["agreed"]):
			var own: int = (await visit(Gen4PartyPage.for_game(data, state, {"mode": Gen4PartyPage.Mode.EGG})))["slot"]
			await _bring_eggs()
			await _count_down()
			await _spin()
			spun = await _give(own, theirs)
			_write(Entry.CLOSING)
			await _wait(SECOND)
			wipe_in_turn(true, bottom, top, Vector2i.ZERO, finish.bind({"spun": spun}), FADE)
			return
	finish({"spun": spun})


func _paint() -> void: ## `ov109_021D2004`
	top.colours.load(files, Gen4SpinTable.ARCHIVE, Member.COLOURS, 0, 2)
	bottom.colours.load(files, Gen4SpinTable.ARCHIVE, Member.BUTTON_COLOURS, 0, 2)
	_lit = bottom.colours.bytes.duplicate()
	_shade()
	for row: Array in [[top, Layer.ROOM, Member.TILES, Member.ROOM], [top, Layer.GLASS, Member.TILES, Member.GLASS], [bottom, Layer.ROOM, Member.TABLE_TILES, Member.TABLE], [bottom, Layer.GLASS, Member.BUTTON_TILES, Member.BUTTON]]:
		var layer: Gen4Layer = (row[0] as Gen4Surface).layer(row[1])
		layer.load_tiles(files, Gen4SpinTable.ARCHIVE, row[2])
		layer.load_map(files, Gen4SpinTable.ARCHIVE, row[3])
	top.layer(Layer.GLASS).add_up(GLASS.x, GLASS.y)


func _shade() -> void:
	bottom.colours.blend(0, 2 * Gen4Palette.ROW, Color.BLACK, _dim, _lit)


func _light(to: int) -> void: ## `ov109_021D3948`
	while _dim != to:
		_dim += signi(to - _dim)
		_shade()
		await stepped


func _bring_eggs() -> void:
	_write(Entry.STANDS_BY)
	fade(DARK, 0, FADE)
	while fading():
		await stepped
	await _wait(SECOND)
	_quiet()
	sounds.append({"kind": "scene", "scene": SCENE, "id": SONGS[_family][0]})
	for egg: Gen4SpinTable.Egg in _table.eggs:
		_table.bring(egg)
		_name(egg)
		await _wait(BETWEEN_EGGS)
	while not _table.eggs.all(func(egg: Gen4SpinTable.Egg) -> bool: return egg.fallen):
		await stepped
	await _wait(SECOND)


func _name(egg: Gen4SpinTable.Egg) -> void: ## Whose it is, once it is on the table.
	while not egg.fallen:
		await stepped
	_show_name(egg.owner, egg.owner)


func _show_name(owner: int, place: int) -> void: ## `ov109_021D2820`
	var name: Gen4Window = text_window(top, Layer.WORDS, NAMES[place])
	name.frame(data, Gen4Window.Frame.SYSTEM)
	name.fill(Gen4Font.PAPER)
	name.colours(INKS[owner].x, INKS[owner].y, 0)
	name.write_centred(Gen4Font.of(data), ([state, peer.state][owner] as Gen4State).player_name)
	_names.append(name)


func _hide_names() -> void:
	for name: Gen4Window in _names:
		name.queue_free()
	_names.clear()


func _count_down() -> void: ## `ov109_021D3684`
	_light(0)
	var from: Array = COUNTDOWNS[_family]
	top.sprite_colours.load(files, from[0], from[1], 0, 1)
	_count = top.sprite(Gen4Cells.open(files, from[0], from[2], from[3], from[4]), 0, COUNT_AT)
	_count.speed = COUNT_PACE
	for step_now: int in COUNTING:
		if step_now % SECOND == 0:
			sound(COUNTS[step_now / SECOND])
		await stepped
	_hide_names()


func _spin() -> void: ## `ov109_021D1460`
	var pace: int = 0
	var gone: int = 0
	while gone < SPIN or _table.pressed:
		gone = mini(gone + 1, SPIN)
		if not _button_moves and _pad.touched_in(BUTTON):
			if not _table.pressed:
				_table.press()
			_press()
		pace = mini(pace + FASTER, FASTEST) if gone < SPIN / 2 else maxi(pace - FASTER, SLOWEST)
		_table.turn(pace)
		await stepped
	_light(DIM)
	sound(STOPS)
	while _table.nearest().owner == 0:
		_table.turn(SLOWEST)
		await stepped
	while not _table.align(_table.eggs[1]):
		await stepped


func _press() -> void: ## `ov109_021D3700`
	_button_moves = true
	sound(PRESSED)
	for shown: Vector2i in PRESSES:
		bottom.layer(Layer.GLASS).load_map(files, Gen4SpinTable.ARCHIVE, shown.x)
		await _wait(shown.y)
	_button_moves = false


func _give(own: int, theirs: int) -> bool: ## From `ov109_021D1858` to the save.
	_count.queue_free()
	for place: int in 2:
		_show_name(1 - place, place)
	await _wait(READ)
	_hide_names()
	_say(Gen4Text.filled(_texts[Entry.RECEIVED], {1: state.player_name, 2: peer.state.player_name}))
	await _rejoice()
	var won: Array[int] = [0, 0]
	for egg: Gen4SpinTable.Egg in _table.eggs:
		if _table.wins(egg):
			egg.rejoice(self)
			won[1 - egg.owner] = randi_range(BERRIES.x, BERRIES.y)
	if won[0] != 0:
		_say(Gen4Text.filled(_texts[Entry.WON], {0: data.gen4_names(&"item_names")[won[0]]}))
		await _rejoice()
		if not Gen4Bag.can_add(data, state, won[0]):
			_write(Entry.REFUSED)
			await _wait(READ)
	_write(Entry.SAVING)
	for wait: int in SAVING:
		_box.dial(wait)
		await stepped
	var done: bool = exchange(data, state, peer, store, Vector2i(own, theirs), won)
	_box.arrow(-1)
	if not done:
		_say(data.gen4_text(BANKS[_family].y)[Gen4LinkGroupPage.Entry.CANCELED])
		await _wait(READ)
	return done


static func exchange(data: GameData, state: Gen4State, peer: Gen4Peer, store: Callable, slots: Vector2i, won: Array[int]) -> bool: ## [param slots] the eggs' places, the player's first, and [param won] a Berry for each or 0. False when a save could not be written: then nothing happened.
	return peer.settle(state, store, func() -> void:
		var given: Dictionary = state.party[slots.x]
		state.party[slots.x] = Gen4LinkTrade.handed(data, peer.state.party[slots.y])
		peer.state.party[slots.y] = Gen4LinkTrade.handed(peer.data, given)
		_remember(data, state, won[0])
		_remember(peer.data, peer.state, won[1]))


static func _remember(data: GameData, state: Gen4State, berry: int) -> void:
	var family: StringName = Gen4Layout.family(data.id)
	if berry != 0:
		Gen4Bag.add(data, state, berry)
	Gen4Journal.join(state, Gen4Journal.Meeting.SPIN_TRADE)
	Gen4FieldRecords.add(state, RECORDS[family].x)
	Gen4FieldRecords.score(state, family, RECORDS[family].y)


func _rejoice() -> void:
	sounds.append({"kind": "fanfare", "id": SONGS[_family][1]})
	await _wait(READ)
	while playing(&"fanfare"):
		await stepped


func _write(entry: Entry) -> void:
	_say(_texts[entry])


func _say(text: String) -> void:
	_quiet()
	_box = text_window(top, Layer.WORDS, TALK)
	_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)
	_box.write(Gen4Font.of(data, Gen4Font.MESSAGE), text)


func _quiet() -> void:
	if _box != null:
		_box.queue_free()
		_box = null


func _wait(steps: int) -> void:
	for wait: int in steps:
		await stepped
