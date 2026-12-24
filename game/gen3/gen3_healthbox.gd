class_name Gen3Healthbox
extends RefCounted # `battle_interface.c`: one battler's box, two sprites of frame and text and one of its HP bar, written tile by tile as the cartridge writes OBJ VRAM.

const COORDS: Dictionary = { # `InitBattlerHealthboxCoords`, singles then doubles by battler.
	&"emerald": [[Vector2i(158, 88), Vector2i(44, 30)], [Vector2i(159, 76), Vector2i(44, 19), Vector2i(171, 101), Vector2i(32, 44)]],
	&"firered": [[Vector2i(158, 88), Vector2i(44, 30)], [Vector2i(159, 75), Vector2i(44, 19), Vector2i(171, 100), Vector2i(32, 44)]],
	&"ruby": [[Vector2i(158, 88), Vector2i(44, 30)], [Vector2i(159, 77), Vector2i(44, 19), Vector2i(171, 102), Vector2i(32, 44)]],
}
const TALL := {"shape": 0, "size": 3, "priority": 1}
const FLAT := {"shape": 1, "size": 3, "priority": 1}
const BAR := {"shape": 1, "size": 1, "priority": 1}
const BOX_CENTER := Vector2i(-32, -16) # The singles box becomes 64x64 after `CreateSprite` centred it as 64x32.
const HP_PIXELS: int = 48
const EXP_PIXELS: int = 64
const MAX_LEVEL: int = 100
const PAPER: int = 2 # `HIGHLIGHT DARK_GRAY`.
const TEXT: Array[int] = [1, 3]
const MALE: int = 11 # `DYNAMIC_COLOR2`.
const FEMALE: int = 10
const LV_SYMBOL: int = 5 # `CHAR_LV_2`.
const NIDORAN: Array[int] = [29, 32]
const EMPTY: int = 0 # Rows of `gHealthboxElementsGfxTable`.
const LABEL: int = 1
const GREEN: int = 3
const EXP: int = 12
const YELLOW: int = 47
const RED: int = 56
const NO_STATUS: int = 39
const RUBY_PAPER: int = 43
const LABEL_BESIDE_STATUS: int = 65
const CAUGHT: int = 70
const FRAME_END: int = 116
const STATUS_ICONS: Array = [[7, 27, 2], [0x88, 21, 0], [0x10, 33, 4], [0x20, 30, 3], [0x40, 24, 1]] # Status bits, the first battler's icon, its colour's row.
const STATUS_COLORS: Array[int] = [0x6198, 0x0EF7, 0x4694, 0x72D1, 0x29DC]

var battler: int
var double: bool
var numbers: bool = false # `hpNumbersNoBars`.
var hp := Gen3BattleBar.new()
var experience := Gen3BattleBar.new()
var main: Gen3BattleSprite
var other: Gen3BattleSprite
var bar: Gen3BattleSprite
var _engine: StringName
var _font: Gen3Font
var _assets: Gen3Assets
var _stage: Gen3BattleStage
var _mon: Dictionary = {}
var _hp: int = 0
var _safari: bool = false
var _drawn := PackedInt32Array([-1, -1])


func _init(stage: Gen3BattleStage, assets: Gen3Assets, font: Gen3Font, engine: StringName, number: int, doubles: bool, banks: Vector2i, safari: bool = false) -> void:
	_stage = stage
	_assets = assets
	_font = font
	_engine = engine
	battler = number
	double = doubles
	_safari = safari
	var run: String = "safari" if safari else ("double" if double else "single") + ("_player" if ours() else "_opponent")
	var tall: bool = ours() and not double
	var sheet: Gen3TileSheet = Gen3TileSheet.of_tiles(assets.bytes(run).duplicate())
	var template: Dictionary = TALL if tall else FLAT
	main = stage.sprites[stage.create_sprite(template, sheet, banks.x, 0, 0, 1)]
	other = stage.sprites[stage.create_sprite(template, sheet, banks.x, 0, 0, 1)]
	other.tile = 64 if tall else 32
	main.center = BOX_CENTER
	other.center = BOX_CENTER
	var tiles := PackedByteArray()
	tiles.resize(9 * GbaTiles.TILE_BYTES)
	bar = stage.sprites[stage.create_sprite(BAR, Gen3TileSheet.of_tiles(tiles), banks.y, 0, 0, 0, true)]
	bar.subsprites = [[Vector2i(-16, 0), Vector2i(32, 8), 0], [Vector2i(16, 0), Vector2i(32, 8), 4]]
	if not ours():
		bar.subsprites.append([Vector2i(-32, 0), Vector2i(8, 8), 8])
	var at: Vector2i = COORDS[engine][1 if double else 0][battler]
	main.x = at.x
	main.y = at.y
	set_shown(false)
	place()


