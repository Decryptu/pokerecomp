class_name Gen4Fixed
extends RefCounted

## Numbers with twelve bits after the point and vectors of them, rounded exactly as the Nitro SDK's `FX_` and `VEC_`
## functions do: whoever moves by them ends up on the cartridge's pixel.

const BITS: int = 12
const ONE: int = 1 << BITS
const HALF: int = ONE >> 1
const DIVIDED: int = 1 << 56 ## What `VEC_Normalize` divides by the squared length,
const KEPT: int = 45 ## and the bits it drops in the end.


static func wrapped(value: int) -> int: ## As a register of 32 bits holds it.
	return ((value + 0x80000000) & 0xFFFFFFFF) - 0x80000000


static func times(one: int, other: int) -> int:
	return (one * other + HALF) >> BITS


static func ratio(one: int, other: int) -> int: ## Nothing by nought, as the divider answers.
	return 0 if other == 0 else wrapped(((one << 32) / other + (1 << 19)) >> 20)


static func _root(of: int) -> int:
	var out: int = int(sqrt(float(of)))
	while out * out > of:
		out -= 1
	while (out + 1) * (out + 1) <= of:
		out += 1
	return out


static func root(of: int) -> int:
	return (_root(of << 32) + 512) >> 10 if of > 0 else 0


static func _square(of: Vector2i) -> int:
	return of.x * of.x + of.y * of.y


static func length(of: Vector2i) -> int:
	return (_root(_square(of) * 4) + 1) >> 1


static func dot(one: Vector2i, other: Vector2i) -> int:
	return (one.x * other.x + one.y * other.y + HALF) >> BITS


static func scaled(of: Vector2i, by: int) -> Vector2i: ## `VEC_MultAdd`, which rounds down.
	return Vector2i((of.x * by) >> BITS, (of.y * by) >> BITS)


static func unit(of: Vector2i) -> Vector2i:
	if of == Vector2i.ZERO:
		return of
	var by: int = _root(_square(of) * 4) * (DIVIDED / _square(of))
	return Vector2i((by * of.x + (1 << (KEPT - 1))) >> KEPT, (by * of.y + (1 << (KEPT - 1))) >> KEPT)


static func resized(of: Vector2i, to: int) -> Vector2i:
	return scaled(unit(of), to)


static func limited(of: Vector2i, most: int) -> Vector2i:
	return resized(of, most) if length(of) > most else of


static func crossing(from: Vector2i, to: Vector2i, start: Vector2i, end: Vector2i) -> Array: ## `sub_02020F4C`, in whole numbers: where two lines cross, or nothing.
	if not crosses(from, to, start, end):
		return []
	var one: Vector2i = _line(from, to)
	var other: Vector2i = _line(start, end)
	if one.x == other.x:
		return []
	var x: int = ratio(other.y - one.y, one.x - other.x)
	var out := Vector2i(_rounded(x), _rounded(times(other.x, x) + other.y))
	return [out] if _between(from, to, out) and _between(start, end, out) else []


static func crosses(from: Vector2i, to: Vector2i, start: Vector2i, end: Vector2i) -> bool: ## `sub_02020EB0`
	return left_of(from, to, start) != left_of(from, to, end) and left_of(start, end, from) != left_of(start, end, to)


static func left_of(one: Vector2i, other: Vector2i, of: Vector2i) -> bool: ## `sub_02020E80`
	return of.x * (one.y - other.y) + one.x * (other.y - of.y) + other.x * (of.y - one.y) >= 0


static func _line(one: Vector2i, other: Vector2i) -> Vector2i: ## Its slope, and its height at nought.
	var slope: int = 0xFF * ONE if one.x == other.x else ratio((other.y - one.y) * ONE, (other.x - one.x) * ONE)
	return Vector2i(slope, one.y * ONE - times(slope, one.x * ONE))


static func _rounded(of: int) -> int:
	return (absi(of) + HALF >> BITS) * signi(of)


static func _between(one: Vector2i, other: Vector2i, of: Vector2i) -> bool:
	return of == of.clamp(one.min(other), one.max(other))
