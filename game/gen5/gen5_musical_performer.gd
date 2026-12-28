class_name Gen5MusicalPerformer
extends RefCounted

## One of the four on the Musical's stage (`sta_act_poke.c`) with the props that it wears. In dots, from the top left of the whole stage.

signal heard(id: StringName)
signal hushed(id: StringName)

enum Effect { SPIN, SPARKLE, RISE, THROW, PULSE }
enum Mark { FEET = 4, MIDDLE = 5, FIRST_PLACE = 7 }

const START := Vector3(256.0, 160.0, 170.0)
const START_APART: float = 30.0
const SOUNDS: Array[StringName] = [&"SEQ_SE_MSCL_16", &"SEQ_SE_MSCL_17", &"SEQ_SE_MSCL_18", &"SEQ_SE_W319_02", &"SEQ_SE_MSCL_19"]
const FRAMES: Array[int] = [192, 180, 180, 180, 180]
const SPIN: int = 0x1000
const OTHER_SIDE: Dictionary[int, int] = {0: 1, 1: 0, 7: 8, 8: 7} ## Of the places.
const HANDS_DEPTH: float = 10.0
const DEPTH: float = 5.0
const BEHIND: float = -20.0
const PILE: float = 0.5
const HIDDEN_DEPTH: float = -28.0 ## Of what is used while it is not seen.
const SHUT := Vector2i(120, 125) ## The eyes, between these.
const SIZES: Dictionary[int, Vector2] = { ## `StagePokemon_SetScaleBySpecies`
	232: Vector2(0xFB3, 0x1000), 388: Vector2(0xFC0, 0x1000), 508: Vector2(0xFC0, 0x1000), 75: Vector2(0xFCC, 0x1000), 205: Vector2(0xFCC, 0x1000),
	245: Vector2(0xFCC, 0x1000), 45: Vector2(0x1040, 0x1000), 322: Vector2(0x1040, 0x1000), 449: Vector2(0x1040, 0xFCC), 622: Vector2(0xFC0, 0xFCC),
}
const HEIGHTS: Dictionary[int, Array] = {
	0xFCC: [9, 33, 61, 65, 76, 122, 123, 141, 214, 235, 253, 256, 264, 277, 286, 315, 347, 434, 444, 630],
	0xFD9: [37, 215, 219, 362, 592, 612],
	0xFE6: [18, 53, 126, 128, 156, 157, 181, 208, 246, 248, 308, 354, 378, 393, 398, 419, 460, 546, 561, 623, 643],
	0xFF3: [38, 288],
}


class Prop:
	extends RefCounted

	var number: int
	var place: int
	var kind: int
	var effect: Effect
	var tilt: int = 0 ## As it was put on.
	var pile: int = 0 ## How many were put on before it.
	var behind: bool = false
	var mirrored: bool = false ## With the performer.
	var hangs := Vector2.ZERO ## From its middle to where it is worn.
	var ready: bool = true ## Not yet used.
	var gone: bool = false ## From where it is worn, for good.
	var seen: bool = false
	var at := Vector3.ZERO
	var size := Vector2.ONE
	var turn: int = 0


	func middle() -> Vector2:
		return Vector2(at.x, at.y) - (hangs * Vector2(signf(size.x), 1.0)).rotated(turn * Gen5Puppet.TURN)


var at := START
var flipped: bool = false
var one_way: bool = false ## It never turns to the other side,
var stiff: bool = false ## or never hops.
var front: bool = true
var dressed: bool = false
var shown: bool = true
var points: int = 0
var bonus: int = 0 ## Won on the stage,
var liked: Array[int] = [] ## for what was worn there.
var habit: int = Gen5MusicalStage.NEVER ## When it uses a prop.
var props: Array[Prop] = []
var used: Prop ## Null when it uses none.
var sides: Array[Gen5Puppet] = [] ## Its front and its back.
var lie := Transform2D.IDENTITY ## Of its picture on the stage.
var size := Vector2.ONE
var _hop: float = 0.0
var _turn: int = 0
var _still: bool = true
var _blinks: bool = true
var _blink: int = randi_range(0, 149) / 2
var _used_for: int = 0
var _speed: float = 0.0
var _marks: Dictionary = {}


static func size_of(species: int) -> Vector2:
	for tall: int in HEIGHTS:
		if species in HEIGHTS[tall]:
			return Vector2(1.0, tall / 4096.0)
	return SIZES.get(species, Vector2.ONE * 4096.0) / 4096.0


func wear(worn: Array, wardrobe: Gen5Wardrobe) -> void: ## [param worn] are rows of `[place, prop, turn]`.
	for row: Array in worn:
		var out := Prop.new()
		out.place = int(row[0])
		out.number = int(row[1])
		out.tilt = int(row[2])
		out.pile = props.size()
		out.kind = wardrobe.kind(out.number)
		out.effect = wardrobe.effect(out.number) as Effect
		out.behind = wardrobe.is_behind(out.number)
		out.mirrored = wardrobe.is_mirrored(out.number)
		out.hangs = wardrobe.offset(out.number)
		props.append(out)


