class_name Gen5Dowsing
extends RefCounted
## The Dowsing MCHN on the lower screen (`dowsing.c`): how near the closest hidden item is, and which way.

enum Layer { BAR = 0, BACK = 3 }
enum Icon { LEFT, RIGHT, ARROW, HERE }
enum Told { HERE = 8, NOTHING }

const ARCHIVE: StringName = &"dowsing"
const TILES: int = 2
const MAP: int = 7
const NEARNESS: int = 13 ## A [enum Told] or a way for each square around the player.
const WIDE: int = 32
const PLAYER := Vector2i(15, 11) ## Where it stands among them.
const REACH := Rect2i(-15, -11, 32, 24)
const MEMBERS: Array[Vector3i] = [Vector3i(3, 4, 8), Vector3i(3, 4, 8), Vector3i(11, 5, 9), Vector3i(12, 6, 10)] ## An icon's tiles, cells and sequences.
const PLACES: Array[Vector2i] = [Vector2i(80, 96), Vector2i(176, 96), Vector2i(128, 88), Vector2i(128, 96)]
## By signal: the sequences of the rods, how far down the arrow is and how far right it sounds, from 0 to 16.
const LOOKS: Array[Vector4i] = [
	Vector4i(0, 0, 88, 8), Vector4i(1, 1, 104, 8), Vector4i(3, 3, 64, 0), Vector4i(2, 2, 64, 16), Vector4i(5, 5, 88, 4), Vector4i(7, 7, 104, 4),
	Vector4i(4, 4, 88, 12), Vector4i(6, 6, 104, 12), Vector4i(4, 5, 88, 0), Vector4i(5, 4, 88, 0),
]
const SHADOW := Color(1 / 9.0, 1 / 9.0, 1 / 9.0, 9 / 16.0) ## 1 sixteenth of the icon and 7 of what is behind.
const BAR_ROW: int = 2
const INFO_ROW: int = 3
const BUTTON_ROW: int = 1
const BUTTON_AT := Vector2i(232, 168)
const PING: StringName = &"SEQ_SE_FLD_120"
const LOST: StringName = &"SEQ_SE_FLD_122"
const HIGHER: int = 6 * 64
const PAUSE: int = 6
const ROW_SIZE: int = 10
const SHADE: int = 8 ## Sixteenths of black, while something goes on.
const SHADED := Vector2i(3, 4) ## Rows of the backgrounds and of the sprites.
const OTHERS_ROUTE: Dictionary[StringName, int] = {&"black2": 551, &"white2": 326} ## The other version's Route 4.
const GROTTO_SPOT := Vector2i(15, 12)

var _page: Gen4Page
var _field: Gen5Field
var _bar: Gen5TouchBar
var _info: Gen5InfoBar
var _icons: Array[Gen4Sprite] = []
var _nearness: PackedByteArray
var _items: PackedByteArray
var _here: Array = [] ## Where the player was at the last search, and whether something went on.
var _found: int = -1 ## The hidden item's flag.
var _signal: int = Told.NOTHING
var _pause: int = 0
var _shade: int = 0
var _plain: Array[PackedByteArray] = []


func _init(page: Gen4Page, field: Gen5Field) -> void:
	_page = page
	_field = field
	var screen: Gen4Surface = page.bottom
	screen.colours.load(page.files, ARCHIVE, 0, 0, SHADED.x - 1)
	screen.layer(Layer.BACK).load_tiles(page.files, ARCHIVE, TILES)
	screen.layer(Layer.BACK).load_map(page.files, ARCHIVE, MAP)
	Gen5Common.load_bar(screen, page.data, Layer.BAR, BAR_ROW)
	_info = Gen5InfoBar.new(screen, page.files, Layer.BAR, INFO_ROW)
	_info.now = field.clock.now
	_info.visible = true
	_bar = Gen5TouchBar.new(screen, page.data, BUTTON_ROW, {Gen5TouchBar.Round.CLOSE: BUTTON_AT})
	screen.sprite_colours.load(page.files, ARCHIVE, 1, 0, 1)
	for icon: Icon in MEMBERS.size():
		var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, MEMBERS[icon].x, MEMBERS[icon].y, MEMBERS[icon].z)
		_icons.append(screen.sprite(cells, 0, PLACES[icon], 1, icon))
		_icons[icon].speed = Gen4Sprite.SPEED
		_icons[icon].modulate = SHADOW
	_nearness = page.files.unpacked(ARCHIVE, NEARNESS)
	_items = Gen5Tables.of(page.files, &"hidden_items")
	_plain.assign([screen.colours, screen.sprite_colours].map(func(own: Gen4Palette) -> PackedByteArray: return own.bytes.duplicate()))
	_show()


