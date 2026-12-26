class_name Gen4StorageDial
extends RefCounted

## Sinnoh's lower screen (`dial.c`, `dial_graphics.c`): a tab in either corner opens a dial that is
## turned with the stylus, the left one of small boxes to jump to, the right one of the markings that
## make every Pokémon without them pale.

enum Shows { NOTHING, BOXES, MARKS }
const TILES: int = 127
const COLOURS: int = 128
const MAPS: Array[int] = [0, 126, 125, 124] ## By background.
const PANEL: Array[int] = [0, -96, 88] ## Where background 1 is scrolled to, by [enum Shows].
const CONTENT: Array[int] = [0, -128, 128] ## And background 2.
const SLIDE: int = 8
const FADE: int = 16
const TABS: Array[Vector2i] = [Vector2i(0, 184), Vector2i(256, 184)]
const TAB_RADIUS: int = 40
const SPRITE_COLOURS: int = 144
const RINGS: Array[int] = [143, 127, 106, 74, 51, 31, 12, 0] ## Along the path: a place over the screen, the six that are seen and one below.
const LAST: int = 7
const RING_TICKS: int = 6
const PATH: Array[Vector3i] = [ ## The left dial's, from below: how far along it, and where.
	Vector3i(0, 106, 200), Vector3i(3, 105, 186), Vector3i(12, 104, 168), Vector3i(31, 93, 134), Vector3i(51, 72, 104), Vector3i(67, 51, 88),
	Vector3i(74, 40, 84), Vector3i(84, 25, 80), Vector3i(90, 16, 80), Vector3i(98, 16, 64), Vector3i(106, 16, 52), Vector3i(118, 16, 34),
	Vector3i(127, 16, 16), Vector3i(143, 16, -16),
]
const NAMES: Array[Vector2i] = [Vector2i(36, 4), Vector2i(36, 36), Vector2i(50, 69), Vector2i(92, 92), Vector2i(114, 124), Vector2i(124, 156)]
const NAME_AT := Vector2i(4, 2)
const NAMES_SEEN := Vector2i(14, 2)
const AHEAD: int = 3 ## Boxes over the one chosen.
const MARKS: int = 8
const MARK_BUTTONS: Array[Vector2i] = [Vector2i(152, 168), Vector2i(163, 134), Vector2i(184, 104), Vector2i(216, 84), Vector2i(240, 52), Vector2i(240, 16)]
const MARK_RADIUS: int = 16
const CENTRES: Array[Vector2i] = [Vector2i(0, 192), Vector2i(255, 192)]
const RADII := Vector2i(56, 88)
const TURNS: Array[float] = [4.219, 33.75] ## Degrees for one place and for two.

var surface: Gen4Surface
var icons: Gen4StorageIcons
var clock: Gen4StorageClock
var shows: Shows = Shows.NOTHING
var offset: int = 0 ## The box chosen, or the marking button that is lowest.
var held: bool = false ## The dial is.
var _from: float = 0.0
var _turned: int = 0
var _ring: Array[Gen4Sprite] = [null, null, null, null, null, null] ## From above.
var _tabs: Array[Gen4Sprite] = []
var _names: Gen4Window
var _marks: Gen4Cells