func hop(height: float) -> void:
	_hop = 0.0 if stiff else height


func lean(degrees: int) -> void:
	_turn = 0 if stiff else roundi(degrees * 65536.0 / 360.0)


func rest(on: bool) -> void:
	_still = on
	_blinks = not on
	if on:
		_shut_eyes(false)


func at_place(place: int) -> Prop:
	var index: int = props.find_custom(func(prop: Prop) -> bool: return prop.place == place)
	return props[index] if index >= 0 else null


func kind_at(place: int) -> int:
	return at_place(place).kind


func has_ready(place: int) -> bool:
	return at_place(place) != null and at_place(place).ready


func tick() -> void:
	if _blinks:
		_blink += randi_range(0, 1)
		_shut_eyes(_blink > SHUT.x)
		if _blink > SHUT.y:
			_blink = randi_range(0, 119) / 3
	if not _still:
		for side: Gen5Puppet in sides:
			side.tick()
	if used != null:
		_go_on()


func _shut_eyes(on: bool) -> void:
	for side: Gen5Puppet in sides:
		side.eyes_shut = on


func hang() -> void: ## Puts it and what it wears where its pose has them.
	_marks.merge(sides[int(not front)].marks(), true)
	var by: Vector2 = size * Vector2(-1.0 if flipped else 1.0, 1.0)
	var pivot := Vector2(0.0, _mark(Mark.MIDDLE).y * by.y)
	var stands: Vector2 = Vector2(at.x, at.y - _hop) - _mark(Mark.FEET) * by
	lie = Transform2D(_turn * Gen5Puppet.TURN, stands + pivot) * Transform2D(0.0, by, 0.0, -pivot)
	for prop: Prop in props:
		if not prop.gone:
			_hang(prop, by)


func _mark(kind: int) -> Vector2:
	return _marks[kind][0] if _marks.has(kind) else Vector2.ZERO


func _hang(prop: Prop, by: Vector2) -> void:
	var place: int = OTHER_SIDE.get(prop.place, prop.place) if flipped else prop.place
	prop.seen = shown and dressed and front and _marks.has(Mark.FIRST_PLACE + place)
	if not prop.seen:
		return
	var mark: Array = _marks[Mark.FIRST_PLACE + place]
	var where: Vector2 = lie * (mark[0] as Vector2)
	var turned: int = int(mark[1]) + prop.tilt
	prop.turn = (-turned if flipped else turned) + _turn & 0xFFFF
	prop.size = Vector2(by.x if prop.mirrored else absf(by.x), by.y)
	prop.at = Vector3(where.x, where.y, at.z + _depth(prop, place))
	if prop == used and prop.effect == Effect.PULSE:
		var phase: float = _used_for * TAU / 32.0
		prop.size = Vector2(1.0 + sin(phase) / 2.0, 1.0 + cos(phase) / 2.0)


static func _depth(prop: Prop, place: int) -> float:
	return BEHIND if prop.behind else (HANDS_DEPTH if place in Gen5MusicalStage.HANDS else DEPTH) - prop.pile * PILE


func use(place: int) -> void:
	var prop: Prop = at_place(place)
	if prop == null or used != null:
		return
	used = prop
	prop.ready = false
	_used_for = 0
	heard.emit(SOUNDS[prop.effect])
	if prop.effect in [Effect.RISE, Effect.THROW]:
		_let_go(prop)


func _let_go(prop: Prop) -> void:
	if not prop.seen:
		prop.at = at + Vector3(_mark(Mark.MIDDLE).x, _mark(Mark.MIDDLE).y, HIDDEN_DEPTH)
	prop.gone = true
	prop.seen = true
	prop.turn = 0
	prop.size = Vector2.ONE
	_speed = -3.0


func _go_on() -> void: ## `StagePokemonItemFunction`
	match used.effect:
		Effect.SPIN:
			used.tilt += SPIN
		Effect.RISE:
			var swing: float = sin(_used_for * TAU / 128.0)
			used.at += Vector3(_used_for / 3 * 205.0 / 4096.0 * swing, -0.75, 0.0)
			used.turn = int(swing * 2048.0)
		Effect.THROW:
			_speed += 0xA4 / 4096.0
			used.at = Vector3(used.at.x - 0xB33 / 4096.0, used.at.y + _speed, 200.0)
			used.size += Vector2.ONE * 12.0 / 1024.0
	_used_for += 1
	if _used_for >= FRAMES[used.effect]:
		used.seen = used.seen and not used.gone
		var over: StringName = SOUNDS[used.effect]
		used = null
		hushed.emit(over)
