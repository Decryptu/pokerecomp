class_name Gen4Page
extends RefCounted

## Something that owns both Nintendo DS screens: it is handed the buttons one 30 Hz step at a
## time and keeps two [Gen4Surface]s up to date. Rows in [member sounds] go to the speaker.

const STEPS_PER_SECOND: int = 30
const DARK: int = -16
const WHITE: int = 16
const UNAVAILABLE: StringName = &"poketch" ## Sinnoh's bottom screen, whenever the Pokétch cannot be there.
const OUTLIVE: Array[String] = ["data", "files", "state", "result"] ## Of a closed page: they do not hold it.
enum Unavailable { TILES = 10, MAP = 11, COLOURS = 12 }

var data: GameData
var files: Gen4Files
var top := Gen4Surface.new()
var bottom := Gen4Surface.new()
var scenes: Array[Node3D] = [null, null] ## What is rendered behind each of them, if anything; the page frees it.
var swapped: bool = false ## The console's screens show each other's picture (`GX_SetDispSelect`): [member top], with its scene, is the one under the pen.
var finished: bool = false
var result: Dictionary = {} ## What the page answers its caller once [member finished].
var sounds: Array[Dictionary] = []
var speaker: Object ## The session's [Gen4Audio], for pages that wait on a sound; null where nothing is heard.
var opened: Array = [] ## `[Gen4Page, Callable]` rows for [Gen4Game] to show over this page, which stands still meanwhile.
var _fade := Vector2i.ZERO ## Brightness from and to.
var _fade_type: int = 0 ## One of [constant Gen4Wipe.ROWS].
var _fade_steps: int = 0
var _fade_step: int = 0
var _fade_end: int = 0
var _fade_wait: int = 1
var _fade_screens: Array[Gen4Surface] = []
var _faded := Callable()


func _init(game_data: GameData) -> void:
	data = game_data
	files = data.gen4_files()


func advance(pad: Gen4Pad) -> void: ## What the session calls: a page under a fade goes on, and hears no button.
	if fading():
		pad.hush()
	step(pad)
	_step_fade()


func step(_pad: Gen4Pad) -> void:
	pass


## `StartScreenFade` between two brightnesses, a colour's end being [constant DARK] or [constant WHITE].
## [param then] is called as the last of the [param steps] shows, [param every] steps apart.
func fade(from: int, to: int, steps: int = 6, every: int = 1, then: Callable = Callable(), screens: Array[Gen4Surface] = [top, bottom]) -> void:
	_begin_fade(Vector2i(from, to), 0, Vector3i(steps, every, steps * every), then, screens)


## `StartScreenFade` with a `FADE_TYPE_*`: the screens go [param out] to a colour, or come back from it, in the shape of
## that type or of the other of its pair. [param then] is called on the step the games' `IsScreenFadeDone` first answers yes.
func wipe(out: bool, type: int, steps: int = 6, every: int = 1, white: bool = false, then: Callable = Callable(), screens: Array[Gen4Surface] = [top, bottom]) -> void:
	var shape: int = type - type % 2 + int(not out)
	var colour: int = WHITE if white else DARK
	_begin_fade(Vector2i(0, colour) if out else Vector2i(colour, 0), shape, Vector3i(steps, every, Gen4Wipe.last(shape, steps) * every + 1), then, screens)


## `FADE_MAIN_THEN_SUB` and its like, each of the two with a type of its own.
func wipe_in_turn(out: bool, first: Gen4Surface, second: Gen4Surface, types: Vector2i, then: Callable = Callable()) -> void:
	if not out:
		second.brightness = DARK
	wipe(out, types.x, 6, 1, false, wipe.bind(out, types.y, 6, 1, false, then, [second] as Array[Gen4Surface]), [first] as Array[Gen4Surface])


