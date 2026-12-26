class_name Gen4MoveGround
extends RefCounted

## What is flat behind a move animation: the battlefield, the picture that takes its place, and a
## picture over both, under the Pokémon (`battle_anim_system.c`, `BattleBgSwitch_*`). They have layers of
## their own here, so that nothing of the battlefield has to be loaded again.

enum State { IDLE, RUNNING, SHOWN } ## Of a change of the background: `BATTLE_BG_SWITCH_STATE_*`.

const PICTURES: StringName = &"batt_bg"
const ROW_SIZE: int = 20 ## Characters, colours, the map as the player attacks, as the foe does, and a contest's.
const CHANGE_SIZE: int = 16
const FIELD_ROWS: int = 8
const HALL_ROWS: int = 3 ## A contest hall's.
const MON_ROW: int = 8
const BACK_ROW: int = 9
const OVER: int = 2
const BACK: int = 3
const OVER_PRIORITY: int = 1
const BACK_PRIORITY: int = 3
const LINES: int = 192
const FULL: int = 16
const FADE_STEP: int = 2
const MOVES: int = 0x02 ## What a change also asks for.
const STOPS: int = 0x04
const WAVES: int = 0x20
const GLOWS: int = 0x80
const BLENDS: Array[Vector4i] = [Vector4i(0, 31, 29, 2), Vector4i(0, 31, 15, 7), Vector4i(7, 15, 29, 2)]
const STRIPS: Array[int] = [32, 28, 24, 20, 16, 12, 8, 4, 4, 8, 12, 16, 20, 24, 28, 32]
const STRIP: int = 8
const MON_TILES: int = 10
const GREY := Vector3i(76, 151, 29)
const VARYING: String = "varying vec2 at;"
const SPOT: String = "ivec2 spot = ivec2(floor(at)) + scroll;"
const EXTRAS: String = """uniform int lines[192]; // How much farther along each line of the screen is,
uniform int drops[192]; // and how much farther down.
uniform sampler2D mask : filter_nearest;
uniform vec4 mask_at = vec4(0.0); // Its middle and its scale, when it has one.
"""
const CUT: String = """if (mask_at.z != 0.0) {
		vec2 from = floor((at - mask_at.xy) / mask_at.zw) + 40.0;
		if (from.x < 0.0 || from.y < 0.0 || from.x >= 80.0 || from.y >= 80.0 || texelFetch(mask, ivec2(from), 0).r == 0.0) {
			discard;
		}
	}
	ivec2 spot = ivec2(floor(at)) + scroll + ivec2(lines[clamp(int(floor(at.y)), 0, 191)], drops[clamp(int(floor(at.y)), 0, 191)]);"""

static var _program: Shader

var state: State = State.IDLE
var field_rows: int = FIELD_ROWS ## How many rows of colours are the battlefield's.
var field: Gen4Layer
var back: Gen4Layer ## Null while the battlefield is seen.
var over: Gen4Layer ## Null until something is shown on it.
var pace := Vector2i.ZERO ## How [member back] moves by itself.
var offset := Vector2i.ZERO
var _moves: bool = false
var _fresh: bool = false ## What moves has only been started on this step.
var _wave: PackedInt32Array ## How fast each strip of it goes, when they do.
var _lines := PackedInt32Array()
var _glow: Gen4MoveGlow
var _tracked: Gen4BattleMon
var _shape: Gen4MoveSprite ## Whose outline [member over] is seen in.
var _before: PackedByteArray
var _plain: PackedByteArray ## The colours without a fade.
var _fade: Dictionary = {}
var _show: Gen4MoveAnimation
var _colours: Gen4Palette
var _pictures: PackedByteArray


func _init(show: Gen4MoveAnimation) -> void:
	_show = show
	var top: Gen4Surface = show.view.top
	field = top.layer(BACK)
	_colours = top.colours
	_before = _colours.bytes.duplicate()
	_plain = _before.duplicate()
	_pictures = Gen4Tables.of(show.files, &"move_backdrops")
	_lines.resize(LINES)
	if show.view.contest:
		field_rows = HALL_ROWS


func close() -> void: ## All as it was.
	drop(back)
	drop(over)
	back = null
	over = null
	field.visible = true
	field.scroll = Vector2i.ZERO
	field.shown = Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	_colours.put(_before)