func _init(screen: Gen4Surface, pictures: Gen4StorageIcons, ticker: Gen4StorageClock, items: bool) -> void:
	surface = screen
	icons = pictures
	clock = ticker
	surface.colours.load(icons.files, Gen4StorageView.ARCHIVE, _member(COLOURS), 0, 3)
	var tiles: PackedByteArray = Nds2d.characters(icons.files.unpacked(Gen4StorageView.ARCHIVE, _member(TILES)))["pixels"]
	for number: int in range(1, MAPS.size()):
		surface.layer(number).put_tiles(tiles)
		surface.layer(number).resize(32 if number == 3 else 64, 32)
		surface.layer(number).load_map(icons.files, Gen4StorageView.ARCHIVE, _member(MAPS[number]))
	surface.sprite_colours.load(icons.files, Gen4StorageView.ARCHIVE, _member(SPRITE_COLOURS))
	Gen4StorageIcons.load_thumb_colours(surface.sprite_colours, icons.data)
	var cells: Gen4Cells = Gen4Cells.open(icons.files, Gen4StorageView.ARCHIVE, _member(138), _member(139), _member(140))
	for side: int in TABS.size():
		_tabs.append(surface.sprite(cells, int(side == 1 and items), TABS[side], 3, 49))
		_tabs[side].speed = Gen4Sprite.SPEED
	_tabs[1].flip_x = true
	_marks = Gen4Cells.open(icons.files, Gen4StorageView.ARCHIVE, _member(141), _member(142), _member(143))
	_names = surface.window(0, Rect2i(0, 0, 32, 24), 2)
	_names.colours(1, 2, 0)
	_names.modulate.a = NAMES_SEEN.x / 16.0
	_names.visible = false


func _member(number: int) -> int:
	return Gen4StorageIcons.member(icons.data, number)


static func tab_at(pad: Gen4Pad) -> Shows: ## The tab that was touched on this step.
	for side: int in TABS.size():
		if pad.touched and Vector2(pad.touch).distance_to(CENTRES[side] - Vector2i(0, CENTRES[side].y - TABS[side].y)) <= TAB_RADIUS:
			return side + 1 as Shows
	return Shows.NOTHING


func switch_to(what: Shows, first: int = 0) -> void: ## `BoxDialGraphics_SwitchDial`, and the dial's sprites after it.
	var before: Shows = shows
	shows = what
	offset = first
	_drop_ring()
	_names.visible = false
	var tab: Gen4Sprite = _tabs[what - 1] if what != Shows.NOTHING else null
	if tab != null:
		tab.play(1, true)
		await clock.until(tab.finished)
	if before != Shows.NOTHING:
		_fade(false)
		await clock.settled()
	var ticks: int = SLIDE if before == Shows.NOTHING or what == Shows.NOTHING else 2 * SLIDE
	clock.play(ticks, func(tick: int) -> void: surface.layer(1).scroll.x = PANEL[before] + (PANEL[what] - PANEL[before]) * tick / ticks)
	await clock.settled()
	surface.layer(2).scroll.x = CONTENT[what]
	if what == Shows.NOTHING:
		surface.layer(2).add_up(16, 0)
		return
	_fade(true)
	await clock.settled()
	tab.play(0)
	await _fill_ring()


func _fade(shown: bool) -> void:
	var blend: Callable = func(tick: int) -> void:
		var at: int = tick - 1 if shown else FADE - tick
		var own: int = 16 if at == FADE - 1 else int(sin(at * PI / 2 / FADE) * 16)
		surface.layer(2).add_up(own, 16 - own)
	blend.call(1)
	clock.play(FADE, blend)


func _box_in(ring: int) -> int: ## 1 to 6, from above.
	return posmod(offset + AHEAD + 1 - ring, Gen4State.BOXES)


func _mark_in(ring: int) -> int:
	return posmod(offset + LAST - 1 - ring, MARKS)


func _make(ring: int) -> Gen4Sprite:
	var out: Gen4Sprite
	if shows == Shows.BOXES:
		out = surface.sprite(icons.thumb(_box_in(ring)), 0, Vector2i.ZERO, 2, 48)
	else:
		out = surface.sprite(_marks, _look(_mark_in(ring)), Vector2i.ZERO, 2, 48)
	_place(out, RINGS[0])
	return out


func _place(sprite: Gen4Sprite, along: float) -> void:
	var spot := Vector2i(PATH[-1].y, PATH[-1].z)
	for index: int in range(1, PATH.size()):
		if along <= PATH[index].x:
			var part: float = inverse_lerp(PATH[index - 1].x, PATH[index].x, along)
			spot = Vector2i(Vector2(PATH[index - 1].y, PATH[index - 1].z).lerp(Vector2(PATH[index].y, PATH[index].z), part).round())
			break
	sprite.position = Vector2(spot.x if shows == Shows.BOXES else Gen4Surface.SIZE.x - spot.x, spot.y)


