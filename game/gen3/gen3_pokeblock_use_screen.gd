class_name Gen3PokeblockUseScreen
extends Gen3MenuScreen # `use_pokeblock.c`: whom the block of option `slot` goes to, chosen by the condition graphs, and what it did for them. It is gone from the case once it is eaten; answers `{}`.

const NATURE_BOX := Rect2i(0, 13, 12, 4)
const NATURE: Dictionary = {&"ruby": Vector2i(1, 106), &"emerald": Vector2i(2, 113)}
const NATURE_INK: Array = ["text_palette", 8, 1] # Emerald's; Ruby's is the name's.
const MESSAGE := Rect2i(1, 17, 28, 2)
const YES_NO := Rect2i(24, 11, 5, 4)
const TITLE_FRAMES: int = 16 # Ruby's slides in as the page lights up, Emerald's in the dark.
const TITLE_TOP: int = 1
const NAMES: Array[String] = ["coolness", "beauty", "cuteness", "smartness", "toughness"]
const ORDER: Array[int] = [0, 4, 3, 2, 1] # As the page goes round the graph, from the top to the left.
const RISES: Dictionary = { # The middle of each condition's UP.
	&"ruby": [Vector2i(156, 30), Vector2i(197, 53), Vector2i(197, 112), Vector2i(117, 112), Vector2i(117, 53)],
	&"emerald": [Vector2i(156, 36), Vector2i(197, 59), Vector2i(197, 118), Vector2i(117, 118), Vector2i(117, 59)],
}
const RISE_FRAMES: int = 60
const RISE_HOP: int = 6 # Frames up, and as many down, two pixels each.
const REST: int = 16 # Frames between the graph and what is said.

var view: Gen3ConditionView
var blocks: Gen3Pokeblocks
var changes: Array[int] = [0, 0, 0, 0, 0]
var _slot: int
var _fed: int = 0 # The row that has eaten.
var _title: Gen3PokenavArt
var _title_ticks: int = 0
var _rise: int = RISE_FRAMES
var _rest: int = 0
var _told: Array[int] = [] # The conditions still to be named.
var _ink: PackedInt32Array
var _facts: Gen3SummaryFacts
var _backdrop: int


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"pokeblock"
	_slot = options["slot"]
	blocks = Gen3Pokeblocks.new(data, events)
	_facts = Gen3SummaryFacts.new(data, events)
	var mons := Gen3PokenavMons.new(data, events)
	var box := Gen3MenuBox.new(data, engine, setting("frame"))
	view = Gen3ConditionView.new(data, &"pokeblock", box, mons)
	view.overlay = ["nature_map", NATURE_BOX]
	view.rows = mons.party()
	view.show(0)
	_backdrop = Gen3Canvas.colors(data.gen3_assets(vocabulary).bytes("case_palette"), true)[0]
	_ink = Gen3Canvas.colors(view.assets.bytes("text_palette"), true)
	if engine == &"ruby":
		_title = Gen3PokenavArt.new(data, box)
	fade_in(func() -> void:
		view.shine()
		task(_choose))


func colors(kind: StringName) -> PackedInt32Array: # Emerald's windows print in the graph page's palette.
	return _ink if engine == &"emerald" else super(kind)


func _choose() -> void: # `UsePokeblockMenu`.
	var way: int = -1 if PokeButton.UP in held else int(PokeButton.DOWN in held)
	if way != 0:
		effect("select")
		view.go(posmod(view.index + way, view.rows.size() + 1))
		task(_turn)
	elif PokeButton.B in pressed or PokeButton.A in pressed:
		effect("select")
		if PokeButton.A in pressed and view.on_mon():
			_ask()
		else:
			leave({})


func _turn() -> void:
	if view.move():
		task(_choose)


func _tell(text: String) -> void:
	open(&"message", MESSAGE).text(Vector2i(0, metrics["message_top"]), text)


func _ask() -> void:
	_tell(String(view.mon()["nickname"]) + words("gets"))
	yes_no(_give, _back, YES_NO)


func _back() -> void:
	close(&"message")
	task(_choose)