static func drop(layer: Gen4Layer) -> void:
	if layer != null:
		layer.get_parent().remove_child(layer)
		layer.queue_free()


static func program() -> Shader: ## A layer's, with a scroll for each line, parts of a mix and a shape to be seen through.
	if _program == null:
		_program = Shader.new()
		_program.code = Gen4Layer.SHADER.replace(Gen4Layer.MODE, Gen4Layer.SUMMED).replace(VARYING, EXTRAS + VARYING).replace(SPOT, CUT)
	return _program


func _layer(number: int, priority: int) -> Gen4Layer:
	var out := Gen4Layer.new()
	(out.material as ShaderMaterial).shader = program()
	out.palette = _colours
	out.z_index = Gen4Surface.plane(priority, Gen4Surface.LAYERS - 1 - number) + (1 if number == BACK else 0)
	_show.view.top.add_child(out)
	weigh(out, Vector2i(FULL, 0))
	return out


static func weigh(layer: Gen4Layer, parts: Vector2i) -> void: ## Sixteenths of its own colours, and of what is under it.
	(layer.material as ShaderMaterial).set_shader_parameter(&"parts", Vector2(parts.clampi(0, FULL)) / FULL)


func behind() -> Gen4Layer: ## Whatever is on background 3.
	return back if back != null else field


func show_over() -> Gen4Layer: ## Background 2, empty.
	clear_over()
	over = _layer(OVER, OVER_PRIORITY)
	over.resize(64, 64)
	return over


func show_field() -> void: ## `BattleAnimSystem_LoadBaseBg`: the battlefield once more, on background 2.
	clear_over()
	over = _layer(OVER, BACK_PRIORITY)
	over.step = field.step
	over.resize(field.size.x, field.size.y)
	over.put_tiles(field.tiles)
	for index: int in field.entries.size():
		over.entries[index] = field.entries[index]


func cut_out(shape: Gen4MoveSprite) -> void: ## `GX_OAM_MODE_OBJWND`: background 2 is seen only where [param shape], itself unseen, is.
	_shape = shape
	shape.away = true
	(over.material as ShaderMaterial).set_shader_parameter(&"mask", ImageTexture.create_from_image(shape.cells.image(0)))
	_follow_shape()


func _follow_shape() -> void:
	(over.material as ShaderMaterial).set_shader_parameter(&"mask_at", Vector4(_shape.centre.x, _shape.centre.y, _shape.stretch.x / float(Gen4MoveMotion.WHOLE), _shape.stretch.y / float(Gen4MoveMotion.WHOLE)))


func clear_over() -> void:
	_tracked = null
	_shape = null
	drop(over)
	over = null


func load_picture(layer: Gen4Layer, picture: int, turned: bool) -> void: ## One of the moves' pictures, in the row of colours they share.
	var at: int = picture * ROW_SIZE
	if at < 0 or at + ROW_SIZE > _pictures.size():
		return
	if layer != over:
		layer.resize(64, 32)
	_load(layer, _pictures.decode_s32(at), _pictures.decode_s32(at + 4), _pictures.decode_s32(at + (16 if _show.view.contest else 12 if turned else 8)), BACK_ROW)


func load_change(kind: int) -> void: ## What rises or falls over a battler whose numbers change, on background 2.
	var members: PackedByteArray = Gen4Tables.of(_show.files, &"stat_pictures")
	var at: int = kind * CHANGE_SIZE
	if at >= 0 and at + CHANGE_SIZE <= members.size():
		_load(show_over(), members.decode_s32(at), members.decode_s32(at + 4), members.decode_s32(at + 8), MON_ROW)


func _load(layer: Gen4Layer, characters: int, colours: int, map: int, row: int) -> void:
	layer.load_tiles(_show.files, PICTURES, characters)
	layer.load_map(_show.files, PICTURES, map)
	put_colours(row, Nds2d.palette(_show.files.unpacked(PICTURES, colours)))


func put_colours(row: int, colours: PackedByteArray) -> void:
	var at: int = row * Gen4Palette.ROW * 4
	if colours.is_empty():
		return
	for index: int in mini(colours.size(), Gen4Palette.ROW * 4):
		_plain[at + index] = colours[index]
	_colours.put(colours, row * Gen4Palette.ROW, Gen4Palette.ROW)


