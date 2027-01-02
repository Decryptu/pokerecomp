class_name NdsFixed

## NitroSDK's `fx32`: numbers counted in 4096ths, and angles of 65536 to the turn that its table
## of sines cuts down to 4096.

const ONE: int = 4096
const SHIFT: int = 12

static var _sines := PackedInt32Array()


static func sine(angle: int) -> int: ## `FX_SinIdx`
	if _sines.is_empty():
		_sines.resize(ONE)
		for index: int in ONE:
			_sines[index] = roundi(sin(index * TAU / ONE) * ONE)
	return _sines[angle >> 4 & ONE - 1]


static func cosine(angle: int) -> int: ## `FX_CosIdx`
	return sine(angle + 0x4000)


static func times(first: int, second: int) -> int: ## `FX_Mul`
	return first * second + (ONE >> 1) >> SHIFT


static func over(first: int, second: int) -> int: ## `FX_Div`, as the hardware's divider rounds it.
	if second == 0:
		return 0
	return ((first << 32) / second + (1 << 19)) >> 20


static func slope(angle: int) -> int: ## A tangent, as the games work it out.
	return over(sine(angle), cosine(angle))


static func angle(way: Vector2i) -> int: ## `FX_Atan2Idx`, whose table has 128 slopes to an eighth of a turn.
	var x: int = absi(way.x)
	var y: int = absi(way.y)
	if maxi(x, y) == 0:
		return 0
	var slope: int = roundi((mini(x, y) << SHIFT) / float(maxi(x, y))) >> 5
	var out: int = roundi(atan(slope / 128.0) * 0x8000 / PI)
	if y > x:
		out = 0x4000 - out
	if way.x < 0:
		out = 0x8000 - out
	return (-out if way.y < 0 else out) & 0xFFFF
