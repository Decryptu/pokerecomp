class_name Gen3RegionMapScreen
extends Gen3StepScreen # region_map.c's map: a cursor over the sections, to look around or to choose where Fly lands.

const MOVE_FRAMES: int = 4 # Two pixels each, then one more frame to land.
const CURSOR_TICKS: int = 20
const FLY_ICONS: Array[Rect2i] = [ # `sFlyDestIcon_Anims`: the first tile and the size in cells, visited then not, by shape; the frontier's outline last.
	Rect2i(0, 0, 1, 1), Rect2i(1, 0, 2, 1), Rect2i(3, 0, 1, 2), Rect2i(5, 0, 1, 1), Rect2i(6, 0, 2, 1), Rect2i(8, 0, 1, 2), Rect2i(10, 0, 2, 2),
]
const FLY_BLINK: int = 17
const TOWNS: int = 16
const TITLE := Rect2i(22, 1, 7, 2)
const NAME := Rect2i(17, 17, 12, 2)
const NAME_TALL := Rect2i(17, 15, 12, 4)
const LEAGUE_PARTS: Array[String] = ["POKéMON LEAGUE", "POKéMON CENTER"]

var mode: StringName # `view` for the Town Map item, `wall` for a map on a wall, `fly`.
var map: Gen3RegionMap
var place: Dictionary # Where the player is, as [method Gen3RegionMap.place] answers.
var cell: Vector2i
var region: int
var section: int
var _direction := Vector2i.ZERO
var _moving: int = 0
var _blink: int = 0
var _assets: Gen3Assets
var _kanto: Gen3RegionMapKanto
var _pictures: Dictionary = {}


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void: # `mode`, `map` [group, number], `at` the player's cell in it and `exit` {map, at}, the warp out of a cave or building.
	super(data, events, options)
	mode = StringName(options.get("mode", &"view"))
	map = Gen3RegionMap.new(data)
	_assets = data.gen3_assets(&"region_map")
	place = map.place(events, options.get("map", []), options.get("at", Vector2i.ZERO), options.get("exit", {}))
	cell = place["cell"]
	region = place["region"]
	section = place["section"]
	fade = FADE_FULL
	if engine == &"firered":
		_kanto = Gen3RegionMapKanto.new(self, data, events)
		_kanto.start()
	else:
		run([fade_in])


func compose() -> Image:
	return _kanto.compose() if _kanto != null else _hoenn()


func animate() -> void:
	if _kanto != null:
		_kanto.animate()
	_blink = _blink + 1 if _flying_over(section) else FLY_BLINK - 1


func cursor_offset() -> Vector2i:
	return _direction * 2 * (MOVE_FRAMES + 1 - _moving) if _moving > 0 else Vector2i.ZERO


func idle() -> void:
	if _moving > 0:
		_moving -= 1
		if _moving == 0:
			cell += _direction
			landed()
		return
	_direction = _steer()
	if _direction != Vector2i.ZERO:
		_moving = MOVE_FRAMES + 1
	if PokeButton.A in _pressed:
		_direction = Vector2i.ZERO
		_moving = 0
		choose()
	elif PokeButton.B in _pressed:
		leave()
	elif _direction != Vector2i.ZERO:
		_moving -= 1
	elif _kanto != null and PokeButton.START in _repeated:
		_kanto.snap()


func _steer() -> Vector2i: # Both axes at once, each held inside the map.
	var out := Vector2i(
		int(PokeButton.RIGHT in _held) - int(PokeButton.LEFT in _held), int(PokeButton.DOWN in _held) - int(PokeButton.UP in _held)
	)
	return (cell + out).clamp(Vector2i.ZERO, map.size - Vector2i.ONE) - cell


func landed() -> void:
	section = map.section_at(cell, region)
	if _kanto != null:
		_kanto.landed()


func choose() -> void:
	if _kanto != null:
		_kanto.choose()
	elif mode != &"fly":
		run([fade_out, call_once(finish.bind({"action": "close"}))])
	elif map.kind(_events, section) in [Gen3RegionMap.Kind.VISITED, Gen3RegionMap.Kind.FRONTIER]:
		play("select")
		fly()


func leave() -> void:
	if mode == &"fly" and engine != &"firered":
		play("select")
	if _kanto != null:
		_kanto.leave()
		return
	run([fade_out, call_once(cancel)])


func cancel() -> void:
	finish({"action": "cancel" if mode == &"fly" else "close"})


func fly() -> void:
	var answer: Dictionary = {"action": "fly", "heal_location": map.heal_location(_events, section, map.part_of(cell)), "map": map.fly_map(section)}
	run([fade_out, call_once(finish.bind(answer))])


func _hoenn() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(hoenn_map(), Vector2i.ZERO)
	if mode == &"fly":
		_draw_fly_icons(canvas)
	_draw_player(canvas)
	if mode == &"fly":
		canvas.draw(_picture("frame"), Vector2i.ZERO)
		canvas.draw(_cursor_frame(), _cursor_at())
		box.text(canvas, Vector2i(1, 144) if engine == &"ruby" else Vector2i(8, 145), "FLY to where?")
	else:
		canvas.draw(_cursor_frame(), _cursor_at())
		box.window(canvas, TITLE)
		box.font.draw_centered(canvas.image, Rect2i(TITLE.position * 8 + _text_offset(), TITLE.size * 8), "HOENN", box.ink)
	_draw_name(canvas)
	return canvas.image