func show_mon(mon: Gen4BattleMon, follows: bool) -> void: ## `LoadMonIntoBg`.
	show_over()
	var picture: Image = mon.actor.cells.image(0)
	if mon.actor.flip_x:
		picture = picture.duplicate()
		picture.flip_x()
	var source: PackedByteArray = picture.get_data()
	var side: int = MON_TILES * Nds2d.TILE
	var tiles := PackedByteArray()
	tiles.resize(Nds2d.TILE_PIXELS)
	if source.size() >= side * side:
		for tile: int in MON_TILES * MON_TILES:
			for line: int in Nds2d.TILE:
				var from: int = (tile / MON_TILES * Nds2d.TILE + line) * side + tile % MON_TILES * Nds2d.TILE
				tiles.append_array(source.slice(from, from + Nds2d.TILE))
	over.put_tiles(tiles)
	over.fill(Rect2i(0, 0, MON_TILES, MON_TILES), 1 | MON_ROW << 12, MON_TILES)
	put_colours(MON_ROW, mon.colours())
	_tracked = mon
	_follow()
	if not follows:
		_tracked = null


func _follow() -> void:
	var half: int = MON_TILES * Nds2d.TILE / 2
	over.scroll = Vector2i(half, half) - _tracked.centre + Vector2i(0, _tracked.lift)


func change(picture: int, how: int, numbers: PackedInt32Array) -> void: ## `SwitchBg`; [param numbers] are the script's: the colour of the fade is the fourth, then the weights, whether its move and the picture are turned round.
	state = State.RUNNING
	var mode: int = how & 0xFFFF
	await _show.ticked
	if mode == 0:
		await _show.ticked
		_change_to(picture, how >> 16, numbers)
		await _mix(numbers[5], false)
	elif mode == 1:
		await _fade_to(numbers[4], 0, field_rows)
		_change_to(picture, how >> 16, numbers)
		field.visible = false
		fade(BACK_ROW, 1, 0, FULL, 0, _shade(numbers[4]))
		state = State.SHOWN
		await _faded()
	else:
		_start(how >> 16, numbers)
	state = State.IDLE


func restore(how: int, numbers: PackedInt32Array) -> void: ## `RestoreBg`.
	state = State.RUNNING
	var mode: int = how & 0xFFFF
	await _show.ticked
	_start(how >> 16, numbers)
	var stops: bool = how >> 16 & STOPS != 0
	if mode == 2:
		_moves = _moves and not stops
	elif mode == 0:
		await _mix(numbers[5], true)
		await _show.ticked
		_leave()
		await _show.ticked
		await _show.ticked
	else:
		await _fade_to(numbers[4], BACK_ROW, 1)
		_leave()
		blend(0, field_rows, _shade(numbers[4]), FULL)
		fade(0, field_rows, 0, FULL, 0, _shade(numbers[4]))
		await _faded()
	state = State.IDLE


func _change_to(picture: int, flags: int, numbers: PackedInt32Array) -> void:
	drop(back)
	back = _layer(BACK, BACK_PRIORITY)
	load_picture(back, picture, _turned(numbers[7]))
	_start(flags, numbers)
	_glow = Gen4MoveGlow.of(_show.files, picture) if flags & GLOWS != 0 else null


func _leave() -> void: ## The battlefield again.
	_moves = false
	_wave.clear()
	_glow = null
	drop(back)
	back = null
	field.visible = true
	field.scroll = Vector2i.ZERO


func _mix(kind: int, backwards: bool) -> void:
	var now: Vector4i = BLENDS[clampi(kind, 0, BLENDS.size() - 1)]
	while now.x < now.z or now.y > now.w:
		now.x += FADE_STEP if now.x < now.z else 0
		now.y -= FADE_STEP if now.y > now.w else 0
		if back != null:
			weigh(back, Vector2i(now.y, now.x) if backwards else Vector2i(now.x, now.y))
		await _show.ticked


static func _shade(kind: int) -> Color:
	return Color.BLACK if kind == 0 else Color.WHITE


func _fade_to(kind: int, first: int, rows: int) -> void:
	fade(first, rows, 0, 0, FULL, _shade(kind))
	await _show.ticked
	await _faded()


func _faded() -> void:
	while fading():
		await _show.ticked