func ours() -> bool:
	return battler & 1 == 0


func set_shown(shown: bool) -> void:
	main.invisible = not shown
	place()


func destroy() -> void:
	for sprite: Gen3BattleSprite in [main, other, bar]:
		_stage.destroy_sprite(sprite)


func set_priority(priority: int) -> void: # `UpdateOamPriorityInAllHealthboxes`.
	for sprite: Gen3BattleSprite in [main, other, bar]:
		sprite.priority = priority


func place() -> void: # `SpriteCB_HealthBoxOther` and `SpriteCB_HealthBar`.
	for sprite: Gen3BattleSprite in [other, bar]:
		sprite.y = main.y
		sprite.x2 = main.x2
		sprite.y2 = main.y2
		sprite.invisible = main.invisible
	other.x = main.x + 64
	bar.x = main.x + (16 if ours() else 8)
	bar.invisible = main.invisible or _safari


func draw(mon: Dictionary) -> void: # `UpdateHealthboxAttribute(HEALTHBOX_ALL)`.
	_mon = mon
	_level(int(mon.get("level", 1)))
	_name()
	_drawn.fill(-1)
	hp.start(int(mon["max_hp"]), int(mon["hp"]), int(mon["hp"]), HP_PIXELS)
	_bar_tiles()
	if not (numbers and ours()):
		_element(bar.sheet, 0, LABEL, 2)
	set_status(int(mon.get("status", 0)))
	set_hp_text(int(mon["hp"]))
	if ours() and not double:
		var span: int = maxi(int(mon.get("exp_next", 1)) - int(mon.get("exp_floor", 0)), 1)
		var gained: int = int(mon.get("exp", 0)) - int(mon.get("exp_floor", 0))
		experience.start(span, gained, gained, EXP_PIXELS)
		_exp_tiles()


func start_hp(from: int, to: int) -> void:
	hp.start(int(_mon["max_hp"]), from, to, HP_PIXELS)


func step_hp() -> bool: # `Controller_WaitForHPBar`: false once the bar has arrived.
	var value: int = hp.step()
	_bar_tiles()
	if value >= 0:
		set_hp_text(value)
	return value >= 0


func start_exp(from: int, to: int, span: int) -> void:
	experience.start(span, from, to, EXP_PIXELS)
	experience.pace()


func step_exp() -> bool:
	var value: int = experience.step()
	_exp_tiles()
	return value >= 0


func toggle_numbers() -> void: # `SwapHpBarsWithHpText`.
	numbers = not numbers
	if ours():
		_drawn.fill(-1)
		if not numbers:
			_element(bar.sheet, 3, EMPTY)
		_bar_tiles()
		set_status(int(_mon.get("status", 0)))
		set_hp_text(_hp)


func set_status(status: int) -> void:
	_mon["status"] = status
	var first: int = (26 if not double else 18) if ours() else 17
	for row: Array in STATUS_ICONS:
		if status & int(row[0]) == 0:
			continue
		_element(main.sheet, first, _status_icon(int(row[1])), 3)
		_stage.palette.set_color(Gen3Palette.OBJ_OFFSET + main.palette * 16 + 12 + battler, _status_color(int(row[2])))
		if (double or not ours()) and not (numbers and ours()):
			_element(bar.sheet, 0, EMPTY)
			_element(bar.sheet, 1, LABEL_BESIDE_STATUS)
		_ball(false)
		return
	for tile: int in 3:
		_element(main.sheet, first + tile, NO_STATUS)
	if not (numbers and ours()):
		_element(bar.sheet, 0, LABEL, 2)
	_ball(true)


func _status_icon(first: int) -> int: # `GetStatusIconForBattlerId`: the other battlers' copies follow in blocks of fifteen from 71.
	return first if battler == 0 else 71 + (battler - 1) * 15 + (first - 21)