func _begin_fade(between: Vector2i, type: int, timing: Vector3i, then: Callable, screens: Array[Gen4Surface]) -> void:
	_fade = between
	_fade_type = type
	_fade_steps = timing.x
	_fade_step = 0
	_fade_wait = timing.y
	_fade_end = timing.z
	_fade_screens = screens
	_faded = then
	_show_fade()


func fading() -> bool:
	return _fade_steps > 0


func leave(answer: Dictionary = {}, to: int = DARK, steps: int = 6, every: int = 1) -> void: ## [method finish], once the screens are dark.
	fade(0, to, steps, every, finish.bind(answer))


func _step_fade() -> void:
	if not fading():
		return
	_fade_step += 1
	_show_fade()
	if _fade_step == _fade_end:
		_fade_steps = 0
		if _faded.is_valid():
			_faded.call()


func _show_fade() -> void:
	var at: int = _fade_step / _fade_wait
	var parts: Array[Rect2i] = []
	var bright: int = _fade.y
	if at < Gen4Wipe.last(_fade_type, _fade_steps):
		parts = Gen4Wipe.covered(_fade_type, at, _fade_steps)
		bright = Gen4Wipe.brightness(_fade.x, _fade.y, at, _fade_steps) if _fade_type < 2 else 0
	for screen: Gen4Surface in _fade_screens:
		screen.brightness = bright
		screen.cover(parts, Color.WHITE if _fade.x + _fade.y > 0 else Color.BLACK)


func paint_unavailable() -> void:
	bottom.colours.load(files, UNAVAILABLE, Unavailable.COLOURS)
	bottom.layer(0).load_tiles(files, UNAVAILABLE, Unavailable.TILES)
	bottom.layer(0).load_map(files, UNAVAILABLE, Unavailable.MAP)


func text_window(screen: Gen4Surface, layer: int, area: Rect2i) -> Gen4Window: ## In the text's own colours, [param area] in tiles.
	var out: Gen4Window = screen.window(layer, area)
	out.palette.put(Gen4Font.text_colours(data))
	return out


func open(page: Gen4Page, then: Callable = Callable()) -> void: ## [method Gen4Game.push] from within a page.
	opened.append([page, then])


func finish(answer: Dictionary = {}) -> void:
	finished = true
	result = answer


func sound(id: Variant) -> void: ## `Sound_PlayEffect`, by the cartridge's own `SEQ_SE_*` name or number.
	sounds.append({"kind": "sound", "id": id})


func music(id: Variant) -> void:
	sounds.append({"kind": "music", "id": id})


func playing(channel: StringName) -> bool: ## Whether an `&"effect"`, a `&"fanfare"` or a `&"cry"` is heard, one asked for on this step included.
	return speaker != null and (sounds.any(func(row: Dictionary) -> bool: return row["kind"] == {&"effect": "sound"}.get(channel, String(channel))) or bool(speaker.call(&"playing", channel)))


func take_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = sounds
	sounds = []
	return out


func close() -> void: ## Its surfaces and scenes are nodes, which nothing else frees; so are those of a page it opened that was never shown.
	for node: Variant in [top, bottom] + scenes:
		if is_instance_valid(node):
			(node as Node).queue_free()
	for row: Array in opened:
		(row[0] as Gen4Page).close()
	release(self)


## What an object and its parts need to be freed, as they hold each other, and as a flow that still awaits one of its
## signals holds all that it uses.
static func release(holder: Object) -> void:
	for emitted: Dictionary in holder.get_signal_list():
		for connection: Dictionary in holder.get_signal_connection_list(emitted["name"]):
			holder.disconnect(emitted["name"], connection["callable"])
	for property: Dictionary in holder.get_property_list():
		var name: String = property["name"]
		if not int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE or name in OUTLIVE:
			continue
		var held: Variant = holder.get(name)
		if held is RefCounted:
			holder.set(name, null)
		elif held is Callable:
			holder.set(name, Callable())
		elif held is Array:
			holder.set(name, (held as Array).slice(0, 0))
