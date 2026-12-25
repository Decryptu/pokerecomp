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
	return ((first << 32) / second + (1 << 19)) >> 20


static func slope(angle: int) -> int: ## A tangent, as the games work it out.
	return over(sine(angle), cosine(angle))