func _roll(sprite: Gen4Sprite, from: int, to: int, ticks: int, wait: int = 0, leaves: bool = false) -> void:
	clock.play(ticks + wait, func(tick: int) -> void:
		if tick > wait:
			_place(sprite, lerpf(RINGS[from], RINGS[to], float(tick - wait) / ticks))
		if leaves and tick == ticks + wait:
			sprite.free())


func _drop_ring() -> void:
	for index: int in _ring.size():
		if _ring[index] != null:
			_ring[index].free()
		_ring[index] = null


func _fill_ring() -> void:
	for ring: int in range(1, LAST):
		_ring[ring - 1] = _make(ring)
		_roll(_ring[ring - 1], 0, ring, ring * RING_TICKS, (LAST - 1 - ring) * (RING_TICKS / 2 if shows == Shows.BOXES else RING_TICKS))
	await clock.settled()
	_write_names()


func turn(by: int) -> void: ## `BoxDialGraphics_RotateDial`: one or two places, down if [param by] is above 0.
	offset = posmod(offset + by, Gen4State.BOXES if shows == Shows.BOXES else MARKS)
	_names.visible = false
	var many: int = absi(by)
	var ahead: int = LAST if by > 0 else 0
	var before: Array[Gen4Sprite] = _ring.duplicate()
	for ring: int in range(1, LAST):
		var to: int = ring + by
		if to <= 0 or to >= LAST:
			_roll(before[ring - 1], ring, ahead, absi(ahead - ring) * RING_TICKS, 0, true)
		else:
			_ring[to - 1] = before[ring - 1]
			_roll(before[ring - 1], ring, to, many * RING_TICKS)
	for index: int in many:
		var to: int = many - index if by > 0 else LAST - many + index
		_ring[to - 1] = _make(to)
		_place(_ring[to - 1], RINGS[LAST - ahead])
		_roll(_ring[to - 1], LAST - ahead, to, (many - index) * RING_TICKS, (index + 1) * RING_TICKS - 1)
	await clock.settled()
	_write_names()


func _write_names() -> void:
	if shows != Shows.BOXES:
		return
	_names.fill(0)
	for index: int in NAMES.size():
		_names.write(Gen4Font.of(icons.data), icons.storage.name_of(_box_in(index + 1)), NAMES[index].x + NAME_AT.x, NAMES[index].y + NAME_AT.y)
	_names.visible = true


func _look(button: int) -> int: ## `GetMarkingButtonAnimID`; the first button stands for no marking at all.
	if button == 0:
		return int(icons.mask == 0)
	return button * 2 + (icons.mask >> button - 1 & 1)


func press_mark(pad: Gen4Pad) -> bool:
	for index: int in MARK_BUTTONS.size():
		if pad.touched and Vector2(pad.touch).distance_to(MARK_BUTTONS[index]) <= MARK_RADIUS:
			var button: int = (offset + index) % MARKS
			icons.mask = 0 if button == 0 else icons.mask ^ 1 << button - 1
			for ring: int in range(1, LAST):
				_ring[ring - 1].play(_look(_mark_in(ring)))
			return true
	return false


func pull(pad: Gen4Pad) -> int: ## `BoxDial_HandleAction`: how far the stylus asks the dial to turn beyond what it already did.
	var centre: Vector2i = CENTRES[shows - 1]
	var away: float = Vector2(pad.touch - centre).length()
	var on: bool = pad.touch != Gen4Pad.NO_TOUCH and away <= RADII.y and away > RADII.x
	if not on:
		held = false
		return 0
	var angle: float = rad_to_deg(atan2(pad.touch.y - centre.y, pad.touch.x - centre.x))
	if angle > 0:
		angle -= 360.0
	if not held:
		held = true
		_from = angle
		_turned = 0
		return 0
	var by: int = TURNS.filter(func(least: float) -> bool: return absf(angle - _from) >= least).size() * int(signf(angle - _from)) * (1 if shows == Shows.BOXES else -1)
	var out: int = by - _turned
	_turned = by
	return out