func _status_color(row: int) -> int:
	return _assets.bytes("status_palette").decode_u16(row * 2) if _engine == &"ruby" else STATUS_COLORS[row]


func _ball(shown: bool) -> void:
	if not ours() and bool(_mon.get("caught", false)) and not bool(_mon.get("veiled", false)):
		_element(bar.sheet, 8, CAUGHT if shown else EMPTY)


func _element(sheet: Gen3TileSheet, tile: int, element: int, count: int = 1) -> void:
	sheet.write(tile, _assets.bytes("elements").slice(element * GbaTiles.TILE_BYTES, (element + count) * GbaTiles.TILE_BYTES))


func _bar_tiles() -> void: # `MoveBattleBarGraphically`.
	var filled: int = hp.filled()
	if numbers and ours() or _drawn[0] == filled:
		return
	_drawn[0] = filled
	var color: int = GREEN if filled > HP_PIXELS / 2 else (YELLOW if filled > HP_PIXELS / 5 else RED)
	for cell: int in 6:
		_element(bar.sheet, 2 + cell, color + clampi(filled - cell * 8, 0, 8))


func _exp_tiles() -> void:
	var filled: int = 0 if int(_mon.get("level", 1)) >= MAX_LEVEL else experience.filled()
	if _drawn[1] == filled:
		return
	_drawn[1] = filled
	for cell: int in 8:
		_element(main.sheet, 36 + cell if cell < 4 else 92 + cell, EXP + clampi(filled - cell * 8, 0, 8))


func set_hp_text(value: int) -> void:
	_hp = value
	_mon["hp"] = value
	if not ours():
		return
	if not double:
		_print(main.sheet, Rect2i(56, 24, 24, 8), "%3d/" % value, 4 if _engine != &"ruby" else 19, PAPER)
		_print(main.sheet, Rect2i(80, 24, 16, 8), "%3d" % int(_mon["max_hp"]), 0 if _engine != &"ruby" else 15, PAPER)
	elif numbers:
		_element(bar.sheet, 0, EMPTY, 1)
		_element(bar.sheet, 1, EMPTY, 1)
		_element(bar.sheet, 2, EMPTY, 1)
		_print(bar.sheet, Rect2i(24, 0, 24, 8), "%3d/" % value, 4 if _engine != &"ruby" else 19, 0)
		_print(bar.sheet, Rect2i(48, 0, 16, 8), "%3d" % int(_mon["max_hp"]), 0 if _engine != &"ruby" else 15, 0)
		_element(main.sheet, 52, FRAME_END)


func _level(level: int) -> void:
	var at: int = 80 if ours() else 72
	if _engine == &"ruby":
		var small: Image = _paper(16, PAPER)
		if level < MAX_LEVEL:
			_font.draw(small, Vector2i(1, 0), ":", _ink(TEXT), Gen3Font.SMALL)
		_font.draw(small, Vector2i(5 if level < MAX_LEVEL else 0, 0), str(level), _ink(TEXT), Gen3Font.SMALL)
		_write(main.sheet, small, Rect2i(at, 8, 16, 8), 8)
		return
	var canvas: Image = _paper(24, PAPER)
	var ink: PackedInt32Array = _ink(TEXT)
	var x: int = _font.symbol(canvas, Vector2i(5 * (3 - str(level).length()), 3), LV_SYMBOL, ink, Gen3Font.SMALL)
	_font.draw(canvas, Vector2i(x, 3), str(level), ink, Gen3Font.SMALL)
	_write(main.sheet, canvas, Rect2i(at - 8, 5, 24, 11), 5)


func _name() -> void: # `UpdateNickInHealthbox`.
	var nickname: String = String(_mon.get("nickname", ""))
	var gender: int = int(_mon.get("gender", -1))
	if int(_mon.get("species", 0)) in NIDORAN and bool(_mon.get("default_name", false)) or bool(_mon.get("veiled", false)):
		gender = -1
	var canvas: Image = _paper(64, PAPER)
	var ruby: bool = _engine == &"ruby"
	var top: int = 0 if ruby else 3
	var x: int = _font.draw(canvas, Vector2i(0, top), nickname, _ink(TEXT), Gen3Font.SMALL)
	if gender in [0, 1]:
		_font.draw(canvas, Vector2i(x, top), "♂" if gender == 0 else "♀", _ink([MALE if gender == 0 else FEMALE, 3]), Gen3Font.SMALL)
	var from: int = 16 if ours() else 8
	if ruby:
		_write(main.sheet, canvas, Rect2i(from, 8, 56, 8), 8)
		for cell: int in 7:
			_element(main.sheet, _tile_at(from + cell * 8, 0), RUBY_PAPER)
	else:
		_write(main.sheet, canvas, Rect2i(from, 5, 56, 11), 5)


