class_name Gen3BattlePalette
extends Gen3Palette # Palette RAM that remembers which banks are one even blend of their unfaded colours, so a whole background need not be drawn again for a fade.

const MIXED := Vector2i(-1, 0)

var tints: Array[Vector2i] = [] # By bank: the coefficient and colour of its last blend, or [constant MIXED].
var _converted: Dictionary = {}


func _init() -> void:
	super()
	reserved_sprite_count = 4
	tints.resize(32)
	tints.fill(Vector2i.ZERO)


func load(bytes: PackedByteArray, offset: int) -> void:
	if offset < 0 or offset >= COLORS:
		return
	super(bytes, offset)
	_mark(offset, bytes.size() >> 1, Vector2i.ZERO)


func copy_unfaded(offset: int, count: int) -> void:
	super(offset, count)
	_mark(offset, count, Vector2i.ZERO)


func blend(offset: int, count: int, coeff: int, color: int) -> void:
	count = mini(count, COLORS - offset)
	if offset < 0 or count <= 0:
		return
	super(offset, count, coeff, color)
	_mark(offset, count, Vector2i(coeff, color) if coeff != 0 else Vector2i.ZERO)


func set_faded(index: int, color: int) -> void:
	faded.encode_u16(index * 2, color & 0xFFFF)
	tints[index >> 4] = MIXED


func set_unfaded(index: int, color: int) -> void:
	unfaded.encode_u16(index * 2, color & 0xFFFF)
	tints[index >> 4] = MIXED


func set_color(index: int, color: int) -> void: # Both buffers.
	unfaded.encode_u16(index * 2, color & 0xFFFF)
	faded.encode_u16(index * 2, color & 0xFFFF)


func _mark(offset: int, count: int, tint: Vector2i) -> void:
	for bank: int in range(offset >> 4, mini((offset + count + 15) >> 4, tints.size())):
		var whole: bool = offset <= bank * 16 + 1 and offset + count >= bank * 16 + 16
		if whole:
			tints[bank] = tint
		elif tints[bank] != tint:
			tints[bank] = MIXED


func bank_bytes(bank: int, plain: bool = false) -> PackedByteArray:
	return (unfaded if plain else faded).slice(bank * 32, bank * 32 + 32)


func colors(bank: int, effect: Vector3i = Vector3i.ZERO, plain: bool = false) -> Array: # A cache key and the bank's sixteen RGBA words under [param effect], [Gen3BattleStage]'s `[kind, first, second]`.
	var bytes: PackedByteArray = bank_bytes(bank, plain)
	var key: int = hash([bytes, effect])
	if not _converted.has(key):
		if _converted.size() > 512:
			_converted.clear()
		var out := PackedInt32Array([0])
		for index: int in range(1, 16):
			out.append(effect_color(bytes.decode_u16(index * 2), effect))
		_converted[key] = [key, out]
	return _converted[key]


static func effect_color(color: int, effect: Vector3i) -> int:
	match effect.x:
		Gen3BattleStage.ALPHA:
			var kept: int = maxi(16 - effect.z, 1) if effect.y > 0 else 0
			var out: int = (kept * 255 / 16) << 24
			for channel: int in 3:
				var level: int = Gen3FieldVram.rgba(color) >> (channel * 8) & 0xFF
				out |= mini(level * effect.y / maxi(kept, 1), 255) << (channel * 8)
			return out
		Gen3BattleStage.LIGHTEN: return Gen3FieldVram.rgba(blend_color(color, mini(effect.y, 16), 0x7FFF))
		Gen3BattleStage.DARKEN: return Gen3FieldVram.rgba(blend_color(color, mini(effect.y, 16), 0))
	return Gen3FieldVram.rgba(color)