func _start(flags: int, numbers: PackedInt32Array) -> void: ## `BattleBgSwitch_ApplyFlags`.
	_fresh = true
	if flags & MOVES != 0:
		var way: int = -1 if _turned(numbers[6]) else 1
		pace = Vector2i(_show.vars[0], _show.vars[1]) * way
		offset = Vector2i(_show.vars[2], _show.vars[3]) * way
		_moves = true
	if flags & WAVES != 0:
		_wave = PackedInt32Array(STRIPS)
		if _turned(numbers[6]):
			for index: int in _wave.size():
				_wave[index] = -_wave[index]
		_lines.fill(0)


func _turned(mode: int) -> bool: ## `BattleBgSwitch_ShouldBeReversed`: never, for the foe upon the player, or for the foe upon anyone.
	var at_foe: bool = _show.theirs(_show.defender)
	if mode == 2 and at_foe:
		return _show.theirs(_show.attacker)
	return mode != 0 and not at_foe


func step() -> void: ## What goes on by itself.
	if _tracked != null and over != null:
		_follow()
	if _shape != null and over != null:
		_follow_shape()
	if back != null and not _fresh:
		_move()
	_fresh = false
	if not _fade.is_empty():
		_step_fade()


func _move() -> void:
	if _moves:
		offset += pace
		back.scroll = Vector2i(offset.x if pace.x != 0 else back.scroll.x, offset.y if pace.y != 0 else back.scroll.y)
	if not _wave.is_empty():
		for line: int in _wave.size() * STRIP:
			_lines[line] += _wave[line / STRIP]
		bend(back, _lines)
	if _glow != null:
		put_colours(BACK_ROW, _glow.step())


static func bend(layer: Gen4Layer, lines: PackedInt32Array, drops := PackedInt32Array()) -> void: ## Each line of the screen has a scroll of its own.
	(layer.material as ShaderMaterial).set_shader_parameter(&"lines", lines)
	if not drops.is_empty():
		(layer.material as ShaderMaterial).set_shader_parameter(&"drops", drops)


func raise_over() -> void: ## Background 2 in front of all that is in depth.
	if over != null:
		over.z_index = Gen4Surface.plane(OVER_PRIORITY, Gen4Surface.LAYERS - 1) + 1


## `PaletteData_StartFade`: from one mix with [param colour] to another in sixteenths, two a step and more when
## [param every] is below nothing. The colours of the backgrounds have only one at a time: another is not heard.
func fade(first: int, rows: int, every: int, from: int, to: int, colour: Color) -> void:
	if fading():
		return
	_fade = {"first": first, "rows": rows, "every": maxi(every, 0), "by": FADE_STEP + maxi(-every, 0), "wait": 0, "now": from, "to": to, "colour": colour}
	blend(first, rows, colour, from)


func fading() -> bool:
	return not _fade.is_empty()


func _step_fade() -> void:
	if int(_fade["wait"]) > 0:
		_fade["wait"] -= 1
		return
	_fade["wait"] = _fade["every"]
	blend(_fade["first"], _fade["rows"], _fade["colour"], _fade["now"])
	if int(_fade["now"]) == int(_fade["to"]):
		_fade = {}
	else:
		_fade["now"] = int(move_toward(int(_fade["now"]), int(_fade["to"]), int(_fade["by"])))


func blend(first: int, rows: int, colour: Color, sixteenths: int) -> void:
	_colours.blend(first * Gen4Palette.ROW, rows * Gen4Palette.ROW, colour, sixteenths, _plain)
	if first == 0:
		_show.view.top.queue_redraw()


func grey(on: bool) -> void: ## `BattleAnimUtil_MakeBgPalsGrayscale`.
	var count: int = field_rows * Gen4Palette.ROW
	_colours.put(greyed(_colours.bytes.slice(0, count * 4)) if on else _plain, 0, count)


static func greyed(colours: PackedByteArray, parts: int = 256) -> PackedByteArray: ## `TintPalette`, [param parts] of 256 as light.
	var out: PackedByteArray = colours.duplicate()
	for at: int in range(0, out.size(), 4):
		var level: int = mini(((out[at] >> 3) * GREY.x + (out[at + 1] >> 3) * GREY.y + (out[at + 2] >> 3) * GREY.z >> 8) * parts >> 8, 31)
		for part: int in 3:
			out[at + part] = level << 3 | level >> 2
	return out