func step(pad: Gen4Pad, free: bool) -> bool: ## Whether it is put away.
	_info.step()
	_step_shade(0 if free else mini(_shade + 2, SHADE))
	if not free:
		_here.clear()
		return false
	var at: Vector3i = _field.player.body.tile
	if _here != [_field.zone, at]:
		_here = [_field.zone, at]
		_search(Vector2i(at.x, at.z))
	if _signal == Told.HERE:
		_ring()
	var pushed: Gen5TouchBar.Round = _bar.step(pad)
	if _bar.heard != &"":
		_page.sound(_bar.heard)
	return pushed == Gen5TouchBar.Round.CLOSE


func _step_shade(to: int) -> void:
	if to == _shade:
		return
	_shade = to
	_page.bottom.colours.dim(0, SHADED.x * Gen4Palette.ROW, _shade, _plain[0])
	_page.bottom.sprite_colours.dim(0, SHADED.y * Gen4Palette.ROW, _shade, _plain[1])
	for icon: Gen4Sprite in _icons:
		icon.speed = 0.0 if _shade > 0 else Gen4Sprite.SPEED


func _search(from: Vector2i) -> void:
	var nearest: int = -1
	var found: int = -1
	var told: int = Told.NOTHING
	for item: Vector3i in _in_reach(from):
		var away: Vector2i = Vector2i(item.x, item.y) - from
		var heard: int = _nearness[(away.y + PLAYER.y) * WIDE + away.x + PLAYER.x]
		if heard == Told.NOTHING or nearest >= 0 and (away.length_squared() > nearest or away.length_squared() == nearest and item.z != _found):
			continue
		nearest = away.length_squared()
		found = item.z
		told = heard
	var other: bool = _found < 0 or found != _found and told != _signal
	if found >= 0 and told != Told.HERE and other:
		_page.sounds.append({"kind": "sound", "id": PING, "pan": clampi((LOOKS[told].w - 8) * 16, -127, 127)})
	elif told != Told.HERE and told != _signal:
		_page.sound(LOST)
	_found = found
	if told != _signal:
		_signal = told
		_pause = 0
		_show()


func _in_reach(from: Vector2i) -> Array[Vector3i]: ## Their squares and flags.
	var out: Array[Vector3i] = []
	if _field.zone == Gen5Grottoes.ZONE:
		if _field.state.flag(Gen5Grottoes.NO_HIDDEN_ITEM) and REACH.has_point(GROTTO_SPOT - from):
			out.append(Vector3i(GROTTO_SPOT.x, GROTTO_SPOT.y, Gen5Grottoes.NO_HIDDEN_ITEM))
		return out
	var flags: int = Gen5Events.HIDDEN_FLAGS[_field.family]
	for at: int in range(0, _items.size(), ROW_SIZE):
		var spot := Vector2i(_items.decode_u16(at + 6), _items.decode_u16(at + 8))
		if REACH.has_point(spot - from) and _is_of_here(_items.decode_u16(at + 4), _items[at + 2] != 0):
			var flag: int = flags + _items.decode_u16(at)
			if not _field.state.flag(flag):
				out.append(Vector3i(spot.x, spot.y, flag))
	return out


func _is_of_here(zone: int, outdoors: bool) -> bool:
	if zone == _field.zone:
		return true
	return outdoors and int(_field.header.matrix) == 0 and zone != OTHERS_ROUTE.get(_field.data.id, -1)


func _ring() -> void: ## Over and over, a while after each.
	if _pause == PAUSE and _page.playing(&"effect"):
		return
	_pause -= 1
	if _pause < 0:
		_pause = PAUSE
		_page.sounds.append({"kind": "sound", "id": PING, "pitch": HIGHER})
		_icons[Icon.HERE].play(0, true)


func _show() -> void:
	var look: Vector4i = LOOKS[_signal]
	_icons[Icon.LEFT].play(look.x)
	_icons[Icon.RIGHT].play(look.y)
	_icons[Icon.ARROW].visible = _signal < Told.HERE
	_icons[Icon.ARROW].position.y = look.z
	if _icons[Icon.ARROW].visible:
		_icons[Icon.ARROW].play(look.x)
	_icons[Icon.HERE].visible = _signal == Told.HERE