func hoenn_map() -> Image:
	return _picture("map")


func _text_offset() -> Vector2i:
	return Vector2i.ZERO if engine == &"ruby" else Vector2i(0, 1)


func _draw_name(canvas: Gen3Canvas) -> void: # `DrawFlyDestTextWindow`: Ever Grande says which of its two places the cursor is on.
	var known: bool = map.kind(_events, section) != Gen3RegionMap.Kind.NONE
	var tall: bool = mode == &"fly" and section == Gen3RegionMap.EVER_GRANDE and map.league_open(_events)
	var area: Rect2i = NAME_TALL if tall else NAME
	box.window(canvas, area)
	if known:
		box.text(canvas, area.position * 8 + _text_offset(), map.title(section))
	if tall:
		var part: String = LEAGUE_PARTS[clampi(map.part_of(cell), 0, 1)]
		box.font.draw_right(canvas.image, Vector2i(area.end.x * 8, area.position.y * 8 + 16) + _text_offset(), part, box.ink)


func _cursor_at() -> Vector2i:
	return (map.origin + cell) * 8 + cursor_offset() - Vector2i(4, 4)


func _draw_player(canvas: Gen3Canvas) -> void:
	canvas.draw(_picture("player"), (map.origin + (place["cell"] as Vector2i)) * 8 - Vector2i(4, 4))


func _cursor_frame() -> Image:
	return _picture("cursor_%d" % (clock / CURSOR_TICKS % 2))


func _flying_over(target: int) -> bool:
	return mode == &"fly" and (target < TOWNS or target == Gen3RegionMap.FRONTIER) and _kanto == null


func _draw_fly_icons(canvas: Gen3Canvas) -> void: # `SpriteCB_FlyDestIcon`: the one under the cursor blinks.
	for town: int in TOWNS + 1:
		var target: int = town if town < TOWNS else Gen3RegionMap.FRONTIER
		var kind: int = map.kind(_events, target)
		if kind == Gen3RegionMap.Kind.NONE or (target == section and kind != Gen3RegionMap.Kind.UNVISITED and _blink / FLY_BLINK % 2 == 1):
			continue
		var area: Rect2i = map.area(target)
		var shape: int = 1 if area.size.x == 2 else (2 if area.size.y == 2 else 0)
		if target == Gen3RegionMap.FRONTIER:
			shape = FLY_ICONS.size() - 1
		elif kind == Gen3RegionMap.Kind.UNVISITED:
			shape += 3
		var offset := Vector2i(4, 4) if target == Gen3RegionMap.FRONTIER else Vector2i.ZERO
		canvas.draw(_picture("fly_%d" % shape), (map.origin + area.position) * 8 - offset)


func _picture(name: String) -> Image:
	if not _pictures.has(name):
		_pictures[name] = _render(name)
	return _pictures[name]


func _render(name: String) -> Image:
	match name.get_slice("_", 0):
		"map":
			return hoenn_picture(_assets)
		"frame":
			var palette := PackedInt32Array()
			palette.resize(16)
			palette.append_array(Gen3Canvas.colors(_assets.bytes("frame_palette")))
			return Gen3Canvas.tilemap(_assets.bytes("frame_tiles"), _assets.bytes("frame_map"), palette, Vector2i(30, 20), {"stride": 32})
		"player":
			return player_icon(_assets, clampi(_events.gender, 0, 1))
		"fly":
			var icon: Rect2i = FLY_ICONS[int(name.get_slice("_", 1))]
			return Gen3Canvas.tiles(_assets.bytes("fly_tiles"), Gen3Canvas.colors(_assets.bytes("fly_palette")), icon.size.x, icon.position.x, icon.size.x * icon.size.y)
	return Gen3Canvas.tiles(_assets.bytes("cursor_tiles"), Gen3Canvas.colors(_assets.bytes("cursor_palette")), 2, int(name.get_slice("_", 1)) * 4, 4)


static func hoenn_picture(assets: Gen3Assets, margin: int = 0) -> Image: # The 8bpp affine map at its own size, screen aligned; [param margin] pixels more on each side, as its first tile fills them.
	var palette := PackedInt32Array()
	palette.resize(112)
	palette.append_array(Gen3Canvas.colors(assets.bytes("map_palette"), true))
	var tiles: PackedByteArray = assets.bytes("map_tiles")
	var whole: Image = Gen3Canvas.tilemap8(tiles, assets.bytes("map_tilemap"), palette, Vector2i(64, 20))
	if margin == 0:
		return whole.get_region(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE))
	var wide := Gen3Canvas.new(Gen3Canvas.CLEAR, Gen3Canvas.SIZE + Vector2i(margin, margin) * 2)
	wide.draw_wrapped(Gen3Canvas.tilemap8(tiles, PackedByteArray([0]), palette, Vector2i.ONE), Vector2i.ZERO, Rect2i(Vector2i.ZERO, wide.image.get_size()))
	wide.draw(whole, Vector2i(margin, margin))
	return wide.image


static func player_icon(assets: Gen3Assets, gender: int) -> Image:
	var tiles: PackedByteArray = assets.bytes("icon_%d" % gender) if assets.has("icon_%d" % gender) else assets.bytes("icon_lz_%d" % gender)
	return Gen3Canvas.tiles(tiles, Gen3Canvas.colors(assets.bytes("icon_palette_%d" % gender)), 2, 0, 4)