func draw_safari(balls: int) -> void: # The Safari Zone's box holds two lines of text and no battler.
	var canvas: Image = _paper(72, PAPER)
	if _engine == &"ruby": # Whose letters fill one row of tiles.
		_font.draw(canvas, Vector2i.ZERO, "SAFARI BALLS", _ink(TEXT), Gen3Font.SMALL)
		_write(main.sheet, canvas, Rect2i(24, 8, 56, 8), 8)
		for cell: int in 7:
			_element(main.sheet, _tile_at(24 + cell * 8, 0), RUBY_PAPER)
		canvas = _paper(72, PAPER)
		var count: int = _font.draw(canvas, Vector2i.ZERO, "Left: ", _ink(TEXT), Gen3Font.SMALL)
		_font.draw_right(canvas, Vector2i(count + 10, 0), str(balls), _ink(TEXT), Gen3Font.SMALL)
		_write(main.sheet, canvas, Rect2i(48, 24, 40, 8), 8)
		return
	_font.draw(canvas, Vector2i(0, 3), "SAFARI BALLS", _ink(TEXT), Gen3Font.SMALL)
	_write(main.sheet, canvas, Rect2i(16, 5, 64, 11), 5)
	canvas = _paper(72, PAPER)
	var text: String = "Left: %d" % balls
	_font.draw(canvas, Vector2i(47 - _font.width(text, Gen3Font.SMALL), 3), text, _ink(TEXT), Gen3Font.SMALL)
	_write(main.sheet, canvas, Rect2i(48, 21, 48, 11), 5)


func _print(sheet: Gen3TileSheet, area: Rect2i, text: String, at: int, paper: int) -> void: # One row of tiles from a line of small text; Ruby gives its right edge.
	var ruby: bool = _engine == &"ruby"
	var canvas: Image = _paper(area.size.x, paper)
	if ruby:
		var body: String = text.strip_edges()
		var x: int = at - _font.width(body.trim_suffix("/"), Gen3Font.SMALL) if at > 0 else 0
		_font.draw(canvas, Vector2i(x, 0), body, _ink(TEXT), Gen3Font.SMALL)
	else:
		_font.draw(canvas, Vector2i(at, 5), text, _ink(TEXT), Gen3Font.SMALL)
	_write(sheet, canvas, area, 8)


static func _paper(width: int, color: int) -> Image: # Drawn in colour numbers, kept in the red channel.
	var out := Image.create_empty(width, 16, false, Image.FORMAT_RGBA8)
	out.fill(Color8(color, 0, 0))
	return out


static func _ink(pair: Array) -> PackedInt32Array:
	return PackedInt32Array([0xFF000000 | int(pair[0]), 0xFF000000 | int(pair[1])])


func _tile_at(x: int, y: int) -> int:
	return (x >> 6) * other.tile + (y >> 3) * 8 + ((x & 63) >> 3)


func _write(sheet: Gen3TileSheet, canvas: Image, area: Rect2i, from: int) -> void: # [param area] in the box's pixels, read from the canvas at row [param from].
	var source: PackedByteArray = canvas.get_data()
	var width: int = canvas.get_width()
	var single: bool = sheet == bar.sheet
	for y: int in area.size.y:
		for x: int in area.size.x:
			var at := area.position + Vector2i(x, y)
			var tile: int = at.x >> 3 if single else _tile_at(at.x, at.y)
			var byte: int = tile * GbaTiles.TILE_BYTES + (at.y & 7) * 4 + ((at.x & 7) >> 1)
			var value: int = source[((from + y) * width + x) * 4]
			sheet.tiles[byte] = sheet.tiles[byte] & (0xF0 if at.x & 1 == 0 else 0x0F) | value << (at.x & 1) * 4
	sheet.changed()