func _give() -> void:
	if int(view.mon()["contest"][Gen3Pokeblocks.SHEEN]) == Gen3Pokeblocks.FULL:
		_tell(words("wont_eat"))
		task(func() -> void:
			if _answered():
				_back())
		return
	if engine == &"ruby":
		close(&"message")
	_fed = view.index
	nest(Gen3PokeblockFeedScreen.new(data, events, options.merged({"mon": view.mon(), "block": blocks.at(_slot)}, true)), _come_back)


func _answered() -> bool:
	return PokeButton.A in pressed or PokeButton.B in pressed


func _come_back(_answer: Dictionary) -> void: # `CB2_ReturnAndChooseMonToGivePokeblock`: the page begins at the first and turns to the one that ate before it is lit.
	close(&"message")
	_title_ticks = 0
	view.show(0)
	task(_seek)


func _seek() -> void:
	if not view.move():
		return
	if view.index != _fed:
		view.go(posmod(view.index + (-1 if _fed > Gen3Mon.PARTY_SIZE / 2 else 1), view.rows.size() + 1))
		return
	if engine == &"ruby":
		view.dull()
	fade_in(_await)


func _await() -> void: # `ShowPokeblockResults`. Emerald's sparkles from before stay among the new ones.
	if _answered():
		task(_raise)


func _raise() -> void:
	changes = blocks.feed(view.mon(), blocks.at(_slot))
	_told.assign(ORDER.filter(func(condition: int) -> bool: return changes[condition] != 0))
	view.morph()
	_rise = 0
	task(_grow)


func _grow() -> void:
	if view.grow():
		view.shine()
		_rest = 0
		task(_pause)


func _pause() -> void:
	_rest += 1
	if _rest > REST:
		_tell(_change(_told.pop_front()) if not _told.is_empty() else words("nothing_changed"))
		task(_read)


func _change(condition: int) -> String:
	return words(NAMES[condition]) + words("was_enhanced")


func _read() -> void:
	if not _answered():
		return
	if not _told.is_empty():
		_tell(_change(_told.pop_front()))
		return
	blocks.clear(_slot)
	leave({})


func animate() -> void:
	view.tick()
	_title_ticks = mini(_title_ticks + 1, TITLE_FRAMES)
	_rise = mini(_rise + 1, RISE_FRAMES)


func draw(canvas: Gen3Canvas) -> void: # Ruby's page ends above the last lines, where the case's backdrop still shows.
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), _backdrop)
	view.draw(canvas)
	view.draw_balls(canvas)
	if view.shown < view.rows.size():
		_draw_nature(canvas, Gen3Mon.nature(view.rows[view.shown]["mon"]))
	if engine == &"ruby":
		_title.draw_title(canvas, "condition", false, float(_title_ticks) / TITLE_FRAMES, TITLE_TOP)
	else:
		for half: int in 2:
			canvas.draw(view.sprite("use_title_tiles", "use_title_palette", Vector2i(64, 32), half * 32), Vector2i(half * 64, TITLE_TOP))
	view.draw_sparkles(canvas)
	if _rise < RISE_FRAMES:
		_draw_rises(canvas)


func _draw_nature(canvas: Gen3Canvas, nature: int) -> void:
	var ink: PackedInt32Array = view.pieces.ink(NATURE_INK if engine == &"emerald" else Gen3PokenavMonArt.INKS[engine]["page"][0])
	font.draw(canvas.image, NATURE[engine], words("nature") + _facts.text("natures", nature), ink)


func _draw_rises(canvas: Gen3Canvas) -> void: # `SpriteCB_UpDown`, which says UP whichever way it went.
	var hop: int = 2 * (mini(_rise, RISE_HOP) - clampi(_rise - RISE_HOP, 0, RISE_HOP))
	for condition: int in changes.size():
		if changes[condition] != 0:
			canvas.draw(view.sprite("rise_tiles", "rise_palette", Vector2i(32, 16), 0), (RISES[engine][condition] as Vector2i) - Vector2i(16, 8 + hop))
